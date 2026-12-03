#!/usr/bin/env python3
"""그림 한 장을 게임 규격의 도트로 찍는다 (디렉터와 정한 방식: 원래 칸을 따르지 않고 우리 격자로 새로 찍기).

    python3 tools/dotify.py <원본> <결과.png> [--height 236] [--colours 40] [--scale 4]

- 배경(투명, 또는 테두리에서 이어진 흰색)을 빼고, 인물의 키가 --height 도트가 되도록 격자를 나눈다.
- 칸마다 가운데 절반의 색 중앙값을 찍는다(경계 번짐 제외). 반 넘게 비어 있는 칸은 비운다. 알파는 0/255 만.
- 색을 --colours 색으로 줄인다.
- --scale N 을 주면 <결과>_xN.png 로 정수 배 확대본도 남긴다(다른 도구에 넣을 때 쓰는 큰 그림. 게임에는 1배만 쓴다).
굵은 외곽선·평평한 색 면의 그림에 맞는 방식이다. 가는 선·부드러운 명암의 일러스트는 뭉갠다.
"""
import argparse

import cv2
import numpy as np
from PIL import Image


def load(path):
    im = Image.open(path)
    a = np.asarray(im.convert('RGB')).copy()
    if im.mode in ('RGBA', 'LA', 'P') and np.asarray(im.convert('RGBA'))[..., 3].min() < 128:
        return a, np.asarray(im.convert('RGBA'))[..., 3] >= 128
    near = (a.astype(int).min(2) > 215).astype(np.uint8)
    h, w = near.shape
    m = np.zeros((h + 2, w + 2), np.uint8)
    for x in range(0, w, 8):
        for y in (0, h - 1):
            if near[y, x] == 1:
                cv2.floodFill(near, m, (x, y), 2)
    for y in range(0, h, 8):
        for x in (0, w - 1):
            if near[y, x] == 1:
                cv2.floodFill(near, m, (x, y), 2)
    return a, near != 2


def dotify(a, al, height, colours):
    ys, xs = np.nonzero(al)
    x0, x1, y0, y1 = xs.min(), xs.max() + 1, ys.min(), ys.max() + 1
    c = (y1 - y0) / height
    nw = int(np.ceil((x1 - x0) / c))
    out = np.zeros((height, nw, 4), np.uint8)
    for j in range(height):
        for i in range(nw):
            xa, xb = int(round(x0 + i * c)), int(round(x0 + (i + 1) * c))
            ya, yb = int(round(y0 + j * c)), int(round(y0 + (j + 1) * c))
            if al[ya:yb, xa:xb].size == 0 or al[ya:yb, xa:xb].mean() < 0.5:
                continue
            mx, my = int((xb - xa) * 0.25), int((yb - ya) * 0.25)
            blk, o = a[ya + my:yb - my, xa + mx:xb - mx], al[ya + my:yb - my, xa + mx:xb - mx]
            if o.sum() == 0:
                blk, o = a[ya:yb, xa:xb], al[ya:yb, xa:xb]
            out[j, i, :3] = np.median(blk[o], axis=0)
            out[j, i, 3] = 255
    q = np.asarray(Image.fromarray(out[..., :3]).quantize(
        colors=colours, method=Image.Quantize.MEDIANCUT, kmeans=8, dither=Image.Dither.NONE).convert('RGB'))
    out[..., :3] = q
    out[out[..., 3] == 0] = 0
    return out


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument('src')
    ap.add_argument('dst')
    ap.add_argument('--height', type=int, default=236)
    ap.add_argument('--colours', type=int, default=40)
    ap.add_argument('--scale', type=int, default=0)
    args = ap.parse_args()
    a, al = load(args.src)
    out = dotify(a, al, args.height, args.colours)
    Image.fromarray(out).save(args.dst)
    n = len({tuple(c) for c in out[out[..., 3] > 0][:, :3]})
    print(f'{args.dst}: {out.shape[1]}×{out.shape[0]}도트, {n}색')
    if args.scale > 1:
        big = args.dst.rsplit('.', 1)[0] + f'_x{args.scale}.png'
        Image.fromarray(out).resize((out.shape[1] * args.scale, out.shape[0] * args.scale), Image.NEAREST).save(big)
        print(f'{big}: {args.scale}배 확대본')


if __name__ == '__main__':
    main()
