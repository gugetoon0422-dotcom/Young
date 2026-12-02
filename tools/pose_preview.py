#!/usr/bin/env python3
"""parts.json 이 있는 부위 폴더를 game/scripts/anims.gd 의 자세로 조립해 한 장으로 그린다 (검토용).

    python3 tools/pose_preview.py game/art/karin/1080 <결과.png> [자세 이름 ...]

조립 규칙은 rig.gd 와 같다: up 뼈는 부모 회전 + 각도, down 뼈는 부모 회전 - 각도, 사슬 뼈는 아래로 늘어진 채(흔들림 0).
회전은 가장 가까운 픽셀로 한다(엔진의 NEAREST 와 같은 결과). 골반 이동(px, py)은 640 기준 수치를 해상도에 맞춰 키운다.
"""
import json
import math
import os
import re
import sys

from PIL import Image, ImageDraw, ImageFont

ROOT = os.path.normpath(os.path.join(os.path.dirname(os.path.abspath(__file__)), '..'))


def parse(body):
    return {k: float(v) for k, v in re.findall(r'"(\w+)":\s*([-\d.]+)', body)}


def main():
    folder, out = sys.argv[1], sys.argv[2]
    names = sys.argv[3:] or ['idle', 'run', 'jump', 'dash', 'hurt', 'g1h', 'g2h', 'g3h', 'g4h']
    spec = json.load(open(os.path.join(folder, 'parts.json'), encoding='utf-8'))
    unit = spec.get('resolution', [960, 540])[0] / 640
    src = open(os.path.join(ROOT, 'game', 'scripts', 'anims.gd'), encoding='utf-8').read()
    base = parse(re.search(r'const BASE := \{(.*?)\n\}', src, re.S).group(1))
    poses = {k: parse(v) for k, v in re.findall(r'^\s*"(\w+)":\s*\{([^}]*)\}', src, re.M)}
    bones = spec['bones']
    imgs = {}
    for _, part, k in spec['draw_order']:
        if (part, k) not in imgs:
            im = Image.open(os.path.join(folder, part + '.png')).convert('RGBA')
            if k < 1:
                r, g, b, a = im.split()
                im = Image.merge('RGBA', [c.point(lambda v, k=k: int(v * k)) for c in (r, g, b)] + [a])
            imgs[(part, k)] = im
    height = spec.get('standing_height', 120)
    cw, ch = int(height * 1.9), int(height * 1.6)

    def render(pose):
        xf, rot = {}, {}
        for b, (par, (x, y), kind) in bones.items():
            pr = rot.get(par, 0.0)
            if kind == 'root':
                wr = 0.0
                x += pose.get('px', 0) * unit
                y += pose.get('py', 0) * unit
            elif kind == 'up':
                wr = pr + math.radians(pose.get(b, 0))
            elif kind == 'down':
                wr = pr - math.radians(pose.get(b, 0))
            else:
                wr = 0.0
            rot[b] = wr
            if par:
                px, py = xf[par]
                c, s = math.cos(pr), math.sin(pr)
                xf[b] = (px + x * c - y * s, py + x * s + y * c)
            else:
                xf[b] = (x, y)
        can = Image.new('RGBA', (cw, ch))
        x0, g = cw * 0.45, ch - 12
        for bone, part, k in spec['draw_order']:
            im = imgs[(part, k)]
            pvx, pvy = spec['parts'][part]['pivot']
            pad = Image.new('RGBA', (im.width * 3 + 60, im.height * 3 + 60))
            pad.paste(im, (int(pad.width // 2 - pvx), int(pad.height // 2 - pvy)))
            r = pad.rotate(-math.degrees(rot[bone]), resample=Image.NEAREST, center=(pad.width / 2, pad.height / 2))
            wx, wy = xf[bone]
            can.alpha_composite(r, (int(round(x0 + wx - pad.width / 2)), int(round(g + wy - pad.height / 2))))
        bg = Image.new('RGBA', can.size, (74, 65, 111, 255))
        ImageDraw.Draw(bg).rectangle((0, g, cw, ch), fill=(46, 42, 74, 255))
        bg.alpha_composite(can)
        return bg
    tiles = []
    for n in names:
        pose = dict(base)
        pose.update(poses.get(n, {}))
        tiles.append((n, render(pose)))
    cols = min(len(tiles), 5)
    rows = (len(tiles) + cols - 1) // cols
    sheet = Image.new('RGB', (cols * cw, rows * ch))
    font = ImageFont.truetype(os.path.join(ROOT, 'game', 'fonts', 'NexonLv1Gothic-Bold.otf'), max(12, height // 10))
    for i, (n, t) in enumerate(tiles):
        x, y = (i % cols) * cw, (i // cols) * ch
        sheet.paste(t.convert('RGB'), (x, y))
        ImageDraw.Draw(sheet).text((x + 6, y + 4), n, font=font, fill='white')
    sheet.save(out)
    print(f'{out}: {sheet.width}×{sheet.height} (1배), 자세 {len(tiles)}개')


if __name__ == '__main__':
    main()
