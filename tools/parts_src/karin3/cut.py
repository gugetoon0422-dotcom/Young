#!/usr/bin/env python3
"""카린 v3 — 디렉터가 준 전신 그림 한 장(source.png)을 겹침 층(부위)으로 나눠 도트로 옮긴다.

    python3 tools/parts_src/karin3/cut.py                 # game/art/karin3/1080/ 의 부위와 parts.json
    python3 tools/parts_src/karin3/cut.py --debug <폴더>   # 원본 해상도의 층 그림도 남긴다

방법
  1. 배경을 뺀다. 화소마다 주인 층을 정한다(앞에 있는 층의 다각형이 먼저 가져간다).
  2. 층마다 '전체 범위'(다른 층에 가려진 곳 포함) 안의 가려진 자리를 그 층의 가장 가까운 그림 색으로 메운다.
  3. 팔·다리는 한 층에서 관절로 위·아래 토막을 낸다(아래 토막은 관절 둘레를 둥글게 남겨 위 토막을 덮는다).
  4. 게임 밀도(키 236도트)의 도트로 옮기고 모두 같은 64색으로 줄인다.
뼈 이름·부위 이름은 기존 카린(v2)과 같다. 좌표는 source.png 의 화소.
"""
import json
import math
import os
import sys

import cv2
import numpy as np
from scipy import ndimage
from PIL import Image, ImageDraw

HERE = os.path.dirname(os.path.abspath(__file__))
ROOT = os.path.normpath(os.path.join(HERE, '..', '..', '..'))
sys.path.insert(0, os.path.join(HERE, '..', 'karin'))
from cut_v2 import to_dots  # noqa: E402

SRC = os.path.join(HERE, 'source.png')
OUT = os.path.join(ROOT, 'game', 'art', 'karin3', '1080')
HEIGHT, NCOL = 236, 64
TOP, GROUND = 14, 992

# 층: 보이는 범위(own), 전체 범위(full = own + 가려진 곳). 주인은 PRIORITY 순서(앞 → 뒤)로 정한다
L = {
    'arm_near_lo': dict(own=[(366, 398), (372, 386), (410, 386), (416, 402), (412, 420), (422, 450), (436, 470), (446, 488), (448, 500), (452, 520), (456, 540), (450, 556), (432, 560), (424, 548), (410, 548), (404, 540), (398, 515), (404, 498), (398, 480), (378, 440), (368, 415)]),
    'arm_near_up': dict(own=[(333, 224), (348, 212), (368, 216), (376, 252), (402, 262), (404, 290), (392, 304), (402, 320), (398, 328), (412, 352), (414, 380), (408, 392), (368, 392), (350, 398), (338, 380), (336, 330), (332, 300), (326, 262)]),
    'weapon': dict(own=[(430, 530), (455, 528), (476, 545), (476, 565), (462, 575), (470, 600), (566, 868), (548, 870), (448, 612), (430, 618), (400, 600), (400, 575), (420, 560), (432, 560)],
                      full=[(424, 526), (455, 522), (476, 545), (476, 565), (462, 575), (470, 600), (566, 868), (548, 870), (448, 612), (430, 618), (400, 600), (400, 575), (414, 548)]),
    'brooch': dict(own=[(204, 244), (232, 236), (262, 246), (264, 290), (252, 348), (216, 348), (204, 290)]),
    'torso': dict(own=[(236, 196), (262, 206), (300, 200), (318, 214), (333, 226), (326, 262), (334, 300), (336, 330), (340, 380), (352, 396), (336, 400), (326, 440), (312, 460), (298, 440), (284, 410), (262, 386), (240, 392), (228, 392), (228, 250), (226, 236), (240, 215)],
                     full=[(236, 196), (262, 206), (300, 200), (318, 214), (350, 232), (352, 300), (352, 396), (336, 400), (326, 440), (312, 460), (298, 440), (284, 410), (262, 386), (232, 392), (204, 340), (200, 250), (224, 232), (240, 215)]),
    'skirt': dict(own=[(240, 390), (262, 384), (284, 408), (298, 438), (312, 458), (326, 438), (336, 398), (354, 394), (368, 420), (380, 470), (388, 532), (372, 548), (330, 542), (280, 542), (245, 540), (226, 524), (180, 534), (170, 512), (194, 480), (204, 430), (224, 400)],
                  full=[(224, 384), (354, 384), (368, 420), (380, 470), (388, 532), (372, 548), (330, 542), (280, 542), (245, 540), (226, 524), (180, 534), (170, 512), (194, 480), (204, 430)]),
    'leg_near': dict(own=[(283, 538), (374, 538), (372, 592), (364, 604), (364, 700), (362, 748), (348, 768), (344, 800), (342, 882), (348, 902), (362, 926), (398, 954), (394, 976), (296, 978), (286, 932), (290, 900), (302, 880), (300, 800), (298, 765), (292, 748), (296, 690), (298, 604), (285, 592)],
                        full=[(290, 492), (362, 492), (374, 538), (372, 592), (364, 604), (364, 700), (362, 748), (348, 768), (344, 800), (342, 882), (348, 902), (362, 926), (398, 954), (394, 976), (296, 978), (286, 932), (290, 900), (302, 880), (300, 800), (298, 765), (292, 748), (296, 690), (298, 604), (285, 592), (283, 538)]),
    'leg_far': dict(own=[(186, 538), (272, 538), (272, 585), (262, 640), (252, 668), (250, 705), (238, 745), (222, 765), (212, 800), (208, 880), (196, 900), (204, 940), (212, 965), (218, 992), (146, 992), (146, 945), (152, 905), (162, 885), (160, 800), (160, 770), (176, 745), (176, 700), (182, 690), (182, 650), (196, 640), (198, 590), (186, 580)],
                       full=[(198, 492), (266, 492), (272, 538), (272, 585), (262, 640), (252, 668), (250, 705), (238, 745), (222, 765), (212, 800), (208, 880), (196, 900), (204, 940), (212, 965), (218, 992), (146, 992), (146, 945), (152, 905), (162, 885), (160, 800), (160, 770), (176, 745), (176, 700), (182, 690), (182, 650), (196, 640), (198, 590), (186, 580), (186, 538)]),
    'arm_far_lo': dict(own=[(112, 400), (120, 386), (150, 380), (186, 388), (194, 402), (190, 418), (172, 424), (168, 446), (150, 476), (128, 498), (124, 512), (128, 538), (120, 548), (114, 586), (104, 598), (92, 592), (76, 548), (72, 520), (84, 500), (98, 478), (108, 468), (120, 440), (114, 436)]),
    'arm_far_up': dict(own=[(94, 256), (112, 248), (124, 262), (148, 242), (158, 222), (170, 210), (202, 210), (218, 234), (226, 260), (226, 392), (180, 392), (160, 396), (122, 396), (112, 372), (116, 340), (128, 322), (118, 300), (98, 290)]),
    'head': dict(own=[(150, 216), (116, 160), (136, 60), (196, 12), (292, 12), (348, 70), (358, 150), (352, 216), (318, 214), (300, 200), (262, 206), (236, 196), (214, 216)],
                 full=[(150, 216), (116, 160), (136, 60), (196, 12), (292, 12), (348, 70), (358, 150), (352, 216), (318, 214), (304, 224), (250, 224), (236, 204), (214, 216)]),
    'drape': dict(own=[(170, 500), (392, 500), (404, 560), (462, 860), (446, 934), (388, 944), (384, 1000), (118, 1000), (98, 954), (10, 904), (58, 800), (118, 650), (158, 560)]),
    'hair': dict(own=[(70, 180), (360, 180), (360, 330), (300, 330), (300, 420), (215, 430), (210, 545), (110, 545), (70, 430)],
                 full=[(92, 150), (356, 150), (358, 300), (330, 340), (300, 400), (214, 430), (206, 540), (120, 540), (76, 430), (82, 300)]),
}
PRIORITY = ['arm_near_lo', 'arm_near_up', 'weapon', 'brooch', 'torso', 'skirt', 'leg_near', 'leg_far',
            'arm_far_lo', 'arm_far_up', 'head', 'drape', 'hair']
# 관절(원본 화소)
J = dict(pelvis=(284, 520), waist=(292, 404), neck=(274, 204), hair=(250, 150), drape=(282, 505),
         sh_near=(366, 272), el_near=(386, 396), hand=(426, 548),
         sh_far=(166, 272), el_far=(150, 392),
         hip_near=(326, 520), knee_near=(328, 706), hip_far=(232, 520), knee_far=(212, 706))
R_ARM, R_LEG = 26, 34


def poly(shape, pts):
    m = Image.new('L', (shape[1], shape[0]), 0)
    ImageDraw.Draw(m).polygon(pts, fill=255)
    return np.asarray(m) > 0


def foreground(rgb):
    """테두리에서 이어진 배경색을 뺀다(안쪽의 어두운 색은 남는다)."""
    bg = rgb[4, 4].astype(int)
    near = (np.abs(rgb.astype(int) - bg).sum(2) < 44).astype(np.uint8)
    h, w = near.shape
    flood = near.copy()
    mask = np.zeros((h + 2, w + 2), np.uint8)
    for x, y in [(0, 0), (w - 1, 0), (0, h - 1), (w - 1, h - 1), (w // 2, h - 1), (0, h // 2), (w - 1, h // 2)]:
        if flood[y, x] == 1:
            cv2.floodFill(flood, mask, (x, y), 2)
    return flood != 2


def layers(debug=None):
    rgb = np.asarray(Image.open(SRC).convert('RGB')).copy()
    fg = foreground(rgb)
    # 화소의 주인: 앞 층부터 자기 다각형 안을 가져가고, 어느 다각형에도 안 든 자투리는 가장 가까운 층에 붙인다
    taken = np.zeros(fg.shape, bool)
    owns = {}
    for name in PRIORITY:
        owns[name] = poly(fg.shape, L[name]['own']) & fg & ~taken
        taken |= owns[name]
    rest = fg & ~taken
    if rest.any():
        dist = np.stack([ndimage.distance_transform_edt(~owns[n]) for n in PRIORITY])
        near = dist.argmin(0)
        for i, n in enumerate(PRIORITY):
            owns[n] |= rest & (near == i)
    out = {}
    for name in PRIORITY:
        own = owns[name]
        full = (poly(fg.shape, L[name].get('full', L[name]['own'])) & fg) | own
        hidden = full & ~own
        img = rgb.copy()
        if hidden.any():
            # 가려진 자리는 이 층의 가장 가까운 그림 색으로 메운다. 가장자리의 테두리 색이 번지지 않게 안쪽 화소만 쓴다
            core = ndimage.binary_erosion(own, iterations=6)
            if core.sum() < 50:
                core = own
            idx = ndimage.distance_transform_edt(~core, return_distances=False, return_indices=True)
            img[hidden] = rgb[idx[0][hidden], idx[1][hidden]]
        a = np.zeros(fg.shape + (4,), np.uint8)
        a[..., :3] = img
        a[..., 3] = full * 255
        a[~full] = 0
        out[name] = a
        if debug:
            Image.fromarray(a).save(os.path.join(debug, name + '.png'))
    return out


def split(a, joint, r, extra=8):
    yy, xx = np.mgrid[0:a.shape[0], 0:a.shape[1]]
    jx, jy = joint
    up, lo = a.copy(), a.copy()
    up[~(yy <= jy + extra)] = 0
    lo[~((yy >= jy) | ((xx - jx) ** 2 + (yy - jy) ** 2 <= r * r))] = 0
    return up, lo


def main():
    debug = sys.argv[sys.argv.index('--debug') + 1] if '--debug' in sys.argv else None
    if debug:
        os.makedirs(debug, exist_ok=True)
    A = layers(debug)
    s = (GROUND - TOP) / HEIGHT
    P = {}   # 부위: (그림, 관절, 뼈)
    P['head'] = (A['head'], J['neck'], 'head')
    P['hair_1'] = (A['hair'], J['hair'], 'hair1')
    P['torso'] = (A['torso'], J['waist'], 'torso')
    P['skirt'] = (A['skirt'], J['pelvis'], 'skirt')
    P['drape'] = (A['drape'], J['drape'], 'drape')
    P['brooch'] = (A['brooch'], J['waist'], 'torso')
    P['weapon'] = (A['weapon'], J['hand'], 'wp')
    P['arm_upper'], P['arm_lower'] = (A['arm_near_up'], J['sh_near'], 'afu'), (A['arm_near_lo'], J['el_near'], 'afl')
    P['arm_upper_far'], P['arm_lower_far'] = (A['arm_far_up'], J['sh_far'], 'abu'), (A['arm_far_lo'], J['el_far'], 'abl')
    for suf, side, bu, bl in (('', 'near', 'lfu', 'lfl'), ('_far', 'far', 'lbu', 'lbl')):
        up, lo = split(A['leg_' + side], J['knee_' + side], R_LEG)
        P['leg_upper' + suf], P['leg_lower' + suf] = (up, J['hip_' + side], bu), (lo, J['knee_' + side], bl)

    raw = {n: to_dots(img, piv, s) for n, (img, piv, _) in P.items()}
    hmax, wsum = max(r[0].shape[0] for r in raw.values()), sum(r[0].shape[1] for r in raw.values())
    big, x, at = np.zeros((hmax, wsum, 3), np.float32), 0, {}
    for n, (sm, mk, _) in raw.items():
        h, w = mk.shape
        big[:h, x:x + w], at[n] = sm, x
        x += w
    q = np.asarray(Image.fromarray(big.astype(np.uint8)).quantize(
        colors=NCOL, method=Image.Quantize.MEDIANCUT, kmeans=10, dither=Image.Dither.NONE).convert('RGB'))
    os.makedirs(OUT, exist_ok=True)
    parts = {}
    for n, (sm, mk, piv) in raw.items():
        h, w = mk.shape
        img = np.zeros((h, w, 4), np.uint8)
        img[..., :3] = q[:h, at[n]:at[n] + w]
        img[..., 3] = mk * 255
        img[~mk] = 0
        Image.fromarray(img).save(os.path.join(OUT, n + '.png'))
        parts[n] = {'size': [w, h], 'pivot': piv}

    def d(p, q_):
        return [round((J[q_][0] - J[p][0]) / s, 1), round((J[q_][1] - J[p][1]) / s, 1)]
    bones = {
        'pelvis': ['', [0, round(-(GROUND - J['pelvis'][1]) / s, 1)], 'root'],
        'skirt': ['pelvis', [0, 0], 'chain'],
        'drape': ['pelvis', d('pelvis', 'drape'), 'chain'],
        'torso': ['pelvis', d('pelvis', 'waist'), 'up'],
        'head': ['torso', d('waist', 'neck'), 'up'],
        'hair1': ['head', d('neck', 'hair'), 'chain'],
        'afu': ['torso', d('waist', 'sh_near'), 'down'], 'afl': ['afu', d('sh_near', 'el_near'), 'down'], 'wp': ['afl', d('el_near', 'hand'), 'down'],
        'abu': ['torso', d('waist', 'sh_far'), 'down'], 'abl': ['abu', d('sh_far', 'el_far'), 'down'],
        'lfu': ['pelvis', d('pelvis', 'hip_near'), 'down'], 'lfl': ['lfu', d('hip_near', 'knee_near'), 'down'],
        'lbu': ['pelvis', d('pelvis', 'hip_far'), 'down'], 'lbl': ['lbu', d('hip_far', 'knee_far'), 'down'],
    }
    nxt = {'pelvis': 'torso', 'torso': 'head', 'afu': 'afl', 'afl': 'wp', 'abu': 'abl', 'lfu': 'lfl', 'lbu': 'lbl'}
    end = {'head': 'head', 'hair1': 'hair_1', 'wp': 'weapon', 'abl': 'arm_lower_far', 'lfl': 'leg_lower', 'lbl': 'leg_lower_far',
           'skirt': 'skirt', 'drape': 'drape'}
    tips = {}
    for b in bones:
        if b in nxt:
            tips[b] = bones[nxt[b]][1]
        else:   # 끝 뼈는 그 부위 그림의 끝(머리는 정수리, 검은 칼끝, 나머지는 아래 끝의 가운데)
            a = np.asarray(Image.open(os.path.join(OUT, end[b] + '.png')))[..., 3] > 0
            ys = np.nonzero(a.any(1))[0]
            row = ys.min() if b == 'head' else ys.max()
            band = a[row:row + 4] if b == 'head' else a[max(row - 3, 0):row + 1]
            px, py = parts[end[b]]['pivot']
            tips[b] = [round(float(np.nonzero(band.any(0))[0].mean()) - px, 1), float(row - py)]
    order = [['hair1', 'hair_1', 1.0], ['drape', 'drape', 1.0], ['abu', 'arm_upper_far', 1.0], ['abl', 'arm_lower_far', 1.0],
             ['lbu', 'leg_upper_far', 1.0], ['lbl', 'leg_lower_far', 1.0], ['lfu', 'leg_upper', 1.0], ['lfl', 'leg_lower', 1.0],
             ['skirt', 'skirt', 1.0], ['head', 'head', 1.0], ['torso', 'torso', 1.0], ['torso', 'brooch', 1.0],
             ['wp', 'weapon', 1.0], ['afu', 'arm_upper', 1.0], ['afl', 'arm_lower', 1.0]]
    head_top = bones['pelvis'][1][1] + bones['torso'][1][1] + bones['head'][1][1] - parts['head']['pivot'][1]
    spec = {
        'resolution': [1920, 1080], 'standing_height': round(-head_top),
        'note': '카린 전투 부위 v3 (1080). 디렉터의 전신 그림 한 장을 겹침 층으로 나눈 것. 가려진 자리는 둘레 그림으로 메웠다. '
                'tools/parts_src/karin3/cut.py 로 만든다. 단위 도트. 뼈·부위 이름은 v2 와 같다.',
        'parts': parts, 'bones': bones, 'bone_tips': tips, 'draw_order': order,
        'chain': {'hair1': [0.012, 0.004, 200.0, 4.0, 1.0]},
    }
    json.dump(spec, open(os.path.join(OUT, 'parts.json'), 'w', encoding='utf-8'), ensure_ascii=False, indent=1)
    print(f'{os.path.relpath(OUT, ROOT)}: 부위 {len(parts)}개, 키 {spec["standing_height"]}도트 (1도트 = {s:.3f}px)')
    for n, v in parts.items():
        print(f'  {n:14s} {v["size"][0]:3d}×{v["size"][1]:<3d} 관절 {v["pivot"]}')


if __name__ == '__main__':
    main()
