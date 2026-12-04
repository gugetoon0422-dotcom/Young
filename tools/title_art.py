"""타이틀 화면 (디렉터 그림 2026-12-04)

디렉터 원본 assets/src/ui/title/title_director.webp (2000×1125) · assets/src/ui/logo/nobleguard_director.png (투명)
→ game/art/ui/title/title.webp (1920×1080 배경)
  game/art/ui/logo/nobleguard.png (로고 그대로, 여백만 자름)
  game/art/ui/logo/nobleguard_shadow.png (로고 뒤에 까는 부드러운 그림자: 밝은 하늘·구름 위에서 흰 로고가 읽히게)
  game/art/ui/title/title.json (자리 값), docs/img/title_screen.jpg (시안)

    python3 tools/title_art.py
"""
import json
from pathlib import Path

import numpy as np
from PIL import Image, ImageDraw, ImageFilter, ImageFont

R = Path(__file__).resolve().parent.parent
W, H = 1920, 1080
LOGO_CX, LOGO_CY, LOGO_W = 1190, 165, 900       # 로고: 가운데 x, y, 폭 (영주가 뻗은 손 위 하늘)
SHADOW = dict(blur=18, grow=10, color=(16, 22, 48), alpha=0.55)   # 로고 그림자: 흐림, 넓힘, 색(짙은 남색), 진하기
MENU = dict(x=1350, y=640, w=470, h=62, gap=80)  # 메뉴 단추: 오른쪽 아래 구름 위 (가운데의 도시를 가리지 않게)
HINT_Y = 1050


def main():
    (R / 'game/art/ui/title').mkdir(parents=True, exist_ok=True)
    (R / 'game/art/ui/logo').mkdir(parents=True, exist_ok=True)
    bg = Image.open(R / 'assets/src/ui/title/title_director.webp').convert('RGB').resize((W, H), Image.LANCZOS)
    bg.save(R / 'game/art/ui/title/title.webp', quality=92, method=6)

    a = np.array(Image.open(R / 'assets/src/ui/logo/nobleguard_director.png').convert('RGBA'))
    a[a[..., 3] < 4] = 0
    ys, xs = np.where(a[..., 3] > 8)
    logo = Image.fromarray(a).crop((xs.min() - 4, ys.min() - 4, xs.max() + 5, ys.max() + 5))
    logo.save(R / 'game/art/ui/logo/nobleguard.png', optimize=True)

    # 그림자: 로고 모양을 넓히고 흐린 짙은 남색. 로고보다 사방으로 pad 만큼 크다
    pad = SHADOW['blur'] * 3 + SHADOW['grow']
    m = Image.new('L', (logo.width + pad * 2, logo.height + pad * 2))
    m.paste(logo.getchannel('A'), (pad, pad))
    m = m.filter(ImageFilter.MaxFilter(SHADOW['grow'] * 2 + 1)).filter(ImageFilter.GaussianBlur(SHADOW['blur']))
    sh = Image.new('RGBA', m.size, SHADOW['color'] + (0,))
    sh.putalpha(m.point(lambda v: int(v * SHADOW['alpha'])))
    sh.save(R / 'game/art/ui/logo/nobleguard_shadow.png', optimize=True)

    s = LOGO_W / logo.width
    lw, lh = LOGO_W, round(logo.height * s)
    lx, ly = LOGO_CX - lw // 2, LOGO_CY - lh // 2
    spad = round(pad * s)
    info = {
        '_note': '타이틀 화면. 좌표는 1920×1080. 층: title.webp → nobleguard_shadow.png → nobleguard.png → 메뉴 단추 → 안내',
        'bg': 'art/ui/title/title.webp',
        'logo': [lx, ly, lw, lh],
        'logo_shadow': [lx - spad, ly - spad, lw + spad * 2, lh + spad * 2],
        'menu': MENU, 'hint_y': HINT_Y,
    }
    (R / 'game/art/ui/title/title.json').write_text(json.dumps(info, ensure_ascii=False, indent=1), encoding='utf-8')

    # 시안
    im = bg.convert('RGBA')
    im.alpha_composite(sh.resize((lw + spad * 2, lh + spad * 2), Image.LANCZOS), (lx - spad, ly - spad))
    im.alpha_composite(logo.resize((lw, lh), Image.LANCZOS), (lx, ly))
    kit = json.loads((R / 'game/art/ui/kit/kit.json').read_text(encoding='utf-8'))
    font = ImageFont.truetype(str(R / 'game/fonts/DNFForgedBlade-Medium.otf'), 32)
    gothic = ImageFont.truetype(str(R / 'game/fonts/NexonLv1Gothic-Bold.otf'), 24)
    d = ImageDraw.Draw(im)
    for i, label in enumerate(['시작', '설정', '조작 안내', '끝내기']):
        on = i == 0
        name = 'button_hover' if on else 'button'
        info_b = kit.get(name)
        x, y, w, h = MENU['x'] - (12 if on else 0), MENU['y'] + i * MENU['gap'], MENU['w'] + (24 if on else 0), MENU['h']
        if info_b:
            src = Image.open(R / 'game/art/ui/kit' / info_b['file']).convert('RGBA')
            l, t, r, b = info_b['margin']
            out = Image.new('RGBA', (w, h))
            sh_ = src.height
            piece = lambda box, size: src.crop(box).resize(size, Image.LANCZOS)
            hh = h
            out.alpha_composite(piece((0, 0, l, sh_), (l * hh // sh_, hh)), (0, 0))
            out.alpha_composite(piece((src.width - r, 0, src.width, sh_), (r * hh // sh_, hh)), (w - r * hh // sh_, 0))
            out.alpha_composite(piece((l, 0, src.width - r, sh_), (w - (l + r) * hh // sh_, hh)), (l * hh // sh_, 0))
            im.alpha_composite(out, (x, y))
        d.text((x + w // 2, y + h // 2), label, font=font, fill=(246, 226, 166) if on else (244, 234, 214), anchor='mm')
    d.text((MENU['x'] + MENU['w'] // 2, HINT_Y), '↑ ↓  선택      Enter  결정', font=gothic, fill=(255, 255, 255), anchor='ms',
           stroke_width=3, stroke_fill=(20, 24, 40))
    im.convert('RGB').save(R / 'docs/img/title_screen.jpg', quality=88)
    print(json.dumps({k: v for k, v in info.items() if k != '_note'}, ensure_ascii=False))


if __name__ == '__main__':
    main()
