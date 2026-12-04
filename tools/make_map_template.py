#!/usr/bin/env python3
"""전투 맵 높이 기준표 그림을 만든다. 수치는 game/scripts/scale.gd 와 docs/MAP_RULES.md 의 고정 규칙.

  docs/img/map_grid.png          한 화면(1920×1080) 기준표: 눈금, 지면, 발판 1~3단, HUD 한계, 크기 비교 실루엣
  docs/img/map_grid_overlay.png  같은 선만 있는 투명 그림. 그린 맵 위에 겹쳐 높이가 맞는지 본다
사용: python3 tools/make_map_template.py
"""
import os
from PIL import Image, ImageDraw, ImageFont

ROOT = os.path.join(os.path.dirname(os.path.abspath(__file__)), '..')
W, H = 1920, 1080
GROUND, UNIT, TIER, HUD = 870, 60, 180, 120
GOLD, SKY, RED, WHITE = (217, 178, 95, 255), (143, 216, 255, 255), (255, 106, 106, 255), (255, 255, 255, 255)


def font(size, bold=False):
    return ImageFont.truetype(os.path.join(ROOT, 'game', 'fonts', 'NexonLv1Gothic-Bold.otf' if bold else 'NexonLv1Gothic-Regular.otf'), size)


def lines(d, labels):
    for n in range(1, GROUND // UNIT + 1):   # 60도트 눈금
        d.line((0, GROUND - n * UNIT, W, GROUND - n * UNIT), fill=(255, 255, 255, 40))
    for x in range(0, W, UNIT):
        d.line((x, 0, x, GROUND), fill=(255, 255, 255, 22))
    d.rectangle((0, GROUND, W, GROUND + 3), fill=WHITE)
    d.rectangle((0, HUD - 1, W, HUD), fill=RED)
    for n in (1, 2, 3):
        y = GROUND - n * TIER
        d.rectangle((0, y, W, y + 2), fill=GOLD)
        if labels:
            d.text((16, y - 34), f'발판 {n}단 윗면  ·  지면 위 {n * TIER}  ·  화면 위에서 {y}', font=font(24, True), fill=GOLD)
    if labels:
        d.text((16, GROUND + 12), f'지면  ·  화면 위에서 {GROUND}   (이 아래 210은 바닥 그림)', font=font(24, True), fill=WHITE)
        d.text((16, HUD - 34), f'이 위 {HUD}은 HUD 가 덮는다  ·  쓸 수 있는 높이는 지면 위 750', font=font(24, True), fill=RED)


def figure(d, x, w, h, name, col):
    d.rectangle((x - w // 2, GROUND - h, x + w // 2, GROUND - 1), fill=col, outline=(255, 255, 255, 160))
    d.text((x, GROUND - h - 30), f'{name} {h}', font=font(22, True), fill=WHITE, anchor='mm')


im = Image.new('RGBA', (W, H), (24, 20, 30, 255))
d = ImageDraw.Draw(im, 'RGBA')
d.rectangle((0, GROUND, W, H), fill=(40, 34, 48, 255))
lines(d, True)
for x, w, h, name, col in [(760, 70, 236, '인물(기준)', (200, 60, 90, 200)), (930, 60, 180, '인간형 적', (110, 90, 170, 200)),
                           (1110, 180, 330, '대형', (110, 90, 170, 200)), (1400, 270, 480, '보스', (110, 90, 170, 200)),
                           (1720, 300, 720, '거대(최대)', (110, 90, 170, 200))]:
    figure(d, x, w, h, name, col)
d.text((W - 16, 20), '전투 맵 높이 기준표  ·  눈금 1칸 = 60도트  ·  화면 1920×1080', font=font(26, True), fill=WHITE, anchor='ra')
d.text((W - 16, 56), '고정 규칙 (docs/MAP_RULES.md). 게임이 완성될 때까지 바꾸지 않는다', font=font(22), fill=(220, 210, 200, 255), anchor='ra')
im.convert('RGB').save(os.path.join(ROOT, 'docs', 'img', 'map_grid.png'))

ov = Image.new('RGBA', (W, H), (0, 0, 0, 0))
lines(ImageDraw.Draw(ov, 'RGBA'), False)
ov.save(os.path.join(ROOT, 'docs', 'img', 'map_grid_overlay.png'))
print('wrote docs/img/map_grid.png, docs/img/map_grid_overlay.png')
