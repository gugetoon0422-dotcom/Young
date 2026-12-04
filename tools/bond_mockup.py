"""교류 화면(초상화 복도) 시안 그림

    python3 tools/bond_mockup.py

→ docs/img/bond_mockup.jpg (화면 시안), docs/img/bond_states.jpg (유대 단계별 액자 모습)
그림 부품은 tools/bond_art.py 가 만든 game/art/ui/bond/ 를 쓴다. 화면 구현은 개발 스레드(docs/BOND_SCREEN.md).
"""
import json
import sys
from pathlib import Path

import numpy as np
from PIL import Image, ImageDraw, ImageEnhance, ImageFilter, ImageFont

R = Path(__file__).resolve().parent.parent
B = R / 'game/art/ui/bond'
sys.path.insert(0, str(Path(__file__).resolve().parent))
import ui_kit as U  # noqa: E402

LV_NAMES = ["낯선 사이", "아는 사이", "믿는 사이", "가까운 사이", "깊은 사이", "둘도 없는 사이"]
NAMES = {'adel': '아델린', 'karin': '카린', 'elli': '엘리아나', 'bella': '벨라', 'lia': '리아', 'arcia': '아르시아', 'ersia': '에르시아', 'rosetta': '로제타'}
T = lambda n: ImageFont.truetype(str(R / 'game/fonts/NanumMyeongjoBold.ttf'), n)
G = lambda n: ImageFont.truetype(str(R / 'game/fonts/NexonLv1Gothic-Bold.otf'), n)
FRAME_Y = 160
LORD_FOOT = 1074           # 영주 발바닥 y
STOP_OFF = 260            # 초상화 앞에 멈출 때 영주는 초상화 가운데에서 이만큼 왼쪽에 선다


def load():
    hall = Image.open(B / 'hall.webp').convert('RGB')
    hj = json.loads((B / 'hall.json').read_text(encoding='utf-8'))
    bj = json.loads((B / 'bond.json').read_text(encoding='utf-8'))
    parts = {k: Image.open(B / bj[k]['file']).convert('RGBA') for k in ('frame', 'veil', 'plaque', 'garland')}
    return hall, hj, bj, parts


def portrait_for(key, lv):
    """유대 단계에 따라 초상화가 달라진다. 단계별 새 그림(portrait_<키>_<단계>.webp)이 있으면 그것을 쓴다"""
    for l in range(lv, 0, -1):
        p = B / f'portrait_{key}_{l}.webp'
        if p.exists():
            return Image.open(p).convert('RGB')
    im = Image.open(B / f'portrait_{key}.webp').convert('RGB')
    if lv <= 1:   # 아는 사이: 빛바랜 옛 그림(세피아)
        g = ImageEnhance.Color(im).enhance(0.0)
        a = np.array(g).astype(np.float32) * np.array([1.0, 0.86, 0.66]) * 0.82
        return Image.fromarray(np.clip(a, 0, 255).astype(np.uint8))
    if lv == 2:   # 믿는 사이: 색이 돌아오는 중(조금 바랜 색)
        return ImageEnhance.Brightness(ImageEnhance.Color(im).enhance(0.55)).enhance(0.9)
    return im


def framed(key, lv, parts, bj, dim=1.0):
    """액자 하나(초상화·가림천·장미 장식 포함)를 그린 그림과, 액자의 왼쪽 위 기준 위치"""
    fr = parts['frame']
    ox, oy, ow, oh = bj['frame']['opening']
    m = -bj['glow']['offset'][0]          # 금빛이 잘리지 않게 둘레를 넉넉히
    pad_top = max(parts['garland'].height, m)
    canvas = Image.new('RGBA', (fr.width + 2 * m, fr.height + pad_top + m), (0, 0, 0, 0))
    fx, fy = m, pad_top
    if lv >= 5:   # 둘도 없는 사이: 액자 둘레에 금빛이 번진다 (glow.png, 액자 뒤)
        gl = Image.open(B / bj['glow']['file']).convert('RGBA')
        gx, gy = bj['glow']['offset']
        big = Image.new('RGBA', canvas.size, (0, 0, 0, 0))
        big.alpha_composite(gl.crop((max(0, -(fx + gx)), max(0, -(fy + gy)), gl.width, gl.height)), (max(0, fx + gx), max(0, fy + gy)))
        canvas.alpha_composite(big)
    if lv == 0:
        pic = Image.new('RGB', (ow, oh), (20, 14, 16))
    else:
        p = portrait_for(key, lv)
        s = max(ow / p.width, oh / p.height)
        p = p.resize((round(p.width * s), round(p.height * s)), Image.LANCZOS)
        l, t = (p.width - ow) // 2, int((p.height - oh) * 0.25)
        pic = p.crop((l, t, l + ow, t + oh))
    canvas.paste(pic, (fx + ox, fy + oy))
    canvas.alpha_composite(fr, (fx, fy))
    if lv == 0:   # 낯선 사이: 천으로 가려 둔 초상화
        v = parts['veil']
        canvas.alpha_composite(v, (fx + ox + (ow - v.width) // 2, fy + oy - 6))
    if lv >= 4:   # 깊은 사이부터: 장미 장식
        g = parts['garland']
        canvas.alpha_composite(g, (fx + (fr.width - g.width) // 2, fy - int(g.height * 0.45)))
    if dim < 1.0:
        a = np.array(canvas).astype(np.float32)
        a[..., :3] *= dim
        canvas = Image.fromarray(a.round().astype(np.uint8))
    return canvas, (fx, fy)


def lights(w, h, spots, base=0.62):
    """방을 조금 어둡게 하고 액자에 따뜻한 빛을 비춘다 (곱하는 값)"""
    yy, xx = np.mgrid[0:h, 0:w].astype(np.float32)
    m = np.full((h, w), base, np.float32)
    for (cx, cy, rx, ry, k) in spots:
        d = ((xx - cx) / rx) ** 2 + ((yy - cy) / ry) ** 2
        m += k * np.exp(-d * 1.6)
    v = np.sqrt(((xx - w / 2) / (w * 0.62)) ** 2 + ((yy - h * 0.45) / (h * 0.7)) ** 2)
    m *= np.clip(1.15 - v ** 2 * 0.5, 0.35, 1.0)
    return m[..., None] * np.array([1.0, 0.95, 0.86], np.float32)


def roses(d, cx, y, lv, size=13):
    """유대 단계: 작은 마름모 다섯 개 (채워진 만큼 단계)"""
    for i in range(5):
        x = cx + (i - 2) * (size * 2 + 6)
        on = i < lv
        pts = [(x, y - size), (x + size * 0.75, y), (x, y + size), (x - size * 0.75, y)]
        d.polygon(pts, fill=(200, 32, 44) if on else (60, 40, 36), outline=(216, 192, 140))


def slot_x(i, hj):
    """i 번째 귀족 액자의 가운데 x (복도 좌표)"""
    return (i // 2) * hj['repeat'] + hj['slots_x'][i % 2]


def screen(slots, cam, kit, out_path, walking=False, lord=None):
    """복도 좌표 cam 이 화면 가운데에 오게 그린다. 영주(lord=(모습, 복도 x, 왼쪽을 보나))에게 가장 가까운 액자가 '고른 액자'"""
    hall, hj, bj, parts = load()
    W, H = 1920, 1080
    n = len(slots)
    me = cam if lord is None else lord[1] + (STOP_OFF if lord[0] == 'back' else 0)
    sel = min(range(n), key=lambda i: abs(slot_x(i, hj) - me))
    bg = Image.new('RGB', (W, H))
    x = -(int(cam - W / 2) % hall.width)
    while x < W:
        bg.paste(hall, (x, 0))
        x += hall.width
    fr = parts['frame']
    vis = [i for i in range(n) if abs(slot_x(i, hj) - cam) < W / 2 + fr.width]
    spots = [(slot_x(i, hj) - cam + W / 2, FRAME_Y + fr.height * 0.45, 330, 430, 0.55 if i == sel else 0.28) for i in vis]
    for b in range(int((cam - W) // hj['repeat']), int((cam + W) // hj['repeat']) + 1):   # 벽등 빛
        spots.append((b * hj['repeat'] + hj['sconce_x'] - cam + W / 2, 330, 170, 170, 0.22))
    a = np.array(bg).astype(np.float32) * lights(W, H, spots, base=0.7)
    img = Image.fromarray(np.clip(a, 0, 255).astype(np.uint8)).convert('RGBA')
    d = ImageDraw.Draw(img)
    for i in vis:
        cx = slot_x(i, hj) - cam + W / 2
        key, lv = slots[i]
        on = i == sel
        pic, (fx, fy) = framed(key, lv, parts, bj, 1.0 if on else 0.72)
        px, py = int(cx - fr.width / 2 - fx), FRAME_Y - fy
        sh = Image.new('RGBA', pic.size, (0, 0, 0, 0))   # 벽에 드리운 그림자
        sh.putalpha(pic.getchannel('A').point(lambda v: int(v * 0.45)).filter(ImageFilter.GaussianBlur(16)))
        img.alpha_composite(sh, (px + 14, py + 18))
        img.alpha_composite(pic, (px, py))
        # 명패: 이름 / 아래에 유대 단계
        pl = parts['plaque']
        ply = FRAME_Y + fr.height + 26
        plq = pl if on else Image.fromarray((np.array(pl).astype(np.float32) * [0.72, 0.72, 0.72, 1]).astype(np.uint8))
        img.alpha_composite(plq, (int(cx - pl.width / 2), ply))
        nm = NAMES.get(key, key)
        f = T(30)
        tw = d.textlength(nm, font=f)
        d.text((cx - tw / 2, ply + pl.height / 2 - 18), nm, font=f, fill=(58, 38, 16) if on else (44, 30, 14))
        if not on:
            continue
        f2 = G(22)
        lab = LV_NAMES[lv]
        tw = d.textlength(lab, font=f2)
        yy = ply + pl.height + 22
        d.text((cx - tw / 2 + 1, yy + 1), lab, font=f2, fill=(0, 0, 0))
        d.text((cx - tw / 2, yy), lab, font=f2, fill=(244, 228, 190))
        roses(d, cx, yy + 52, lv)
        for sx in (-1, 1):   # 고른 액자: 명패 양옆의 작은 금빛 표시
            x = cx + sx * (pl.width / 2 + 22)
            d.polygon([(x, ply + pl.height / 2 - 9), (x + 9 * sx, ply + pl.height / 2), (x, ply + pl.height / 2 + 9)], fill=(240, 214, 150))
    if lord is not None:   # 영주: 발바닥이 화면 아래 끝 근처. 발밑에 옅은 그림자
        view, lx, face_left = lord
        if view.startswith('walk'):   # 걷기 그림: 오른쪽을 봄, 기준점(머리 x · 발바닥 y)에 맞춰 그린다
            lj = json.loads((B / 'lord.json').read_text(encoding='utf-8'))
            sp = Image.open(B / lj['frames'][int(view[4:])]).convert('RGBA')
            axx, ayy = lj['anchor']
            if face_left:
                sp = sp.transpose(Image.FLIP_LEFT_RIGHT)
                axx = sp.width - axx
            sx = int(lx - cam + W / 2 - axx)
            sy = LORD_FOOT - ayy
        else:
            sp = Image.open(B / f'lord_{view}.png').convert('RGBA')
            if view == 'side' and not face_left:   # 옆모습 그림은 왼쪽을 본다. 오른쪽으로 걸을 때 뒤집는다
                sp = sp.transpose(Image.FLIP_LEFT_RIGHT)
            sx = int(lx - cam + W / 2 - sp.width / 2)
            sy = LORD_FOOT - sp.height
        sh = Image.new('L', (sp.width + 120, 40), 0)
        ImageDraw.Draw(sh).ellipse((0, 0, sp.width + 119, 39), fill=150)
        sh = sh.filter(ImageFilter.GaussianBlur(9))
        shadow = Image.new('RGBA', sh.size, (0, 0, 0, 0))
        shadow.putalpha(sh)
        img.alpha_composite(shadow, (sx - 60, LORD_FOOT - 22))
        img.alpha_composite(sp, (sx, sy))
    # 위: 제목판, 교류 기회
    U.OUT = R / 'game/art/ui/kit'
    tp = U.draw_part(kit, 'title_plate', 380)
    img.alpha_composite(tp, (40, 8))
    f = T(34)
    tw = d.textlength('교류', font=f)
    d.text((40 + tp.width / 2 - tw / 2 + 2, 8 + tp.height / 2 - 19 + 2), '교류', font=f, fill=(0, 0, 0))
    d.text((40 + tp.width / 2 - tw / 2, 8 + tp.height / 2 - 19), '교류', font=f, fill=(244, 228, 190))
    s = '교류 기회  3 / 5'
    f = G(26)
    tw = d.textlength(s, font=f)
    d.text((W - 60 - tw + 2, 58), s, font=f, fill=(0, 0, 0))
    d.text((W - 60 - tw, 56), s, font=f, fill=(255, 214, 220))
    # 아래: 복도 위치(초상화 몇 번째 앞인지)와 키 안내
    sa = np.zeros((110, W, 4), np.uint8)
    sa[..., 3] = (np.linspace(0, 190, 110)[:, None]).astype(np.uint8)
    img.alpha_composite(Image.fromarray(sa), (0, H - 110))
    for i in range(n):
        x = W / 2 + (i - (n - 1) / 2) * 30
        on = i == sel
        r = 8 if on else 5
        d.polygon([(x, H - 58 - r), (x + r, H - 58), (x, H - 58 + r), (x - r, H - 58)], fill=(240, 214, 150) if on else (150, 132, 110))
    hint = '← →  걷기      Enter  이야기 나누기      Esc  돌아가기'
    f = G(22)
    tw = d.textlength(hint, font=f)
    d.text((W - 60 - tw, H - 46), hint, font=f, fill=(236, 226, 210))
    if out_path is None:
        return img.convert('RGB')
    img.convert('RGB').save(out_path, quality=88)


def walk_movie(slots, kit, out_path, fps=12):
    """영주가 첫 초상화 왼쪽에서 걸어 와 두 번째 초상화 앞에 멈추고 뒤돌아 바라보는 움직이는 시안"""
    hj = json.loads((B / 'hall.json').read_text(encoding='utf-8'))
    lj = json.loads((B / 'lord.json').read_text(encoding='utf-8'))
    x0 = slot_x(0, hj) - 560
    x1 = slot_x(1, hj) - STOP_OFF
    speed = lj['speed']
    t_walk = (x1 - x0) / speed
    frames = []
    n_walk = int(t_walk * fps)
    for k in range(n_walk + int(1.6 * fps)):
        t = k / fps
        if k < n_walk:
            x = x0 + speed * t
            cam = x
            view = f"walk{int(t * lj['fps']) % 8}"
        else:   # 멈춘 뒤: 뒤돌아 바라보고, 카메라는 영주와 초상화 사이로 천천히
            x = x1
            u = min(1.0, (t - t_walk) / 0.6)
            u = u * u * (3 - 2 * u)
            cam = x1 + STOP_OFF / 2 * u
            view = 'back'
        im = screen(slots, cam, kit, None, k < n_walk, (view, x, False))
        frames.append(im.resize((960, 540), Image.LANCZOS))
    frames[0].save(out_path, save_all=True, append_images=frames[1:], duration=int(1000 / fps), loop=0, quality=80, method=4)
    return len(frames)


def states(key, out_path):
    """한 인물의 유대 단계 0~5 액자를 나란히"""
    _, _, bj, parts = load()
    tiles = []
    for lv in range(6):
        pic, _ = framed(key, lv, parts, bj)
        tiles.append(pic.resize((pic.width // 2, pic.height // 2), Image.LANCZOS))
    tw, th = tiles[0].size
    out = Image.new('RGB', (tw * 6 + 20, th + 70), (40, 30, 28))
    d = ImageDraw.Draw(out)
    for i, t in enumerate(tiles):
        out.paste(t, (10 + i * tw, 0), t)
        lab = f'{i}  {LV_NAMES[i]}'
        f = G(18)
        w = d.textlength(lab, font=f)
        d.text((10 + i * tw + tw / 2 - w / 2, th + 22), lab, font=f, fill=(236, 220, 186))
    out.save(out_path, quality=88)


if __name__ == '__main__':
    kit = json.loads((R / 'game/art/ui/kit/kit.json').read_text(encoding='utf-8'))
    slots = [('adel', 5), ('karin', 2), ('elli', 3), ('bella', 1), ('lia', 0), ('arcia', 4), ('ersia', 2), ('rosetta', 1)]
    hj = json.loads((B / 'hall.json').read_text(encoding='utf-8'))
    # 첫 칸: 벽등 아래를 지나 걸어가는 중 (옆모습, 오른쪽으로)
    x = hj['sconce_x'] - 60
    screen(slots, x, kit, R / 'docs/img/bond_mockup.jpg', True, ('side', x, False))
    # 세 번째 초상화 앞에 멈춤 (뒷모습, 초상화 왼쪽에 서서 바라봄). 카메라는 영주와 초상화 사이
    x = slot_x(2, hj) - STOP_OFF
    screen(slots, x + STOP_OFF / 2, kit, R / 'docs/img/bond_mockup_2.jpg', False, ('back', x, False))
    # 기둥 옆을 왼쪽으로 걸어가는 중
    x = hj['repeat'] * 1.0 + 120
    screen(slots, x, kit, R / 'docs/img/bond_mockup_walk.jpg', True, ('side', x, True))
    states('adel', R / 'docs/img/bond_states.jpg')
    if '--movie' in sys.argv:
        print('frames', walk_movie(slots, kit, R / 'docs/img/bond_walk.webp'))
    print('docs/img/bond_mockup.jpg, bond_mockup_2.jpg, bond_mockup_walk.jpg, bond_states.jpg')
