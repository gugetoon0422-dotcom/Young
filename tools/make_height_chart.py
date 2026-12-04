#!/usr/bin/env python3
"""키 비교표를 만든다 → docs/img/height_chart.png

키(cm)는 game/scripts/chars.gd 의 "height" 에서 읽는다. 일러스트를 키에 비례하게 줄여 한 줄로 세운다.
도트 키는 170cm = 236도트 기준(game/scripts/scale.gd)으로 함께 적는다.
사용: python3 tools/make_height_chart.py
"""
import os
import re
from PIL import Image, ImageDraw, ImageFont

ROOT = os.path.join(os.path.dirname(os.path.abspath(__file__)), '..')
PX_PER_CM = 4.0
# 일러스트에서 정수리와 발바닥의 위치 (그림이 차지한 세로 범위에 대한 비율. 뿔·머리 장식·후광은 키에 넣지 않는다)
CROWN_SOLE = {'adel': (0.0, 1.0), 'arcia': (0.06, 0.99), 'bella': (0.02, 1.0), 'elli': (0.055, 0.98), 'ersia': (0.03, 1.0),
              'karin': (0.0, 0.99), 'lia': (0.02, 0.99), 'rosetta': (0.06, 1.0), 'greg': (0.0, 0.98)}
EXTRA = [('greg', '그레고르', 180)]  # 전투에 나오지 않는 인물 (참고용 제안값)
FIXED = {'karin'}                   # 디렉터가 확정한 키. 나머지는 제안값


def font(name, size):
    return ImageFont.truetype(os.path.join(ROOT, 'game', 'fonts', name), size)


def illust(key):
    for p in (f'docs/story/ref/{key}.webp', f'game/illust/{key}.webp'):
        full = os.path.join(ROOT, p)
        if os.path.exists(full):
            im = Image.open(full).convert('RGBA')
            if im.getchannel('A').getextrema()[0] == 0:   # 배경이 뚫린 그림만 쓴다
                return im.crop(im.getbbox())
    return None


src = open(os.path.join(ROOT, 'game', 'scripts', 'chars.gd'), encoding='utf-8').read()
people = [(k, n, int(h)) for k, h, n in re.findall(r'"(\w+)": \{"height": (\d+),.*?"name": "([^"]+)"', src)] + EXTRA
people.sort(key=lambda p: p[2])

W, H, BASE = 1920, 1080, 900
im = Image.new('RGBA', (W, H), (14, 10, 12, 255))
d = ImageDraw.Draw(im)
gold, dim, sub = (217, 178, 95, 255), (138, 116, 64, 255), (190, 180, 170, 255)
d.text((W // 2, 44), '귀족 키 비교표', font=font('NanumMyeongjoBold.ttf', 46), fill=(246, 226, 166, 255), anchor='mm')
d.text((W // 2, 92), '170cm = 전투 그림 236도트  ·  카린만 확정, 나머지는 제안값', font=font('NexonLv1Gothic-Regular.otf', 22), fill=sub, anchor='mm')
for cm in range(100, 191, 10):
    y = BASE - cm * PX_PER_CM
    d.line((110, y, W - 40, y), fill=(60, 44, 40, 255), width=1)
    d.text((100, y), f'{cm}', font=font('NexonLv1Gothic-Regular.otf', 20), fill=dim, anchor='rm')
d.line((60, BASE, W - 40, BASE), fill=gold, width=3)
step = (W - 200) / len(people)
for i, (key, name, cm) in enumerate(people):
    cx = int(160 + step * (i + 0.5))
    pic = illust(key)
    top_y = BASE - cm * PX_PER_CM
    if pic is not None:
        crown, sole = CROWN_SOLE.get(key, (0.0, 1.0))
        k = cm * PX_PER_CM / ((sole - crown) * pic.height)
        pic = pic.resize((round(pic.width * k), round(pic.height * k)), Image.LANCZOS)
        im.alpha_composite(pic, (cx - pic.width // 2, round(top_y - crown * pic.height)))
    d = ImageDraw.Draw(im)
    d.line((cx - 70, top_y, cx + 70, top_y), fill=gold, width=2)
    d.text((cx, BASE + 34), name, font=font('NanumMyeongjoBold.ttf', 30), fill=(246, 226, 166, 255), anchor='mm')
    d.text((cx, BASE + 74), f'{cm}cm' + (' (확정)' if key in FIXED else ''), font=font('NexonLv1Gothic-Bold.otf', 24), fill=(240, 232, 220, 255), anchor='mm')
    d.text((cx, BASE + 106), f'{round(cm * 236 / 170)}도트', font=font('NexonLv1Gothic-Regular.otf', 20), fill=sub, anchor='mm')
out = os.path.join(ROOT, 'docs', 'img', 'height_chart.png')
im.convert('RGB').save(out)
print('wrote', out)
