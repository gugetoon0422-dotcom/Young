"""UI 2차 부품(둥근 금장 테두리·카드 틀·아이콘·버튼·전투 화면 부품) 다듬기

디렉터 요청(2026-12-04): 둥근 금장 테두리 스타일, 도감 카드 목록, 전투 UI 를 같은 결로.
Codex 원본: assets/src/ui/kit2/*.png  →  game/art/ui/kit/<이름>.png + kit.json 에 항목을 더한다
(tools/ui_kit.py 의 1차 부품과 같은 폴더·같은 kit.json. 두 도구는 서로의 항목을 지우지 않는다)

    python3 tools/ui_kit2.py

- 둥근 테두리(medallion_*, orb_frame, portrait_ring): 고리의 가운데와 안쪽 반지름을 재서 `ring` = [가운데 x, 가운데 y, 안쪽 반지름]
  (그림 기준 픽셀). 초상·아이콘은 그 원 안에 둥글게 잘라 테두리 밑에 깐다.
- 카드 틀(card_frame*): 안쪽 그림 자리 모양(`card_mask.png`), 문장 자리(`socket`), 이름 띠(`banner`)를 잰다.
- 버튼·탭·게이지 틀: 가로로만 늘리는 9분할(tools/ui_kit.py 와 같은 방식).
- 아이콘 묶음(icons_stats): 4×3 칸을 한 장씩 잘라 icon_<이름>.png.
"""
import json
import sys
from pathlib import Path

import numpy as np
from PIL import Image
from scipy import ndimage as ndi

sys.path.insert(0, str(Path(__file__).resolve().parent))
import ui_kit as U  # noqa: E402

R = Path(__file__).resolve().parent.parent
RAW = R / 'assets/src/ui/kit2'
OUT = R / 'game/art/ui/kit'

RINGS = {   # 이름: (화면에서 쓸 기준 지름(그림 한 변), 쓰임)
    'medallion_rose': (256, '초상 테두리(장미). 도감 상세의 이름 옆, 전투 화면의 대기 귀족'),
    'medallion_lily': (256, '초상 테두리(백합)'),
    'medallion_wing': (256, '초상 테두리(날개)'),
    'medallion_moon': (256, '초상 테두리(달)'),
    'medallion_plain': (160, '작은 둥근 테두리. 기술 아이콘, 목록의 얼굴'),
    'orb_frame': (200, '오의 게이지 구슬 받침. 구슬 안(ring)에 차오르는 빛을 그린 뒤 이 그림을 위에 얹는다'),
    'portrait_ring_big': (220, '전투 화면 왼쪽 위 조종 귀족 초상 테두리'),
}
CARDS = {'card_frame': '도감 카드 틀', 'card_frame_selected': '도감 카드 틀(고른 것)', 'card_empty': '빈 카드(아직 합류하지 않은 귀족 자리)'}
CARD_W = 240
STRETCH = {   # 가로만 늘리는 부품: (높이, 쓰임)
    'btn_gold': (64, '주 버튼(금)'),
    'btn_crimson': (64, '보조 버튼(진홍)'),
    'btn_dark': (64, '덜 중요한 버튼·쓸 수 없는 버튼(검정)'),
    'tab_active': (64, '왼쪽 세로 메뉴의 고른 칸'),
    'gauge_frame': (56, '체력·성문 게이지 틀. 안쪽(inner = 위·아래 y)은 투명이라 게이지를 먼저 그리고 위에 얹는다'),
}
FIXED = {   # 늘리지 않는 부품: (가로, 쓰임)
    'emblem_compass': (150, '화면 제목 앞 문장(나침 별)'),
    'arrow_right': (110, '이전·다음 화살표(오른쪽). 왼쪽은 좌우로 뒤집어 쓴다'),
}
ICONS = ['hp', 'atk', 'speed', 'tempo', 'reach', 'role_control', 'role_buff', 'role_auto', 'gold', 'mail', 'settings', 'defense']
ICON_SIZE = 96


def load(name):
    a = np.array(Image.open(RAW / f'{name}.png').convert('RGBA')).astype(np.float32)
    a[a[..., 3] < 8] = 0
    return a


def save(a, name):
    Image.fromarray(np.clip(a, 0, 255).round().astype(np.uint8), 'RGBA').save(OUT / f'{name}.png', optimize=True)


def ring_fit(a):
    """불투명한 픽셀에서 가장 큰 원(고리)의 가운데와 안쪽 반지름을 찾는다"""
    m = a[..., 3] > 120
    h, w = m.shape
    ys, xs = np.where(m)
    cx, cy = w / 2, h / 2
    for _ in range(4):   # 반지름 분포의 봉우리 둘레 점들에 원을 맞춘다(최소제곱)
        d = np.hypot(xs - cx, ys - cy)
        hist, edges = np.histogram(d, bins=200, range=(0, max(w, h) / 2))
        r = edges[np.argmax(hist[20:]) + 20]
        on = np.abs(d - r) < r * 0.08
        X, Y = xs[on].astype(np.float64), ys[on].astype(np.float64)
        A = np.c_[2 * X, 2 * Y, np.ones_like(X)]
        sol = np.linalg.lstsq(A, X ** 2 + Y ** 2, rcond=None)[0]
        cx, cy = sol[0], sol[1]
        r = float(np.sqrt(sol[2] + cx ** 2 + cy ** 2))
    # 안쪽 반지름: 가운데에서 바깥으로 처음 불투명해지는 거리 중 작은 값들의 중간
    inner = []
    for t in np.linspace(0, 2 * np.pi, 72, endpoint=False):
        for rr in np.arange(r * 0.5, r * 1.1, 1.0):
            x, y = int(cx + rr * np.cos(t)), int(cy + rr * np.sin(t))
            if 0 <= x < w and 0 <= y < h and m[y, x]:
                inner.append(rr)
                break
    inner = float(np.percentile(inner, 30)) if inner else r * 0.9
    return cx, cy, inner


def rings():
    out = {}
    for name, (size, use) in RINGS.items():
        if not (RAW / f'{name}.png').exists():
            continue
        a = load(name)
        cx, cy, ri = ring_fit(a)
        ys, xs = np.where(a[..., 3] > 0)
        half = max(cx - xs.min(), xs.max() - cx, cy - ys.min(), ys.max() - cy) + 4   # 고리 가운데가 그림 가운데에 오게 정사각형으로
        x0, y0 = int(round(cx - half)), int(round(cy - half))
        n = int(round(half * 2))
        pad = np.zeros((n, n, 4), np.float32)
        sx0, sy0 = max(0, x0), max(0, y0)
        sx1, sy1 = min(a.shape[1], x0 + n), min(a.shape[0], y0 + n)
        pad[sy0 - y0:sy1 - y0, sx0 - x0:sx1 - x0] = a[sy0:sy1, sx0:sx1]
        s = size / n
        img = U.resize(pad, s)
        save(img, name)
        out[name] = {'file': f'{name}.png', 'size': [img.shape[1], img.shape[0]], 'use': use,
                     'ring': [round(img.shape[1] / 2, 1), round(img.shape[0] / 2, 1), round(ri * s, 1)]}
        print(name, out[name]['size'], 'ring', out[name]['ring'])
    return out


def cards():
    out = {}
    mask_done = False
    for name, use in CARDS.items():
        if not (RAW / f'{name}.png').exists():
            continue
        a = load(name)
        ys, xs = np.where(a[..., 3] > 0)
        a = a[ys.min():ys.max() + 1, xs.min():xs.max() + 1]
        s = CARD_W / a.shape[1]
        img = U.resize(a, s)
        save(img, name)
        h, w = img.shape[:2]
        info = {'file': f'{name}.png', 'size': [w, h], 'use': use}
        if not mask_done and name == 'card_frame':
            # 안쪽 그림 자리: 틀 안의 투명한 덩어리 중 가운데를 품은 것. 틀 밑으로 3픽셀 넓혀 그림이 틈 없이 닿게
            empty = img[..., 3] < 60
            lab, _ = ndi.label(empty)
            inner = lab == lab[h // 2, w // 2]
            mask = ndi.binary_dilation(inner, iterations=3)
            m = np.zeros((h, w, 4), np.uint8)
            m[..., :3] = 255
            m[..., 3] = mask * 255
            Image.fromarray(m, 'RGBA').save(OUT / 'card_mask.png', optimize=True)
            yy, xx = np.where(inner)
            info['opening'] = [int(xx.min()), int(yy.min()), int(xx.max() - xx.min() + 1), int(yy.max() - yy.min() + 1)]
            # 문장 자리: 오른쪽 위 1/3 안의 작은 투명 덩어리(동그라미)
            sock = None
            for l in range(1, lab.max() + 1):
                yy2, xx2 = np.where(lab == l)
                if len(yy2) < 80 or l == lab[h // 2, w // 2] or l == lab[0, 0]:
                    continue
                if xx2.mean() > w * 0.6 and yy2.mean() < h * 0.3:
                    sock = [round(float(xx2.mean()), 1), round(float(yy2.mean()), 1), round(float((xx2.max() - xx2.min()) / 2), 1)]
            info['socket'] = sock
            # 이름 띠: 아래쪽의 진홍 픽셀
            red = (img[..., 0] > img[..., 1] * 1.6) & (img[..., 3] > 200) & (np.arange(h)[:, None] > h * 0.75)
            yy3, xx3 = np.where(red)
            info['banner'] = [int(xx3.min()), int(yy3.min()), int(xx3.max() - xx3.min() + 1), int(yy3.max() - yy3.min() + 1)]
            info['mask'] = 'card_mask.png'
            mask_done = True
        out[name] = info
        print(name, info)
    return out


def stretch():
    out = {}
    U.RAW, U.OUT = RAW, OUT
    for name, (hgt, use) in STRETCH.items():
        if not (RAW / f'{name}.png').exists():
            continue
        a = U.load(name)
        spec = dict(scale=hgt / a.shape[0], axes='x', use=use)
        U.PARTS[name] = spec
        info, _ = U.build(name, spec, out)
        del U.PARTS[name]
        if name == 'gauge_frame':   # 두 금줄 사이의 빈 칸(게이지를 채울 높이)
            col = np.array(Image.open(OUT / info['file']))[:, info['size'][0] // 2, 3]
            on = np.where(col > 100)[0]
            gaps = [(on[i] + 1, on[i + 1]) for i in range(len(on) - 1) if on[i + 1] - on[i] > 3]
            if gaps:
                g0, g1 = max(gaps, key=lambda g: g[1] - g[0])
                info['inner'] = [int(g0), int(g1)]
        out[name] = info
        print(name, info['size'], info.get('margin'), list(info.get('pieces', {})), info.get('inner', ''))
    for name, (wid, use) in FIXED.items():
        if not (RAW / f'{name}.png').exists():
            continue
        a = U.load(name)
        img = U.resize(a, wid / a.shape[1])
        save(img, name)
        out[name] = {'file': f'{name}.png', 'size': [img.shape[1], img.shape[0]], 'use': use}
        print(name, out[name]['size'])
    return out


def icons():
    out = {}
    if not (RAW / 'icons_stats.png').exists():
        return out
    a = load('icons_stats')
    h, w = a.shape[:2]
    for i, name in enumerate(ICONS):
        r, c = divmod(i, 4)
        cell = a[int(r * h / 3):int((r + 1) * h / 3), int(c * w / 4):int((c + 1) * w / 4)]
        lab, n = ndi.label(cell[..., 3] > 0)
        if n > 1:   # 칸 가장자리에 걸친 이웃 아이콘 조각은 버린다
            sizes = ndi.sum(np.ones(lab.shape), lab, range(1, n + 1))
            big = ndi.binary_dilation(np.isin(lab, [j + 1 for j in range(n) if sizes[j] > sizes.max() * 0.08]), iterations=2)
            cell = cell.copy()
            cell[~big] = 0
        ys, xs = np.where(cell[..., 3] > 0)
        cell = cell[ys.min():ys.max() + 1, xs.min():xs.max() + 1]
        s = ICON_SIZE / max(cell.shape[:2])
        img = U.resize(cell, s)
        sq = np.zeros((ICON_SIZE, ICON_SIZE, 4), np.float32)   # 가운데 맞춘 정사각형
        oy, ox = (ICON_SIZE - img.shape[0]) // 2, (ICON_SIZE - img.shape[1]) // 2
        sq[oy:oy + img.shape[0], ox:ox + img.shape[1]] = img
        save(sq, f'icon_{name}')
        out[f'icon_{name}'] = {'file': f'icon_{name}.png', 'size': [ICON_SIZE, ICON_SIZE], 'use': '아이콘'}
    print('icons', len(out))
    return out


def main():
    OUT.mkdir(parents=True, exist_ok=True)
    add = {}
    add.update(rings())
    add.update(cards())
    add.update(stretch())
    add.update(icons())
    kj = OUT / 'kit.json'
    kit = json.loads(kj.read_text(encoding='utf-8')) if kj.exists() else {}
    kit.update(add)
    kit.setdefault('_how', {})['kit2'] = ('2차 부품(tools/ui_kit2.py): ring = [가운데 x, 가운데 y, 안쪽 반지름] 원 안에 둥글게 자른 초상·아이콘을 '
                                          '깔고 테두리를 얹는다. 카드는 card_mask.png 모양으로 자른 그림 위에 card_frame 을 얹는다.')
    kj.write_text(json.dumps(kit, ensure_ascii=False, indent=1), encoding='utf-8')


if __name__ == '__main__':
    main()
