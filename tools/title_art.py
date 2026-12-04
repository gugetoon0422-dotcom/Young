"""타이틀 화면 (디렉터 완성본 그대로, 2026-12-05)

디렉터 재료(2000×1125, 모두 같은 원점) assets/src/ui/title/
  title_director.webp       배경 그림
  shade_layer_director.webp 오른쪽을 어둡게 하는 검정 그라데이션 층(투명도로)
  logo_layer_director.webp  로고 층(로고 + 둘레의 어두운 번짐, 제자리에 놓여 있음)
  title_target_director.webp 디렉터가 합성한 완성본(맞춰 볼 기준)
→ game/art/ui/title/title.webp (1920×1080 = 배경 + 그라데이션을 합친 것)
  game/art/ui/logo/nobleguard.png (로고 층을 로고 둘레만 잘라 낸 것, 번짐 포함)
  game/art/ui/title/title.json (자리 값), docs/img/title_screen.jpg (시안)

    python3 tools/title_art.py

메뉴는 단추를 늘어놓지 않고 로고 아래 한 줄 "< 시작 >". ← → 로 메뉴를 바꾼다(시작 · 설정 · 조작 안내 · 끝내기).
"""
import json
from pathlib import Path

import numpy as np
from PIL import Image, ImageDraw, ImageFont

R = Path(__file__).resolve().parent.parent
SRC = R / 'assets/src/ui/title'
W, H = 1920, 1080
K = W / 2000                        # 재료(2000×1125) → 화면
# 메뉴 한 줄 (완성본에서 잰 값, 재료 좌표): 글자 가운데, 화살표 가운데 거리, 글자 크기, 꺾쇠 크기
MENU_CX, MENU_CY = 1421, 731
ARROW_DX = 113
TEXT_SIZE = 54                      # 넥슨 Lv.1 고딕 Bold + 굵게(테두리 1 같은 색)
CHEV_H, CHEV_W, CHEV_T = 40, 20, 9  # 꺾쇠: 높이, 폭, 선 굵기


def chevron(d, cx, cy, left, col=(255, 255, 255)):
    s = -1 if left else 1
    tip = (cx + s * CHEV_W * K / 2, cy)
    a, b = (cx - s * CHEV_W * K / 2, cy - CHEV_H * K / 2), (cx - s * CHEV_W * K / 2, cy + CHEV_H * K / 2)
    d.line([a, tip, b], fill=col, width=round(CHEV_T * K), joint='curve')


def main():
    (R / 'game/art/ui/title').mkdir(parents=True, exist_ok=True)
    bg = Image.open(SRC / 'title_director.webp').convert('RGBA')
    bg.alpha_composite(Image.open(SRC / 'shade_layer_director.webp').convert('RGBA'))
    bg = bg.convert('RGB').resize((W, H), Image.LANCZOS)
    bg.save(R / 'game/art/ui/title/title.webp', quality=92, method=6)

    lay = np.array(Image.open(SRC / 'logo_layer_director.webp').convert('RGBA'))
    ys, xs = np.where(lay[..., 3] > 2)
    x0, y0, x1, y1 = xs.min(), ys.min(), xs.max() + 1, ys.max() + 1
    logo = Image.fromarray(lay[y0:y1, x0:x1])
    lx, ly = round(x0 * K), round(y0 * K)
    lw, lh = round((x1 - x0) * K), round((y1 - y0) * K)
    logo = logo.resize((lw, lh), Image.LANCZOS)
    logo.save(R / 'game/art/ui/logo/nobleguard.png', optimize=True)
    (R / 'game/art/ui/logo/nobleguard_shadow.png').unlink(missing_ok=True)       # 번짐이 로고 층에 들어 있어 따로 안 씀
    (R / 'game/art/ui/logo/nobleguard_shadow.png.import').unlink(missing_ok=True)

    mcx, mcy = round(MENU_CX * K), round(MENU_CY * K)
    info = {
        '_note': '타이틀 화면(디렉터 완성본). 1920×1080. 층: title.webp → nobleguard.png → 메뉴 한 줄 "< 시작 >"',
        'bg': 'art/ui/title/title.webp',
        'logo': [lx, ly, lw, lh],
        'logo_shadow': [0, 0, 0, 0],
        'menu_line': {'cx': mcx, 'cy': mcy, 'arrow_dx': round(ARROW_DX * K), 'size': round(TEXT_SIZE * K),
                      'font': '넥슨 Lv.1 고딕 Bold, 조금 굵게(같은 색 테두리 1 또는 embolden 0.6)', 'color': '#FFFFFF',
                      'chevron': {'h': round(CHEV_H * K), 'w': round(CHEV_W * K), 'thick': round(CHEV_T * K)},
                      'items': ['시작', '설정', '조작 안내', '끝내기'],
                      'note': '← → 로 메뉴를 바꾸고 Enter 로 결정. 화살표·글자를 마우스로 눌러도 됨. 아래 조작 안내 줄은 없음'},
        'menu': {'x': 1350, 'y': 2000, 'w': 470, 'h': 62, 'gap': 80}, 'hint_y': 2000,
    }
    (R / 'game/art/ui/title/title.json').write_text(json.dumps(info, ensure_ascii=False, indent=1), encoding='utf-8')

    # 시안
    im = bg.convert('RGBA')
    im.alpha_composite(logo, (lx, ly))
    d = ImageDraw.Draw(im)
    f = ImageFont.truetype(str(R / 'game/fonts/NexonLv1Gothic-Bold.otf'), info['menu_line']['size'])
    d.text((mcx, mcy), '시작', font=f, fill=(255, 255, 255), anchor='mm', stroke_width=1, stroke_fill=(255, 255, 255))
    dx = info['menu_line']['arrow_dx']
    chevron(d, mcx - dx, mcy, True)
    chevron(d, mcx + dx, mcy, False)
    im.convert('RGB').save(R / 'docs/img/title_screen.jpg', quality=90)
    t = Image.open(SRC / 'title_target_director.webp').convert('RGB').resize((W, H), Image.LANCZOS)
    diff = np.abs(np.array(im.convert('RGB')).astype(int) - np.array(t).astype(int)).max(-1)
    print('logo', info['logo'], 'menu', mcx, mcy, '완성본과 차이(평균)', round(float(diff.mean()), 2))


if __name__ == '__main__':
    main()
