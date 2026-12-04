"""UI 2차 시안: 도감 카드 목록 · 도감 상세 · 전투 화면

    python3 tools/ui2_mockup.py <전투 화면(UI 없이 찍은 것).png>

→ docs/img/ui2_codex_list.jpg, ui2_codex_detail.jpg, ui2_battle.jpg
부품은 game/art/ui/kit/ (tools/ui_kit.py · tools/ui_kit2.py). 화면 구현은 개발 스레드(docs/UI_V2.md).
"""
import json
import re
import sys
from pathlib import Path

import numpy as np
from PIL import Image, ImageDraw, ImageFilter, ImageFont

R = Path(__file__).resolve().parent.parent
G = R / 'game'
K = G / 'art/ui/kit'
KIT = json.loads((K / 'kit.json').read_text(encoding='utf-8'))
NAT = json.loads((G / 'art/ui/nations.json').read_text(encoding='utf-8'))
W, H = 1920, 1080

DNF = lambda n: ImageFont.truetype(str(G / 'fonts/DNFForgedBlade-Medium.otf'), n)
DNFB = lambda n: ImageFont.truetype(str(G / 'fonts/DNFForgedBlade-Bold.otf'), n)
GOT = lambda n: ImageFont.truetype(str(G / 'fonts/NexonLv1Gothic-Regular.otf'), n)
GOTB = lambda n: ImageFont.truetype(str(G / 'fonts/NexonLv1Gothic-Bold.otf'), n)
SERIF = lambda n: ImageFont.truetype(str(G / 'fonts/NanumMyeongjoBold.ttf'), n)

# 색 (UI_BRIEF.md 와 같은 판)
INK = (42, 34, 38)
INK_SUB = (106, 92, 94)
IVORY = (244, 234, 214)
GOLD = (216, 192, 140)
GOLD_HI = (246, 226, 166)
GOLD_DIM = (138, 116, 64)
WINE = (92, 14, 22)
WINE_HI = (176, 36, 50)
ROSE = (200, 32, 44)
NIGHT = (14, 10, 12)
ROLE = {'control': '조종형', 'buff': '버프형', 'auto': '오토형'}


def chars():
    s = (G / 'scripts/chars.gd').read_text(encoding='utf-8')
    body = s[s.index('const LIST := {'):]
    body = body[:body.index('\n}')]
    heads = list(re.finditer(r'^\t"(\w+)": \{', body, re.M))
    out = []
    for i, m in enumerate(heads):
        blk = body[m.start():heads[i + 1].start() if i + 1 < len(heads) else len(body)]

        def g(k):
            mm = re.search(r'"%s": ("[^"]*"|[\d.]+|\[[^\]]*\]|true|false)' % k, blk)
            return json.loads(mm.group(1)) if mm else None
        out.append(dict(key=m.group(1), name=g('name'), full=g('full'), nation=g('nation'), role=g('role'), weapon=g('weapon'),
                        note=g('note'), face=g('face'), hp=g('hp'), atk=g('atk'), speed=g('speed'), tempo=g('tempo'), reach=g('reach'),
                        skills=g('skill_names'), ult=g('ult_name'), buff=g('buff_text'), org=g('org')))
    return out


def kit(name):
    return Image.open(K / KIT[name]['file']).convert('RGBA')


def nine(name, w, h=None):
    """kit.json 의 여백대로 늘려 그린 그림(+ 장식 조각)"""
    info = KIT[name]
    img = kit(name)
    l, t, r, b = info.get('margin', [0, 0, 0, 0])
    if h is None or info.get('stretch', '').startswith('가로만'):
        h = img.height
    iw, ih = img.size
    out = Image.new('RGBA', (int(w), int(h)))
    xs = [(0, l, 0, l), (l, iw - r, l, w - r), (iw - r, iw, w - r, w)]
    ys = [(0, t, 0, t), (t, ih - b, t, h - b), (ih - b, ih, h - b, h)]
    for sx0, sx1, dx0, dx1 in xs:
        for sy0, sy1, dy0, dy1 in ys:
            if sx1 > sx0 and sy1 > sy0 and dx1 > dx0 and dy1 > dy0:
                out.alpha_composite(img.crop((sx0, sy0, sx1, sy1)).resize((int(dx1 - dx0), int(dy1 - dy0)), Image.BILINEAR), (int(dx0), int(dy0)))
    for where, p in info.get('pieces', {}).items():
        pc = Image.open(K / p['file']).convert('RGBA')
        pos = {'center': ((w - pc.width) // 2, (h - pc.height) // 2), 'top': ((w - pc.width) // 2, 0), 'bottom': ((w - pc.width) // 2, h - pc.height),
               'left': (0, (h - pc.height) // 2), 'right': (w - pc.width, (h - pc.height) // 2)}[where]
        out.alpha_composite(pc, (int(pos[0]), int(pos[1])))
    return out


def scaled(img, s):
    return img.resize((max(1, round(img.width * s)), max(1, round(img.height * s))), Image.LANCZOS)


def text(d, xy, s, font, fill, anchor='la', stroke=0, stroke_fill=(0, 0, 0), spacing=0):
    if spacing:
        x, y = xy
        total = sum(d.textlength(ch, font=font) + spacing for ch in s) - spacing
        if anchor[0] == 'm':
            x -= total / 2
        elif anchor[0] == 'r':
            x -= total
        for ch in s:
            d.text((x, y), ch, font=font, fill=fill, anchor='l' + anchor[1], stroke_width=stroke, stroke_fill=stroke_fill)
            x += d.textlength(ch, font=font) + spacing
        return
    d.text(xy, s, font=font, fill=fill, anchor=anchor, stroke_width=stroke, stroke_fill=stroke_fill)


def face_crop(key, face, size, bg=WINE):
    """대화 일러스트에서 얼굴 둘레를 정사각형으로 (둥근 테두리 안에 깐다)"""
    il = Image.open(G / f'illust/{key}.webp').convert('RGBA')
    fx, fy, fr = face
    r = fr * 1.3
    f = il.crop((int(fx - r), int(fy - r * 0.9), int(fx + r), int(fy + r * 1.1))).resize((size, size), Image.LANCZOS)
    out = Image.new('RGBA', (size, size), bg + (255,))
    out.alpha_composite(f)
    return out


def medallion(name, content, size):
    """둥근 테두리(name) 안에 content(정사각형 그림)를 둥글게 깔고 테두리를 얹은 그림, 한 변 size"""
    fr = kit(name)
    cx, cy, ri = KIT[name]['ring']
    s = size / fr.width
    fr = scaled(fr, s)
    d = int(ri * 2 * s) + 2
    c = content.resize((d, d), Image.LANCZOS)
    mask = Image.new('L', (d, d), 0)
    ImageDraw.Draw(mask).ellipse((0, 0, d - 1, d - 1), fill=255)
    out = Image.new('RGBA', fr.size)
    out.paste(c, (int(cx * s - d / 2), int(cy * s - d / 2)), mask)
    out.alpha_composite(fr)
    return out


def icon(name, size):
    return scaled(Image.open(K / f'icon_{name}.png').convert('RGBA'), size / 96)


def crest(nation, size, alpha=1.0):
    p = G / f'art/ui/nations/{nation}.png'
    if not nation or not p.exists():
        return None
    im = scaled(Image.open(p).convert('RGBA'), size / 512)
    if alpha < 1:
        a = np.array(im)
        a[..., 3] = (a[..., 3] * alpha).astype(np.uint8)
        im = Image.fromarray(a)
    return im


def shadow(img, blur=14, alpha=0.45, off=(8, 10)):
    sh = Image.new('RGBA', (img.width + 80, img.height + 80))
    m = img.getchannel('A').point(lambda v: int(v * alpha))
    sh.putalpha(0)
    sh.paste(Image.new('RGBA', img.size, (0, 0, 0, 255)), (40 + off[0], 40 + off[1]), m)
    return sh.filter(ImageFilter.GaussianBlur(blur))


# ------------------------------------------------------------ 바탕 (지금 도감 바탕을 그대로)
def paper_bg(field_top=WINE, field_bot=WINE_HI, edge=(560, 380)):
    yy = np.linspace(0, 1, H)[:, None, None]
    a = np.array([241, 237, 230], np.float32) * (1 - yy) + np.array([220, 213, 204], np.float32) * yy
    a = np.repeat(a, W, axis=1)
    img = Image.fromarray(a.astype(np.uint8)).convert('RGBA')
    d = ImageDraw.Draw(img)
    # 왼쪽 색 면(비스듬한 경계)
    poly = [(0, 0), (edge[0], 0), (edge[1], H), (0, H)]
    field = Image.new('RGBA', (W, H))
    grad = np.zeros((H, W, 4), np.uint8)
    t = np.linspace(0, 1, H)[:, None]
    for c in range(3):
        grad[..., c] = (field_top[c] * (1 - t) + field_bot[c] * t).astype(np.uint8)
    grad[..., 3] = 255
    m = Image.new('L', (W, H), 0)
    ImageDraw.Draw(m).polygon(poly, fill=255)
    field = Image.fromarray(grad)
    img.paste(field, (0, 0), m)
    d.line([(edge[0] + 14, 0), (edge[1] + 14, H)], fill=field_bot + (140,), width=3)
    d.line([(edge[0] + 26, 0), (edge[1] + 26, H)], fill=(176, 146, 96, 128), width=1)
    fab = Image.open(G / 'ui/fabric_overlay.png').convert('RGBA').resize((W, H))
    fa = np.array(fab).astype(np.float32)
    fa[..., 3] *= 0.3
    img.alpha_composite(Image.fromarray(fa.astype(np.uint8)))
    return img


def header(img, title, sub, x=40, y=26):
    d = ImageDraw.Draw(img)
    em = kit('emblem_compass')
    img.alpha_composite(scaled(em, 0.9), (x, y + 4))
    text(d, (x + 150, y + 44), title, DNF(44), IVORY, 'ls', stroke=3, stroke_fill=(40, 8, 12))
    text(d, (x + 152, y + 72), sub, SERIF(15), GOLD, 'ls', spacing=4)


def side_menu(img, items, active, x=56, y0=170, gap=78):
    d = ImageDraw.Draw(img)
    d.line([(x + 14, y0 - 20), (x + 14, y0 + gap * (len(items) - 1) + 40)], fill=GOLD + (150,), width=2)
    for i, (ko, en) in enumerate(items):
        y = y0 + i * gap
        if i == active:
            tab = nine('tab_active', 290)
            img.alpha_composite(tab, (x - 6, y - 8))
            text(d, (x + 128, y + 26), ko, DNF(26), IVORY, 'mm', stroke=2, stroke_fill=(40, 8, 12))
            text(d, (x + 128, y + 45), en, SERIF(11), GOLD, 'mm', spacing=3)
        else:
            d.polygon([(x + 14, y + 16), (x + 21, y + 24), (x + 14, y + 32), (x + 7, y + 24)], fill=GOLD)
            text(d, (x + 44, y + 32), ko, GOTB(24), IVORY + (200,), 'ls')


def top_right(img, gold=1250, talks=None):
    d = ImageDraw.Draw(img)
    x = W - 60
    st = icon('settings', 46)
    img.alpha_composite(st, (x - 46, 30))
    x -= 80
    pill = nine('btn_dark', 230)
    img.alpha_composite(pill, (x - 230, 22))
    img.alpha_composite(icon('gold', 44), (x - 222, 32))
    text(d, (x - 40, 55), f'{gold:,}', GOTB(26), IVORY, 'rm')
    if talks is not None:
        x -= 250
        img.alpha_composite(nine('btn_dark', 230), (x - 230, 22))
        text(d, (x - 115, 55), f'교류 기회  {talks[0]} / {talks[1]}', GOTB(22), (255, 214, 220), 'mm')


def hint(img, s, y=H - 40):
    d = ImageDraw.Draw(img)
    text(d, (W - 60, y), s, GOTB(21), INK_SUB, 'rs')


# ------------------------------------------------------------ 1. 도감 카드 목록
def card(c, lv, bond, joined, sel, scale=0.88, join_text=''):
    base = 'card_frame_selected' if sel else 'card_frame'
    fr = kit(base)
    info = KIT['card_frame']
    mask = Image.open(K / info['mask']).getchannel('A')
    ox, oy, ow, oh = info['opening']
    p = Image.open(G / f'art/ui/bond/portrait_{c["key"]}.webp').convert('RGBA')
    s = max(fr.width / p.width, (oh + 20) / p.height)
    p = p.resize((int(p.width * s), int(p.height * s)), Image.LANCZOS)
    pic = Image.new('RGBA', fr.size)
    pic.paste(p, ((fr.width - p.width) // 2, oy - 14))
    if not joined:   # 아직 합류 전: 어둡고 흐린 그림자
        a = np.array(pic).astype(np.float32)
        lum = a[..., :3].mean(-1, keepdims=True)
        a[..., :3] = lum * np.array([0.32, 0.22, 0.24])
        pic = Image.fromarray(a.astype(np.uint8)).filter(ImageFilter.GaussianBlur(1.5))
    pic.putalpha(Image.fromarray(np.minimum(np.array(pic.getchannel('A')), np.array(mask))))
    out = Image.new('RGBA', fr.size)
    out.alpha_composite(pic)
    # 그림 아래쪽을 살짝 어둡게(이름 띠가 읽히게)
    sh = np.zeros((fr.height, fr.width, 4), np.uint8)
    t = np.clip((np.arange(fr.height) - fr.height * 0.55) / (fr.height * 0.25), 0, 1)
    sh[..., 3] = (t[:, None] * 150).astype(np.uint8)
    sh_img = Image.fromarray(sh)
    sh_img.putalpha(Image.fromarray(np.minimum(np.array(sh_img.getchannel('A')), np.array(mask))))
    out.alpha_composite(sh_img)
    out.alpha_composite(fr)
    d = ImageDraw.Draw(out)
    sx, sy, sr = info['socket']
    cr = crest(c['nation'], int(sr * 2.1))
    if cr is None:
        d.ellipse((sx - sr, sy - sr, sx + sr, sy + sr), fill=(40, 12, 18, 255))
    else:
        out.alpha_composite(cr, (int(sx - cr.width / 2), int(sy - cr.height / 2)))
    bx, by, bw, bh = info['banner']
    text(d, (bx + bw / 2, by + bh * 0.66), c['name'], DNF(28), IVORY if joined else (150, 130, 120), 'mm', stroke=2, stroke_fill=(50, 8, 14))
    if joined:
        text(d, (ox + 26, oy + 112), f'Lv.{lv}', DNF(26), IVORY, 'ls', stroke=3, stroke_fill=(30, 6, 10))
        for i in range(5):   # 유대 단계
            x = fr.width / 2 + (i - 2) * 20
            y = by + 4
            on = i < bond
            d.polygon([(x, y - 7), (x + 5, y), (x, y + 7), (x - 5, y)], fill=ROSE if on else (60, 40, 36), outline=GOLD)
        rc = icon(f'role_{c["role"]}', 40)
        out.alpha_composite(rc, (fr.width - ox - 44, oy + 80))
    else:
        text(d, (fr.width / 2, oh * 0.55 + oy), '?', DNFB(70), (120, 96, 90), 'mm')
        text(d, (fr.width / 2, by - 14), join_text, GOTB(17), (220, 200, 180), 'mm')
    return scaled(out, scale)


def codex_list(out_path):
    cs = chars()
    state = {'adel': (12, 5, True), 'karin': (11, 2, True), 'lia': (6, 1, True), 'ersia': (5, 0, True), 'rosetta': (7, 3, True),
             'elli': (1, 0, False), 'bella': (1, 0, False), 'arcia': (1, 0, False)}
    joins = {'elli': '4장에 합류', 'bella': '3장에 합류', 'arcia': '이야기 진행 후 합류'}
    order = ['adel', 'karin', 'lia', 'ersia', 'rosetta', 'bella', 'elli', 'arcia']
    img = paper_bg(edge=(460, 300))
    header(img, '귀족 도감', 'NOBLE  CODEX')
    side_menu(img, [('귀족', 'NOBLES'), ('장비', 'ARMOURY'), ('교류', 'BONDS'), ('기록', 'RECORDS')], 0)
    top_right(img)
    d = ImageDraw.Draw(img)
    # 정렬 단추
    for i, s in enumerate(['▲  나라 순', '▼  역할']):
        b = nine('btn_dark', 190)
        x = 1530 + i * 200
        img.alpha_composite(scaled(b, 0.8), (x, 116))
        text(d, (x + 76, 142), s, GOTB(19), IVORY, 'mm')
    text(d, (560, 146), f'모은 귀족  {sum(1 for k in order if state[k][2])} / {len(order)}', GOTB(22), INK, 'ls')
    sel = 0
    cw, chh, gap = int(240 * 0.88), int(425 * 0.88), 30
    x0, y0 = 560, 180
    for i, k in enumerate(order):
        c = next(cc for cc in cs if cc['key'] == k)
        lv, bond, joined = state[k]
        cd = card(c, lv, bond, joined, i == sel, join_text=joins.get(k, ''))
        col, row = i % 5, i // 5
        x = x0 + col * (cw + gap)
        y = y0 + row * (chh + 26) - (10 if i == sel else 0)
        img.alpha_composite(shadow(cd, 12, 0.5 if i == sel else 0.35), (x - 40, y - 40))
        if i == sel:   # 고른 카드 둘레의 금빛
            gl = Image.new('RGBA', (cd.width + 60, cd.height + 60))
            m = cd.getchannel('A').filter(ImageFilter.MaxFilter(9))
            gl.paste(Image.new('RGBA', cd.size, (255, 214, 140, 255)), (30, 30), m)
            gl = gl.filter(ImageFilter.GaussianBlur(14))
            img.alpha_composite(gl, (x - 30, y - 30))
        img.alpha_composite(cd, (x, y))
    hint(img, '방향키  고르기      Enter  자세히 보기      Esc  돌아가기')
    img.convert('RGB').save(out_path, quality=88)


# ------------------------------------------------------------ 2. 도감 상세
def codex_detail(out_path, key='adel'):
    cs = chars()
    c = next(cc for cc in cs if cc['key'] == key)
    nat = NAT[c['nation']]
    top = tuple(int(nat['top'].lstrip('#')[i:i + 2], 16) for i in (0, 2, 4))
    bot = tuple(int(nat['bottom'].lstrip('#')[i:i + 2], 16) for i in (0, 2, 4))
    img = paper_bg(top, bot, edge=(770, 520))
    cr = crest(c['nation'], 560, 0.13)
    img.alpha_composite(cr, (10, 260))
    header(img, '귀족 도감', 'NOBLE  CODEX')
    side_menu(img, [('상세', 'DETAILS'), ('장비', 'ARMOURY'), ('교류', 'BONDS')], 0, y0=200)
    top_right(img)
    d = ImageDraw.Draw(img)
    # 인물(대표 그림 바꾸기 그대로)
    il = Image.open(G / 'illust/codex/adel_0.webp').convert('RGBA')
    h = 1300
    il = scaled(il, h / il.height)
    img.alpha_composite(shadow(il, 18, 0.22, (20, 16)), (int(760 - il.width / 2) - 40, 100 - 40))
    img.alpha_composite(il, (int(760 - il.width / 2), 100))
    # 이전·다음 화살표
    ar = kit('arrow_right')
    img.alpha_composite(ar.transpose(Image.FLIP_LEFT_RIGHT), (440, 520))
    img.alpha_composite(ar, (1000, 520))
    # 아래: 다른 귀족 고르기(작은 둥근 얼굴)
    keys = ['karin', 'adel', 'lia', 'ersia', 'rosetta']
    meds = ['medallion_plain'] * 5
    cx0 = 760 - 2 * 92
    for i, k in enumerate(keys):
        cc = next(x for x in cs if x['key'] == k)
        on = k == key
        size = 104 if on else 80
        m = medallion('medallion_rose' if on else 'medallion_plain', face_crop(k, cc['face'], 200), size)
        if not on:
            a = np.array(m).astype(np.float32)
            a[..., :3] *= 0.75
            m = Image.fromarray(a.astype(np.uint8))
        img.alpha_composite(m, (int(cx0 + i * 92 - size / 2), int(1000 - size / 2)))
    # 대표 그림 바꾸기 표시
    lab = nine('btn_dark', 260)
    img.alpha_composite(scaled(lab, 0.75), (760 - 98, 892))
    text(d, (760, 916), '◀  드레스  ·  갑옷  ▶', GOTB(19), IVORY, 'mm')
    # 오른쪽 정보
    x0 = 1160
    nm = medallion('medallion_rose', Image.new('RGBA', (200, 200), top + (255,)), 112)
    cr2 = crest(c['nation'], 74)
    nm.alpha_composite(cr2, (int(56 - 37), int(56 - 37)))
    img.alpha_composite(nm, (x0 - 16, 96))
    text(d, (x0 + 104, 150), c['full'], DNF(64), top, 'ls')
    text(d, (x0 + 108, 186), f'NOBLE  ◆  {nat["en"]}', SERIF(15), INK_SUB, 'ls', spacing=3)
    # 레벨과 경험치
    text(d, (x0, 240), 'Lv. 12', DNF(30), INK, 'ls')
    text(d, (1840, 240), '4,608 / 7,000', GOT(18), INK_SUB, 'rs')
    gauge(img, x0 - 10, 244, 700, 0.66, (246, 226, 166), (190, 150, 80))
    # 한 줄 소개
    note = nine('btn_crimson', 680)
    img.alpha_composite(scaled(note, 0.9), (x0 - 4, 300))
    text(d, (x0 + 306, 330), c['note'], GOTB(21), IVORY, 'mm')

    def section(y, ko, en):
        d.polygon([(x0, y - 7), (x0 + 7, y), (x0, y + 7), (x0 - 7, y)], fill=GOLD_DIM)
        text(d, (x0 + 18, y + 9), ko, DNF(26), INK, 'ls')
        text(d, (x0 + 18 + d.textlength(ko, font=DNF(26)) + 12, y + 8), en, SERIF(13), INK_SUB, 'ls', spacing=3)
        d.line([(x0 + 150, y + 2), (1840, y + 2)], fill=GOLD_DIM + (160,), width=1)

    section(410, '능력치', 'STATUS')
    stats = [('hp', '체력', c['hp'], 140, c['hp']), ('atk', '공격력', c['atk'], 1.5, c['atk'] * 100), ('speed', '이동 속도', c['speed'], 700, c['speed']),
             ('tempo', '공격 속도', c['tempo'], 1.3, c['tempo'] * 100), ('reach', '사거리', c['reach'], 1.4, c['reach'] * 100)]
    for i, (ic, ko, v, mx, shown) in enumerate(stats):
        y = 444 + i * 44
        img.alpha_composite(icon(ic, 36), (x0, y))
        text(d, (x0 + 50, y + 26), ko, GOTB(21), INK, 'ls')
        d.line([(x0 + 180, y + 18), (1700, y + 18)], fill=(200, 190, 180), width=1)
        bw = int(300 * min(1, v / mx))
        d.rounded_rectangle((1380, y + 12, 1380 + 300, y + 24), 5, fill=(INK[0], INK[1], INK[2], 30))
        d.rounded_rectangle((1380, y + 12, 1380 + bw, y + 24), 5, fill=bot)
        text(d, (1840, y + 27), f'{round(shown):,}', GOTB(24), INK, 'rs')
    section(690, '기술', 'SKILLS')
    moves = [('K', c['skills'][0], 'atk'), ('L', c['skills'][1], 'tempo'), ('오의', c['ult'], 'role_control')]
    for i, (k, nm2, ic) in enumerate(moves):
        x = x0 + i * 230
        disk = Image.new('RGBA', (200, 200), top + (255,))
        ImageDraw.Draw(disk).ellipse((20, 20, 180, 180), fill=bot + (255,))
        m = medallion('medallion_plain', disk, 104)
        m.alpha_composite(icon(ic, 54), (25, 25))
        img.alpha_composite(m, (x, 712))
        badge = DNF(20)
        text(d, (x + 52, 712 + 98), k, badge, IVORY, 'mm', stroke=3, stroke_fill=top)
        text(d, (x + 116, 754), nm2, GOTB(22), INK, 'ls')
        text(d, (x + 116, 782), ['기술 1', '기술 2', '오의'][i], GOT(17), INK_SUB, 'ls')
    # 교대 효과
    text(d, (x0, 870), '교대 효과', GOTB(20), INK_SUB, 'ls')
    text(d, (x0 + 110, 870), c['buff'], GOTB(22), INK, 'ls')
    # 단추
    b1 = nine('btn_gold', 330)
    b2 = nine('btn_crimson', 330)
    img.alpha_composite(b1, (x0 - 6, 930))
    img.alpha_composite(b2, (x0 + 344, 930))
    text(d, (x0 + 159, 962), '스테이터스', DNF(26), (60, 30, 14), 'mm')
    text(d, (x0 + 509, 962), '장비', DNF(26), IVORY, 'mm')
    hint(img, '← →  그림 바꾸기      ↑ ↓  귀족      Esc  목록으로', y=H - 24)
    img.convert('RGB').save(out_path, quality=88)


# ------------------------------------------------------------ 3. 전투 화면
def gauge(img, x, y, w, k, c1, c2, label=None):
    """게이지: 틀 안쪽 칸(inner)에 채움을 그리고 틀을 얹는다"""
    fr = nine('gauge_frame', w)
    i0, i1 = KIT['gauge_frame']['inner']
    ml = KIT['gauge_frame']['margin'][0]
    ih = i1 - i0 + 2
    iw = w - 2 * ml + 16
    back = Image.new('RGBA', (iw, ih), (14, 10, 12, 170))
    img.alpha_composite(back, (x + ml - 8, y + i0 - 1))
    fw = int(iw * max(0.0, min(1.0, k)))
    if fw > 0:
        t = np.linspace(0, 1, ih)[:, None]
        fill = np.zeros((ih, fw, 4), np.uint8)
        for c in range(3):
            fill[..., c] = (c1[c] * (1 - t) + c2[c] * t).astype(np.uint8)
        fill[..., 3] = 255
        fill[: max(1, ih // 4), :, :3] = np.minimum(255, fill[: max(1, ih // 4), :, :3].astype(int) + 40)   # 윗부분 윤기
        img.alpha_composite(Image.fromarray(fill), (x + ml - 8, y + i0 - 1))
    img.alpha_composite(fr, (x, y))
    if label:
        d = ImageDraw.Draw(img)
        text(d, (x + w / 2, y + (i0 + i1) / 2 + 7), label, GOTB(17), IVORY, 'ms', stroke=2, stroke_fill=(20, 6, 8))
    return fr.height


def battle(src, out_path):
    cs = chars()
    img = Image.open(src).convert('RGBA')
    d = ImageDraw.Draw(img)
    adel = next(c for c in cs if c['key'] == 'adel')
    # 왼쪽 위: 조종 귀족
    big = medallion('portrait_ring_big', face_crop('adel', adel['face'], 300, (92, 14, 22)), 156)
    img.alpha_composite(big, (18, 12))
    text(d, (176, 52), adel['name'], DNF(32), IVORY, 'ls', stroke=3, stroke_fill=(30, 6, 10))
    text(d, (180 + d.textlength(adel['name'], font=DNF(32)) + 10, 50), 'Lv.12', DNF(20), GOLD_HI, 'ls', stroke=2, stroke_fill=(30, 6, 10))
    gauge(img, 168, 50, 400, 0.82, (226, 64, 84), (150, 18, 34), '82 / 100')
    # 기술 둘 + 오의 구슬
    for i, (k, ic, cd) in enumerate([('K', 'atk', 0.0), ('L', 'tempo', 0.55)]):
        disk = Image.new('RGBA', (200, 200), (40, 10, 16, 255))
        dd = ImageDraw.Draw(disk)
        dd.ellipse((14, 14, 186, 186), fill=(110, 20, 32, 255))
        m = medallion('medallion_plain', disk, 78)
        m.alpha_composite(icon(ic, 42), (18, 16))
        if cd > 0:   # 재사용 대기: 어두운 부채꼴
            sh = Image.new('RGBA', m.size)
            ImageDraw.Draw(sh).pieslice((6, 6, 72, 72), -90, -90 + 360 * cd, fill=(0, 0, 0, 160))
            m.alpha_composite(sh)
        x = 176 + i * 88
        img.alpha_composite(m, (x, 104))
        text(d, (x + 39, 104 + 78), k, DNF(20), IVORY, 'ms', stroke=3, stroke_fill=(30, 6, 10))
        if cd > 0:
            text(d, (x + 39, 150), '2.1', DNF(20), IVORY, 'ms', stroke=2, stroke_fill=(0, 0, 0))
    orb = kit('orb_frame')
    s = 112 / orb.width
    orb = scaled(orb, s)
    ox, oy, orr = [v * s for v in KIT['orb_frame']['ring']]
    k = 0.7
    liq = np.zeros((orb.height, orb.width, 4), np.uint8)
    yy, xx = np.mgrid[0:orb.height, 0:orb.width]
    inside = (xx - ox) ** 2 + (yy - oy) ** 2 <= (orr + 1) ** 2
    level = oy + orr - 2 * orr * k
    filled = inside & (yy >= level)
    liq[filled] = (230, 150, 60, 235)
    liq[inside & ~filled] = (70, 22, 34, 120)
    glow = Image.fromarray(liq)
    g2 = Image.new('RGBA', orb.size)
    ImageDraw.Draw(g2).ellipse((ox - orr * 0.6, level - 6, ox + orr * 0.6, level + orr * 0.9), fill=(255, 226, 150, 150))
    glow.alpha_composite(g2.filter(ImageFilter.GaussianBlur(6)))
    a = np.array(glow)
    a[..., 3] = np.where(inside, a[..., 3], 0)
    glow = Image.fromarray(a)
    glow.alpha_composite(orb)
    img.alpha_composite(glow, (356, 90))
    text(d, (356 + orb.width / 2, 90 + oy + 8), 'O', DNF(26), IVORY, 'ms', stroke=3, stroke_fill=(60, 20, 10))
    text(d, (356 + orb.width / 2, 222), adel['ult'], GOTB(17), GOLD_HI, 'ms', stroke=2, stroke_fill=(20, 6, 8))
    # 대기 귀족
    karin = next(c for c in cs if c['key'] == 'karin')
    for i, (c, med, keyn, state) in enumerate([(karin, 'medallion_lily', '2', '대기'), (next(x for x in cs if x['key'] == 'lia'), 'medallion_moon', '3', '휴식 4초')]):
        x, y = 22 + i * 110, 236
        m = medallion(med, face_crop(c['key'], c['face'], 200, (60, 14, 20)), 96)
        if state != '대기':
            a = np.array(m).astype(np.float32)
            a[..., :3] *= 0.55
            m = Image.fromarray(a.astype(np.uint8))
        img.alpha_composite(m, (x, y))
        text(d, (x + 14, y + 26), keyn, DNF(24), GOLD_HI, 'ls', stroke=3, stroke_fill=(30, 6, 10))
        hpw = 70
        d.rounded_rectangle((x + 13, y + 96, x + 13 + hpw, y + 102), 3, fill=(20, 8, 10, 200))
        d.rounded_rectangle((x + 13, y + 96, x + 13 + int(hpw * (1.0 if i == 0 else 0.4)), y + 102), 3, fill=(226, 64, 84))
        text(d, (x + 48, y + 122), state, GOTB(16), IVORY, 'ms', stroke=2, stroke_fill=(20, 6, 8))
    d.polygon([(30, 383), (36, 389), (30, 395), (24, 389)], fill=GOLD_HI)
    text(d, (44, 396), 'I  교대 가능', GOTB(19), GOLD_HI, 'ls', stroke=2, stroke_fill=(20, 6, 8))
    # 위 가운데: 스테이지와 성문
    em = scaled(kit('emblem_compass'), 0.62)
    title = '1-1  새벽의 선봉'
    tw = d.textlength(title, font=DNF(30))
    img.alpha_composite(em, (int(W / 2 - tw / 2 - em.width - 14), 22))
    text(d, (W / 2, 52), title, DNF(30), GOLD_HI, 'ms', stroke=3, stroke_fill=(40, 10, 14))
    text(d, (W / 2 + tw / 2 + 18, 52), '제 3 파 / 3', DNF(22), IVORY, 'ls', stroke=3, stroke_fill=(40, 10, 14))
    gauge(img, 700, 52, 560, 1.0, (246, 226, 166), (190, 150, 80), '성문  300 / 300')
    img.alpha_composite(icon('defense', 52), (650, 54))
    # 오른쪽 위: 남은 적, 콤보
    pill = nine('btn_dark', 220)
    img.alpha_composite(pill, (W - 250, 22))
    text(d, (W - 140, 55), '남은 적  9', GOTB(24), IVORY, 'mm')
    text(d, (W - 60, 290), '28', DNFB(110), GOLD_HI, 'rs', stroke=5, stroke_fill=(110, 16, 26))
    text(d, (W - 60, 334), 'HIT', DNF(40), IVORY, 'rs', stroke=4, stroke_fill=(110, 16, 26))
    # 아래: 조작 안내(어두운 띠 위)
    band = np.zeros((70, W, 4), np.uint8)
    band[..., 3] = np.linspace(0, 170, 70)[:, None].astype(np.uint8)
    img.alpha_composite(Image.fromarray(band), (0, H - 70))
    keys = [('A/D', '이동'), ('Space', '점프'), ('J', '공격'), ('K·L', '기술'), ('O', '오의'), ('Shift', '대시'), ('I', '교대'), ('Esc', '일시 정지')]
    x = 40
    for k2, s2 in keys:
        kw = d.textlength(k2, font=GOTB(18)) + 20
        d.rounded_rectangle((x, H - 46, x + kw, H - 18), 6, outline=GOLD + (220,), width=1, fill=(30, 10, 14, 170))
        text(d, (x + kw / 2, H - 25), k2, GOTB(18), GOLD_HI, 'ms')
        text(d, (x + kw + 8, H - 25), s2, GOT(19), IVORY, 'ls')
        x += kw + 8 + d.textlength(s2, font=GOT(19)) + 26
    img.convert('RGB').save(out_path, quality=88)


if __name__ == '__main__':
    codex_list(R / 'docs/img/ui2_codex_list.jpg')
    codex_detail(R / 'docs/img/ui2_codex_detail.jpg')
    if len(sys.argv) > 1:
        battle(sys.argv[1], R / 'docs/img/ui2_battle.jpg')
    print('ok')
