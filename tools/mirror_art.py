"""교류 화면 「거울과 액자의 방」 그림 다듬기 (docs/MIRROR_ROOM.md)

Codex 원본 assets/src/ui/mirror/ → game/art/ui/mirror/ 화면 크기(1920×1080) 그림과 자리 값 mirror.json

    python3 tools/mirror_art.py

구도는 디렉터가 고른 참고 그림(세로 1199×1458)을 화면 높이에 맞춰 가운데에 둔 것과 같게 잡았다
(배율 1080/1458, 왼쪽 여백 516). 남는 양옆은 액자가 걸린 벽.
층(뒤 → 앞): room → mirror_glass → [거울 속 초상화] → mirror_frame → lord → side_table → roses_left/right(흐림) → drawer(열릴 때) → 물건 → 창
"""
import json
from pathlib import Path

import numpy as np
from PIL import Image, ImageFilter
from scipy import ndimage as ndi

R = Path(__file__).resolve().parent.parent
SRC = R / 'assets/src/ui/mirror'
OUT = R / 'game/art/ui/mirror'
W, H = 1920, 1080

ROOM_CROP_Y = 150                    # 방 그림(1920×1280 으로 키운 것)에서 위를 이만큼 잘라 1080 을 남긴다
MIRROR_X, MIRROR_Y, MIRROR_H = 672, 31, 936     # 거울 틀 (참고 그림의 거울 자리)
LORD_HEAD_TOP, LORD_HEAD_CX, LORD_HEAD_W = 683, 957, 95   # 앉은 영주 뒷모습: 머리 꼭대기 y, 머리 가운데 x, 머리 폭
ROSES = {   # 앞쪽 장미(흐리게): 화면에서의 폭, 그림 아래 왼쪽/오른쪽 끝을 붙일 자리, 잘린 쪽(흐리게 사라지게)
    'roses_left': dict(w=400, anchor=('left', 470, 1100), cut='left'),
    'roses_right': dict(w=430, anchor=('right', 1450, 1100), cut='right'),
}
ROSE_BLUR = 7
ROSE_FEATHER = 90                    # 장미 그림의 잘린 가장자리를 이만큼(px) 서서히 투명하게
TABLE_H, TABLE_CX, TABLE_BOTTOM = 360, 700, 1120  # 곁탁자(누르면 서랍): 높이, 가운데 x, 아래 y (다리는 장미 뒤로)
DRAWER_H, DRAWER_Y = 1000, 40        # 서랍: 높이와 위 y. 열리면 왼쪽 벽이 DRAWER_WALL 만큼 보이는 데까지 나온다
DRAWER_WALL = 12
DRAWER_GRID = (3, 6)                 # 칸: 가로 3 × 세로 6
ITEM = 256                           # 물건 그림 한 장(정사각, 투명)

# 물건 묶음의 칸 순서 (왼쪽 위부터 줄 순서) — docs/story/characters.md "교류 화면" 표
KEEPSAKES = {
    'keepsakes_a': ['adel', 'bruno', 'karin', 'lia', 'rosetta', 'ersia', 'elli', 'bella', 'arcia'],
    'keepsakes_b': ['luna', 'selena', 'cassian', 'irene', 'neiris', 'maribel', 'tia', 'hilda'],
}
# 서랍 칸 순서 = 합류 순서 (docs/story/characters.md 합류 표)
ORDER = ['adel', 'bruno', 'karin', 'lia', 'rosetta', 'cassian', 'ersia', 'selena', 'bella', 'luna', 'maribel', 'tia',
         'elli', 'irene', 'neiris', 'hilda', 'arcia']


def trim(a, th=10, pad=0):
    ys, xs = np.where(a[..., 3] > th)
    return a[max(0, ys.min() - pad):ys.max() + 1 + pad, max(0, xs.min() - pad):xs.max() + 1 + pad]


def rgba(name):
    a = np.array(Image.open(SRC / f'{name}.png').convert('RGBA'))
    a[a[..., 3] < 6] = 0
    return a


def scale_to(a, w=None, h=None):
    im = Image.fromarray(a)
    if w is None:
        w = round(im.width * h / im.height)
    if h is None:
        h = round(im.height * w / im.width)
    return np.array(im.resize((w, h), Image.LANCZOS)), w, h


def save(a, name):
    Image.fromarray(a).save(OUT / name, optimize=True)


def grid_cells(d, cols, rows):
    """서랍 그림에서 칸(붉은 벨벳)을 찾아 칸마다 [x, y, w, h]. 금빛 칸막이가 끊는 곳으로 나눈다"""
    c = d[..., :3].astype(np.int32)
    vel = (c[..., 0] > 40) & (c[..., 0] > c[..., 1] * 2.2) & (d[..., 3] > 200)
    def runs(prof, n):
        on = prof > 0.45
        segs, start = [], None
        for i, v in enumerate(on):
            if v and start is None:
                start = i
            if not v and start is not None:
                segs.append((start, i)); start = None
        if start is not None:
            segs.append((start, len(on)))
        segs = sorted(segs, key=lambda s: s[1] - s[0], reverse=True)[:n]
        return sorted(segs)
    xs = runs(vel.mean(axis=0), cols)
    ys = runs(vel.mean(axis=1), rows)
    return [[int(x0), int(y0), int(x1 - x0), int(y1 - y0)] for (y0, y1) in ys for (x0, x1) in xs]


def main():
    OUT.mkdir(parents=True, exist_ok=True)
    for old in ('tray.png', 'tray.png.import', 'slot_empty.png', 'slot_empty.png.import'):   # 쟁반 안은 버림(서랍으로 바뀜)
        (OUT / old).unlink(missing_ok=True)
    info = {'_note': '교류 화면 「거울과 액자의 방」. 좌표는 1920×1080 화면 기준. 층 순서와 움직임은 docs/MIRROR_ROOM.md'}

    # 방 (배경)
    room = Image.open(SRC / 'room.png').convert('RGB').resize((W, round(1024 * W / 1536)), Image.LANCZOS)
    room.crop((0, ROOM_CROP_Y, W, ROOM_CROP_Y + H)).save(OUT / 'room.webp', quality=90, method=6)

    # 거울 틀 + 거울 면
    fr = trim(rgba('mirror_frame'))
    fr, fw, fh = scale_to(fr, h=MIRROR_H)
    fx, fy = MIRROR_X, MIRROR_Y
    save(fr, 'mirror_frame.png')
    lab, _ = ndi.label(fr[..., 3] < 128)
    glass = ndi.binary_dilation(lab == lab[fh // 2, fw // 2], iterations=5)   # 가운데에서 이어진 빈 곳 = 거울 면
    gy, gx = np.where(glass)
    gbox = [int(gx.min()), int(gy.min()), int(gx.max() - gx.min() + 1), int(gy.max() - gy.min() + 1)]
    tex = np.array(Image.open(SRC / 'mirror_glass.png').convert('RGB').resize((fw, fh), Image.LANCZOS))
    m = np.array(Image.fromarray((glass * 255).astype(np.uint8)).filter(ImageFilter.GaussianBlur(1.2)))
    save(np.dstack([tex, m]), 'mirror_glass.png')
    Image.fromarray(m).save(OUT / 'mirror_mask.png', optimize=True)
    info['mirror'] = {'frame': [fx, fy, fw, fh], 'glass': [fx + gbox[0], fy + gbox[1], gbox[2], gbox[3]],
                      'files': 'mirror_glass.png 와 mirror_frame.png 는 같은 자리(frame)에. mirror_mask.png = 거울 면 모양(흰색)'}

    # 앉은 영주 뒷모습 (의자 등받이가 오른쪽에 오게 좌우를 뒤집는다)
    lord = trim(rgba('lord_back')[:, ::-1].copy())
    top = np.where(lord[..., 3] > 40)[0].min()
    hair = lord[top:top + int(lord.shape[0] * 0.055)]          # 머리카락 윗부분만(아래로 가면 의자 장식이 걸린다)
    cols = np.where((hair[..., 3] > 40).any(axis=0))[0]
    head_w, head_cx = cols.max() - cols.min() + 1, (cols.min() + cols.max()) / 2
    s = LORD_HEAD_W / head_w
    lord, lw, lh = scale_to(lord, w=round(lord.shape[1] * s))
    lx, ly = round(LORD_HEAD_CX - head_cx * s), round(LORD_HEAD_TOP - top * s)
    save(lord, 'lord.png')
    info['lord'] = [lx, ly, lw, lh]

    # 곁탁자 (누르면 서랍이 열린다)
    if (SRC / 'side_table.png').exists():
        tb = trim(rgba('side_table'))
        tb, tw, th = scale_to(tb, h=TABLE_H)
        save(tb, 'side_table.png')
        info['table'] = {'rect': [TABLE_CX - tw // 2, TABLE_BOTTOM - th, tw, th],
                         'note': '이 그림의 불투명한 곳을 누르면 서랍이 열린다. 마우스를 올리면 윤곽에 금빛'}

    # 앞쪽 장미 (흐리게)
    info['roses'] = {}
    for name, cfg in ROSES.items():
        p = SRC / f'{name}.png'
        if not p.exists():
            continue
        r = trim(rgba(name))
        r, rw, rh = scale_to(r, w=cfg['w'])
        f = np.clip(np.arange(rw) / ROSE_FEATHER, 0, 1)
        f = f if cfg['cut'] == 'left' else f[::-1]
        r = r.copy()
        r[..., 3] = (r[..., 3] * (f * f * (3 - 2 * f))[None, :]).astype(np.uint8)
        im = Image.fromarray(r)
        pad = ROSE_BLUR * 3
        big = Image.new('RGBA', (rw + pad * 2, rh + pad * 2))
        big.alpha_composite(im, (pad, pad))
        big = big.filter(ImageFilter.GaussianBlur(ROSE_BLUR))
        big.save(OUT / f'{name}.png', optimize=True)
        side, ax, ay = cfg['anchor']
        x = ax - pad if side == 'left' else ax - rw - pad
        info['roses'][name] = [x, ay - rh - pad, big.width, big.height]

    # 서랍
    p = SRC / 'drawer.png'
    if p.exists():
        d = trim(rgba('drawer'))
        d, dw, dh = scale_to(d, h=DRAWER_H)
        save(d, 'drawer.png')
        cells = grid_cells(d, *DRAWER_GRID)
        info['drawer'] = {'size': [dw, dh], 'open_x': DRAWER_WALL - cells[0][0], 'closed_x': -dw, 'y': DRAWER_Y,
                          'cells': cells, 'order': ORDER,
                          'note': 'cells = 서랍 그림 안 칸 자리(서랍 그림 기준, 왼쪽 위부터 줄 순서). 칸 순서 = order(합류 순서). 인연이 아직이면 빈 칸'}
    info['ask'] = [1300, 430, 540, 210]   # 물음 창 (오른쪽 액자 벽 위)
    # 옛 쟁반 판의 코드가 서랍으로 바뀌기 전까지 멈추지 않게 남겨 두는 값(화면 밖). 서랍으로 바꾼 뒤 지운다
    info['tray'] = {'rect': [20, 1300, 0, 0], 'surface': [108, 1300, 1705, 182], 'note': '쓰지 않음(옛 쟁반). 서랍으로 바꾼 뒤 지운다'}

    # 귀족별 물건
    items = []
    (OUT / 'items').mkdir(exist_ok=True)
    for sheet, keys in KEEPSAKES.items():
        p = SRC / f'{sheet}.png'
        if not p.exists():
            continue
        em = rgba(sheet)
        h, w = em.shape[:2]
        for i, k in enumerate(keys):
            r, cc = divmod(i, 3)
            cell = em[r * h // 3:(r + 1) * h // 3, cc * w // 3:(cc + 1) * w // 3].copy()
            lab, n = ndi.label(cell[..., 3] > 0)
            if n > 1:   # 칸 가장자리에 걸친 이웃 조각은 버린다
                keep = []
                for j in range(1, n + 1):
                    yy, xx = np.where(lab == j)
                    if not (yy.min() == 0 or xx.min() == 0 or yy.max() == cell.shape[0] - 1 or xx.max() == cell.shape[1] - 1):
                        keep.append(j)
                cell[~np.isin(lab, keep)] = 0
            if cell[..., 3].max() == 0:
                continue
            cell = trim(cell)
            s = (ITEM - 16) / max(cell.shape[:2])
            img = Image.fromarray(cell).resize((max(1, round(cell.shape[1] * s)), max(1, round(cell.shape[0] * s))), Image.LANCZOS)
            sq = Image.new('RGBA', (ITEM, ITEM))
            sq.alpha_composite(img, ((ITEM - img.width) // 2, (ITEM - img.height) // 2))
            sq.save(OUT / 'items' / f'{k}.png', optimize=True)
            items.append(k)
    info['items'] = {'size': ITEM, 'keys': items, 'note': '물건 한 장 = 정사각 투명. 칸 안에 칸 크기의 0.82배로'}
    (OUT / 'mirror.json').write_text(json.dumps(info, ensure_ascii=False, indent=1), encoding='utf-8')
    print(json.dumps({k: v for k, v in info.items() if k not in ('_note', 'items')}, ensure_ascii=False))


if __name__ == '__main__':
    main()
