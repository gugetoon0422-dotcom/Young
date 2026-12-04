"""가호 카드 그림 다듬기 (docs/CARDS.md "그림")

Codex 원본 assets/src/ui/cards/frame.png · emblems.png(3×3 문양 묶음)
→ game/art/ui/cards/frame.png (660×1200, 화면 330×600 의 2배), <키>.png 9장 (440×440, 화면 220×220 의 2배)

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
    print('frame 660x1200, emblems', len(KEYS))


if __name__ == '__main__':
    main()
