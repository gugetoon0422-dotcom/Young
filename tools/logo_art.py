"""게임 로고 「Nobleguard」 다듬기와 타이틀 화면 시안

Codex 원본 assets/src/ui/logo/logo_<a|b|c>.png (투명, 1536×1024)
→ game/art/ui/logo/logo_<a|b|c>.png (여백을 잘라 낸 원본 크기), docs/img/title_logo_options.jpg (세 안을 타이틀 화면에 얹은 시안)

    python3 tools/logo_art.py

시안 배경 assets/src/ui/logo/title_screen_clean.png = 지금 타이틀 화면에서 옛 제목 글자만 빼고 찍은 것.
타이틀 화면에서의 자리: 가운데 x 960, 가운데 y LOGO_CY, 폭은 LOGO_W 를 넘지 않고 높이는 LOGO_H 를 넘지 않게.
"""
from pathlib import Path

import numpy as np
from PIL import Image, ImageDraw, ImageFont

R = Path(__file__).resolve().parent.parent
SRC = R / 'assets/src/ui/logo'
OUT = R / 'game/art/ui/logo'
LOGO_CY, LOGO_W, LOGO_H = 190, 980, 330
NAMES = {'a': 'A 금빛 대문자 + 방패', 'b': 'B 필기체 + 장미', 'c': 'C 왕관·날개 문장'}


def trim(a, th=8, pad=6):
    a[a[..., 3] < 4] = 0
    ys, xs = np.where(a[..., 3] > th)
    return a[max(0, ys.min() - pad):ys.max() + 1 + pad, max(0, xs.min() - pad):xs.max() + 1 + pad]


def place(bg, logo):
    s = min(LOGO_W / logo.width, LOGO_H / logo.height)
    lg = logo.resize((round(logo.width * s), round(logo.height * s)), Image.LANCZOS)
    bg.alpha_composite(lg, (960 - lg.width // 2, LOGO_CY - lg.height // 2))
    return bg


def main():
    OUT.mkdir(parents=True, exist_ok=True)
    base = Image.open(SRC / 'title_screen_clean.png').convert('RGBA')
    font = ImageFont.truetype(str(R / 'game/fonts/NexonLv1Gothic-Bold.otf'), 40)
    shots = []
    for k in 'abc':
        p = SRC / f'logo_{k}.png'
        if not p.exists():
            continue
        lg = Image.fromarray(trim(np.array(Image.open(p).convert('RGBA'))))
        lg.save(OUT / f'logo_{k}.png', optimize=True)
        im = place(base.copy(), lg)
        d = ImageDraw.Draw(im)
        d.text((40, 1030), NAMES[k], font=font, fill=(255, 255, 255), stroke_width=3, stroke_fill=(0, 0, 0), anchor='ls')
        shots.append(im.convert('RGB').resize((960, 540), Image.LANCZOS))
        print(k, lg.size)
    sheet = Image.new('RGB', (960 * 2, 540 * 2), (12, 10, 12))
    for i, s in enumerate(shots):
        sheet.paste(s, ((i % 2) * 960, (i // 2) * 540))
    sheet.save(R / 'docs/img/title_logo_options.jpg', quality=88)


if __name__ == '__main__':
    main()
