"""가호 카드 그림 다듬기 (docs/CARDS.md "그림")

Codex 원본 assets/src/ui/cards/frame.png · emblems.png(3×3 문양 묶음) · beam.png · glow.png · flare.png
→ game/art/ui/cards/frame.png (660×1200, 화면 330×600 의 2배), <키>.png 9장 (440×440, 화면 220×220 의 2배),
  <키>_glow.png 9장 (560×560, 화면 280×280: 문양 선을 따라 번지는 빛, 검은 바탕),
  빛 그림 beam.png (512×1536) · glow.png (1024×1024) · flare.png (256×256) — 검은 바탕, 더하기 섞기용

    python3 tools/card_art.py
"""
from pathlib import Path

import numpy as np
from PIL import Image
from scipy import ndimage as ndi

R = Path(__file__).resolve().parent.parent
SRC = R / 'assets/src/ui/cards'
OUT = R / 'game/art/ui/cards'
KEYS = ['atk', 'cd', 'ult', 'speed', 'guard', 'regen', 'tag', 'heal', 'gate']   # 묶음의 왼쪽 위부터 줄 순서


def trim(a, th=12):
    ys, xs = np.where(a[..., 3] > th)
    return a[ys.min():ys.max() + 1, xs.min():xs.max() + 1]


def fade_edges(a, side=0.0, top=0.0, bottom=0.0, radial=0.0):
    """빛 그림 가장자리를 확실히 검게: 더하기 섞기라 남은 회색 테두리가 사각형으로 보이지 않게"""
    h, w = a.shape[:2]
    k = np.ones((h, w), np.float32)
    sm = lambda x: np.clip(x, 0, 1) ** 2 * (3 - 2 * np.clip(x, 0, 1))
    if side:
        x = np.minimum(np.arange(w), w - 1 - np.arange(w)) / (w * side)
        k *= sm(x)[None, :]
    if top:
        k *= sm(np.arange(h) / (h * top))[:, None]
    if bottom:
        k *= sm((h - 1 - np.arange(h)) / (h * bottom))[:, None]
    if radial:
        yy, xx = np.mgrid[0:h, 0:w]
        d = np.hypot((xx - (w - 1) / 2) / (w / 2), (yy - (h - 1) / 2) / (h / 2))
        k *= sm((1 - d) / radial)
    return a * k[..., None]


def black_level(a):
    """바탕의 아주 옅은 회색(압축 잡티)을 0 으로 내린다"""
    floor = np.percentile(a.max(axis=2), 8)
    return np.clip((a - floor) * 255 / max(1, 255 - floor), 0, 255)


def lights():
    """빛 그림 3장 (docs/CARDS.md "빛")"""
    out = {}
    p = SRC / 'beam.png'
    if p.exists():
        a = black_level(np.array(Image.open(p).convert('RGB')).astype(np.float32))
        cols = a.mean(axis=(0, 2))
        cx = int(np.average(np.arange(a.shape[1]), weights=cols + 1e-3))   # 빛기둥의 가운데
        half = a.shape[1] // 4
        cx = min(max(cx, half), a.shape[1] - half)
        a = a[:, cx - half:cx + half]
        a = np.array(Image.fromarray(a.astype(np.uint8)).resize((512, 1536), Image.LANCZOS)).astype(np.float32)
        out['beam'] = fade_edges(a, side=0.12, bottom=0.12)
    p = SRC / 'glow.png'
    if p.exists():
        a = black_level(np.array(Image.open(p).convert('RGB')).astype(np.float32))
        ys, xs = np.where(a.max(axis=2) > 10)                               # 빛이 있는 곳에 맞춰 잘라 화면에서 작아지지 않게
        cy, cx = (ys.min() + ys.max()) / 2, (xs.min() + xs.max()) / 2
        r = max(ys.max() - ys.min(), xs.max() - xs.min()) / 2 * 1.08
        a = np.array(Image.fromarray(a.astype(np.uint8)).crop((int(cx - r), int(cy - r), int(cx + r), int(cy + r)))
                     .resize((1024, 1024), Image.LANCZOS)).astype(np.float32)
        # 구름 결만 있으면 회색 연기처럼 보여서, 살짝 흐리게 한 구름 + 부드러운 빛 덩어리를 섞어 빛으로 읽히게 한다
        a = ndi.gaussian_filter(a, (4, 4, 0))
        yy, xx = np.mgrid[0:1024, 0:1024]
        core = np.exp(-(((xx - 511.5) ** 2 + (yy - 511.5) ** 2) / (2 * 230.0 ** 2)))[..., None] * np.array([235, 240, 248])
        a = a * 0.7 + core * 0.55
        a = a * (255 / max(1.0, np.percentile(a.max(axis=2), 99.7)))
        out['glow'] = fade_edges(a, radial=0.18)
    p = SRC / 'flare.png'
    if p.exists():
        a = black_level(np.array(Image.open(p).convert('RGB')).astype(np.float32))
        m = a.max(axis=2) > 6
        ys, xs = np.where(m)
        cy, cx = np.unravel_index(np.argmax(a.sum(axis=2)), m.shape)          # 가장 밝은 점 = 가운데
        r = max(cy - ys.min(), ys.max() - cy, cx - xs.min(), xs.max() - cx) + 4
        r = min(r, cy, cx, a.shape[0] - 1 - cy, a.shape[1] - 1 - cx)
        a = a[cy - r:cy + r, cx - r:cx + r]
        a = np.array(Image.fromarray(a.astype(np.uint8)).resize((256, 256), Image.LANCZOS)).astype(np.float32)
        out['flare'] = fade_edges(a, radial=0.12)
    for k, a in out.items():
        Image.fromarray(np.clip(a, 0, 255).astype(np.uint8)).save(OUT / f'{k}.png', optimize=True)
        print(k, a.shape[1], 'x', a.shape[0])


def emblem_glow(em):
    """문양 빛(<키>_glow.png): 문양의 선을 따라 은은하게 번지는 빛. 560×560 = 화면 280×280,
    가운데가 문양(440 → 화면 220)과 같다. 빛 층(더하기 섞기)에 문양 위로 그린다.
    디렉터(2026-12-04): "빛이 너무 세다, 문양의 모양 라인에 맞춰 은은하게" → 큰 빛 덩어리 대신
    문양 윤곽 바로 바깥에 붙은 가는 빛(넓은 번짐은 아주 옅게) + 가장 밝은 부분의 작은 반짝임.
    문양 몸 위는 거의 비워 두어 채운 면이 하얗게 뜨지 않는다."""
    al = np.zeros((560, 560), np.float32)
    hi = np.zeros((560, 560), np.float32)
    al[60:500, 60:500] = em[..., 3] / 255
    lum = em[..., :3].astype(np.float32).mean(axis=2) / 255
    hi[60:500, 60:500] = (lum * em[..., 3] / 255) ** 3                # 가장 밝은 부분만
    rim = ndi.gaussian_filter(al, 3) * 0.75 + ndi.gaussian_filter(al, 9) * 0.45 + ndi.gaussian_filter(al, 20) * 0.12
    rim = rim * (1 - 0.85 * ndi.gaussian_filter(al, 1.2))             # 문양 몸 위는 비우고 윤곽 바깥에 빛
    g = rim / max(1e-6, np.percentile(rim, 99.7)) + ndi.gaussian_filter(hi, 1.5) * 0.35
    g = np.clip(g, 0, 1)
    rgb = (g[..., None] * np.array([236, 241, 248]))
    return Image.fromarray(np.clip(fade_edges(rgb, radial=0.1), 0, 255).astype(np.uint8))


def main():
    OUT.mkdir(parents=True, exist_ok=True)
    fr = np.array(Image.open(SRC / 'frame.png').convert('RGBA'))
    fr[fr[..., 3] < 8] = 0
    Image.fromarray(trim(fr)).resize((660, 1200), Image.LANCZOS).save(OUT / 'frame.png', optimize=True)
    em = np.array(Image.open(SRC / 'emblems.png').convert('RGBA'))
    em[em[..., 3] < 8] = 0
    h, w = em.shape[:2]
    for i, k in enumerate(KEYS):
        r, c = divmod(i, 3)
        cell = em[r * h // 3:(r + 1) * h // 3, c * w // 3:(c + 1) * w // 3].copy()
        lab, n = ndi.label(cell[..., 3] > 0)
        if n > 1:   # 칸 가장자리에 걸친 이웃 문양 조각은 버린다(작은 별·물방울 같은 제 조각은 남긴다)
            cy, cx = cell.shape[0] / 2, cell.shape[1] / 2
            keep = []
            for j in range(1, n + 1):
                yy, xx = np.where(lab == j)
                edge = yy.min() == 0 or xx.min() == 0 or yy.max() == cell.shape[0] - 1 or xx.max() == cell.shape[1] - 1
                if not edge:
                    keep.append(j)
            cell[~np.isin(lab, keep)] = 0
        cell = trim(cell)
        s = 400 / max(cell.shape[:2])   # 440 칸에 여백 20
        img = Image.fromarray(cell).resize((max(1, round(cell.shape[1] * s)), max(1, round(cell.shape[0] * s))), Image.LANCZOS)
        sq = Image.new('RGBA', (440, 440))
        sq.alpha_composite(img, ((440 - img.width) // 2, (440 - img.height) // 2))
        sq.save(OUT / f'{k}.png', optimize=True)
        emblem_glow(np.array(sq)).save(OUT / f'{k}_glow.png', optimize=True)
    print('frame 660x1200, emblems', len(KEYS))
    lights()


if __name__ == '__main__':
    main()
