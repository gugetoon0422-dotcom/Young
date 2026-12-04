"""교류 화면 「거울과 액자의 방」 시안

    python3 tools/mirror_mockup.py
→ docs/img/mirror_idle.jpg (처음 모습), docs/img/mirror_pick.jpg (물건을 고른 뒤), docs/img/mirror_ripple.webp (거울이 일렁이며 초상화가 떠오름)
그림·자리 값은 game/art/ui/mirror/ (tools/mirror_art.py). 연출 규칙은 docs/MIRROR_ROOM.md 와 같은 값.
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
IVORY, GOLD, GOLD_HI, INK = (244, 234, 214), (216, 192, 140), (246, 226, 166), (30, 6, 10)

# 쟁반에 한 번에 놓는 자리 수와 시안의 명단 (인연이 닿은 귀족 / 아직인 자리)
SLOTS = 9
SHOWN = ['adel', 'bruno', 'karin', 'lia', 'rosetta', None, 'ersia', None, None]   # 합류 순서 고정: 카시안·셀레나 등 아직인 자리는 빈 받침
NAMES = {'adel': '로웬 아델린', 'bruno': '브루노', 'karin': '카린', 'lia': '리아', 'rosetta': '로제타', 'ersia': '에르시아'}
ITEM_SCALE = 0.86          # 물건 크기 = min(자리 폭, 쟁반 윗면 높이) × 이 값
LIFT = 12                  # 고른 물건이 떠오르는 높이(px)
PORTRAIT_ALPHA = 0.88      # 거울 속 초상화의 진하기


def nine_x(name, w):
    info = KIT[name]
    img = Image.open(K / info['file']).convert('RGBA')
    l, _, r, _ = info['margin']
    out = Image.new('RGBA', (w, img.height))
    out.alpha_composite(img.crop((0, 0, l, img.height)), (0, 0))
    out.alpha_composite(img.crop((l, 0, img.width - r, img.height)).resize((w - l - r, img.height)), (l, 0))
    out.alpha_composite(img.crop((img.width - r, 0, img.width, img.height)), (w - r, 0))
    return out


def slot_centers():
    sx, sy, sw, sh = J['tray']['surface']
    step = sw / SLOTS
    return [(round(sx + step * (i + 0.5)), round(sy + sh / 2 + 4)) for i in range(SLOTS)], round(min(step, sh) * ITEM_SCALE)


def outline(item, px=5, col=GOLD_HI):
    """고른 물건의 테두리: 윤곽을 키운 금빛 + 부드러운 빛"""
    a = np.array(item)[..., 3] > 40
    ring = ndi.binary_dilation(a, iterations=px)
    glow = np.array(Image.fromarray((ndi.binary_dilation(a, iterations=px + 6) * 255).astype(np.uint8)).filter(ImageFilter.GaussianBlur(7))).astype(np.float32)
    out = np.zeros(a.shape + (4,), np.uint8)
    out[..., :3] = col
    out[..., 3] = np.clip(np.maximum(ring * 255, glow * 0.55), 0, 255).astype(np.uint8)
    return Image.fromarray(out)


def room(pick=None, mirror_img=None):
    im = Image.open(M / 'room.webp').convert('RGBA')
    fx, fy, fw, fh = J['mirror']['frame']
    im.alpha_composite(Image.open(M / 'mirror_glass.png'), (fx, fy))
    if mirror_img is not None:
        im.alpha_composite(mirror_img, (fx, fy))
    im.alpha_composite(Image.open(M / 'mirror_frame.png'), (fx, fy))
    lx, ly, _, _ = J['lord']
    im.alpha_composite(Image.open(M / 'lord.png'), (lx, ly))
    tx, ty, _, _ = J['tray']['rect']
    im.alpha_composite(Image.open(M / 'tray.png'), (tx, ty))
    cents, size = slot_centers()
    for i, (cx, cy) in enumerate(cents):
        key = SHOWN[i] if i < len(SHOWN) else None
        p = M / 'items' / f'{key}.png' if key else M / 'slot_empty.png'
        if not p.exists():
            p = M / 'slot_empty.png'
        s = size if key else round(size * 0.82)
        it = Image.open(p).convert('RGBA').resize((s, s), Image.LANCZOS)
        y = cy - s // 2
        if key and key == pick:
            y -= LIFT
            ol = outline(it)
            im.alpha_composite(ol, (cx - s // 2, y))
        # 물건 아래 그림자
        sh = Image.new('RGBA', (s, s // 3), (0, 0, 0, 0))
        ImageDraw.Draw(sh).ellipse([s * 0.18, 0, s * 0.82, s // 3 - 2], fill=(20, 0, 4, 120))
        im.alpha_composite(sh.filter(ImageFilter.GaussianBlur(6)), (cx - s // 2, cy + s // 2 - s // 4))
        im.alpha_composite(it, (cx - s // 2, y))
        if key and key == pick:   # 이름표
            name = NAMES.get(key, key)
            f = DNF(30)
            tw = int(ImageDraw.Draw(im).textlength(name, font=f))
            plate = nine_x('btn_dark', tw + 120)
            plate = plate.resize((plate.width, int(plate.height * 0.82)))
            px, py = cx - plate.width // 2, y - plate.height + 6
            im.alpha_composite(plate, (px, py))
            ImageDraw.Draw(im).text((cx, py + plate.height // 2), name, font=f, fill=IVORY, anchor='mm', stroke_width=2, stroke_fill=INK)
    return im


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
    if ripple > 0:   # 동심원 물결로 그림을 흔든다
        yy, xx = np.mgrid[0:fh, 0:fw].astype(np.float32)
        cx, cy = gx - fx + gw / 2, gy - fy + gh * 0.45
        d = np.hypot(xx - cx, yy - cy)
        off = np.sin(d / 18.0 - ripple * 9.0) * 7.0 * ripple
        sx = np.clip(xx + off * (xx - cx) / (d + 1), 0, fw - 1)
        sy = np.clip(yy + off * (yy - cy) / (d + 1), 0, fh - 1)
        a = np.stack([ndi.map_coordinates(a[..., c], [sy, sx], order=1) for c in range(3)], -1)
    # 거울 면 빛(빗금)을 위에 살짝 남겨 비친 것처럼
    glass = np.array(Image.open(M / 'mirror_glass.png').convert('RGB')).astype(np.float32)
    a = a * 0.82 + glass * 0.18
    # 가장자리는 거울 면으로 스며들게
    yy, xx = np.mgrid[0:fh, 0:fw].astype(np.float32)
    v = np.hypot((xx - (gx - fx + gw / 2)) / (gw * 0.62), (yy - (gy - fy + gh / 2)) / (gh * 0.62))
    edge = np.clip(1.25 - v * v, 0, 1)
    alpha = mask * edge * PORTRAIT_ALPHA * t
    return Image.fromarray(np.dstack([np.clip(a, 0, 255), alpha * 255]).astype(np.uint8))


def josa(name, a='과', b='와'):
    c = ord(name[-1]) - 0xAC00
    return a if 0 <= c < 11172 and c % 28 else b


def confirm(im, key):
    name = NAMES.get(key, key)
    x, y, w, h = 1296, 560, 560, 210
    panel = Image.new('RGBA', (w, h), (0, 0, 0, 0))
    d = ImageDraw.Draw(panel)
    d.rounded_rectangle([0, 0, w - 1, h - 1], 18, fill=(40, 8, 14, 222), outline=GOLD, width=2)
    d.rounded_rectangle([6, 6, w - 7, h - 7], 14, outline=(138, 116, 64, 200), width=1)
    im.alpha_composite(panel.filter(ImageFilter.GaussianBlur(0)), (x, y))
    d = ImageDraw.Draw(im)
    d.text((x + w // 2, y + 52), f'{name}{josa(name)}', font=DNF(30), fill=IVORY, anchor='mm', stroke_width=2, stroke_fill=INK)
    d.text((x + w // 2, y + 92), '교류하시겠습니까?', font=DNF(30), fill=IVORY, anchor='mm', stroke_width=2, stroke_fill=INK)
    for i, (btn, label, col) in enumerate([('btn_gold', '예', (60, 30, 12)), ('btn_crimson', '아니오', IVORY)]):
        b = nine_x(btn, 210)
        bx, by = x + 52 + i * 246, y + 128
        im.alpha_composite(b, (bx, by))
        d.text((bx + 105, by + b.height // 2), label, font=DNF(26), fill=col, anchor='mm')


def hint(im, text):
    d = ImageDraw.Draw(im)
    d.text((1880, 60), text, font=GOTB(21), fill=IVORY, anchor='rs', stroke_width=2, stroke_fill=INK)


def title(im):
    emb = Image.open(K / 'emblem_compass.png').convert('RGBA')
    emb = emb.resize((round(emb.width * 0.8), round(emb.height * 0.8)), Image.LANCZOS)
    im.alpha_composite(emb, (34, 24))
    d = ImageDraw.Draw(im)
    d.text((164, 66), '교류', font=DNF(44), fill=IVORY, anchor='ls', stroke_width=3, stroke_fill=INK)
    d.text((166, 92), 'B O N D S', font=ImageFont.truetype(str(R / 'game/fonts/NanumMyeongjoBold.ttf'), 15), fill=GOLD, anchor='ls')


def main():
    idle = room()
    title(idle)
    hint(idle, '← → 물건 고르기     Enter 고르기     Esc 돌아가기')
    idle.convert('RGB').save(R / 'docs/img/mirror_idle.jpg', quality=88)

    key = 'adel'
    pick = room(pick=key, mirror_img=mirror_portrait(key, 1.0))
    title(pick)
    confirm(pick, key)
    hint(pick, 'Enter 예     Esc 아니오')
    pick.convert('RGB').save(R / 'docs/img/mirror_pick.jpg', quality=88)

    # 일렁임: 1.4초. 처음 0.9초 동안 물결이 퍼지며 초상화가 떠오르고, 나머지는 잔물결이 잦아든다
    fx, fy, fw, fh = J['mirror']['frame']
    frames = []
    fps = 20
    for f in range(int(1.6 * fps)):
        t = f / fps
        up = min(1.0, max(0.0, (t - 0.1) / 0.9))
        up = 1 - (1 - up) ** 2
        rip = max(0.0, 1.0 - t / 1.4)
        im = room(pick=key, mirror_img=mirror_portrait(key, up, rip) if up > 0 else None)
        frames.append(im.crop((fx - 200, fy, fx + fw + 200, 1080)).convert('RGB').resize(((fw + 400) * 2 // 3, (1080 - fy) * 2 // 3)))
    frames += [frames[-1]] * 12
    frames[0].save(R / 'docs/img/mirror_ripple.webp', save_all=True, append_images=frames[1:], duration=1000 // fps, loop=0, quality=80, method=4)
    print('ok', len(frames))


if __name__ == '__main__':
    main()
