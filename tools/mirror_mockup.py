"""교류 화면 「거울과 액자의 방」 시안

    python3 tools/mirror_mockup.py
→ docs/img/mirror_idle.jpg (처음), docs/img/mirror_drawer.jpg (서랍을 열고 물건을 고른 뒤),
  docs/img/mirror_flow.webp (서랍함 → 서랍이 열림 → 물건 고름 → 거울이 일렁이며 초상화 → 물음 창)
그림·자리 값은 game/art/ui/mirror/ (tools/mirror_art.py). 움직임 값은 docs/MIRROR_ROOM.md 와 같다.
"""
import json
from pathlib import Path

import numpy as np
from PIL import Image, ImageDraw, ImageFilter, ImageFont
from scipy import ndimage as ndi

R = Path(__file__).resolve().parent.parent
M = R / 'game/art/ui/mirror'
K = R / 'game/art/ui/kit'
J = json.loads((M / 'mirror.json').read_text(encoding='utf-8'))
KIT = json.loads((K / 'kit.json').read_text(encoding='utf-8'))
DNF = lambda n: ImageFont.truetype(str(R / 'game/fonts/DNFForgedBlade-Medium.otf'), n)
GOTB = lambda n: ImageFont.truetype(str(R / 'game/fonts/NexonLv1Gothic-Bold.otf'), n)
MYUNG = lambda n: ImageFont.truetype(str(R / 'game/fonts/NanumMyeongjoBold.ttf'), n)
IVORY, GOLD, GOLD_HI, INK = (244, 234, 214), (216, 192, 140), (246, 226, 166), (30, 6, 10)

BONDED = {'adel', 'bruno', 'karin', 'lia', 'rosetta'}     # 시안: 인연이 닿은 귀족
NAMES = {'adel': '로웬 아델린', 'bruno': '브루노', 'karin': '카린', 'lia': '리아', 'rosetta': '로제타'}
LIFT = 8                   # 고른 물건이 떠오르는 높이(px)
PORTRAIT_ALPHA = 0.88      # 거울 속 초상화의 진하기
DRAWER_TIME = 0.35         # 서랍이 열리는/닫히는 시간(초), 처음 빠르고 끝에 느리게
ASK = J.get('ask', [1300, 430, 540, 210])   # 물음 창
# 위쪽 구석 그림자: (가운데 x, 가운데 y, 가로 반지름, 세로 반지름, 가운데 진하기). 제목(왼쪽)·안내(오른쪽) 뒤
CORNER_SHADE = [(150, 40, 470, 170, 0.72), (1720, 30, 560, 140, 0.62)]
_img = {}


def img(name):
    if name not in _img:
        _img[name] = Image.open(M / name).convert('RGBA')
    return _img[name]


def nine_x(name, w):
    info = KIT[name]
    im = Image.open(K / info['file']).convert('RGBA')
    l, _, r, _ = info['margin']
    out = Image.new('RGBA', (w, im.height))
    out.alpha_composite(im.crop((0, 0, l, im.height)), (0, 0))
    out.alpha_composite(im.crop((l, 0, im.width - r, im.height)).resize((w - l - r, im.height)), (l, 0))
    out.alpha_composite(im.crop((im.width - r, 0, im.width, im.height)), (w - r, 0))
    return out


def outline(item, px=4, col=GOLD_HI, glow=0.55):
    """윤곽을 키운 금빛 테두리 + 바깥으로 부드러운 빛. (그림, 바깥 여백) 을 돌려준다"""
    a = np.array(item)[..., 3] > 40
    pad = px + 14
    a = np.pad(a, pad)
    ring = ndi.binary_dilation(a, iterations=px)
    soft = np.array(Image.fromarray((ndi.binary_dilation(a, iterations=px + 6) * 255).astype(np.uint8)).filter(ImageFilter.GaussianBlur(7))).astype(np.float32)
    out = np.zeros(a.shape + (4,), np.uint8)
    out[..., :3] = col
    out[..., 3] = np.clip(np.maximum(ring * 255, soft * glow), 0, 255).astype(np.uint8)
    return Image.fromarray(out), pad


def josa(name, a='과', b='와'):
    c = ord(name[-1]) - 0xAC00
    return a if 0 <= c < 11172 and c % 28 else b


def mirror_portrait(key, t, ripple=0.0):
    """거울 면 모양에 맞춘 초상화. t = 떠오른 정도(0~1), ripple = 일렁임 세기(0~1)"""
    fx, fy, fw, fh = J['mirror']['frame']
    gx, gy, gw, gh = J['mirror']['glass']
    mask = np.array(Image.open(M / 'mirror_mask.png')).astype(np.float32) / 255
    por = Image.open(R / f'game/art/ui/bond/portrait_{key}.webp').convert('RGB')
    s = max(gw / por.width, gh / por.height) * 1.02
    por = por.resize((round(por.width * s), round(por.height * s)), Image.LANCZOS)
    canvas = Image.new('RGB', (fw, fh))
    canvas.paste(por, (gx - fx + (gw - por.width) // 2, gy - fy + (gh - por.height) // 2 + round((1 - t) * 40)))
    a = np.array(canvas).astype(np.float32)
    yy, xx = np.mgrid[0:fh, 0:fw].astype(np.float32)
    if ripple > 0:   # 동심원 물결
        cx, cy = gx - fx + gw / 2, gy - fy + gh * 0.45
        d = np.hypot(xx - cx, yy - cy)
        off = np.sin(d / 18.0 - ripple * 9.0) * 7.0 * ripple
        sx = np.clip(xx + off * (xx - cx) / (d + 1), 0, fw - 1)
        sy = np.clip(yy + off * (yy - cy) / (d + 1), 0, fh - 1)
        a = np.stack([ndi.map_coordinates(a[..., c], [sy, sx], order=1) for c in range(3)], -1)
    glass = np.array(img('mirror_glass.png').convert('RGB')).astype(np.float32)
    a = a * 0.82 + glass * 0.18
    v = np.hypot((xx - (gx - fx + gw / 2)) / (gw * 0.62), (yy - (gy - fy + gh / 2)) / (gh * 0.62))
    alpha = mask * np.clip(1.25 - v * v, 0, 1) * PORTRAIT_ALPHA * t
    return Image.fromarray(np.dstack([np.clip(a, 0, 255), alpha * 255]).astype(np.uint8))


def scene(table_glow=0.0, drawer=0.0, hover=None, pick=None, portrait=None, ask=False):
    """drawer = 서랍이 나온 정도(0~1)"""
    im = img('room.webp').copy()
    fx, fy, _, _ = J['mirror']['frame']
    im.alpha_composite(img('mirror_glass.png'), (fx, fy))
    if portrait is not None:
        im.alpha_composite(portrait, (fx, fy))
    im.alpha_composite(img('mirror_frame.png'), (fx, fy))
    if 'vines' in J:
        vx, vy, _, _ = J['vines']
        im.alpha_composite(img('mirror_vines.png'), (vx, vy))
    lx, ly, _, _ = J['lord']
    im.alpha_composite(img('lord.png'), (lx, ly))
    for n, (x, y, _, _) in J['roses'].items():
        im.alpha_composite(img(f'{n}.png'), (x, y))
    tx, ty, _, _ = J['chest']['rect']
    if table_glow > 0:
        ol, pad = outline(img('chest.png'), px=3, glow=0.7)
        ol.putalpha(ol.getchannel('A').point(lambda v: int(v * table_glow)))
        im.alpha_composite(ol, (tx - pad, ty - pad))
    im.alpha_composite(img('chest.png'), (tx, ty))
    d = ImageDraw.Draw(im)
    if drawer > 0:
        dj = J['drawer']
        u = 1 - (1 - drawer) ** 3
        dx = round(dj['closed_x'] + (dj['open_x'] - dj['closed_x']) * u)
        g = (1 - np.linspace(0, 1, 60)) ** 2 * 0.45 * 255          # 서랍 오른쪽으로 지는 그림자: 서랍 쪽이 진하고 바깥으로 옅어짐
        sh = Image.fromarray(np.dstack([np.zeros((1080, 60, 3), np.uint8), np.tile(g, (1080, 1)).astype(np.uint8)]))
        dy, dh = dj['y'], dj['size'][1]
        im.alpha_composite(sh.crop((0, 0, 60, dh)), (dx + dj['size'][0] - 4, dy))
        im.alpha_composite(img('drawer_open.png'), (dx, dy))
        for i, (scx, scy, ss, ang) in enumerate(dj['spots']):
            key = dj['order'][i] if i < len(dj['order']) else None
            if key not in BONDED:
                continue   # 인연이 아직이면 그 자리는 비워 둔다
            it = Image.open(M / 'items' / f'{key}.png').convert('RGBA').resize((ss, ss), Image.LANCZOS).rotate(ang, Image.BICUBIC, expand=True)
            x, y = dx + scx - it.width // 2, dy + scy - it.height // 2
            sh2 = Image.new('RGBA', it.size, (0, 0, 0, 0))   # 벨벳 위 옅은 그림자
            sh2.putalpha(it.getchannel('A').point(lambda v: int(v * 0.45)).filter(ImageFilter.GaussianBlur(4)))
            im.alpha_composite(sh2, (x + 3, y + 5))
            if key in (hover, pick):
                y -= LIFT
                ol, pad = outline(it)
                im.alpha_composite(ol, (x - pad, y - pad))
            im.alpha_composite(it, (x, y))
        lab = hover or pick
        if lab and drawer >= 1:
            i = dj['order'].index(lab)
            scx, scy, ss, _ = dj['spots'][i]
            cx0, cy0, cw, chh = scx - ss // 2, scy - ss // 2, ss, ss
            name = NAMES.get(lab, lab)
            f = DNF(28)
            tw = int(d.textlength(name, font=f))
            plate = nine_x('btn_dark', tw + 110)
            plate = plate.resize((plate.width, int(plate.height * 0.78)))
            px = dx + dj['size'][0] + 6                         # 이름표: 서랍 오른쪽 밖, 그 물건과 같은 높이
            py = dy + cy0 + chh // 2 - plate.height // 2
            im.alpha_composite(plate, (px, py))
            d.text((px + plate.width // 2, py + plate.height // 2), name, font=f, fill=IVORY, anchor='mm', stroke_width=2, stroke_fill=INK)
    if ask and pick:
        x, y, w, h = ASK
        panel = Image.new('RGBA', (w, h), (0, 0, 0, 0))
        pd = ImageDraw.Draw(panel)
        pd.rounded_rectangle([0, 0, w - 1, h - 1], 18, fill=(40, 8, 14, 225), outline=GOLD, width=2)
        pd.rounded_rectangle([6, 6, w - 7, h - 7], 14, outline=(138, 116, 64, 200), width=1)
        im.alpha_composite(panel, (x, y))
        name = NAMES.get(pick, pick)
        d.text((x + w // 2, y + 50), f'{name}{josa(name)}', font=DNF(30), fill=IVORY, anchor='mm', stroke_width=2, stroke_fill=INK)
        d.text((x + w // 2, y + 90), '교류하시겠습니까?', font=DNF(30), fill=IVORY, anchor='mm', stroke_width=2, stroke_fill=INK)
        for i, (btn, label, col) in enumerate([('btn_gold', '예', (60, 30, 12)), ('btn_crimson', '아니오', IVORY)]):
            b = nine_x(btn, 224)
            bx, by = x + 34 + i * 248, y + 126
            im.alpha_composite(b, (bx, by))
            d.text((bx + 112, by + b.height // 2), label, font=DNF(26), fill=col, anchor='mm')
    # 제목·안내: 밝은 창문 위라 위쪽 두 구석에 부드러운 어둠을 깔아 글자가 읽히게
    for (cx, cy, rx, ry, a) in CORNER_SHADE:
        yy, xx = np.mgrid[0:240, 0:1920].astype(np.float32)
        k = np.clip(1 - np.hypot((xx - cx) / rx, (yy - cy) / ry), 0, 1)
        sh = np.zeros((240, 1920, 4), np.uint8)
        sh[..., :3] = (14, 10, 12)
        sh[..., 3] = (k ** 1.4 * a * 255).astype(np.uint8)
        im.alpha_composite(Image.fromarray(sh), (0, 0))
    if True:
        emb = Image.open(K / 'emblem_compass.png').convert('RGBA')
        emb = emb.resize((round(emb.width * 0.8), round(emb.height * 0.8)), Image.LANCZOS)
        im.alpha_composite(emb, (34, 24))
        d.text((164, 66), '교류', font=DNF(44), fill=IVORY, anchor='ls', stroke_width=3, stroke_fill=INK)
        d.text((166, 92), 'B O N D S', font=MYUNG(15), fill=GOLD_HI, anchor='ls', stroke_width=2, stroke_fill=INK)
    hint = ('Enter 예     Esc 아니오' if ask else
            '방향키 물건 고르기     Enter 고르기     Esc 서랍 닫기' if drawer > 0.5 else
            '서랍함을 눌러 서랍 열기     Esc 돌아가기')
    d.text((1880, 60), hint, font=GOTB(21), fill=IVORY, anchor='rs', stroke_width=2, stroke_fill=INK)
    return im


def main():
    scene().convert('RGB').save(R / 'docs/img/mirror_idle.jpg', quality=88)
    key = 'adel'
    scene(drawer=1.0, pick=key, portrait=mirror_portrait(key, 1.0), ask=True).convert('RGB').save(R / 'docs/img/mirror_drawer.jpg', quality=88)

    fps = 15
    frames = []

    def add(im, n=1):
        f = im.convert('RGB').resize((960, 540), Image.LANCZOS)
        frames.extend([f] * n)
    add(scene(), 8)                                              # 처음
    for k in range(4):
        add(scene(table_glow=(k + 1) / 4))                       # 탁자에 마우스: 금빛 윤곽
    add(scene(table_glow=1.0), 4)
    n = round(DRAWER_TIME * fps)
    for k in range(n + 1):
        add(scene(drawer=k / n))                                 # 서랍이 왼쪽에서 열림
    add(scene(drawer=1.0), 5)
    for h in ['bruno', 'karin', 'adel']:
        add(scene(drawer=1.0, hover=h), 6)                       # 물건 사이를 옮겨 다님
    for k in range(round(1.5 * fps)):                            # 고름: 일렁이며 초상화
        t = k / fps
        up = min(1.0, max(0.0, (t - 0.1) / 0.9))
        up = 1 - (1 - up) ** 2
        rip = max(0.0, 1.0 - t / 1.4)
        add(scene(drawer=1.0, pick=key, portrait=mirror_portrait(key, up, rip) if up > 0 else None))
    add(scene(drawer=1.0, pick=key, portrait=mirror_portrait(key, 1.0), ask=True), 22)
    frames[0].save(R / 'docs/img/mirror_flow.webp', save_all=True, append_images=frames[1:], duration=1000 // fps, loop=0, quality=78, method=4)
    print('frames', len(frames))


if __name__ == '__main__':
    main()
