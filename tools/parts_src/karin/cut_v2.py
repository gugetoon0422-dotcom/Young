#!/usr/bin/env python3
"""카린 1080 기본 부위 v2 — 디렉터가 준 부위 시트(assets/src/karin_parts_sheet_v2.png)를 도트로 옮긴다.

    python3 tools/parts_src/karin/cut_v2.py            # game/art/karin/1080/ 의 기본 부위와 parts.json
    python3 tools/parts_src/karin/cut_v2.py --preview <결과.png>   # 원본 해상도로 조립한 모습만 그린다

시트 3×3: 긴 머리카락 / 민머리 얼굴 / 몸통(가슴 갑옷+허리 갑옷+주름치마)
          팔 A(브로치) / 팔 B / 긴 치마(드레이프)
          다리 A / 다리 B / 검

나눔
  - head   = 민머리 얼굴만 (목 포함). 디렉터 지시: 머리카락과 붙이지 않는다.
  - hair_1 = 머리카락 한 장 전체 (hair1 뼈, head 의 자식). 얼굴 위에 덮어 그리고 얼굴은 머리카락의 빈 자리로 보인다.
    그래서 그리는 순서는 head → hair_1 → (몸 전체) 이고, 목 아래는 칼라가 덮는다.
  - torso  = 허리 위 가슴 갑옷(가슴판 아래 V 끝 포함), skirt = 허리 갑옷 + 주름치마.
  - arm_upper/arm_lower = 팔 B(가까운 팔, 무기 든 팔), arm_upper_far/arm_lower_far = 팔 A(먼 팔).
    3/4 오른쪽을 보는 자세에서 팔 A 는 어깨 갑옷이 왼쪽으로 벌어지고 브로치가 가슴 쪽을 향해 먼 팔(왼쪽) 자리에 맞다.
  - leg_upper/leg_lower = 다리 B(가까운 다리, 발끝이 앞), leg_upper_far/leg_lower_far = 다리 A(먼 다리).
  - brooch = 팔 A 어깨의 브로치와 술. 먼 팔은 몸통 뒤에 그려지므로, 브로치만 따로 떼어 몸통 앞에 그린다(같은 abu 뼈).
  - 팔꿈치·무릎에서 자르고, 아래 토막은 관절 둘레를 둥글게 남겨 위 토막을 덮는다.

밀도: 머리카락 꼭대기~발바닥 236도트. 몸과 머리를 같은 밀도로 옮긴다(시트 비율이 약 6등신이라 머리는 약 40도트).
칸마다 원본 색의 중앙값을 쓰고 부위 전체를 한 번에 64색으로 줄인다.
"""
import json
import math
import os
import sys

import numpy as np
from PIL import Image, ImageDraw
from scipy import ndimage

HERE = os.path.dirname(os.path.abspath(__file__))
ROOT = os.path.normpath(os.path.join(HERE, '..', '..', '..'))
SHEET = os.path.join(ROOT, 'assets', 'src', 'karin_parts_sheet_v2.png')
OUT = os.path.join(ROOT, 'game', 'art', 'karin', '1080')
HEIGHT = 236
NCOL = 64

# ── 시트 좌표 (픽셀) ──
CELL = 418
HEAD_SHIFT = (-380, -88)          # 민머리 칸 → 머리카락 칸 좌표. 머리카락을 위에 덮었을 때 두피는 다 가리고 얼굴이 가장 많이 보이는 자리
NECK = (613, 262)                 # 목 관절 (민머리 칸 좌표, 칼라에 닿는 곳)
HAIR_PIVOT = (232, 82)            # 머리카락 관절 (머리카락 칸 좌표) = 머리(두개골) 한가운데. 머리카락을 돌리면 머리를 축으로 돈다
TORSO_CUT = 214                   # 몸통/치마를 나누는 줄
TORSO_V = [(1030, 214), (1096, 214), (1070, 278)]       # 가슴판 아래 V 끝 (몸통에 넣는다)
WAIST = (1044, 212)               # 몸통 관절
PELVIS = (1042, 300)              # 골반(다리가 붙는 높이)
COLLAR = (1032, 50)               # 목이 들어가는 자리 (몸통 좌표)
SHOULDER_NEAR, SHOULDER_FAR = (1092, 100), (985, 100)
HIP_NEAR, HIP_FAR = (1074, 300), (1010, 300)
DRAPE_TOP, DRAPE_AT = (1032, 446), (1040, 285)          # 드레이프 윗단 가운데 → 허리 갑옷 아래
ARM = {'near': dict(cell=(1, 1), shoulder=(585, 480), elbow=(608, 612), hand=(650, 745), r=24),
       'far': dict(cell=(1, 0), shoulder=(235, 480), elbow=(205, 612), r=24)}
LEG = {'near': dict(cell=(2, 1), hip=(603, 862), knee=(606, 995), r=28),
       'far': dict(cell=(2, 0), hip=(235, 862), knee=(212, 995), r=28)}
GRIP = (1019, 888)
BROOCH = [(262, 466), (308, 466), (308, 516), (300, 570), (264, 570), (262, 516)]   # 팔 A 어깨의 브로치와 술


def load():
    a = np.asarray(Image.open(SHEET).convert('RGBA')).copy()
    a[..., 3] = np.where(a[..., 3] >= 128, 255, 0)      # 붉은 번짐(알파 0~6)과 반투명을 없앤다
    a[a[..., 3] == 0] = 0
    return a


def cell(a, r, c):
    out = np.zeros_like(a)
    out[r * CELL:(r + 1) * CELL, c * CELL:(c + 1) * CELL] = a[r * CELL:(r + 1) * CELL, c * CELL:(c + 1) * CELL]
    return out


def poly(shape, pts):
    m = Image.new('L', (shape[1], shape[0]), 0)
    ImageDraw.Draw(m).polygon(pts, fill=255)
    return np.asarray(m) > 0


def keep(a, mask):
    b = a.copy()
    b[~mask] = 0
    return b


def neck_in_hair():
    """목 관절을 머리카락 칸 좌표로."""
    return NECK[0] + HEAD_SHIFT[0], NECK[1] + HEAD_SHIFT[1]


def split_limb(a, joint, r, upper_extra=10):
    """관절에서 위·아래 토막으로. 아래 토막은 관절 둘레 반지름 r 을 둥글게 남긴다."""
    yy, xx = np.mgrid[0:a.shape[0], 0:a.shape[1]]
    jx, jy = joint
    upper = keep(a, yy <= jy + upper_extra)
    lower = keep(a, (yy >= jy) | ((xx - jx) ** 2 + (yy - jy) ** 2 <= r * r))
    return upper, lower


def body_parts(a):
    t = cell(a, 0, 2)
    v = poly(a.shape[:2], TORSO_V)
    yy = np.mgrid[0:a.shape[0], 0:a.shape[1]][0]
    torso = keep(t, (yy < TORSO_CUT) | v)
    skirt = keep(t, (yy >= TORSO_CUT) & ~v)
    hole = v & (t[..., 3] > 0) & (yy >= TORSO_CUT)          # 몸통이 숙여지면 드러나는 V 자리: 둘레 색으로 채운다
    ring = ndimage.binary_dilation(hole, iterations=3) & ~hole & (skirt[..., 3] > 0)
    skirt[hole] = np.median(skirt[ring], axis=0).astype(np.uint8) if ring.any() else 0
    skirt[hole, 3] = 255
    return torso, skirt


def to_dots(img, pivot, s):
    """관절이 도트 모서리에 오도록 칸을 나누고, 칸마다 원본 색의 중앙값."""
    op = img[..., 3] > 0
    ys, xs = np.nonzero(op)
    px, py = pivot
    i0, i1 = math.floor((xs.min() - px) / s), math.ceil((xs.max() + 1 - px) / s)
    j0, j1 = math.floor((ys.min() - py) / s), math.ceil((ys.max() + 1 - py) / s)
    small = np.zeros((j1 - j0, i1 - i0, 3), np.float32)
    mask = np.zeros((j1 - j0, i1 - i0), bool)
    for j in range(j0, j1):
        for i in range(i0, i1):
            ya, yb = int(round(py + j * s)), int(round(py + (j + 1) * s))
            xa, xb = int(round(px + i * s)), int(round(px + (i + 1) * s))
            o = op[max(ya, 0):yb, max(xa, 0):xb]
            if o.size == 0 or o.mean() < 0.5:
                continue
            small[j - j0, i - i0] = np.median(img[max(ya, 0):yb, max(xa, 0):xb][o][:, :3].astype(np.float32), axis=0)
            mask[j - j0, i - i0] = True
    return small, mask, [-i0, -j0]


def build(a):
    """부위 그림(시트 좌표), 관절, 몸통 좌표에서 붙는 자리."""
    torso, skirt = body_parts(a)
    P = {}
    P['head'] = (cell(a, 0, 1), NECK, COLLAR, 'head')
    P['hair_1'] = (cell(a, 0, 0), HAIR_PIVOT, None, 'hair1')
    P['torso'] = (torso, WAIST, WAIST, 'torso')
    P['skirt'] = (skirt, PELVIS, PELVIS, 'skirt')
    P['drape'] = (cell(a, 1, 2), DRAPE_TOP, DRAPE_AT, 'drape')
    for side, suffix, bu, bl, at in (('near', '', 'afu', 'afl', SHOULDER_NEAR), ('far', '_far', 'abu', 'abl', SHOULDER_FAR)):
        c = ARM[side]
        up, lo = split_limb(cell(a, *c['cell']), c['elbow'], c['r'])
        P['arm_upper' + suffix] = (up, c['shoulder'], at, bu)
        P['arm_lower' + suffix] = (lo, c['elbow'], None, bl)
    far = cell(a, *ARM['far']['cell'])
    P['brooch'] = (keep(far, poly(a.shape[:2], BROOCH)), ARM['far']['shoulder'], SHOULDER_FAR, 'abu')
    for side, suffix, bu, bl, at in (('near', '', 'lfu', 'lfl', HIP_NEAR), ('far', '_far', 'lbu', 'lbl', HIP_FAR)):
        c = LEG[side]
        up, lo = split_limb(cell(a, *c['cell']), c['knee'], c['r'])
        P['leg_upper' + suffix] = (up, c['hip'], at, bu)
        P['leg_lower' + suffix] = (lo, c['knee'], None, bl)
    P['weapon'] = (cell(a, 2, 2), GRIP, None, 'wp')
    return P


def bones(s, P, ground):
    def d(p, q):
        return [round((q[0] - p[0]) / s, 1), round((q[1] - p[1]) / s, 1)]
    an, af = ARM['near'], ARM['far']
    ln, lf = LEG['near'], LEG['far']
    b = {
        'pelvis': ['', [0, round(-(ground - PELVIS[1]) / s, 1)], 'root'],
        'skirt': ['pelvis', [0, 0], 'chain'],
        'drape': ['pelvis', d(PELVIS, DRAPE_AT), 'chain'],
        'torso': ['pelvis', d(PELVIS, WAIST), 'up'],
        'head': ['torso', d(WAIST, COLLAR), 'up'],
        'hair1': ['head', d(neck_in_hair(), HAIR_PIVOT), 'chain'],   # 사슬 뼈 (게임 코드가 흔들림을 준다)
        'afu': ['torso', d(WAIST, SHOULDER_NEAR), 'down'],
        'afl': ['afu', d(an['shoulder'], an['elbow']), 'down'],
        'wp': ['afl', d(an['elbow'], an['hand']), 'down'],
        'abu': ['torso', d(WAIST, SHOULDER_FAR), 'down'],
        'abl': ['abu', d(af['shoulder'], af['elbow']), 'down'],
        'lfu': ['pelvis', d(PELVIS, HIP_NEAR), 'down'],
        'lfl': ['lfu', d(ln['hip'], ln['knee']), 'down'],
        'lbu': ['pelvis', d(PELVIS, HIP_FAR), 'down'],
        'lbl': ['lbu', d(lf['hip'], lf['knee']), 'down'],
    }
    return b


NEXT = {'pelvis': 'torso', 'torso': 'head', 'afu': 'afl', 'afl': 'wp',
        'abu': 'abl', 'lfu': 'lfl', 'lbu': 'lbl'}
END_PART = {'head': 'head', 'hair1': 'hair_1', 'wp': 'weapon', 'abl': 'arm_lower_far', 'lfl': 'leg_lower',
            'lbl': 'leg_lower_far', 'skirt': 'skirt', 'drape': 'drape'}


def bone_tips(b, parts):
    """Godot 편집기에서 뼈 모양이 팔·다리를 따라가도록, 뼈마다 끝점(뼈 기준 도트). 다음 관절이 있으면 그곳,
    마지막 뼈는 그 부위 그림의 끝(머리는 정수리, 나머지는 아래 끝)."""
    tips = {}
    for bone in b:
        if bone in NEXT:
            tips[bone] = b[NEXT[bone]][1]
        elif bone in END_PART:
            name = END_PART[bone]
            a = np.asarray(Image.open(os.path.join(OUT, name + '.png')))[..., 3] > 0
            ys = np.nonzero(a.any(1))[0]
            row = ys.min() if bone == 'head' else ys.max()
            band = a[row:row + 4] if bone == 'head' else a[max(row - 3, 0):row + 1]
            px, py = parts[name]['pivot']
            tips[bone] = [round(float(np.nonzero(band.any(0))[0].mean()) - px, 1), float(row - py)]
    return tips


DRAW_ORDER = [['head', 'head', 1.0], ['hair1', 'hair_1', 1.0], ['drape', 'drape', 1.0],
              ['abu', 'arm_upper_far', 0.8], ['abl', 'arm_lower_far', 0.8], ['lbu', 'leg_upper_far', 0.8],
              ['lbl', 'leg_lower_far', 0.8], ['lfu', 'leg_upper', 1.0], ['lfl', 'leg_lower', 1.0], ['skirt', 'skirt', 1.0],
              ['torso', 'torso', 1.0], ['abu', 'brooch', 1.0], ['wp', 'weapon', 1.0], ['afu', 'arm_upper', 1.0],
              ['afl', 'arm_lower', 1.0]]


def standing(P):
    """원본 해상도로 똑바로 선 자세를 조립 (몸통 좌표). 확인용, 그리고 키·지면 계산용."""
    an, ln, lf = ARM['near'], LEG['near'], LEG['far']
    where = {'head': COLLAR, 'torso': WAIST, 'skirt': PELVIS, 'drape': DRAPE_AT,
             'arm_upper': SHOULDER_NEAR, 'arm_upper_far': SHOULDER_FAR, 'brooch': SHOULDER_FAR, 'leg_upper': HIP_NEAR, 'leg_upper_far': HIP_FAR}
    nx, ny = neck_in_hair()
    where['hair_1'] = (COLLAR[0] + HAIR_PIVOT[0] - nx, COLLAR[1] + HAIR_PIVOT[1] - ny)
    for suf, side, at in (('', 'near', SHOULDER_NEAR), ('_far', 'far', SHOULDER_FAR)):
        c = ARM[side]
        where['arm_lower' + suf] = (at[0] + c['elbow'][0] - c['shoulder'][0], at[1] + c['elbow'][1] - c['shoulder'][1])
    for suf, side, at in (('', 'near', HIP_NEAR), ('_far', 'far', HIP_FAR)):
        c = LEG[side]
        where['leg_lower' + suf] = (at[0] + c['knee'][0] - c['hip'][0], at[1] + c['knee'][1] - c['hip'][1])
    el = where['arm_lower']
    where['weapon'] = (el[0] + an['hand'][0] - an['elbow'][0], el[1] + an['hand'][1] - an['elbow'][1])
    return where


def main():
    a = load()
    P = build(a)
    where = standing(P)
    # 지면 = 가장 낮은 발바닥, 꼭대기 = 머리카락 위
    top, ground = 1e9, -1e9
    for name, (img, piv, _, _) in P.items():
        ys = np.nonzero(img[..., 3])[0]
        wx, wy = where[name]
        top, ground = min(top, wy + ys.min() - piv[1]), max(ground, wy + ys.max() + 1 - piv[1]) if name.startswith('leg_lower') else ground
    s = (ground - top) / HEIGHT
    if '--preview' in sys.argv:
        out = sys.argv[sys.argv.index('--preview') + 1]
        can = Image.new('RGBA', (900, 1000), (60, 56, 90, 255))
        ox, oy = 450 - PELVIS[0], 960 - ground
        for bone, name, k in DRAW_ORDER:
            img, piv, _, _ = P[name]
            im = Image.fromarray(img)
            if k < 1:
                r, g, b, al = im.split()
                im = Image.merge('RGBA', [c.point(lambda v, k=k: int(v * k)) for c in (r, g, b)] + [al])
            wx, wy = where[name]
            layer = Image.new('RGBA', can.size)
            layer.paste(im, (int(round(ox + wx - piv[0])), int(round(oy + wy - piv[1]))), im)
            can.alpha_composite(layer)
        can.save(out)
        print(f'{out}: 원본 해상도 조립, 키 {ground - top:.0f}px → {HEIGHT}도트 (1도트 = {s:.3f}px)')
        return
    # 도트로
    raw = {n: to_dots(img, piv, s) for n, (img, piv, _, _) in P.items()}
    hmax = max(r[0].shape[0] for r in raw.values())
    wsum = sum(r[0].shape[1] for r in raw.values())
    big, bm, x, at = np.zeros((hmax, wsum, 3), np.float32), np.zeros((hmax, wsum), bool), 0, {}
    for n, (sm, mk, _) in raw.items():
        h, w = mk.shape
        big[:h, x:x + w], bm[:h, x:x + w], at[n] = sm, mk, x
        x += w
    qi = Image.fromarray(big.astype(np.uint8)).quantize(colors=NCOL, method=Image.Quantize.MEDIANCUT, kmeans=10,
                                                        dither=Image.Dither.NONE).convert('RGB')
    q = np.asarray(qi)
    spec_path = os.path.join(OUT, 'parts.json')
    old = json.load(open(spec_path, encoding='utf-8'))
    parts = {}
    for n, (sm, mk, piv) in raw.items():
        h, w = mk.shape
        img = np.zeros((h, w, 4), np.uint8)
        img[..., :3] = q[:h, at[n]:at[n] + w]
        img[..., 3] = mk * 255
        img[~mk] = 0
        Image.fromarray(img).save(os.path.join(OUT, n + '.png'))
        parts[n] = {'size': [w, h], 'pivot': piv}
    keep_frames = {k: v for k, v in old['parts'].items() if k.startswith('frame_')}   # 통짜 그림은 따로 만든다(run_frames.py)
    b = bones(s, P, ground)
    head_top = b['pelvis'][1][1] + b['torso'][1][1] + b['head'][1][1] - parts['head']['pivot'][1]
    spec = {
        'resolution': [1920, 1080],
        'standing_height': round(-head_top),
        'note': '카린 전투 부위 v2 (1080). 단위 도트. pivot=그림 안의 관절 위치, bones=부모 기준 위치(모든 관절 0도일 때). '
                '뼈 종류: up 위로 선 뼈 / down 아래로 늘어진 뼈 / chain 흔들리는 사슬. '
                '원본 assets/src/karin_parts_sheet_v2.png, tools/parts_src/karin/cut_v2.py 로 만든다.',
        'parts': {**parts, **keep_frames},
        'bones': b,
        'bone_tips': bone_tips(b, parts),
        'draw_order': DRAW_ORDER,
    }
    for k, v in old.items():   # 다른 스레드가 붙인 항목(예: 동작 스레드의 frame_anims)은 그대로 둔다
        spec.setdefault(k, v)
    json.dump(spec, open(spec_path, 'w', encoding='utf-8'), ensure_ascii=False, indent=1)
    cols = {tuple(c) for n in parts for c in np.asarray(Image.open(os.path.join(OUT, n + '.png')))[..., :3][
        np.asarray(Image.open(os.path.join(OUT, n + '.png')))[..., 3] > 0]}
    print(f'{os.path.relpath(OUT, ROOT)}: 부위 {len(parts)}개, {len(cols)}색, 키 {spec["standing_height"]}도트 (1도트 = {s:.3f}px)')
    for n, v in parts.items():
        print(f'  {n:14s} {v["size"][0]:3d}×{v["size"][1]:<3d} 관절 {v["pivot"]}')


if __name__ == '__main__':
    main()
