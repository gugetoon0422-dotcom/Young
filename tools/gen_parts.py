#!/usr/bin/env python3
"""전투 캐릭터의 부위별 임시 도트 그림을 만든다 (docs/ART_PARTS.md 규격).

본 제작에서는 일러스트 스레드가 그린 부위 그림이 이 자리에 들어간다.
여기서 만드는 그림은 체형과 색만 다른 임시 그림이다.
출력: game/art/<캐릭터 키>/*.png
"""
import os
from PIL import Image, ImageDraw

ROOT = os.path.join(os.path.dirname(__file__), '..', 'game', 'art')
SKIN, SKIN_D = (255, 226, 210, 255), (232, 184, 172, 255)
GOLD = (236, 196, 104, 255)
STEEL, STEEL_D = (236, 244, 255, 255), (150, 172, 204, 255)
WOOD = (120, 84, 56, 255)


def rgb(h):
    h = h.lstrip('#')
    return (int(h[0:2], 16), int(h[2:4], 16), int(h[4:6], 16), 255)


def shade(c, k):
    return (max(0, min(255, int(c[0] * k))), max(0, min(255, int(c[1] * k))), max(0, min(255, int(c[2] * k))), 255)


# 캐릭터별 색: 머리카락, 눈, 상의, 치마, 치맛단, 소매, 다리, 신발, 리본, 무기
CHARS = {
    'adel': dict(hair='#be1c58', eye='#ff6c9e', top='#8c1a3a', skirt='#f4e6cc', band='#8c1a3a', sleeve='#f4e6cc', leg='#d2ba9c', shoe='#8c1a3a', ribbon='#b83052', weapon='rapier'),
    'isol': dict(hair='#23232c', eye='#7fb0a8', top='#16464a', skirt='#1b5257', band='#c9d0d0', sleeve='#16464a', leg='#9a9aa6', shoe='#16464a', ribbon='#c9d0d0', weapon='greatsword'),
    'sera': dict(hair='#3a2b55', eye='#b79bff', top='#b79be8', skirt='#d6c2f4', band='#8b6fcf', sleeve='#f6f0ff', leg='#f2ecf8', shoe='#b79be8', ribbon='#6b3fd1', weapon='staff'),
    'brun': dict(hair='#7a5236', eye='#a8704a', top='#7a5238', skirt='#8a6044', band='#f3ead8', sleeve='#f3ead8', leg='#2e2622', shoe='#3a2a22', ribbon='#e0c080', weapon='halberd'),
    'karin': dict(hair='#d8b45a', eye='#5aa8ff', top='#2f4f9a', skirt='#e8ecf4', band='#2f4f9a', sleeve='#c8d0e0', leg='#c8d0e0', shoe='#2a3560', ribbon='#5aa8ff', weapon='sword'),
}

HEAD = [
    ".....hhhhhhhh.......",
    "...hhhHHHHhhhhh.....",
    "..hhhHHHhhhhhhhh....",
    ".hhhHHhhhhhhhhhhh...",
    ".hhhhhhhhhhhhhhhhh..",
    "dhhhhhhhhhhhhhhhhh..",
    "dhhhhhhhhshhhhshhh..",
    "dhhhhhhsshssshsshh..",
    "dhhhhhssssssssssshh.",
    "dhhhhssseessssees...",
    "ddhhhssepwsssepws...",
    "ddhhhsbsssssssbss...",
    ".ddhhSsssssssmss....",
    ".ddhhSSsssssssS.....",
    "..dhh.SSsssss.......",
    "..ddh...SSs.........",
    "...dh...............",
]


def outline(im, line):
    w, h = im.size
    out = Image.new('RGBA', (w + 2, h + 2), (0, 0, 0, 0))
    out.paste(im, (1, 1))
    src = out.load()
    res = out.copy()
    dst = res.load()
    for y in range(h + 2):
        for x in range(w + 2):
            if src[x, y][3] == 0:
                for dx, dy in ((1, 0), (-1, 0), (0, 1), (0, -1)):
                    nx, ny = x + dx, y + dy
                    if 0 <= nx < w + 2 and 0 <= ny < h + 2 and src[nx, ny][3] > 0:
                        dst[x, y] = line
                        break
    return res


def canvas(w, h):
    im = Image.new('RGBA', (w, h), (0, 0, 0, 0))
    return im, ImageDraw.Draw(im)


def weapon(kind, c):
    """아래를 향해 그린다. 손잡이(관절)는 저장 후 (가로 가운데, 3)."""
    if kind == 'rapier':
        im, d = canvas(5, 38)
        d.rectangle((2, 0, 2, 4), fill=shade(c, 0.6))
        d.rectangle((0, 4, 4, 5), fill=GOLD)
        d.rectangle((1, 6, 2, 34), fill=STEEL)
        d.line((1, 6, 1, 30), fill=STEEL_D)
        d.line((2, 35, 2, 36), fill=STEEL)
    elif kind == 'sword':
        im, d = canvas(7, 36)
        d.rectangle((3, 0, 3, 4), fill=shade(c, 0.6))
        d.rectangle((0, 4, 6, 5), fill=GOLD)
        d.rectangle((2, 6, 4, 31), fill=STEEL)
        d.line((2, 6, 2, 30), fill=STEEL_D)
        d.polygon([(2, 32), (4, 32), (3, 35)], fill=STEEL)
    elif kind == 'greatsword':
        im, d = canvas(9, 50)
        d.rectangle((4, 0, 4, 6), fill=shade(c, 0.6))
        d.rectangle((0, 6, 8, 8), fill=GOLD)
        d.rectangle((2, 9, 6, 44), fill=STEEL)
        d.line((2, 9, 2, 44), fill=STEEL_D)
        d.line((4, 10, 4, 42), fill=c)
        d.polygon([(2, 45), (6, 45), (4, 49)], fill=STEEL)
    elif kind == 'staff':
        im, d = canvas(9, 50)
        d.rectangle((4, 0, 4, 40), fill=GOLD)
        d.ellipse((1, 40, 7, 46), fill=c)
        d.point((3, 42), fill=(255, 255, 255, 255))
        d.arc((0, 38, 8, 48), 200, 340, fill=GOLD)
    else:  # halberd
        im, d = canvas(11, 54)
        d.rectangle((5, 0, 5, 44), fill=WOOD)
        d.polygon([(4, 44), (6, 44), (5, 53)], fill=STEEL)
        d.polygon([(6, 36), (10, 38), (10, 46), (6, 44)], fill=STEEL)
        d.line((6, 36, 10, 38), fill=STEEL_D)
        d.rectangle((4, 34, 6, 35), fill=GOLD)
    return im


def make(key, p):
    out = os.path.join(ROOT, key)
    os.makedirs(out, exist_ok=True)
    hair, top, skirt, band = rgb(p['hair']), rgb(p['top']), rgb(p['skirt']), rgb(p['band'])
    sleeve, leg, shoe, ribbon, eye = rgb(p['sleeve']), rgb(p['leg']), rgb(p['shoe']), rgb(p['ribbon']), rgb(p['eye'])
    line = shade(hair, 0.28) if sum(hair[:3]) > 200 else (24, 18, 30, 255)

    def save(im, name):
        outline(im, line).save(os.path.join(out, name + '.png'))

    pal = {'.': (0, 0, 0, 0), 'h': hair, 'H': shade(hair, 1.35), 'd': shade(hair, 0.66), 's': SKIN, 'S': SKIN_D,
           'e': shade(eye, 0.45), 'p': eye, 'w': (255, 255, 255, 255), 'm': (196, 70, 92, 255), 'b': (255, 164, 176, 255)}
    im = Image.new('RGBA', (20, len(HEAD)), (0, 0, 0, 0))
    px = im.load()
    for y, r in enumerate(HEAD):
        for x, c in enumerate(r):
            px[x, y] = pal[c]
    save(im, 'head')

    im, d = canvas(12, 20)
    d.rectangle((5, 0, 7, 2), fill=SKIN_D)
    d.polygon([(1, 3), (10, 3), (10, 9), (8, 19), (3, 19), (1, 9)], fill=top)
    d.polygon([(1, 3), (3, 3), (4, 19), (3, 19), (1, 9)], fill=shade(top, 0.7))
    d.rectangle((3, 3, 8, 5), fill=sleeve)
    d.line((6, 6, 6, 18), fill=GOLD)
    d.rectangle((3, 17, 8, 19), fill=shade(top, 0.7))
    save(im, 'torso')

    im, d = canvas(32, 27)
    d.polygon([(12, 0), (19, 0), (26, 9), (31, 23), (31, 26), (0, 26), (0, 23), (5, 9)], fill=skirt)
    d.polygon([(12, 0), (14, 0), (6, 26), (0, 26), (0, 23), (5, 9)], fill=shade(skirt, 0.82))
    d.polygon([(14, 0), (17, 0), (20, 22), (11, 22)], fill=band)
    d.rectangle((0, 23, 31, 26), fill=band)
    d.line((0, 23, 31, 23), fill=GOLD)
    d.line((23, 8, 27, 22), fill=shade(skirt, 0.82))
    save(im, 'skirt')

    im, d = canvas(6, 11)
    d.ellipse((0, 0, 5, 6), fill=sleeve)
    d.rectangle((1, 5, 4, 10), fill=sleeve)
    d.rectangle((1, 8, 4, 9), fill=top)
    save(im, 'arm_upper')

    im, d = canvas(4, 11)
    d.rectangle((0, 0, 3, 1), fill=sleeve)
    d.rectangle((1, 2, 2, 7), fill=SKIN)
    d.rectangle((0, 7, 3, 10), fill=SKIN)
    d.point((0, 9), fill=SKIN_D)
    save(im, 'arm_lower')

    im, d = canvas(5, 18)
    d.rectangle((0, 0, 4, 17), fill=shade(leg, 0.86))
    d.line((3, 0, 3, 17), fill=leg)
    save(im, 'leg_upper')

    im, d = canvas(9, 20)
    d.rectangle((0, 0, 3, 15), fill=shade(leg, 0.86))
    d.line((2, 0, 2, 14), fill=leg)
    d.polygon([(0, 15), (4, 15), (8, 18), (8, 19), (0, 19)], fill=shoe)
    d.point((4, 16), fill=GOLD)
    save(im, 'leg_lower')

    im, d = canvas(9, 14)
    d.polygon([(2, 0), (6, 0), (8, 5), (7, 11), (4, 13), (1, 11), (0, 5)], fill=hair)
    d.polygon([(2, 0), (3, 0), (2, 12), (1, 11), (0, 5)], fill=shade(hair, 0.66))
    d.line((5, 2, 6, 8), fill=shade(hair, 1.35))
    save(im, 'hair_seg')

    im, d = canvas(4, 9)
    d.polygon([(1, 0), (2, 0), (3, 8), (0, 8)], fill=ribbon)
    d.line((0, 8, 1, 0), fill=shade(ribbon, 0.75))
    save(im, 'ribbon_seg')

    save(weapon(p['weapon'], rgb(p['top'])), 'weapon')


for k, v in CHARS.items():
    make(k, v)
    print('wrote', k)
