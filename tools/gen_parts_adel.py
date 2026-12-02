#!/usr/bin/env python3
"""전투 캐릭터 시험용: 아델하이트의 부위별 도트 그림을 만든다.

기준: 4등신, 키 약 78도트. 1픽셀 = 1도트, 계단 현상 제거(안티에일리어싱) 없음.
본 제작에서는 일러스트 스레드가 그린 부위 그림이 이 자리에 들어간다. 지금 그림은 임시다.
출력: game/art/adel/*.png
"""
import os
from PIL import Image, ImageDraw

OUT = os.path.join(os.path.dirname(__file__), '..', 'game', 'art', 'adel')
os.makedirs(OUT, exist_ok=True)

LINE = (52, 12, 34, 255)
PAL = {
    '.': (0, 0, 0, 0),
    'h': (190, 28, 88, 255), 'H': (244, 92, 140, 255), 'd': (128, 16, 62, 255),      # 머리카락
    's': (255, 226, 210, 255), 'S': (232, 184, 172, 255),                              # 피부
    'e': (118, 14, 60, 255), 'w': (255, 255, 255, 255), 'p': (255, 108, 158, 255),     # 눈
    'm': (196, 70, 92, 255), 'b': (255, 164, 176, 255),                                # 입, 홍조
}
WINE, WINE_D, WINE_L = (140, 26, 58, 255), (96, 14, 40, 255), (184, 48, 82, 255)
CREAM, CREAM_D = (244, 230, 204, 255), (210, 186, 156, 255)
GOLD = (236, 196, 104, 255)
SKIN, SKIN_D = PAL['s'], PAL['S']
STEEL, STEEL_D = (236, 244, 255, 255), (150, 172, 204, 255)
HAIR, HAIR_D, HAIR_L = PAL['h'], PAL['d'], PAL['H']


def outline(im):
    """투명 픽셀 중 불투명 픽셀과 맞닿은 곳에 외곽선을 두른다."""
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
                        dst[x, y] = LINE
                        break
    return res


def save(im, name, ol=True):
    (outline(im) if ol else im).save(os.path.join(OUT, name + '.png'))


def canvas(w, h):
    im = Image.new('RGBA', (w, h), (0, 0, 0, 0))
    return im, ImageDraw.Draw(im)


def from_ascii(rows):
    w = max(len(r) for r in rows)
    im = Image.new('RGBA', (w, len(rows)), (0, 0, 0, 0))
    px = im.load()
    for y, r in enumerate(rows):
        for x, c in enumerate(r):
            px[x, y] = PAL[c]
    return im


# ── 머리: 오른쪽을 보는 반측면. 저장 후 목 관절은 (10, 18) ──
save(from_ascii([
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
]), 'head')

# ── 몸통: 와인색 보디스. 아래 가운데가 골반 ──
im, d = canvas(12, 20)
d.rectangle((5, 0, 7, 2), fill=SKIN_D)
d.polygon([(1, 3), (10, 3), (10, 9), (8, 19), (3, 19), (1, 9)], fill=WINE)
d.polygon([(1, 3), (3, 3), (4, 19), (3, 19), (1, 9)], fill=WINE_D)
d.rectangle((3, 3, 8, 5), fill=CREAM)
d.line((6, 6, 6, 18), fill=GOLD)
d.point((6, 5), fill=(255, 110, 150, 255))
d.rectangle((3, 17, 8, 19), fill=WINE_D)
save(im, 'torso')

# ── 치마: 크림색 종 모양 + 와인색 단 ──
im, d = canvas(32, 27)
d.polygon([(12, 0), (19, 0), (26, 9), (31, 23), (31, 26), (0, 26), (0, 23), (5, 9)], fill=CREAM)
d.polygon([(12, 0), (14, 0), (6, 26), (0, 26), (0, 23), (5, 9)], fill=CREAM_D)
d.polygon([(14, 0), (17, 0), (20, 22), (11, 22)], fill=WINE)
d.rectangle((0, 23, 31, 26), fill=WINE)
d.line((0, 23, 31, 23), fill=GOLD)
d.line((23, 8, 27, 22), fill=CREAM_D)
save(im, 'skirt')

# ── 팔 위쪽: 퍼프 소매 ──
im, d = canvas(6, 11)
d.ellipse((0, 0, 5, 6), fill=CREAM)
d.rectangle((1, 5, 4, 10), fill=CREAM)
d.rectangle((1, 8, 4, 9), fill=WINE)
d.point((1, 2), fill=CREAM_D)
save(im, 'arm_upper')

# ── 팔 아래쪽 + 손 ──
im, d = canvas(4, 11)
d.rectangle((0, 0, 3, 1), fill=CREAM)
d.rectangle((1, 2, 2, 7), fill=SKIN)
d.rectangle((0, 7, 3, 10), fill=SKIN)
d.point((0, 9), fill=SKIN_D)
save(im, 'arm_lower')

# ── 다리 위쪽 / 아래쪽(구두는 오른쪽을 향함) ──
im, d = canvas(5, 18)
d.rectangle((0, 0, 4, 17), fill=CREAM_D)
d.line((3, 0, 3, 17), fill=CREAM)
save(im, 'leg_upper')
im, d = canvas(9, 20)
d.rectangle((0, 0, 3, 15), fill=CREAM_D)
d.line((2, 0, 2, 14), fill=CREAM)
d.polygon([(0, 15), (4, 15), (8, 18), (8, 19), (0, 19)], fill=WINE)
d.point((4, 16), fill=GOLD)
save(im, 'leg_lower')

# ── 긴 머리카락 한 마디 (세 마디를 이어 붙여 굽이친다) ──
im, d = canvas(9, 14)
d.polygon([(2, 0), (6, 0), (8, 5), (7, 11), (4, 13), (1, 11), (0, 5)], fill=HAIR)
d.polygon([(2, 0), (3, 0), (2, 12), (1, 11), (0, 5)], fill=HAIR_D)
d.line((5, 2, 6, 8), fill=HAIR_L)
save(im, 'hair_seg')

# ── 허리 리본 한 마디 ──
im, d = canvas(4, 9)
d.polygon([(1, 0), (2, 0), (3, 8), (0, 8)], fill=WINE_L)
d.line((0, 8, 1, 0), fill=WINE)
save(im, 'ribbon_seg')

# ── 세검: 아래를 향해 그림 ──
im, d = canvas(5, 38)
d.rectangle((2, 0, 2, 4), fill=WINE_D)
d.rectangle((0, 4, 4, 5), fill=GOLD)
d.rectangle((1, 6, 2, 34), fill=STEEL)
d.line((1, 6, 1, 30), fill=STEEL_D)
d.point((2, 35), fill=STEEL)
d.point((2, 36), fill=STEEL)
save(im, 'rapier')

print('wrote parts to', os.path.normpath(OUT))
