#!/usr/bin/env python3
"""캐릭터 부위 PNG 를 Aseprite 파일 하나로 묶는다.

    python3 tools/make_aseprite.py adel        # → game/art/adel/adel.aseprite
    python3 tools/make_aseprite.py karin/960   # parts.json 이 있는 폴더 → game/art/karin/960/karin.aseprite

파일 구성
  - 부위마다 레이어 하나. 레이어 이름 = 부위 이름(head, torso ...)
  - 부위마다 슬라이스 하나. 슬라이스 = 부위 캔버스 크기 그대로, 피벗 = 관절 위치
    (관절이 x.5 인 부위는 슬라이스 메모에 정확한 값을 적는다)
  - "조립 미리보기" 참고 레이어: 똑바로 선 자세로 조립한 모습. 내보내기에는 들어가지 않는다
  - 팔레트: 캐릭터가 쓰는 색 전체

Aseprite 에서 고친 뒤 부위 PNG 로 되돌리기: tools/aseprite_export.bat <캐릭터 키>
(Aseprite 명령줄: Aseprite.exe -b <파일> --split-slices --save-as "{slice}.png")

파일 규격: https://github.com/aseprite/aseprite/blob/main/docs/ase-file-specs.md
"""
import colorsys
import os
import re
import struct
import sys
import zlib

from PIL import Image

ROOT = os.path.normpath(os.path.join(os.path.dirname(os.path.abspath(__file__)), '..'))
ART = os.path.join(ROOT, 'game', 'art')
RIG = os.path.join(ROOT, 'game', 'scripts', 'rig.gd')

# 부위 배치: (부위, x, y). 캔버스 160×96, 오른쪽에 조립 미리보기
LAYOUT = [
    ('head', 4, 4), ('torso', 30, 4), ('skirt', 48, 4), ('weapon', 86, 4),
    ('arm_upper', 4, 52), ('arm_lower', 16, 52), ('leg_upper', 26, 52), ('leg_lower', 37, 52),
    ('hair_seg', 52, 52), ('ribbon_seg', 67, 52),
]
CANVAS = (160, 96)
PREVIEW_X, PREVIEW_GROUND = 128, 92


# ── 바이트 쓰기 ──
def string(s):
    b = s.encode('utf-8')
    return struct.pack('<H', len(b)) + b


def chunk(kind, data):
    return struct.pack('<IH', len(data) + 6, kind) + data


def layer_chunk(name, flags):
    # flags: 1 보임, 2 편집 가능, 64 참고 레이어
    return chunk(0x2004, struct.pack('<HHHHHHB3x', flags, 0, 0, 0, 0, 0, 255) + string(name))


def cel_chunk(layer_index, x, y, im):
    raw = im.convert('RGBA').tobytes()
    head = struct.pack('<HhhBHh5x', layer_index, x, y, 255, 2, 0)
    return chunk(0x2005, head + struct.pack('<HH', im.width, im.height) + zlib.compress(raw, 9))


def user_data_chunk(text):
    return chunk(0x2020, struct.pack('<I', 1) + string(text))


def slice_chunk(name, x, y, w, h, px, py):
    data = struct.pack('<III', 1, 2, 0) + string(name)
    data += struct.pack('<IiiII', 0, x, y, w, h) + struct.pack('<ii', px, py)
    return chunk(0x2022, data)


def palette_chunk(colours):
    data = struct.pack('<III8x', len(colours), 0, len(colours) - 1)
    for r, g, b in colours:
        data += struct.pack('<HBBBB', 0, r, g, b, 255)
    return chunk(0x2019, data)


def colour_profile_chunk():
    return chunk(0x2007, struct.pack('<HHI8x', 1, 0, 0))  # sRGB


def write_aseprite(path, chunks):
    body = b''.join(chunks)
    frame = struct.pack('<IHHHxxI', 16 + len(body), 0xF1FA, min(len(chunks), 0xFFFF), 100, len(chunks)) + body
    w, h = CANVAS
    header = struct.pack('<IHHHHHIHII', 128 + len(frame), 0xA5E0, 1, w, h, 32, 1, 100, 0, 0)
    header += struct.pack('<B3xHBBhhHH', 0, 0, 1, 1, 0, 0, 16, 16) + bytes(84)
    assert len(header) == 128
    with open(path, 'wb') as f:
        f.write(header + frame)


# ── 조립 미리보기 (rig.gd 수치, 모든 관절 0도) ──
def rig_numbers():
    src = open(RIG, encoding='utf-8').read()
    bones = {k: (p, float(x), float(y)) for k, p, x, y in
             re.findall(r'"(\w+)":\s*\["(\w*)",\s*Vector2\(([-\d.]+),\s*([-\d.]+)\)', src)}
    sprites = [(b, f, float(x), float(y), float(k)) for b, f, x, y, k in
               re.findall(r'\["(\w+)",\s*"(\w+)",\s*Vector2\(([-\d.]+),\s*([-\d.]+)\),\s*([\d.]+)\]', src)]
    return bones, sprites


def preview(parts):
    bones, sprites = rig_numbers()
    pos = {}

    def at(b):
        if b not in pos:
            parent, x, y = bones[b]
            px, py = at(parent) if parent else (0.0, 0.0)
            pos[b] = (px + x, py + y)
        return pos[b]

    im = Image.new('RGBA', CANVAS, (0, 0, 0, 0))
    for bone, part, ox, oy, k in sprites:
        if part not in parts or bone not in bones:
            continue
        p = parts[part]
        if k < 1:
            r, g, b, a = p.split()
            p = Image.merge('RGBA', [c.point(lambda v: int(v * k)) for c in (r, g, b)] + [a])
        x, y = at(bone)
        im.alpha_composite(p, (int(PREVIEW_X + x - ox), int(PREVIEW_GROUND + y - oy)))
    return im


def sort_key(c):
    h, l, s = colorsys.rgb_to_hls(*(v / 255 for v in c))
    return (round(h * 12) % 12 if s > 0.12 else 99, l)


def pack(sizes, width):
    """부위를 줄 단위로 배치. 부위 사이 4도트."""
    x, y, row_h, out = 4, 4, 0, {}
    for name, (w, h) in sizes:
        if x + w + 4 > width:
            x, y, row_h = 4, y + row_h + 6, 0
        out[name] = (x, y)
        x += w + 6
        row_h = max(row_h, h)
    return out, y + row_h + 4


def main_json(folder, key):
    """parts.json 이 있는 폴더(960 부위)를 Aseprite 파일로."""
    global CANVAS
    import json
    spec = json.load(open(os.path.join(folder, 'parts.json'), encoding='utf-8'))
    parts = {n: Image.open(os.path.join(folder, n + '.png')).convert('RGBA') for n in spec['parts']}
    names = sorted(parts, key=lambda n: -parts[n].height)
    pack_w = max(150, max(p.width for p in parts.values()) * 2 + 16)
    pos, used_h = pack([(n, parts[n].size) for n in names], pack_w)
    # 조립 미리보기: parts.json 의 뼈, 모든 관절 0도
    b = spec['bones']; at = {}

    def where(n):
        if n not in at:
            par, (x, y), _ = b[n]
            px, py = where(par) if par else (0.0, 0.0)
            at[n] = (px + x, py + y)
        return at[n]
    height = spec.get('standing_height', 120)
    pre_w = int(height * 0.7) + 20
    CANVAS = (pack_w + pre_w, max(used_h, height + 16))
    ground, cx = CANVAS[1] - 4, pack_w + pre_w // 2
    pre = Image.new('RGBA', CANVAS, (0, 0, 0, 0))
    for bone, part, k in spec['draw_order']:
        p = parts[part]
        if k < 1:
            r, g, bl, a = p.split()
            p = Image.merge('RGBA', [c.point(lambda v: int(v * k)) for c in (r, g, bl)] + [a])
        x, y = where(bone); pvx, pvy = spec['parts'][part]['pivot']
        pre.alpha_composite(p, (int(round(cx + x - pvx)), int(round(ground + y - pvy))))
    colours = set()
    for im in parts.values():
        colours |= {c[:3] for _, c in im.getcolors(im.width * im.height) if c[3] == 255}
    chunks = [colour_profile_chunk(), palette_chunk(sorted(colours, key=sort_key))]
    chunks.append(layer_chunk('조립 미리보기 (참고, 내보내지 않음)', 1 | 64))
    chunks.append(user_data_chunk('parts.json 의 뼈로 똑바로 선 자세를 조립한 모습.'))
    for n in names:
        chunks.append(layer_chunk(n, 1 | 2))
    chunks.append(cel_chunk(0, 0, 0, pre))
    for i, n in enumerate(names, 1):
        chunks.append(cel_chunk(i, pos[n][0], pos[n][1], parts[n]))
    for n in names:
        (x, y), im = pos[n], parts[n]
        jx, jy = spec['parts'][n]['pivot']
        chunks.append(slice_chunk(n, x, y, im.width, im.height, int(jx), int(jy)))
        chunks.append(user_data_chunk(f'{n}.png  {im.width}×{im.height}  관절 ({jx:g}, {jy:g})'))
    out = os.path.join(folder, key + '.aseprite')
    write_aseprite(out, chunks)
    print(f'{os.path.relpath(out, ROOT)}: 부위 {len(names)}개, {len(colours)}색, 캔버스 {CANVAS[0]}×{CANVAS[1]}')


def main():
    key = sys.argv[1] if len(sys.argv) > 1 else 'adel'
    folder = os.path.join(ART, key)
    if os.path.exists(os.path.join(folder, 'parts.json')):
        return main_json(folder, key.split('/')[0])
    folder = os.path.join(ART, key)
    bones, sprites = rig_numbers()
    pivots = {f: (x, y) for _, f, x, y, _ in sprites}
    parts = {}
    for name, _, _ in LAYOUT:
        p = os.path.join(folder, name + '.png')
        if not os.path.exists(p):
            sys.exit(f'{p} 가 없습니다')
        parts[name] = Image.open(p).convert('RGBA')

    colours = set()
    for im in parts.values():
        colours |= {c[:3] for _, c in im.getcolors(im.width * im.height) if c[3] == 255}
    chunks = [colour_profile_chunk(), palette_chunk(sorted(colours, key=sort_key))]
    # 레이어: 파일에 먼저 적은 것이 맨 아래
    chunks.append(layer_chunk('조립 미리보기 (참고, 내보내지 않음)', 1 | 64))
    chunks.append(user_data_chunk('rig.gd 수치로 똑바로 선 자세를 조립한 모습. 부위를 고친 뒤 make_aseprite.py 를 다시 돌리면 갱신된다.'))
    for name, _, _ in LAYOUT:
        chunks.append(layer_chunk(name, 1 | 2))
    chunks.append(cel_chunk(0, 0, 0, preview(parts)))
    for i, (name, x, y) in enumerate(LAYOUT, 1):
        chunks.append(cel_chunk(i, x, y, parts[name]))
    for name, x, y in LAYOUT:
        im = parts[name]
        jx, jy = pivots.get(name, (0.0, 0.0))
        chunks.append(slice_chunk(name, x, y, im.width, im.height, int(jx), int(jy)))
        chunks.append(user_data_chunk(f'{name}.png  {im.width}×{im.height}  관절 ({jx:g}, {jy:g})'))
    out = os.path.join(folder, key + '.aseprite')
    write_aseprite(out, chunks)
    print(f'{os.path.relpath(out, ROOT)}: 부위 {len(LAYOUT)}개, {len(colours)}색')


if __name__ == '__main__':
    main()
