#!/usr/bin/env python3
"""실제 그림이 아직 없는 전투 캐릭터의 임시 부위 그림을 만든다 (1920×1080 규격, docs/ART_PARTS_1080.md).

일러스트 스레드가 그린 부위 그림이 들어온 캐릭터는 아래 CHARS 에서 뺀다. (카린은 실제 그림이 있어 빠져 있다.)
여기서 만드는 그림은 체형과 색만 다른 임시 그림이다. 작게 그린 것을 키워 쓴다. 실제 그림이 들어 있는 폴더는 덮어쓰지 않는다.
출력: game/art/<캐릭터 키>/1080/*.png 와 parts.json
"""
import json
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
    # 확정 인물의 임시 전투 그림 (일러스트 색을 따름. 실제 부위 그림이 들어오면 여기서 뺀다)
    'elli': dict(hair='#e8dcc0', eye='#7fd0d8', top='#f4ecd8', skirt='#fbf6ea', band='#e0c080', sleeve='#fbf6ea', leg='#f2e6d8', shoe='#e0c080', ribbon='#7fd0d8', weapon='staff'),
    'bella': dict(hair='#2a2030', eye='#b06cff', top='#5a2a7a', skirt='#4a2068', band='#c9a040', sleeve='#5a2a7a', leg='#e8c8b8', shoe='#c9a040', ribbon='#7a4ad0', weapon='sword'),
    'lia': dict(hair='#e0c070', eye='#ff8a9a', top='#5a3a7a', skirt='#3a2a44', band='#d0a850', sleeve='#f2ecf0', leg='#4a3a40', shoe='#5a3a7a', ribbon='#2a2030', weapon='staff'),
    'arcia': dict(hair='#c0304a', eye='#ffc04a', top='#8a1a2a', skirt='#a02030', band='#d0a040', sleeve='#8a1a2a', leg='#e8c8b8', shoe='#2a1a1a', ribbon='#d0a040', weapon='rapier'),
    'ersia': dict(hair='#c8c4c0', eye='#9fd060', top='#4a7a3a', skirt='#5a8a44', band='#d0a850', sleeve='#b8bcc8', leg='#4a3a30', shoe='#d0a850', ribbon='#3a6a34', weapon='staff'),
    'rosetta': dict(hair='#b0b0b8', eye='#ffb040', top='#4a3a30', skirt='#3a3030', band='#8a8a94', sleeve='#9a9aa6', leg='#8a8a94', shoe='#5a5a64', ribbon='#b0b0b8', weapon='sword'),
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


K = 3.24  # 작게 그린 그림(키 73) → 1920×1080 기준(키 236 안팎)


def P(x, y):
    """작게 그린 그림(외곽선 포함)의 관절 위치를 1080 기준으로 옮긴다."""
    return [(x - 1) * K + 1, (y - 1) * K + 1]


BONES = {
    "pelvis": ["", [0, -36], "root"], "torso": ["pelvis", [0, -1], "up"], "head": ["torso", [1, -19], "up"],
    "afu": ["torso", [4, -15], "down"], "afl": ["afu", [0, 8], "down"], "wp": ["afl", [0, 9], "down"],
    "abu": ["torso", [-3, -15], "down"], "abl": ["abu", [0, 8], "down"],
    "lfu": ["pelvis", [3, 0], "down"], "lfl": ["lfu", [0, 16], "down"], "lbu": ["pelvis", [-2, 0], "down"], "lbl": ["lbu", [0, 16], "down"],
    "skirt": ["pelvis", [0, -4], "chain"],
    "hair1": ["head", [-6, -8], "chain"], "hair2": ["hair1", [0, 10], "chain"], "hair3": ["hair2", [0, 10], "chain"],
    "rib1": ["pelvis", [-4, -5], "chain"], "rib2": ["rib1", [0, 7], "chain"], "rib3": ["rib2", [0, 7], "chain"],
    "ribb1": ["pelvis", [-6, -4], "chain"], "ribb2": ["ribb1", [0, 7], "chain"],
}
DRAW = [["ribb1", "ribbon_seg", 0.8], ["ribb2", "ribbon_seg", 0.8], ["hair1", "hair_seg", 0.86], ["hair2", "hair_seg", 0.86], ["hair3", "hair_seg", 0.86],
        ["abu", "arm_upper", 0.8], ["abl", "arm_lower", 0.8], ["lbu", "leg_upper", 0.8], ["lbl", "leg_lower", 0.8], ["lfu", "leg_upper", 1.0], ["lfl", "leg_lower", 1.0],
        ["torso", "torso", 1.0], ["skirt", "skirt", 1.0], ["rib1", "ribbon_seg", 1.0], ["rib2", "ribbon_seg", 1.0], ["rib3", "ribbon_seg", 1.0],
        ["head", "head", 1.0], ["wp", "weapon", 1.0], ["afu", "arm_upper", 1.0], ["afl", "arm_lower", 1.0]]
PIVOTS = {"head": P(10, 17), "torso": P(7, 20), "skirt": P(17, 2), "arm_upper": P(4, 3), "arm_lower": P(3, 2), "leg_upper": P(3.5, 2),
          "leg_lower": P(3, 2), "hair_seg": P(5, 2), "ribbon_seg": P(2.5, 1),
          "skirt_run_a": P(23, 2), "skirt_run_b": P(23, 2),
          "torso_back": P(6, 20), "torso_front": P(7, 20), "arm_lower_fore": P(3.5, 2), "weapon_fore": P(4.5, 3)}


def make(key, p):
    out = os.path.join(ROOT, key, '1080')
    mf = os.path.join(out, 'parts.json')
    if os.path.exists(mf) and 'tools/gen_parts.py' not in open(mf, encoding='utf-8').read():
        print('skip', key, '(실제 그림이 있음)')
        return
    os.makedirs(out, exist_ok=True)
    sizes = {}
    hair, top, skirt, band = rgb(p['hair']), rgb(p['top']), rgb(p['skirt']), rgb(p['band'])
    sleeve, leg, shoe, ribbon, eye = rgb(p['sleeve']), rgb(p['leg']), rgb(p['shoe']), rgb(p['ribbon']), rgb(p['eye'])
    line = shade(hair, 0.28) if sum(hair[:3]) > 200 else (24, 18, 30, 255)

    def save(im, name):
        big = im.resize((round(im.size[0] * K), round(im.size[1] * K)), Image.NEAREST)
        res = outline(big, line)
        res.save(os.path.join(out, name + '.png'))
        sizes[name] = list(res.size)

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

    # 가로 베기용: 등을 보이게 튼 몸통 / 가슴을 연 몸통
    im, d = canvas(12, 20)
    d.rectangle((4, 0, 6, 2), fill=SKIN_D)
    d.polygon([(2, 3), (9, 3), (10, 9), (8, 19), (3, 19), (1, 9)], fill=shade(top, 0.78))
    d.polygon([(7, 3), (9, 3), (10, 9), (8, 19), (7, 19)], fill=shade(top, 0.6))
    d.rectangle((3, 3, 8, 4), fill=shade(sleeve, 0.85))
    d.line((4, 6, 5, 17), fill=shade(top, 0.6))
    d.rectangle((3, 17, 8, 19), fill=shade(top, 0.6))
    save(im, 'torso_back')
    im, d = canvas(13, 20)
    d.rectangle((6, 0, 8, 2), fill=SKIN_D)
    d.polygon([(0, 3), (12, 3), (11, 9), (9, 19), (3, 19), (1, 9)], fill=top)
    d.polygon([(0, 3), (2, 3), (4, 19), (3, 19), (1, 9)], fill=shade(top, 0.7))
    d.rectangle((2, 3, 10, 5), fill=sleeve)
    d.line((8, 6, 7, 18), fill=GOLD)
    d.line((5, 6, 5, 18), fill=shade(top, 1.25))
    d.rectangle((3, 17, 9, 19), fill=shade(top, 0.7))
    save(im, 'torso_front')

    # 가로 베기용: 화면 앞쪽을 향해 짧아 보이는 팔과 무기
    im, d = canvas(5, 7)
    d.rectangle((0, 0, 4, 1), fill=sleeve)
    d.rectangle((0, 2, 4, 6), fill=SKIN)
    d.line((0, 6, 4, 6), fill=SKIN_D)
    save(im, 'arm_lower_fore')
    im, d = canvas(7, 15)
    d.rectangle((3, 0, 3, 3), fill=shade(top, 0.6))
    d.rectangle((0, 4, 6, 5), fill=GOLD)
    d.polygon([(2, 6), (4, 6), (5, 12), (3, 14), (1, 12)], fill=STEEL)
    d.line((2, 6, 1, 12), fill=STEEL_D)
    d.line((3, 7, 3, 13), fill=(255, 255, 255, 255))
    save(im, 'weapon_fore')

    im, d = canvas(32, 27)
    d.polygon([(12, 0), (19, 0), (26, 9), (31, 23), (31, 26), (0, 26), (0, 23), (5, 9)], fill=skirt)
    d.polygon([(12, 0), (14, 0), (6, 26), (0, 26), (0, 23), (5, 9)], fill=shade(skirt, 0.82))
    d.polygon([(14, 0), (17, 0), (20, 22), (11, 22)], fill=band)
    d.rectangle((0, 23, 31, 26), fill=band)
    d.line((0, 23, 31, 23), fill=GOLD)
    d.line((23, 8, 27, 22), fill=shade(skirt, 0.82))
    save(im, 'skirt')

    # 달릴 때의 치마: 뒤로 쓸려 가고 앞이 열려 다리가 보인다 (a 크게 날림 / b 모였다가 처짐)
    for name, pts, hem in (('skirt_run_a', [(18, 0), (26, 0), (28, 6), (24, 13), (15, 23), (3, 26), (0, 21), (7, 9)], [(15, 23), (3, 26), (0, 21), (3, 20), (14, 19)]),
                           ('skirt_run_b', [(18, 0), (26, 0), (28, 7), (25, 16), (19, 26), (7, 24), (2, 17), (9, 7)], [(19, 26), (7, 24), (2, 17), (6, 17), (18, 22)])):
        im, d = canvas(30, 28)
        d.polygon(pts, fill=skirt)
        d.polygon([pts[0], (20, 0), pts[5], pts[6], pts[7]], fill=shade(skirt, 0.82))
        d.polygon(hem, fill=band)
        d.line((pts[1][0] - 1, 1, pts[3][0] - 1, pts[3][1]), fill=band)
        save(im, name)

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

    parts = {n: {"size": sizes[n], "pivot": PIVOTS[n]} for n in PIVOTS}
    parts["weapon"] = {"size": sizes["weapon"], "pivot": [sizes["weapon"][0] / 2.0, 1 + 2 * K]}
    bones = {b: [v[0], [v[1][0] * K, v[1][1] * K], v[2]] for b, v in BONES.items()}
    bones["pelvis"][1][1] += 2.0  # 발이 지면(0)에 닿도록
    manifest = {"resolution": [1920, 1080], "standing_height": 236, "note": "임시 그림 (tools/gen_parts.py 가 만든 것). 단위 도트.",
                "parts": parts, "bones": bones, "draw_order": DRAW}
    # 다른 스레드가 이 파일에 더해 둔 것은 지우지 않는다: 여기서 만들지 않는 부위(통짜 그림 frame_* 등)와 다른 최상위 항목(frame_anims 등)
    if os.path.exists(mf):
        prev = json.load(open(mf, encoding='utf-8'))
        for name, part in prev.get('parts', {}).items():
            if name not in manifest['parts']:
                manifest['parts'][name] = part
        for k, v in prev.items():
            if k not in manifest:
                manifest[k] = v
    with open(os.path.join(out, 'parts.json'), 'w', encoding='utf-8') as f:
        json.dump(manifest, f, ensure_ascii=False, indent=1)


for k, v in CHARS.items():
    make(k, v)
    print('wrote', k)
