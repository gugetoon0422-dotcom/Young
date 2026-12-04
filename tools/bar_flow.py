"""체력바 안의 흐르는 무늬 다듬기

Codex 원본 assets/src/ui/flow/flow_<색>.png (가로로 흐르는 무늬, 3:1) · head_glow.png
→ game/art/ui/kit/flow_<색>.png (2048×72, 가로로 이어 붙여도 이음매가 없음) · bar_head.png (128×128, 투명)

    python3 tools/bar_flow.py

이음매 없애기: 그림을 가로 절반만큼 밀어 놓은 것과 섞는다. 양 끝은 민 그림(원래 가운데라 이어져 있음),
가운데는 원래 그림이 되도록 부드럽게 섞어서, 왼쪽 끝과 오른쪽 끝이 서로 이어진다.

쓰는 법: 게이지 안쪽 높이에 맞춰 **가로세로 비율 그대로** 줄여 가로로 반복한다
(안쪽 높이 18px 이면 한 번 반복이 512px). 원본의 물결을 세로로 납작하게 눌러 두었기 때문에
가는 비단 결이 가로로 흐르는 느낌이 된다.
"""
from pathlib import Path

import numpy as np
from PIL import Image

R = Path(__file__).resolve().parent.parent
SRC = R / 'assets/src/ui/flow'
OUT = R / 'game/art/ui/kit'
TW, TH = 2048, 72


def seamless(a):
    w = a.shape[1]
    b = np.roll(a, w // 2, axis=1)
    x = np.abs(np.arange(w) - (w - 1) / 2) / ((w - 1) / 2)     # 가운데 0, 양 끝 1
    k = x * x * (3 - 2 * x)                                       # 부드럽게
    k = k[None, :, None]
    return a * (1 - k) + b * k


def main():
    for f in sorted(SRC.glob('flow_*.png')):
        im = Image.open(f).convert('RGB')
        im = im.resize((TW, round(im.height * TW / im.width)), Image.LANCZOS)
        bh = int(im.height * 0.75)                                    # 위아래 끝을 조금 버린 가운데 띠
        top = (im.height - bh) // 2
        band = np.array(im.crop((0, top, TW, top + bh))).astype(np.float32)
        band = np.array(Image.fromarray(band.astype(np.uint8)).resize((TW, TH), Image.LANCZOS)).astype(np.float32)
        out = seamless(band)
        Image.fromarray(np.clip(out, 0, 255).astype(np.uint8)).save(OUT / f.name, optimize=True)
        print(f.name, (TW, TH))
    hg = SRC / 'head_glow.png'
    if hg.exists():
        a = np.array(Image.open(hg).convert('RGBA'))
        a[a[..., 3] < 6] = 0
        ys, xs = np.where(a[..., 3] > 0)
        cy, cx = (ys.min() + ys.max()) / 2, (xs.min() + xs.max()) / 2
        r = max(cy - ys.min(), ys.max() - cy, cx - xs.min(), xs.max() - cx)
        crop = Image.fromarray(a).crop((int(cx - r), int(cy - r), int(cx + r), int(cy + r))).resize((128, 128), Image.LANCZOS)
        crop.save(OUT / 'bar_head.png', optimize=True)
        print('bar_head.png', (128, 128))


if __name__ == '__main__':
    main()
