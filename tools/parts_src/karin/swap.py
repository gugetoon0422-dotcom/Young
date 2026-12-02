#!/usr/bin/env python3
"""카린 1080 — 동작에 따라 바꿔 끼우는 부위 그림 (docs/STANDARDS.md 5장 "절충 방식").

    python3 tools/parts_src/karin/swap.py      # cut.py 1080 이 끝나면 자동으로 이어서 돈다

기본 부위 그림(cut.py 결과)을 휘거나 늘여 만든다. 원본에 없는 각도(등 쪽)는 따로 생성한 그림(back.png)에서 자른다.

휘는 방법: 결과 1도트를 8×8 점으로 나눠 각 점이 원본 그림의 어느 도트에서 왔는지 거꾸로 찾고,
가장 많이 나온 색을 그 도트의 색으로 쓴다. 그래서 새 색이 생기지 않고 1도트 선이 끊기지 않는다.

  skirt_run_a / skirt_run_b   달리기 0~2장(뒤로 크게 날림) / 3~4장(모였다 처짐)
  drape_run_a / drape_run_b   드레이프도 같은 박자로 (drape_run_<n> 이 없는 캐릭터용 예비)
  drape_run_0 ~ drape_run_4   달리기 한 걸음 5장. 자락 전체가 일렁이고 물결이 허리에서 밑단으로 흐른다
  torso_back                  가로 베기 예비: 등을 보이게 튼 몸통 (back.png 에서)
  torso_front                 가로 베기 마무리: 가슴이 정면으로 더 보이게 돌린 몸통
  arm_lower_fore              화면 앞쪽으로 뻗어 짧아 보이는 아래팔, 주먹이 크게
  weapon_fore                 화면 앞쪽을 향해 짧아 보이는 검, 날 끝이 밝게
"""
import json
import math
import os

import numpy as np
from PIL import Image

HERE = os.path.dirname(os.path.abspath(__file__))
ROOT = os.path.normpath(os.path.join(HERE, '..', '..', '..'))
OUT = os.path.join(ROOT, 'game', 'art', 'karin', '1080')
Z = 8          # 한 도트를 몇 × 몇 점으로 나눠 볼지
RUN_FRAMES = 5
SWAPS = ('skirt_run_a', 'skirt_run_b', 'drape_run_a', 'drape_run_b', 'torso_back', 'torso_front', 'arm_lower_fore', 'weapon_fore') + \
    tuple(f'drape_run_{i}' for i in range(RUN_FRAMES))


def load(name, spec):
    return np.asarray(Image.open(os.path.join(OUT, name + '.png')).convert('RGBA')), list(spec['parts'][name]['pivot'])


def warp(a, pivot, inv, pad=48):
    """inv(X, Y) → (x, y): 결과 좌표 → 원본 좌표. 둘 다 관절 기준 도트 단위. 결과 그림과 관절 위치를 돌려준다."""
    h, w = a.shape[:2]
    op = a[..., 3] > 0
    cols, ix = np.unique(a[..., :3][op], axis=0, return_inverse=True)
    idx = np.full((h, w), -1, np.int32)
    idx[op] = ix.ravel()
    W, H = w + 2 * pad, h + 2 * pad
    ox, oy = pivot[0] + pad, pivot[1] + pad
    ys, xs = np.mgrid[0:H * Z, 0:W * Z]
    x, y = inv((xs + 0.5) / Z - ox, (ys + 0.5) / Z - oy)
    sx, sy = np.floor(x + pivot[0]).astype(int), np.floor(y + pivot[1]).astype(int)
    ok = (sx >= 0) & (sx < w) & (sy >= 0) & (sy < h)
    s = np.full(sx.shape, -1, np.int32)
    s[ok] = idx[sy[ok], sx[ok]]
    s = s.reshape(H, Z, W, Z).transpose(0, 2, 1, 3).reshape(H, W, Z * Z)
    cnt = np.zeros((H, W, len(cols) + 1), np.int32)
    ii, jj = np.arange(H)[:, None], np.arange(W)[None, :]
    for k in range(Z * Z):
        cnt[ii, jj, s[..., k] + 1] += 1
    solid = cnt[..., 1:].sum(-1) * 2 >= Z * Z
    out = np.zeros((H, W, 4), np.uint8)
    out[solid, :3] = cols[cnt[..., 1:].argmax(-1)[solid]]
    out[solid, 3] = 255
    ys_, xs_ = np.nonzero(solid)
    y0, x0 = ys_.min(), xs_.min()
    return out[y0:ys_.max() + 1, x0:xs_.max() + 1], [ox - x0, oy - y0]


def bend(anchor, theta, length, power, sx=1.0, sy=1.0, hem=0.0, period=40.0, phase=0.0):
    """anchor 에서 아래로 갈수록 뒤(왼쪽)로 더 휘는 천. theta 는 끝에서의 각도(도).
    sx, sy: 휘기 전에 anchor 기준으로 가로·세로를 줄이거나 늘인다(1 보다 작으면 모임).
    hem: 밑단을 물결 모양으로 (자락마다 길이가 hem 비율만큼 달라진다)."""
    ax, ay = anchor
    tmax = math.radians(theta)

    def inv(X, Y):
        dx, dy = X - ax, Y - ay
        u, d = dx.copy(), dy.copy()
        for _ in range(10):   # 휜 각도가 원래 위치에 달려 있어서 몇 번 되풀이해 찾는다
            t = tmax * np.clip(d / length, 0, 1) ** power
            c, s = np.cos(t), np.sin(t)
            u, d = dx * c + dy * s, -dx * s + dy * c
        r = np.clip(d / length, 0, 1) ** 3        # 위쪽은 그대로, 밑단으로 갈수록
        d = d * (1 + hem * r * np.sin(2 * math.pi * u / period + phase))
        return ax + u / sx, ay + d / sy
    return inv


def flutter(anchor, length, phi, theta=50.0, swing=8.0, power=0.95, front=0.62, back=0.95, sy=0.94,
            amp=6.0, lam=62.0, hem=0.06, period=30.0):
    """달리는 동안 자락 전체가 일렁이는 천. phi = 한 걸음 안의 위치(0~1, 1 은 0 과 같다).
    - 물결이 허리에서 밑단 쪽으로 흐른다(phi 가 커지면 물마루가 아래로 내려간다). 허리 쪽도 조금 움직인다.
    - 뒤로 날리는 각도는 한 걸음에 한 번 오르내린다(체공 때 가장 크게).
    - 앞자락(관절보다 앞쪽)은 바람에 밀려 front 비율로 모인다. 그래서 다리 앞을 덮지 않는다."""
    ax, ay = anchor
    tmax = math.radians(theta + swing * math.cos(2 * math.pi * (phi - 0.2)))

    def inv(X, Y):
        dx, dy = X - ax, Y - ay
        u, d = dx.copy(), dy.copy()
        for _ in range(12):
            t = tmax * np.clip(d / length, 0, 1) ** power
            c, s = np.cos(t), np.sin(t)
            u, d = dx * c + dy * s, -dx * s + dy * c
        r = np.clip(d / length, 0, 1)
        u = u - amp * (0.3 + 0.7 * r) * np.sin(2 * math.pi * (d / lam - phi))
        d = d * (1 + hem * r ** 3 * np.sin(2 * math.pi * (u / period - phi)))
        u = np.where(u > 0, u / front, u / back)
        return ax + u, ay + d / sy
    return inv


def shear(anchor, shift, length, power, sy=1.0):
    """anchor 아래로 갈수록 뒤(왼쪽)로 밀린다. 갑옷 조각이 붙은 짧은 치마처럼 밑단 모양을 지켜야 할 때."""
    ax, ay = anchor

    def inv(X, Y):
        d = (Y - ay) / sy
        return X + shift * np.clip(d / length, 0, 1) ** power, ay + d
    return inv


def palette():
    cols = set()
    for f in os.listdir(OUT):
        if f.endswith('.png') and f[:-4] not in SWAPS:
            im = np.asarray(Image.open(os.path.join(OUT, f)).convert('RGBA'))
            cols |= {tuple(c) for c in im[..., :3][im[..., 3] > 0]}
    return np.array(sorted(cols), np.float32)


def tint(a, mask, toward, amount, pal):
    """mask 부분을 toward 색 쪽으로 옮긴 뒤 카린 팔레트에서 가장 가까운 색으로 맞춘다(색 수가 늘지 않는다)."""
    a = a.copy()
    m = mask & (a[..., 3] > 0)
    c = a[m, :3].astype(np.float32) * (1 - amount) + np.array(toward, np.float32) * amount
    a[m, :3] = pal[((c[:, None, :] - pal[None]) ** 2).sum(-1).argmin(1)].astype(np.uint8)
    return a


def edge_dark(a, pal, lum_min=120):
    """새로 드러난 가장자리(밑단)에 1도트 외곽선. 밝은 가장자리 도트만 그 색을 어둡게 한 색으로 바꾼다."""
    op = a[..., 3] > 0
    p = np.pad(op, 1)
    border = op & ~(p[:-2, 1:-1] & p[2:, 1:-1] & p[1:-1, :-2] & p[1:-1, 2:])
    lum = a[..., :3].astype(np.float32) @ np.array([0.299, 0.587, 0.114])
    return tint(a, border & (lum > lum_min), (70, 30, 42), 0.62, pal)


# 뒷모습 생성 그림(back.png, Higgsfield gpt_image_2_6, 카린 도트 원본 + 일러스트 참고)에서 등판만 잘라 쓴다
BACK = dict(
    # 등판 + 뒤쪽(왼쪽) 어깨 갑옷 전체. 앞쪽(오른쪽) 어깨는 앞팔 그림이 덮으므로 안쪽만
    poly=[(285, 240), (378, 240), (392, 272), (412, 290), (416, 330), (405, 400), (402, 470), (390, 520), (360, 555),
          (340, 574), (320, 555), (292, 520), (278, 470), (276, 418), (240, 404), (200, 398), (176, 350), (180, 296),
          (205, 262), (250, 256), (282, 258)],
    joint=(340, 525),             # 허리 관절(등뼈 가운데). 목·어깨까지 거리가 기본 몸통과 맞는다
    scale=(1284 / 1262),          # 생성 그림 1픽셀 = 원본(source.png) 몇 픽셀 (두 그림의 전신 높이 비)
)
SB = (1264 - 255) / 186           # cut.py 와 같은 몸 밀도: 원본 픽셀 / 도트


def torso_back(pal):
    """등을 보이게 튼 몸통. 칸마다 생성 그림 색의 중앙값을 쓰고 카린 팔레트의 가장 가까운 색으로 맞춘다."""
    from PIL import ImageDraw
    src = Image.open(os.path.join(HERE, 'back.png')).convert('RGBA')
    m = Image.new('L', src.size, 0)
    ImageDraw.Draw(m).polygon(BACK['poly'], fill=255)
    a, mk = np.asarray(src).astype(np.float32), np.asarray(m) > 0
    op = (a[..., 3] >= 128) & mk
    s = SB / BACK['scale']
    jx, jy = BACK['joint']
    ys, xs = np.nonzero(mk)
    px, py = math.ceil((jx - xs.min()) / s), math.ceil((jy - ys.min()) / s)
    ox, oy = jx - px * s, jy - py * s
    w, h = math.ceil((xs.max() + 1 - ox) / s), math.ceil((ys.max() + 1 - oy) / s)
    out = np.zeros((h, w, 4), np.uint8)
    for j in range(h):
        for i in range(w):
            ya, yb = int(round(oy + j * s)), int(round(oy + (j + 1) * s))
            xa, xb = int(round(ox + i * s)), int(round(ox + (i + 1) * s))
            if mk[ya:yb, xa:xb].mean() < 0.5 or op[ya:yb, xa:xb].mean() < 0.45:
                continue
            c = np.median(a[ya:yb, xa:xb][op[ya:yb, xa:xb]][:, :3], axis=0)
            out[j, i, :3] = pal[((pal - c) ** 2).sum(1).argmin()]
            out[j, i, 3] = 255
    ys_, xs_ = np.nonzero(out[..., 3])
    y0, x0 = ys_.min(), xs_.min()
    return out[y0:ys_.max() + 1, x0:xs_.max() + 1], [px - x0, py - y0]


def main():
    spec_path = os.path.join(OUT, 'parts.json')
    spec = json.load(open(spec_path, encoding='utf-8'))
    pal = palette()
    made = {}

    # 치마: 허리(그림 맨 위)에 붙어 있고 아래 주름 자락만 뒤로 날린다
    a, pv = load('skirt', spec)
    top = (0, -pv[1])
    made['skirt_run_a'] = warp(a, pv, shear(top, 13, 38, 2.0, sy=0.93))
    made['skirt_run_b'] = warp(a, pv, shear(top, 3, 38, 2.2, sy=1.03))

    # 드레이프: 허리에서 늘어진 긴 자락. a 는 뒤로 크게 쓸려 올라가고, b 는 모여서 처진다
    a, pv = load('drape', spec)
    top = (0, 0)
    made['drape_run_a'] = warp(a, pv, bend(top, 56, 108, 1.25, sx=0.92, sy=0.94, hem=0.07, period=30))
    made['drape_run_b'] = warp(a, pv, bend(top, 20, 108, 1.5, sx=0.84, hem=0.05, period=26, phase=1.5))
    # 한 걸음 5장(0 발이 떨어짐 / 1 체공 / 2 착지 / 3 몸이 발 위를 지남 / 4 박차기), 4 다음은 다시 0
    for i in range(RUN_FRAMES):
        made[f'drape_run_{i}'] = warp(a, pv, flutter(top, 108, i / RUN_FRAMES))

    # 몸통: 가운데 능선을 기준으로 먼 쪽(오른쪽) 가슴을 넓히고 가까운 쪽을 조금 줄여 정면에 가깝게
    a, pv = load('torso', spec)
    ridge = 3.0

    def front(X, Y):
        return np.where(X >= ridge, ridge + (X - ridge) / 1.32, ridge + (X - ridge) / 0.92), Y
    made['torso_front'] = warp(a, pv, front)

    # 등을 보이게 튼 몸통 (가로 베기 예비 동작)
    tb, tp = torso_back(pal)
    made['torso_back'] = (edge_dark(tb, pal, lum_min=150), tp)    # 잘린 가장자리에도 1도트 외곽선

    # 아래팔: 팔뚝은 짧게, 주먹은 크게 (관객 쪽으로 뻗음)
    a, pv = load('arm_lower', spec)
    hand_y = 27.0                     # 관절 기준 손목 높이
    fore, big = 0.38, 1.35
    wrist = -pv[1] + (hand_y + pv[1]) * fore
    cx = (a.shape[1] / 2) - pv[0]

    def arm(X, Y):
        y_arm = -pv[1] + (Y + pv[1]) / fore
        y_hand = hand_y + (Y - wrist) / big
        x_hand = cx + (X - cx) / big
        return np.where(Y < wrist, X, x_hand), np.where(Y < wrist, y_arm, y_hand)
    made['arm_lower_fore'] = warp(a, pv, arm)

    # 검: 손잡이·가드는 그대로, 날은 짧고 끝으로 갈수록 굵게, 끝은 밝게
    a, pv = load('weapon', spec)
    guard = 24 - pv[1]                # 관절 기준 날 시작
    tip = 9                           # 날 끝 뾰족한 부분은 줄이지 않는다
    body = a.shape[0] - 24 - tip
    short = 30.0

    def sword(X, Y):
        t = np.clip((Y - guard) / (short - tip), 0, None)
        s = 1 + 0.75 * np.clip(t, 0, 1)
        y = np.where(t <= 1, guard + t * body, guard + body + (Y - guard - (short - tip)))
        return np.where(Y <= guard, X, X / s), np.where(Y <= guard, Y, y)
    w, wp = warp(a, pv, sword)
    rows = np.arange(w.shape[0])[:, None] - wp[1]
    w = tint(w, np.broadcast_to(rows > guard + short * 0.55, w.shape[:2]), (255, 246, 236), 0.45, pal)
    made['weapon_fore'] = (w, wp)

    for k in [k for k in made if k.startswith('drape_run')]:
        made[k] = (edge_dark(made[k][0], pal), made[k][1])
    for k, (img, p) in made.items():
        Image.fromarray(img).save(os.path.join(OUT, k + '.png'))
        spec['parts'][k] = {'size': [int(img.shape[1]), int(img.shape[0])], 'pivot': [round(float(p[0]), 1), round(float(p[1]), 1)]}
        print(f'  {k:15s} {img.shape[1]:3d}×{img.shape[0]:<3d} 관절 {spec["parts"][k]["pivot"]}')
    json.dump(spec, open(spec_path, 'w', encoding='utf-8'), ensure_ascii=False, indent=1)


if __name__ == '__main__':
    main()
