"""교류 화면 「거울과 액자의 방」 그림 다듬기 (docs/MIRROR_ROOM.md)

Codex 원본 assets/src/ui/mirror/ (room, mirror_frame, mirror_glass, lord_seated, tray, slot_empty, keepsakes_a/b)
→ game/art/ui/mirror/ 화면 크기(1920×1080 기준) 그림과 자리 값 mirror.json

    python3 tools/mirror_art.py

층(뒤 → 앞): room → mirror_glass(거울 면) → [초상화가 떠오르는 연출] → mirror_frame → lord → tray → slot_empty / items/<키>.png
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

ROOM_CROP_Y = 150          # 방 그림(1920×1280 으로 키운 것)에서 위를 이만큼 잘라 1080 을 남긴다
MIRROR_TOP, MIRROR_H = 34, 880      # 거울 틀: 위 y, 높이 (가운데 x = 960)
LORD_H, LORD_CX, LORD_BOTTOM = 610, 500, 950    # 앉은 영주(의자 포함): 높이, 가운데 x, 아래 y (발끝이 쟁반 뒤로 조금 들어감)
TRAY_W, TRAY_BOTTOM = 1880, 1178    # 쟁반: 폭, 아래 y (앞면이 화면 아래로 나가서 가장 가까이 있는 느낌)
ITEM = 256                 # 물건 그림 한 장(정사각, 투명). 화면에서는 쟁반 윗면 높이에 맞춰 줄여 쓴다

# 물건 묶음의 칸 순서 (왼쪽 위부터 줄 순서) — docs/story/characters.md "교류 화면" 표
KEEPSAKES = {
    'keepsakes_a': ['adel', 'bruno', 'karin', 'lia', 'rosetta', 'ersia', 'elli', 'bella', 'arcia'],
    'keepsakes_b': ['luna', 'selena', 'cassian', 'irene', 'neiris', 'maribel', 'tia', 'hilda'],
}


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


def main():
    OUT.mkdir(parents=True, exist_ok=True)
    info = {'_note': '교류 화면 「거울과 액자의 방」. 좌표는 1920×1080 화면 기준. 층 순서와 연출은 docs/MIRROR_ROOM.md'}

    # 방 (배경)
    room = Image.open(SRC / 'room.png').convert('RGB').resize((W, round(1024 * W / 1536)), Image.LANCZOS)
    room.crop((0, ROOM_CROP_Y, W, ROOM_CROP_Y + H)).save(OUT / 'room.webp', quality=90, method=6)

    # 거울 틀 + 거울 면
    fr = trim(rgba('mirror_frame'))
    fr, fw, fh = scale_to(fr, h=MIRROR_H)
    fx, fy = W // 2 - fw // 2, MIRROR_TOP
    Image.fromarray(fr).save(OUT / 'mirror_frame.png', optimize=True)
    open_ = fr[..., 3] < 128
    lab, _ = ndi.label(open_)
    glass = lab == lab[fh // 2, fw // 2]                      # 가운데에서 이어진 빈 곳 = 거울 면
    glass = ndi.binary_dilation(glass, iterations=5)           # 틀 밑으로 조금 들어가게
    gy, gx = np.where(glass)
    gbox = [int(gx.min()), int(gy.min()), int(gx.max() - gx.min() + 1), int(gy.max() - gy.min() + 1)]
    tex = np.array(Image.open(SRC / 'mirror_glass.png').convert('RGB').resize((fw, fh), Image.LANCZOS))
    m = np.array(Image.fromarray((glass * 255).astype(np.uint8)).filter(ImageFilter.GaussianBlur(1.2)))
    Image.fromarray(np.dstack([tex, m])).save(OUT / 'mirror_glass.png', optimize=True)
    Image.fromarray(m).save(OUT / 'mirror_mask.png', optimize=True)   # 초상화를 거울 면 모양으로 자를 때
    info['mirror'] = {'frame': [fx, fy, fw, fh], 'glass': [fx + gbox[0], fy + gbox[1], gbox[2], gbox[3]],
                      'files': '거울 면 mirror_glass.png 와 틀 mirror_frame.png 는 같은 자리(frame)에 그린다. mirror_mask.png = 거울 면 모양(흰색)'}

    # 앉은 영주
    lord = trim(rgba('lord_seated'))
    lord, lw, lh = scale_to(lord, h=LORD_H)
    Image.fromarray(lord).save(OUT / 'lord.png', optimize=True)
    info['lord'] = [LORD_CX - lw // 2, LORD_BOTTOM - lh, lw, lh]

    # 쟁반(가장 앞)
    tray = trim(rgba('tray'))
    tray, tw, th = scale_to(tray, w=TRAY_W)
    Image.fromarray(tray).save(OUT / 'tray.png', optimize=True)
    tx, ty = W // 2 - tw // 2, TRAY_BOTTOM - th
    # 윗면(벨벳): 붉은 천이 보이는 곳
    c = tray[..., :3].astype(np.int32)
    vel = (c[..., 0] > 40) & (c[..., 0] > c[..., 1] * 2.6) & (tray[..., 3] > 200)   # 짙은 붉은 천(갈색 나무는 빼고)
    cols = np.where(vel[:, :].mean(axis=0) > 0.25)[0]          # 붉은 천이 넉넉히 보이는 세로줄·가로줄
    rows = np.where(vel[:, tw // 4:tw * 3 // 4].mean(axis=1) > 0.6)[0]
    surf = [tx + int(cols.min()), ty + int(rows.min()), int(cols.max() - cols.min() + 1), int(rows.max() - rows.min() + 1)]
    info['tray'] = {'rect': [tx, ty, tw, th], 'surface': surf,
                    'slots': '물건 자리는 surface 안에 가로로 고르게(한 번에 9자리). 물건 크기 = min(자리 폭, surface 높이) × 0.86, 자리 가운데 y = surface 가운데 + 4'}

    # 빈 자리
    sl = trim(rgba('slot_empty'))
    s = ITEM * 0.8 / max(sl.shape[:2])
    sl, _, _ = scale_to(sl, w=round(sl.shape[1] * s), h=round(sl.shape[0] * s))
    sq = Image.new('RGBA', (ITEM, ITEM))
    sq.alpha_composite(Image.fromarray(sl), ((ITEM - sl.shape[1]) // 2, (ITEM - sl.shape[0]) // 2))
    sq.save(OUT / 'slot_empty.png', optimize=True)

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
    info['items'] = {'size': ITEM, 'keys': items, 'note': '물건 한 장 = 정사각 투명. 고르면 테두리(그림의 윤곽을 키운 금빛)와 이름표'}
    (OUT / 'mirror.json').write_text(json.dumps(info, ensure_ascii=False, indent=1), encoding='utf-8')
    print(json.dumps({k: v for k, v in info.items() if k != '_note'}, ensure_ascii=False))


if __name__ == '__main__':
    main()
