"""귀족 도감 화면 시안과 나라 문장 그림 (docs/CODEX_SCREEN.md).

    python3 tools/codex_mockup.py

만드는 것
  - docs/img/codex_mockup_karin.png : 도감 화면 시안 (1920×1080). 깃발 띠(소속 나라 색 + 문장) → 캐릭터 → 이름, 오른쪽 능력치 창.
  - docs/img/nation_banners.png     : 다섯 나라 깃발 띠 시안
  - game/art/ui/nations/<나라>.png   : 나라 문장 (디렉터가 준 그림 assets/src/nations/ 을 512×512 로. 색을 입히지 않고 그대로 쓴다)
  - game/art/ui/nations.json        : 나라 이름과 띠 색(위·아래)·글자 색

나라 문장은 디렉터가 준 그림(2026-12-03)이고, 띠 색은 그 문장의 바탕색에 맞췄다.
도감 화면은 UI 라서 도트 규칙(1장)의 예외다(9번). 부드러운 가장자리를 쓴다.
"""
import math, sys
import numpy as np
from PIL import Image, ImageDraw, ImageFont, ImageFilter

import json, os
R = os.path.normpath(os.path.join(os.path.dirname(os.path.abspath(__file__)), '..')) + '/'
W, H = 1920, 1080
F = lambda n, s: ImageFont.truetype(R + 'game/fonts/' + n, s)
SERIF, BOLD, REG = 'NanumMyeongjoBold.ttf', 'NexonLv1Gothic-Bold.otf', 'NexonLv1Gothic-Regular.otf'

NATIONS = {  # 띠 색은 디렉터가 준 문장(assets/src/nations/)의 바탕색에 맞춘다
    'hartwal': dict(name='하르트발 왕국', en='HARTWAL', c1=(92, 14, 22), c2=(176, 36, 50), em=(236, 214, 170)),
    'lumiere': dict(name='루미에르 왕국', en='LUMIERE', c1=(20, 44, 104), c2=(52, 92, 176), em=(240, 214, 140)),
    'silvanen': dict(name='실바넨 왕국', en='SILVANEN', c1=(10, 44, 20), c2=(40, 100, 56), em=(236, 228, 200)),
    'kazarin': dict(name='카자린 왕국', en='KAZARIN', c1=(120, 36, 8), c2=(196, 96, 40), em=(250, 232, 196)),
    'yeti': dict(name='설인 부족 연합', en='FROST TRIBES', c1=(34, 50, 78), c2=(96, 124, 156), em=(232, 240, 250)),
}


def emblem_img(key, size):
    """디렉터가 준 나라 문장(게임용 512px)을 size 로."""
    im = Image.open(R + 'game/art/ui/nations/' + key + '.png').convert('RGBA')
    return im.resize((size, size), Image.LANCZOS)


def background():
    y = np.linspace(0, 1, H)[:, None, None]
    top, bot = np.array([234, 229, 221]), np.array([150, 138, 132])
    g = top * (1 - y ** 2.2) + bot * y ** 2.2
    img = np.broadcast_to(g, (H, W, 3)).copy()
    rng = np.random.default_rng(3)
    n = Image.fromarray((rng.random((H // 6, W // 6)) * 255).astype(np.uint8)).resize((W, H), Image.BICUBIC).filter(ImageFilter.GaussianBlur(6))
    img += (np.asarray(n, np.float32)[..., None] - 128) * 0.06
    return Image.fromarray(np.clip(img, 0, 255).astype(np.uint8)).convert('RGBA')


def frame(d):
    gold = (176, 146, 96, 255)
    d.rectangle((36, 36, W - 36, H - 36), outline=gold, width=2)
    d.rectangle((48, 48, W - 48, H - 48), outline=(176, 146, 96, 120), width=1)
    for x, y, sx, sy in ((36, 36, 1, 1), (W - 36, 36, -1, 1), (36, H - 36, 1, -1), (W - 36, H - 36, -1, -1)):
        d.line((x + sx * 6, y + sy * 70, x + sx * 6, y + sy * 6, x + sx * 70, y + sy * 6), fill=gold, width=3)


def banner(img, key, x0, x1):
    n = NATIONS[key]
    band = Image.new('RGBA', (x1 - x0, H))
    a = np.zeros((H, x1 - x0, 4), np.float32)
    t = np.linspace(0, 1, H)[:, None]
    for c in range(3):
        a[..., c] = n['c1'][c] * (1 - t) + n['c2'][c] * t
    a[..., 3] = 255 * np.clip(1.15 - t * 0.55, 0, 1)          # 아래로 갈수록 살짝 옅게 (배경으로 스며듦)
    band = Image.fromarray(a.astype(np.uint8))
    d = ImageDraw.Draw(band)
    em = n['em'] + (255,)
    w = x1 - x0
    d.line((14, 0, 14, H), fill=em[:3] + (90,), width=2)
    d.line((w - 14, 0, w - 14, H), fill=em[:3] + (90,), width=2)
    e = emblem_img(key, 150)
    band.alpha_composite(e, ((w - 150) // 2, 22))
    d.text((w // 2, 188), n['name'], font=F(SERIF, 24), fill=em, anchor='mm')
    img.alpha_composite(band, (x0, 0))


def bar(d, x, y, label, value, frac, col):
    d.text((x, y), label, font=F(BOLD, 22), fill=(230, 224, 214, 255), anchor='lm')
    bx = x + 150
    d.rounded_rectangle((bx, y - 7, bx + 330, y + 7), 7, fill=(70, 62, 72, 255))
    d.rounded_rectangle((bx, y - 7, bx + int(330 * frac), y + 7), 7, fill=col)
    d.text((bx + 350, y), value, font=F(BOLD, 22), fill=(255, 255, 255, 255), anchor='lm')


def mockup(OUT):
    img = background()
    d = ImageDraw.Draw(img)
    frame(d)
    key, nation = 'karin', 'hartwal'
    nc = NATIONS[nation]
    banner(img, nation, 575, 885)
    # 캐릭터
    ch = Image.open(R + 'game/illust/karin.webp').convert('RGBA')
    hh = 1240
    ch = ch.resize((int(ch.width * hh / ch.height), hh), Image.LANCZOS)
    shadow = Image.new('RGBA', ch.size, (40, 20, 30, 0))
    shadow.putalpha(ch.getchannel('A').point(lambda v: v * 0.35).filter(ImageFilter.GaussianBlur(18)))
    cx = 730
    top = 205
    img.alpha_composite(shadow, (cx - ch.width // 2 + 18, top + 14))
    img.alpha_composite(ch, (cx - ch.width // 2, top))
    d = ImageDraw.Draw(img)
    # 이름 (캐릭터 앞)
    name, sub = '카린 스카르델', '하르트발 제1검 · 스카르델 공작가의 장녀'
    fn = F(SERIF, 112)
    nx, ny = 300, 760
    layer = Image.new('RGBA', img.size)
    ld = ImageDraw.Draw(layer)
    ld.text((nx + 3, ny + 5), name, font=fn, fill=(50, 8, 18, 230), stroke_width=6, stroke_fill=(50, 8, 18, 230))
    img.alpha_composite(layer.filter(ImageFilter.GaussianBlur(5)))
    txt = Image.new('L', img.size, 0)
    ImageDraw.Draw(txt).text((nx, ny), name, font=fn, fill=255)
    grad = np.zeros((H, W, 4), np.uint8)
    t = np.clip((np.arange(H) - ny) / 130, 0, 1)[:, None]
    for c, (a0, a1) in enumerate(zip((255, 250, 246), nc['c2'])):
        grad[..., c] = (a0 * (1 - t * .55) + a1 * t * .55).astype(np.uint8)
    grad[..., 3] = np.asarray(txt)
    img.alpha_composite(Image.fromarray(grad))
    d = ImageDraw.Draw(img)
    d.text((nx + 6, ny + 138), sub, font=F(BOLD, 26), fill=(255, 250, 244, 255), stroke_width=3, stroke_fill=(70, 20, 30, 200))
    # 역할·무기 원형 표식
    for i, (t1, t2) in enumerate((('조종형', '역할'), ('양손 장검', '무기'))):
        bx, by = nx + 50 + i * 130, ny + 238
        d.ellipse((bx - 46, by - 46, bx + 46, by + 46), fill=(40, 24, 30, 170), outline=(214, 186, 130, 255), width=3)
        d.text((bx, by - 8), t1, font=F(BOLD, 19 if len(t1) < 4 else 16), fill=(255, 246, 230, 255), anchor='mm')
        d.text((bx, by + 18), t2, font=F(REG, 14), fill=(214, 186, 130, 255), anchor='mm')
    # 능력치 창
    px0, py0, px1, py1 = 1100, 110, 1832, 970
    panel = Image.new('RGBA', img.size)
    pd = ImageDraw.Draw(panel)
    pd.rounded_rectangle((px0, py0, px1, py1), 18, fill=(28, 22, 30, 215), outline=(214, 186, 130, 255), width=2)
    pd.rectangle((px0, py0 + 18, px0 + 8, py0 + 110), fill=nc['c2'] + (255,))
    img.alpha_composite(panel)
    d = ImageDraw.Draw(img)
    x = px0 + 48
    d.text((x, py0 + 52), '카린 스카르델', font=F(SERIF, 44), fill=(255, 248, 236, 255), anchor='lm')
    d.text((x, py0 + 98), '하르트발 왕국 · 스카르델 공작가', font=F(REG, 22), fill=(214, 186, 130, 255), anchor='lm')
    chips = ['조종형', '양손 장검', '연인 루트']
    cx0 = x
    for c in chips:
        tw = d.textlength(c, font=F(BOLD, 19)) + 28
        d.rounded_rectangle((cx0, py0 + 128, cx0 + tw, py0 + 162), 17, outline=(214, 186, 130, 255), width=2)
        d.text((cx0 + tw / 2, py0 + 145), c, font=F(BOLD, 19), fill=(255, 240, 214, 255), anchor='mm')
        cx0 += tw + 12
    d.line((x, py0 + 192, px1 - 48, py0 + 192), fill=(214, 186, 130, 120), width=1)
    d.text((x, py0 + 226), '능력치', font=F(BOLD, 26), fill=(214, 186, 130, 255), anchor='lm')
    col = nc['c2'] + (255,)
    stats = [('체력', '110', 110 / 140), ('공격력', '110', 1.1 / 1.5), ('이동 속도', '570', 570 / 700),
             ('공격 속도', '105', 1.05 / 1.3), ('사거리', '100', 1.0 / 1.4)]
    for i, (lb, v, fr) in enumerate(stats):
        bar(d, x, py0 + 276 + i * 46, lb, v, fr, col)
    d.line((x, py0 + 516, px1 - 48, py0 + 516), fill=(214, 186, 130, 120), width=1)
    d.text((x, py0 + 550), '기술', font=F(BOLD, 26), fill=(214, 186, 130, 255), anchor='lm')
    skills = [('K', '돌격', '앞으로 크게 파고드는 찌르기'), ('L', '연격', '빠르게 이어지는 여러 번의 베기'),
              ('오의', '천명일섬', '화면을 가르는 일격')]
    for i, (k, n_, ds) in enumerate(skills):
        y = py0 + 600 + i * 64
        kw = 64 if len(k) > 1 else 40
        d.rounded_rectangle((x, y - 20, x + kw, y + 20), 8, fill=nc['c1'] + (255,), outline=(214, 186, 130, 255), width=2)
        d.text((x + kw / 2, y), k, font=F(BOLD, 18), fill=(255, 246, 230, 255), anchor='mm')
        nm, _, hz = n_.partition(' ')
        d.text((x + kw + 18, y - 10), nm, font=F(BOLD, 24), fill=(255, 248, 236, 255), anchor='lm')
        if hz:
            d.text((x + kw + 26 + d.textlength(nm, font=F(BOLD, 24)), y - 10), hz, font=F(SERIF, 22), fill=(214, 186, 130, 255), anchor='lm')
        d.text((x + kw + 18, y + 16), ds, font=F(REG, 17), fill=(200, 192, 184, 255), anchor='lm')
    d.line((x, py0 + 790, px1 - 48, py0 + 790), fill=(214, 186, 130, 120), width=1)
    d.text((x, py0 + 822), '교대 효과', font=F(BOLD, 22), fill=(214, 186, 130, 255), anchor='lm')
    d.text((x + 130, py0 + 822), '교대 대기 -15%', font=F(BOLD, 22), fill=(255, 248, 236, 255), anchor='lm')
    # 아래 안내
    d.text((W - 60, H - 64), '◀ 이전    다음 ▶', font=F(BOLD, 22), fill=(60, 44, 44, 255), anchor='rm')
    d.text((60, 70), '귀족 도감', font=F(SERIF, 34), fill=(90, 60, 50, 255), anchor='lm')
    img.convert('RGB').save(OUT)


def banners(OUT):
    # 나라 깃발 띠 시안 모음
    strip = Image.new('RGBA', (5 * 260 + 6 * 24, 420), (234, 229, 221, 255))
    for i, k in enumerate(NATIONS):
        b = Image.new('RGBA', (260, 420), (0, 0, 0, 0))
        n = NATIONS[k]
        a = np.zeros((420, 260, 4), np.uint8)
        t = np.linspace(0, 1, 420)[:, None]
        for c in range(3):
            a[..., c] = (n['c1'][c] * (1 - t) + n['c2'][c] * t).astype(np.uint8)
        a[..., 3] = 255
        b = Image.fromarray(a)
        bd = ImageDraw.Draw(b)
        b.alpha_composite(emblem_img(k, 200), (30, 40))
        bd.text((130, 270), n['name'], font=F(SERIF, 26), fill=n['em'] + (255,), anchor='mm')
        bd.text((130, 304), n['en'], font=F(BOLD, 15), fill=n['em'] + (190,), anchor='mm')
        strip.alpha_composite(b, (24 + i * 284, 0))
    strip.convert('RGB').save(OUT)


def export_emblems():
    """assets/src/nations/<나라>.webp (디렉터 원본) → game/art/ui/nations/<나라>.png (512×512).
    원본은 거의 불투명한 곳도 알파가 250 안팎이라, 240 이상은 255 로 올려 문장이 비쳐 보이지 않게 한다."""
    out = R + 'game/art/ui/nations/'
    os.makedirs(out, exist_ok=True)
    hexc = lambda c: '%02x%02x%02x' % c
    for k in NATIONS:
        im = Image.open(R + 'assets/src/nations/' + k + '.webp').convert('RGBA')
        a = np.asarray(im).copy()
        a[..., 3] = np.where(a[..., 3] >= 240, 255, a[..., 3])
        a[a[..., 3] == 0] = 0
        Image.fromarray(a).resize((512, 512), Image.LANCZOS).save(out + k + '.png')
    meta = {k: {'name': n['name'], 'en': n['en'], 'top': hexc(n['c1']), 'bottom': hexc(n['c2']), 'emblem': hexc(n['em'])}
            for k, n in NATIONS.items()}
    meta['_note'] = ('도감 화면의 깃발 띠 색(위→아래)과 글자 색(emblem). 문장 그림은 nations/<나라>.png 로, 색이 다 들어 있으니 '
                     '색을 입히지 말고 그대로 그린다. tools/codex_mockup.py 로 만든다.')
    json.dump(meta, open(R + 'game/art/ui/nations.json', 'w', encoding='utf-8'), ensure_ascii=False, indent=1)


if __name__ == '__main__':
    export_emblems()
    mockup(R + 'docs/img/codex_mockup_karin.png')
    banners(R + 'docs/img/nation_banners.png')
    print('docs/img/codex_mockup_karin.png, docs/img/nation_banners.png, game/art/ui/nations/*.png, game/art/ui/nations.json')
