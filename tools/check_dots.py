#!/usr/bin/env python3
"""전투 화면 도트 규칙 검사 (docs/ART_RULES.md).

전투 그림을 만들거나 고칠 때마다 반드시 실행한다. 위반이 하나라도 있으면 종료 코드 1.

    python3 tools/check_dots.py            # 전체
    python3 tools/check_dots.py adel isol  # 캐릭터 지정

검사 항목
  1. 그림 파일: RGBA, 알파는 0 또는 255만 (반투명 가장자리·안티에일리어싱 금지)
  2. 부위 크기: docs/ART_PARTS.md 표와 같은지 (무기는 캐릭터마다 달라 제외)
  3. 색 수: 캐릭터 한 명의 부위 전체 64색 이내 (넘으면 경고)
  4. 키: 조립했을 때 똑바로 선 키가 205~262도트인지 (1920×1080), 그리고 인물의 목표 키(chars.gd 의 height cm × 236/170)와 3도트 넘게 다르면 경고 (rig.gd 수치 + 머리 그림으로 계산)
  5. 엔진: 카메라 확대, 스프라이트 배율 변경, 안티에일리어싱 그리기가 없는지
"""
import os
import re
import sys

from PIL import Image

ROOT = os.path.normpath(os.path.join(os.path.dirname(os.path.abspath(__file__)), '..'))
ART = os.path.join(ROOT, 'game', 'art')
SCRIPTS = os.path.join(ROOT, 'game', 'scripts')
PARTS_DOC = os.path.join(ROOT, 'docs', 'ART_PARTS.md')
HEIGHT_RANGE = (225, 245)  # 1920×1080 기준 (2026-12-02 변경)
MAX_COLOURS = 64
RES_RULES = {'960': ((115, 125), 48), '1080': ((205, 262), 64)}   # 부위 폴더 이름 → (키 범위, 색 수)
CURRENT_RES = '1080'

errors, warnings = [], []
# 인물별 목표 도트 키: chars.gd 의 height(cm) × 236/170
import re as _re
_chars = os.path.join(os.path.dirname(os.path.abspath(__file__)), '..', 'game', 'scripts', 'chars.gd')
TARGET = {k: round(int(h) * 236 / 170) for k, h in _re.findall(r'"(\w+)": \{"height": (\d+)', open(_chars, encoding='utf-8').read())}


def err(msg):
    errors.append(msg)


def warn(msg):
    warnings.append(msg)


def part_sizes():
    """ART_PARTS.md 표에서 부위 이름 → (가로, 세로)."""
    sizes = {}
    if not os.path.exists(PARTS_DOC):
        warn('docs/ART_PARTS.md 가 없어 부위 크기 검사를 건너뜀')
        return sizes
    for line in open(PARTS_DOC, encoding='utf-8'):
        m = re.match(r'\|\s*`(\w+)`\s*\|[^|]*\|\s*([^|]*?)\s*\|', line)
        if not m or m.group(1) == 'weapon':
            continue
        s = re.search(r'(\d+)\s*×\s*(\d+)', m.group(2))
        if s:
            sizes[m.group(1)] = (int(s.group(1)), int(s.group(2)))
    return sizes


def rig_numbers():
    """rig.gd 에서 뼈 위치와 머리 그림의 관절 위치."""
    path = os.path.join(SCRIPTS, 'rig.gd')
    if not os.path.exists(path):
        return None
    src = open(path, encoding='utf-8').read()
    bones = {k: (float(x), float(y)) for k, x, y in
             re.findall(r'"(\w+)":\s*\["\w*",\s*Vector2\(([-\d.]+),\s*([-\d.]+)\)', src)}
    pivots = {k: (float(x), float(y)) for k, x, y in
              re.findall(r'\["\w+",\s*"(\w+)",\s*Vector2\(([-\d.]+),\s*([-\d.]+)\)', src)}
    return bones, pivots


def check_character(key, sizes, rig):
    folder = os.path.join(ART, key)
    colours = set()
    for name in sorted(os.listdir(folder)):
        if not name.endswith('.png'):
            continue
        part = name[:-4]
        path = os.path.join(folder, name)
        im = Image.open(path)
        if im.mode != 'RGBA':
            err(f'{key}/{name}: RGBA 가 아님 ({im.mode})')
            im = im.convert('RGBA')
        hist = im.getchannel('A').histogram()
        bad = [a for a in range(1, 255) if hist[a]]
        if bad:
            err(f'{key}/{name}: 반투명 픽셀 {len(bad)}단계 (알파 {bad[:5]}...) — 0 또는 255 만 허용')
        if part in sizes and im.size != sizes[part]:
            err(f'{key}/{name}: 크기 {im.size[0]}×{im.size[1]}, 규격 {sizes[part][0]}×{sizes[part][1]}')
        colours |= {c[:3] for _, c in im.getcolors(im.width * im.height) if c[3] == 255}
    if len(colours) > MAX_COLOURS:
        warn(f'{key}: {len(colours)}색 사용 — 권장 {MAX_COLOURS}색 이내')
    if rig:
        bones, pivots = rig
        head = os.path.join(folder, 'head.png')
        if all(b in bones for b in ('pelvis', 'torso', 'head')) and 'head' in pivots and os.path.exists(head):
            a = Image.open(head).convert('RGBA').getchannel('A')
            top = next(y for y in range(a.height) if any(a.getpixel((x, y)) for x in range(a.width)))
            neck_y = bones['pelvis'][1] + bones['torso'][1] + bones['head'][1]
            height = round(-neck_y + pivots['head'][1] - top)
            lo, hi = HEIGHT_RANGE
            msg = f'{key}: 똑바로 선 키 {height}도트'
            if not lo <= height <= hi:
                err(f'{msg} — 규격 {lo}~{hi}도트')
            else:
                print(f'  ok  {msg}')
    return len(colours)


def check_res(key, res):
    """game/art/<키>/<해상도>/ — parts.json 의 크기·관절·뼈로 검사."""
    import json
    (lo, hi), max_colours = RES_RULES[res]
    folder = os.path.join(ART, key, res)
    spec = json.load(open(os.path.join(folder, 'parts.json'), encoding='utf-8'))
    colours = set()
    for part, ps in spec['parts'].items():
        path = os.path.join(folder, part + '.png')
        if not os.path.exists(path):
            err(f'{key}/{res}/{part}.png 가 없음')
            continue
        im = Image.open(path)
        if im.mode != 'RGBA':
            err(f'{key}/{res}/{part}.png: RGBA 가 아님 ({im.mode})')
            im = im.convert('RGBA')
        hist = im.getchannel('A').histogram()
        if any(hist[1:255]):
            err(f'{key}/{res}/{part}.png: 반투명 픽셀 — 0 또는 255 만 허용')
        if list(im.size) != list(ps['size']):
            err(f'{key}/{res}/{part}.png: 크기 {im.size[0]}×{im.size[1]}, parts.json {ps["size"][0]}×{ps["size"][1]}')
        colours |= {c[:3] for _, c in im.getcolors(im.width * im.height) if c[3] == 255}
    if len(colours) > max_colours:
        warn(f'{key}/{res}: {len(colours)}색 사용 — {max_colours}색 이내')
    b = spec['bones']
    head = Image.open(os.path.join(folder, 'head.png')).convert('RGBA').getchannel('A')
    top = next(y for y in range(head.height) if any(head.getpixel((x, y)) for x in range(head.width)))
    neck_y = b['pelvis'][1][1] + b['torso'][1][1] + b['head'][1][1]
    height = round(-neck_y + spec['parts']['head']['pivot'][1] - top)
    ll = spec['parts']['leg_lower']
    feet = b['pelvis'][1][1] + b['lfu'][1][1] + b['lfl'][1][1] + (ll['size'][1] - ll['pivot'][1])
    msg = f'{key}/{res}: 똑바로 선 키 {height}도트, 발끝 {round(feet, 1):+g}도트'
    want = TARGET.get(key) if res == '1080' else None
    if want and abs(height - want) > 3:
        warn(f'{key}/{res}: 키 {height}도트 — 목표 {want}도트(docs/SCALE_GUIDE.md)와 다름')
    if not lo <= height <= hi:
        err(f'{msg} — 규격 {lo}~{hi}도트')
    elif abs(feet) > 1:
        err(f'{msg} — 발이 지면(0)에서 떨어져 있음')
    else:
        print(f'  ok  {msg}, {len(colours)}색')


UI_SCRIPTS = {'hud.gd'}  # 고해상도로 얹는 UI 층. 규칙 8의 예외라 검사하지 않는다


def check_engine():
    for name in sorted(os.listdir(SCRIPTS)):
        if not name.endswith('.gd') or name in UI_SCRIPTS:
            continue
        for i, line in enumerate(open(os.path.join(SCRIPTS, name), encoding='utf-8'), 1):
            code = line.split('#', 1)[0]
            if re.search(r'(\.zoom\b|^\s*zoom\s*=)', code):
                err(f'{name}:{i}: 카메라 확대 사용 — 금지 (오의 연출 포함)')
            m = re.search(r'\bscale(\.[xy])?\s*=\s*(.+)', code)
            if m and not re.fullmatch(r'(-?1(\.0)?|facing|-facing|Vector2\(\s*-?1(\.0)?\s*,\s*-?1(\.0)?\s*\))', m.group(2).strip()):
                err(f'{name}:{i}: 배율 변경 "{code.strip()}" — 좌우·상하 뒤집기(±1)만 허용')
            if re.search(r'draw_\w+\(.*\btrue\s*\)\s*$', code) and 'antialias' in code:
                err(f'{name}:{i}: 안티에일리어싱 그리기 — 금지')
    main = os.path.join(SCRIPTS, 'main.gd')
    if os.path.exists(main):
        src = open(main, encoding='utf-8').read()
        if 'snap_2d_transforms_to_pixel = true' not in src:
            err('main.gd: 전투 화면의 픽셀 맞춤(snap_2d_transforms_to_pixel)이 꺼져 있음')
        if 'TEXTURE_FILTER_NEAREST' not in src:
            err('main.gd: 확대 필터가 NEAREST 가 아님')
        m = re.search(r'stretch_shrink\s*=\s*(\d+)', src)
        if m and m.group(1) != '1':
            err(f'main.gd: 전투 화면이 1920×1080 이 아님 (1080p 축소 배율 {m.group(1)}, 규격 1)')


def main():
    keys = sys.argv[1:] or sorted(d for d in os.listdir(ART) if os.path.isdir(os.path.join(ART, d)))
    sizes = part_sizes()
    rig = rig_numbers()
    print('도트 규칙 검사 (docs/ART_RULES.md)')
    for k in keys:
        if not os.path.isdir(os.path.join(ART, k)):
            err(f'{k}: game/art/{k}/ 가 없음')
            continue
        if any(f.endswith('.png') for f in os.listdir(os.path.join(ART, k))):  # 예전 640 부위가 남아 있을 때만
            n = check_character(k, sizes, rig)
            print(f'  --  {k}: {n}색')
        for res in sorted(RES_RULES):
            if os.path.exists(os.path.join(ART, k, res, 'parts.json')):
                if res != CURRENT_RES:
                    print(f'  --  {k}/{res}: 예전 규격 폴더 (참고로만 검사)')
                check_res(k, res)
    check_engine()
    for w in warnings:
        print('  경고', w)
    for e in errors:
        print('  위반', e)
    print(f'결과: 위반 {len(errors)}건, 경고 {len(warnings)}건')
    sys.exit(1 if errors else 0)


if __name__ == '__main__':
    main()
