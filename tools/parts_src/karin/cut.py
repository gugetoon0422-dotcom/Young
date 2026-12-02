#!/usr/bin/env python3
"""[v1, 예전 원본] 카린 전투 부위를 생성 원본(source.png)에서 잘라 도트 부위로 만든다.

    python3 tools/parts_src/karin/cut.py          # 1920×1080 → game/art/karin/1080/*.png, parts.json
    python3 tools/parts_src/karin/cut.py 960      # 예전 960×540 규격 → game/art/karin/960/

원본: Higgsfield gpt_image_2_6 생성 (2026-12-02). 순서는 docs/ART_RULES.md 6장.
1. 부위마다 원본에서 다각형으로 잘라낸다. 비스듬한 팔은 축이 수직이 되게 돌린 뒤 옮긴다.
2. 몸은 턱~발 BODY 도트, 머리는 HEAD 도트가 되게 옮긴다 (배율 차이가 크면 머리만 촘촘해 어색하다).
3. 원본에서 가려졌던 곳(다리 뒤 드레이프, 견갑 밑 몸통, 뒷팔 뒤 허리 갑옷)을 채운다.
4. 한손검은 직접 그린다. 긴 머리 마디는 960 에서는 직접 그리고, 1080 에서는 원본 옆머리에서 잘라 쓴다.
5. 부위 전체를 색 제한 이내로 맞추고, 크기·관절·뼈를 parts.json 에 적는다.
"""
import json
import math
import os
import sys

import numpy as np
from PIL import Image, ImageDraw, ImageFilter

HERE = os.path.dirname(os.path.abspath(__file__))
ROOT = os.path.normpath(os.path.join(HERE, '..', '..', '..'))
sys.path.insert(0, os.path.join(ROOT, 'tools'))
import pixelize as P  # noqa: E402

# 해상도별 설정. k = 960 대비 배율
RES = {
    '960': dict(body=93, head=25, ncol=48, smooth=True, flatten=2, k=1, plain=False),   # 키 118, 약 4.7등신
    '1080': dict(body=186, head=50, ncol=64, smooth=False, flatten=0, k=2, plain=True),  # 키 236, 약 4.7등신
}
RK = sys.argv[1] if len(sys.argv) > 1 else '960'
if RK == '1080' and '--old' not in sys.argv:   # 1080 기본 부위는 v2 시트에서 만든다 (cut_v2.py)
    sys.exit('1080 부위는 tools/parts_src/karin/cut_v2.py 로 만듭니다 (예전 원본으로 덮어쓰려면 --old)')
CFG = RES[RK]
OUT = os.path.join(ROOT, 'game', 'art', 'karin', RK)
SOLE, CHIN, TOP = 1264, 255, 10         # 원본 y: 앞발 바닥, 턱, 정수리
SB = (SOLE - CHIN) / CFG['body']        # 몸: 원본 픽셀 / 도트
SH = (CHIN - TOP) / CFG['head']         # 머리
NCOL = CFG['ncol']
K = CFG['k']
H = lambda s: (int(s[0:2], 16), int(s[2:4], 16), int(s[4:6], 16), 255)

# 관절(원본 좌표)
J = dict(pelvis=(362, 700), torso=(380, 560), neck=(370, 282), shoulder_f=(470, 350), shoulder_b=(235, 350),
         elbow=(500, 512), hand=(575, 690), hip_f=(426, 700), hip_b=(300, 700), knee=(426, 930), drape=(362, 660),
         hair=(258, 230))

PARTS = {
    'head': dict(poly=[(248, 8), (478, 8), (478, 238), (436, 262), (404, 292), (338, 292), (318, 262), (296, 266), (250, 266)],
                 joint=J['neck'], rot=0, s=SH),
    'torso': dict(poly=[(262, 300), (298, 262), (332, 262), (338, 274), (408, 274), (418, 262), (432, 262), (470, 300), (482, 430),
                        (472, 520), (440, 562), (402, 608), (360, 566), (312, 524), (296, 462), (262, 462)],
                  joint=J['torso'], rot=0, s=SB, hole=[(405, 282), (520, 300), (530, 430), (470, 440), (440, 420), (410, 360)]),
    'arm_upper': dict(poly=[(402, 286), (470, 276), (522, 298), (534, 340), (526, 400), (538, 452), (532, 514), (472, 520),
                            (440, 484), (430, 424), (408, 384), (398, 322)], joint=J['shoulder_f'], rot=-11, s=SB),
    'arm_lower': dict(poly=[(462, 500), (548, 496), (592, 556), (604, 640), (606, 700), (578, 728), (536, 722), (508, 664),
                            (488, 600), (466, 560)], joint=J['elbow'], rot=-23, s=SB),
    'skirt': dict(poly=[(214, 516), (506, 516), (514, 600), (504, 700), (470, 716), (300, 716), (226, 704), (212, 640)],
                  joint=J['pelvis'], rot=0, s=SB, hole=[(80, 496), (244, 496), (244, 668), (80, 668)]),
    'leg_upper': dict(poly=[(378, 690), (478, 690), (484, 780), (474, 900), (464, 944), (388, 944), (378, 884), (372, 780)],
                      joint=J['hip_f'], rot=0, s=SB),
    'leg_lower': dict(poly=[(372, 896), (478, 896), (472, 990), (456, 1158), (518, 1222), (520, 1264), (378, 1264), (372, 1160),
                            (384, 990)], joint=J['knee'], rot=0, s=SB),
    'drape': dict(poly=[(24, 636), (612, 636), (612, 1252), (24, 1252)], joint=J['drape'], rot=0, s=SB,
                  hole=[(372, 690), (480, 690), (486, 780), (476, 900), (474, 990), (458, 1158), (520, 1222), (522, 1266),
                        (376, 1266), (370, 1160), (382, 990), (372, 780)],
                  hole2=[(192, 696), (348, 696), (350, 880), (324, 990), (294, 1180), (280, 1296), (186, 1296), (204, 1180),
                         (214, 980), (246, 880)],
                  cut=[(500, 640), (660, 640), (740, 1120), (700, 1130), (560, 800), (500, 760)],
                  vhole=[(84, 496), (248, 496), (248, 700), (176, 790), (84, 790)]),
}


def polymask(poly, size):
    m = Image.new('L', size, 0)
    ImageDraw.Draw(m).polygon(poly, fill=255)
    return m


def extract(name, p, src, smooth):
    W, Hh = src.size
    jx, jy = p['joint']
    rot = p['rot']
    turn = (lambda im, rs: im.rotate(rot, resample=rs, center=(jx, jy))) if rot else (lambda im, rs: im)
    m = turn(polymask(p['poly'], (W, Hh)), Image.NEAREST)
    holes, vh = Image.new('L', (W, Hh), 0), Image.new('L', (W, Hh), 0)
    for k in ('hole', 'hole2', 'cut', 'vhole'):
        if k in p:
            ImageDraw.Draw(holes).polygon(p[k], fill=255)
            if k in ('cut', 'vhole'):
                ImageDraw.Draw(vh).polygon(p[k], fill=255)
    holes, vh = turn(holes, Image.NEAREST), turn(vh, Image.NEAREST)
    a = np.asarray(turn(src, Image.BICUBIC)).astype(np.float32)
    detail = name == 'head' or not CFG['smooth']     # 1080 은 원본과 밀도가 비슷해 문양을 그대로 살린다
    sm = np.asarray(turn(src if detail else smooth, Image.BICUBIC)).astype(np.float32)[..., :3]
    mk, hl, vhl = np.asarray(m) > 0, np.asarray(holes) > 0, np.asarray(vh) > 0
    op = (a[..., 3] >= 128) & mk
    rgb_o = a[..., :3]
    lum = rgb_o @ np.array([0.299, 0.587, 0.114])
    s = p['s']
    ys, xs = np.nonzero(mk)
    px, py = math.ceil((jx - xs.min()) / s), math.ceil((jy - ys.min()) / s)
    ox, oy = jx - px * s, jy - py * s
    w, h = math.ceil((xs.max() + 1 - ox) / s), math.ceil((ys.max() + 1 - oy) / s)
    small = np.zeros((h, w, 3), np.float32)
    mask, hole, vhole = (np.zeros((h, w), bool) for _ in range(3))
    for j in range(h):
        for i in range(w):
            ya, yb = int(round(oy + j * s)), int(round(oy + (j + 1) * s))
            xa, xb = int(round(ox + i * s)), int(round(ox + (i + 1) * s))
            if yb <= 0 or xb <= 0 or ya >= Hh or xa >= W:
                continue
            ya, xa = max(ya, 0), max(xa, 0)
            bm = mk[ya:yb, xa:xb]
            if bm.size == 0 or bm.mean() < 0.5:
                continue
            if hl[ya:yb, xa:xb].mean() >= 0.5:
                hole[j, i] = True
                vhole[j, i] = vhl[ya:yb, xa:xb].mean() >= 0.5
                continue
            bo = op[ya:yb, xa:xb] & ~hl[ya:yb, xa:xb]
            if bo.mean() < 0.45:
                continue
            L = lum[ya:yb, xa:xb][bo]
            med = np.median(L)
            if CFG['plain']:    # 원본 밀도에 가까우면 칸 가운데 색 그대로 (가장 원본에 가깝다)
                sel = rgb_o[ya:yb, xa:xb][bo]
            elif detail:          # 가는 선(눈·문양)과 하이라이트를 살린다
                po = rgb_o[ya:yb, xa:xb][bo]
                dark, bright, mid = L < med - 45, L > med + 45, np.abs(L - med) <= 25
                sel = po[dark] if dark.mean() >= 0.22 else po[bright] if bright.mean() >= 0.22 else po[mid] if mid.any() else po
            else:               # 갑옷 문양은 걸러 낸 원본으로, 굵은 외곽선만 살린다
                dark = L < med - 55
                sel = rgb_o[ya:yb, xa:xb][bo][dark] if dark.mean() >= 0.30 else sm[ya:yb, xa:xb][bo]
            small[j, i] = np.median(sel, axis=0)
            mask[j, i] = True
    return dict(small=small, mask=mask, hole=hole, vhole=vhole, pivot=[px, py], origin=(ox, oy, s))


def fill_drape(a, hl, vhl):
    a = a.copy()
    h, w = vhl.shape
    own = (a[..., 3] > 0) & ~hl
    span = np.zeros_like(hl)                 # 줄마다 원래 드레이프가 있던 범위 (윤곽 밖은 채우지 않는다)
    for y in range(h):
        xs = np.nonzero(own[y])[0]
        if len(xs):
            span[y, xs.min():xs.max() + 1] = True
    for x in range(w):                       # 손·칼에 가려졌던 곳: 바로 아래 천으로
        for y in range(h - 1, -1, -1):
            if vhl[y, x] and span[y, x]:
                for yy in range(y + 1, min(h, y + 5 * K)):
                    if a[yy, x, 3] and not hl[yy, x]:
                        a[y, x] = a[yy, x]
                        break
    a[vhl & ~span] = 0
    legs = hl & ~vhl                         # 다리에 가려졌던 곳
    inside = np.zeros_like(hl)
    for y in range(h):
        xs = np.nonzero(own[y] | legs[y])[0]
        if len(xs):
            inside[y, xs.min():xs.max() + 1] = True
    gaps = inside & (a[..., 3] == 0) & ~hl & ~vhl  # 양쪽 자락 사이에 빈 곳(안감 단이 짧던 곳)도 안감으로
    gaps[:8 * K] = False
    if CFG['plain']:
        return fill_lining_smooth(a, (legs & inside) | gaps, inside)
    for y, x in zip(*np.nonzero((legs & inside) | gaps)):
        fold = (x // K) % 6 == 3
        if y < 8 * K:
            a[y, x] = H('a68583') if fold else H('b2908f')   # 치마 밑 짙은 그늘
        else:
            a[y, x] = H('b2908f') if fold else H('d4b3ae')
    return a


def fill_lining_smooth(a, hole, inside):
    """다리 뒤 안감: 가려진 곳을 2도트 넓혀 다리 외곽선 찌꺼기를 지우고,
    드레이프 안감 색(밝은 크림 계열) 4단계로 폭 넓은 세로 주름을 그린다. 위쪽(치마 밑)은 한 단계 어둡게."""
    a = a.copy()
    h, w = hole.shape
    grow = hole.copy()
    for _ in range(2):
        g = grow.copy()
        g[:, 1:] |= grow[:, :-1]
        g[:, :-1] |= grow[:, 1:]
        grow = g
    grow &= inside
    keep = (a[..., 3] > 0) & ~grow
    cols = {}
    for p in a[keep]:
        c = tuple(int(v) for v in p[:3])
        cols[c] = cols.get(c, 0) + 1
    def lum(c):
        return 0.299 * c[0] + 0.587 * c[1] + 0.114 * c[2]
    def sat(c):
        return max(c) - min(c)
    cream = sorted((c for c, n in cols.items() if lum(c) > 150 and sat(c) < 70 and n >= 3), key=lum)
    tones = [cream[int(i * (len(cream) - 1) / 3)] for i in range(4)] if len(cream) >= 4 else [H('d4b3ae')[:3]] * 4
    period = 10 * K
    for y, x in zip(*np.nonzero(grow)):
        v = math.sin(2 * math.pi * (x + y * 0.06) / period)   # 살짝 비스듬한 세로 주름, 대비는 낮게
        t = 2 if v > 0.2 else 1 if v > -0.75 else 0              # 그늘진 안쪽이라 한 톤 낮게
        if y < 10 * K:
            t = max(0, t - 2 + y // (5 * K))                    # 치마 밑 그늘
        a[y, x, :3] = tones[t]
        a[y, x, 3] = 255
    return a


def fill_mirror(a, hole, axis, step, avoid=None):
    """좌우 대칭인 갑옷: 구멍을 반대쪽 거울상으로 채우고, 없으면 같은 줄 이웃으로.
    avoid: 거울 원본으로 쓰지 않을 칸 (한쪽에만 있는 장식, 예: 브로치)"""
    a = a.copy()
    h, w = hole.shape
    for y, x in zip(*np.nonzero(hole)):
        xm = int(round(2 * axis - x))
        if avoid is not None and 0 <= xm < w and avoid[y, xm]:
            ax = np.nonzero(avoid[y])[0]       # 장식 칸을 건너뛰어 그 옆 무늬를 한 번 더 비춘다
            xm = ax.max() + 1 + (ax.max() - xm) if xm < axis else ax.min() - 1 - (xm - ax.min())
        if 0 <= xm < w and a[y, xm, 3] and not hole[y, xm]:
            r = a[y, xm].copy()
            a[y, x] = r
    rest = hole & (a[..., 3] == 0)
    return fill_rows(a, rest, step) if rest.any() else a


def fill_rows(a, hole, step):
    a = a.copy()
    h, w = hole.shape
    for y, x in zip(*np.nonzero(hole)):
        xx = x
        while 0 <= xx < w and (not a[y, xx, 3] or hole[y, xx]):
            xx += step
        if 0 <= xx < w:
            a[y, x] = a[y, xx]
    return a


def hair_seg():
    """곧은 긴 머리 한 마디 (8×14). 바깥은 어둡게, 가운데 결 사이로 광택 한 줄."""
    cols = ['301c24', '3b262e', '573b43', '6c4f58', '7a5a5d', '6c4f58', '452f37', '301c24']
    hs = np.zeros((14, 8, 4), np.uint8)
    for y in range(14):
        for x in range(8):
            c = cols[x]
            if x in (2, 5) and (y // 3) % 2 == 1:
                c = '452f37'              # 머리결 사이 어두운 줄
            if x == 4 and y % 7 in (2, 3):
                c = '856568'              # 광택
            hs[y, x] = H(c)
    for y, (l, r) in {11: (1, 7), 12: (1, 7), 13: (2, 6)}.items():   # 마지막 마디 끝을 조금 좁힌다
        hs[y, :l] = 0
        hs[y, r:] = 0
        hs[y, l] = H('301c24')
        hs[y, r - 1] = H('301c24')
    return hs


def sword():
    pal = {'O': '301c24', 'L': 'e7c8bd', 'G': 'fbe2d6', 'M': 'b2908f', 'D': '7a5a5d', 'R': 'c0283c', 'r': '7a1424', 'W': '52222f', 'w': '883649'}
    rows = ["....OOO....", "...ORGRO...", "...OrRrO...", "....OMO....", "....OWO....", "....OwO....", "....OWO....",
            "....OwO....", "....OWO....", "OOOOOMOOOOO", "OLLLMRMLLLO", ".OODOMODOO.", "...OLMDO..."]
    rows += ["...OLGMO..."] * 38 + ["....LGM....", "....OGO....", ".....O....."]
    wp = np.zeros((len(rows), 11, 4), np.uint8)
    for y, r in enumerate(rows):
        for x, ch in enumerate(r):
            if ch in pal:
                wp[y, x] = H(pal[ch])
    return wp


def sword_large():
    """1080 용 한손검: 붉은 보석 폼멜, 와인색 손잡이, 끝이 말린 가드, 5도트 날."""
    c = {k: H(v) for k, v in dict(O='301c24', L='e7c8bd', G='fbe2d6', M='b2908f', D='7a5a5d', R='c0283c', r='7a1424',
                                  P='f5a0a8', W='52222f', w='883649').items()}
    W, Hh, cx = 21, 108, 10
    a = np.zeros((Hh, W, 4), np.uint8)

    def px(x, y, k):
        if 0 <= x < W and 0 <= y < Hh:
            a[y, x] = c[k]
    for y in range(0, 7):                    # 폼멜 보석 (마름모)
        half = 3 - abs(y - 3)
        for x in range(cx - half - 1, cx + half + 2):
            edge = abs(x - cx) == half + 1 or y in (0, 6)
            px(x, y, 'O' if edge else ('P' if (x, y) == (cx - 1, 2) else 'R' if y < 4 else 'r'))
    for y in range(7, 21):                   # 손잡이 (감은 가죽)
        for x in range(cx - 2, cx + 3):
            px(x, y, 'O' if abs(x - cx) == 2 else ('w' if (y + x) % 3 == 0 else 'W'))
    for y in range(21, 25):                  # 가드
        for x in range(1, W - 1):
            px(x, y, 'O' if y in (21, 24) or x in (1, W - 2) else ('L' if y == 22 else 'M'))
    for x, y in ((0, 19), (0, 20), (1, 19), (W - 1, 19), (W - 1, 20), (W - 2, 19)):   # 말린 가드 끝
        px(x, y, 'O')
    for dy in range(-1, 2):                  # 가드 가운데 보석
        px(cx + dy, 22, 'R'); px(cx, 22 + dy + 1, 'R')
    px(cx, 22, 'P')
    for y in range(25, Hh - 8):              # 날: 바깥선, 밝은 면, 광택, 중간, 어두운 면, 바깥선
        for x, k in zip(range(cx - 3, cx + 4), 'OLLGMDO'):
            px(x, y, k)
    for i, y in enumerate(range(Hh - 8, Hh)):  # 날 끝으로 좁아진다
        half = max(0, 3 - (i + 1) // 2)
        for x in range(cx - half, cx + half + 1):
            px(x, y, 'O' if abs(x - cx) == half else ('G' if x == cx else 'L'))
    return a


def hair_seg_large(src):
    """1080 용 긴 머리 한 마디: 원본의 옆머리(곧은 결)를 몸 배율로 잘라 쓴다."""
    p = dict(poly=[(210, 150), (262, 150), (262, 292), (210, 292)], joint=(236, 152), rot=0, s=SB)
    r = extract('hair', p, src, src)
    a = np.dstack([r['small'].astype(np.uint8), (r['mask'] * 255).astype(np.uint8)])
    a[~r['mask']] = 0
    return a, r['pivot']


def merge_colours(parts, n, keep=('c0283c', '7a1424')):
    cnt = {}
    for a in parts.values():
        for p in a.reshape(-1, 4):
            if p[3]:
                c = tuple(int(v) for v in p[:3])
                cnt[c] = cnt.get(c, 0) + 1

    def dist(c1, c2):
        r = (c1[0] + c2[0]) / 2
        d = [c1[i] - c2[i] for i in range(3)]
        return ((2 + r / 256) * d[0] ** 2 + 4 * d[1] ** 2 + (2 + (255 - r) / 256) * d[2] ** 2) ** 0.5
    mp = {c: c for c in cnt}
    while len(set(mp.values())) > n:
        live = {}
        for c, t in mp.items():
            live[t] = live.get(t, 0) + cnt[c]
        worst = min((k for k in live if '%02x%02x%02x' % k not in keep), key=lambda k: live[k])
        target = min((t for t in live if t != worst), key=lambda t: dist(worst, t))
        for c in mp:
            if mp[c] == worst:
                mp[c] = target
    for a in parts.values():
        for c, t in mp.items():
            if c != t:
                m = (a[..., 0] == c[0]) & (a[..., 1] == c[1]) & (a[..., 2] == c[2]) & (a[..., 3] > 0)
                a[m, :3] = t
    return len(set(mp.values()))


def trim(a, pivot):
    ys, xs = np.nonzero(a[..., 3])
    x0, y0 = xs.min(), ys.min()
    return a[y0:ys.max() + 1, x0:xs.max() + 1], [int(pivot[0] - x0), int(pivot[1] - y0)]


def main():
    src = Image.open(os.path.join(HERE, 'source.png')).convert('RGBA')
    smooth = src.convert('RGB').filter(ImageFilter.MedianFilter(5)).convert('RGBA')
    raw = {k: extract(k, p, src, smooth) for k, p in PARTS.items()}
    # 팔레트 한 번에
    hmax = max(r['mask'].shape[0] for r in raw.values())
    wsum = sum(r['mask'].shape[1] for r in raw.values())
    big, bm, x, at = np.zeros((hmax, wsum, 3), np.float32), np.zeros((hmax, wsum), bool), 0, {}
    for k, r in raw.items():
        h, w = r['mask'].shape
        big[:h, x:x + w], bm[:h, x:x + w], at[k] = r['small'], r['mask'], x
        x += w
    if CFG['plain']:
        qi = Image.fromarray(big.astype(np.uint8)).quantize(colors=NCOL - 4, method=Image.Quantize.MEDIANCUT, kmeans=10,
                                                             dither=Image.Dither.NONE).convert('RGB')
        q = np.dstack([np.asarray(qi), (bm * 255).astype(np.uint8)])
        q[~bm] = 0
    else:
        q = P.quantize(big, bm, NCOL - 4)
    parts, pivots = {}, {}
    for k, r in raw.items():
        h, w = r['mask'].shape
        a = q[:h, at[k]:at[k] + w].copy()
        if not CFG['plain']:
            a = P.flatten(P.cleanup(a), CFG['flatten'])
        if k == 'drape':
            a = fill_drape(a, r['hole'], r['vhole'])
        elif k == 'torso':
            ox, oy, sc = r['origin']
            avoid = np.zeros_like(r['hole'])
            x0, x1 = int((262 - ox) / sc), int(math.ceil((338 - ox) / sc))   # 브로치·술 (원본 x 262~338, y 300~468)
            y0, y1 = int((300 - oy) / sc), int(math.ceil((468 - oy) / sc))
            avoid[max(0, y0):y1, max(0, x0):x1] = True
            a = fill_mirror(a, r['hole'], r['pivot'][0] - 0.5, -1, avoid)
        elif k == 'skirt':
            a = fill_mirror(a, r['hole'], r['pivot'][0] - 0.5, 1)
        parts[k] = a if CFG['plain'] else P.outline(a)
        pivots[k] = r['pivot']
    if K == 1:
        parts['hair_seg'], pivots['hair_seg'] = hair_seg(), [4, 0]
        parts['weapon'], pivots['weapon'] = sword(), [5, 6]
    else:
        parts['hair_seg'], pivots['hair_seg'] = hair_seg_large(src)
        parts['weapon'], pivots['weapon'] = sword_large(), [10, 13]
    ncol = merge_colours(parts, NCOL)
    for k in list(parts):
        parts[k], pivots[k] = trim(parts[k], pivots[k])

    def d(a, b, s):  # 원본 두 점 차이 → 도트
        return [round((b[0] - a[0]) / s, 1), round((b[1] - a[1]) / s, 1)]
    chain = round(parts['hair_seg'].shape[0] * 0.78)   # 머리카락 마디 간격 (마디끼리 조금 겹친다)
    arm_len = math.dist(J['shoulder_f'], J['elbow']) / SB
    fore_len = math.dist(J['elbow'], J['hand']) / SB
    knee = round((J['knee'][1] - J['hip_f'][1]) / SB, 1)
    ll = parts['leg_lower']
    pelvis_y = -(knee + ll.shape[0] - pivots['leg_lower'][1])   # 발바닥이 지면 0
    bones = {
        'pelvis': ['', [0, round(pelvis_y, 1)], 'root'],
        'skirt': ['pelvis', [0, 0], 'chain'],
        'drape': ['pelvis', d(J['pelvis'], J['drape'], SB), 'chain'],
        'torso': ['pelvis', d(J['pelvis'], J['torso'], SB), 'up'],
        'head': ['torso', d(J['torso'], J['neck'], SB), 'up'],
        'hair1': ['head', d(J['neck'], J['hair'], SH), 'chain'],
        'hair2': ['hair1', [0, chain], 'chain'], 'hair3': ['hair2', [0, chain], 'chain'],
        'afu': ['torso', d(J['torso'], J['shoulder_f'], SB), 'down'],
        'afl': ['afu', [0, round(arm_len, 1)], 'down'],
        'wp': ['afl', [0, round(fore_len, 1)], 'down'],
        'abu': ['torso', d(J['torso'], J['shoulder_b'], SB), 'down'],
        'abl': ['abu', [0, round(arm_len, 1)], 'down'],
        'lfu': ['pelvis', d(J['pelvis'], J['hip_f'], SB), 'down'], 'lfl': ['lfu', [0, knee], 'down'],
        'lbu': ['pelvis', d(J['pelvis'], J['hip_b'], SB), 'down'], 'lbl': ['lbu', [0, knee], 'down'],
    }
    head_top = bones['pelvis'][1][1] + bones['torso'][1][1] + bones['head'][1][1] - pivots['head'][1]
    os.makedirs(OUT, exist_ok=True)
    for k, a in parts.items():
        Image.fromarray(a).save(os.path.join(OUT, k + '.png'))
    spec = {
        'resolution': [960, 540] if RK == '960' else [1920, 1080],
        'standing_height': round(-head_top),
        'note': f'카린 전투 부위 ({RK}). 단위 도트. pivot=그림 안의 관절 위치, bones=부모 기준 위치(모든 관절 0도일 때). '
                '뼈 종류: up 위로 선 뼈 / down 아래로 늘어진 뼈 / chain 흔들리는 사슬. tools/parts_src/karin/cut.py 로 만든다.',
        'parts': {k: {'size': [int(a.shape[1]), int(a.shape[0])], 'pivot': pivots[k]} for k, a in parts.items()},
        'bones': bones,
        'draw_order': [['hair1', 'hair_seg', 0.86], ['hair2', 'hair_seg', 0.86], ['hair3', 'hair_seg', 0.86], ['drape', 'drape', 1.0],
                       ['abu', 'arm_upper', 0.8], ['abl', 'arm_lower', 0.8], ['lbu', 'leg_upper', 0.8], ['lbl', 'leg_lower', 0.8],
                       ['lfu', 'leg_upper', 1.0], ['lfl', 'leg_lower', 1.0], ['skirt', 'skirt', 1.0], ['torso', 'torso', 1.0],
                       ['head', 'head', 1.0], ['wp', 'weapon', 1.0], ['afu', 'arm_upper', 1.0], ['afl', 'arm_lower', 1.0]],
    }
    json.dump(spec, open(os.path.join(OUT, 'parts.json'), 'w', encoding='utf-8'), ensure_ascii=False, indent=1)
    print(f'{os.path.relpath(OUT, ROOT)}: 부위 {len(parts)}개, {ncol}색, 키 {spec["standing_height"]}도트 '
          f'(몸 1도트={SB:.2f}px, 머리 1도트={SH:.2f}px, 배율 차 {SB / SH:.2f})')
    for k, v in spec['parts'].items():
        print(f'  {k:10s} {v["size"][0]:3d}×{v["size"][1]:<3d} 관절 {v["pivot"]}')
    if RK == '1080':   # 동작별로 바꿔 끼우는 그림은 기본 부위에서 다시 만든다
        import swap
        swap.main()


if __name__ == '__main__':
    main()
