#!/usr/bin/env python3
"""스프라이트 사이트에서 받은 동작 영상(단색 배경)에서 장을 골라 게임 규격 도트의 통짜 그림 동작으로 넣는다.

    python3 tools/frames_from_video.py <영상.mp4> <캐릭터 키> --px-per-dot 3.145 --pivot-x 758 --ground 1509 \
        --anim g1:0=9,0.04=12,0.08=23 --anim idle:0=0 [--loop idle=1.0] [--colours 48]

- 배경(테두리에서 이어진 단색)을 빼고, 모든 장을 같은 격자·같은 발 위치(--pivot-x, --ground 는 영상 화소)로 찍는다(tools/dotify.py 와 같은 방식).
- --anim 이름:시각=영상 장 번호,...  그 동작에서 그 시각(초)부터 보여 줄 장. 이름은 게임의 동작 이름(docs/RIG_GUIDE.md).
- 결과: game/art/<키>/1080/frame_<이름>_<n>.png, parts.json 의 parts 와 frame_anims 에 적는다. 이번에 넣는 장은 모두 같은 색으로 줄인다.
"""
import argparse
import json
import os

import cv2
import numpy as np
from PIL import Image

ROOT = os.path.normpath(os.path.join(os.path.dirname(os.path.abspath(__file__)), '..'))


def read_frames(path, want):
    cap, out, i = cv2.VideoCapture(path), {}, 0
    while True:
        ok, fr = cap.read()
        if not ok:
            break
        if i in want:
            rgb = cv2.cvtColor(fr, cv2.COLOR_BGR2RGB)
            near = (np.abs(rgb.astype(int) - rgb[4, 4].astype(int)).max(2) <= 9).astype(np.uint8)
            h, w = near.shape
            m = np.zeros((h + 2, w + 2), np.uint8)
            for x in range(0, w, 16):
                for y in (0, h - 1):
                    if near[y, x] == 1:
                        cv2.floodFill(near, m, (x, y), 2)
            al = cv2.morphologyEx((near != 2).astype(np.uint8), cv2.MORPH_OPEN, np.ones((3, 3), np.uint8)).astype(bool)
            out[i] = (rgb, al)
        i += 1
    return out


def dot(rgb, al, c, px, gy):
    ys, xs = np.nonzero(al)
    i0, i1 = int(np.floor((xs.min() - px) / c)), int(np.ceil((xs.max() + 1 - px) / c))
    ht = int(np.ceil((gy - ys.min()) / c))
    out = np.zeros((ht, i1 - i0, 4), np.uint8)
    for j in range(ht):
        ya, yb = int(round(gy - (ht - j) * c)), int(round(gy - (ht - j - 1) * c))
        for i in range(i0, i1):
            xa, xb = int(round(px + i * c)), int(round(px + (i + 1) * c))
            o = al[max(ya, 0):yb, xa:xb]
            if o.size == 0 or o.mean() < 0.5:
                continue
            out[j, i - i0, :3] = np.median(rgb[max(ya, 0):yb, xa:xb][o], axis=0)
            out[j, i - i0, 3] = 255
    return out, [-i0, ht]     # 관절(pivot) = 두 발 사이의 지면 지점


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument('video')
    ap.add_argument('key')
    ap.add_argument('--px-per-dot', type=float, required=True)
    ap.add_argument('--pivot-x', type=float, required=True)
    ap.add_argument('--ground', type=float, required=True)
    ap.add_argument('--anim', action='append', required=True)
    ap.add_argument('--loop', action='append', default=[])
    ap.add_argument('--colours', type=int, default=48)
    a = ap.parse_args()
    anims = {}
    for spec in a.anim:
        name, keys = spec.split(':')
        anims[name] = [(float(k.split('=')[0]), int(k.split('=')[1])) for k in keys.split(',')]
    loops = {s.split('=')[0]: float(s.split('=')[1]) for s in a.loop}
    src = read_frames(a.video, {f for ks in anims.values() for _, f in ks})
    dots = {f: dot(rgb, al, a.px_per_dot, a.pivot_x, a.ground) for f, (rgb, al) in src.items()}
    # 모든 장을 한 번에 같은 색으로
    order = sorted(dots)
    hmax, wsum = max(dots[f][0].shape[0] for f in order), sum(dots[f][0].shape[1] for f in order)
    big, x, at = np.zeros((hmax, wsum, 3), np.uint8), 0, {}
    for f in order:
        d = dots[f][0]
        big[:d.shape[0], x:x + d.shape[1]], at[f] = d[..., :3], x
        x += d.shape[1]
    q = np.asarray(Image.fromarray(big).quantize(colors=a.colours, method=Image.Quantize.MEDIANCUT, kmeans=8,
                                                 dither=Image.Dither.NONE).convert('RGB'))
    out_dir = os.path.join(ROOT, 'game', 'art', a.key, '1080')
    spec_path = os.path.join(out_dir, 'parts.json')
    spec = json.load(open(spec_path, encoding='utf-8'))
    fa = spec.setdefault('frame_anims', {})
    for name, keys in anims.items():
        for old in [p for p in spec['parts'] if p.startswith(f'frame_{name}_')]:
            del spec['parts'][old]
        entry = []
        for n, (t, f) in enumerate(keys):
            d, piv = dots[f]
            img = d.copy()
            img[..., :3] = q[:d.shape[0], at[f]:at[f] + d.shape[1]]
            img[d[..., 3] == 0] = 0
            part = f'frame_{name}_{n}'
            Image.fromarray(img).save(os.path.join(out_dir, part + '.png'))
            spec['parts'][part] = {'size': [d.shape[1], d.shape[0]], 'pivot': piv}
            entry.append([t, part])
            print(f'  {part}: 영상 {f}번 장, {t:.2f}초부터, {d.shape[1]}×{d.shape[0]}도트')
        fa[name] = {'keys': entry, 'loop': loops.get(name, 0.0)}
    json.dump(spec, open(spec_path, 'w', encoding='utf-8'), ensure_ascii=False, indent=1)
    print('저장:', os.path.relpath(spec_path, ROOT))


if __name__ == '__main__':
    main()
