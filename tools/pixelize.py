#!/usr/bin/env python3
"""AI가 생성한 도트풍 그림을 규격 격자의 진짜 도트 그림으로 바꾼다 (docs/ART_RULES.md 6장).

    python3 tools/pixelize.py <생성 그림.png> <결과.png> [--height 120] [--colours 44]

1. 격자 맞추기: 그림 높이를 --height 도트로 나눈 칸마다 대표색을 고른다.
   칸 안에 어두운 선(외곽선·눈)이나 밝은 점(진주·칼날)이 충분히 있으면 그것을 우선한다.
2. 색 줄이기: --colours 색으로 줄인다.
3. 정리: 떠다니는 점과 소금 잡음을 지우고, 천·머리카락의 잔잡음을 평탄화하고, 바깥 외곽선을 어둡게 한다.
결과는 알파 0/255 만 쓴다. 얼굴·무기 같은 세부는 이 뒤에 손으로 다듬는다.
"""
import argparse
import colorsys

import numpy as np
from PIL import Image


def to_grid(a, th):
    op = a[..., 3] >= 128
    rgb = a[..., :3]
    lum = rgb @ np.array([0.299, 0.587, 0.114])
    ys = np.nonzero(op.any(1))[0]
    xs = np.nonzero(op.any(0))[0]
    y0, y1, x0 = ys.min(), ys.max() + 1, xs.min()
    s = (y1 - y0) / th
    w = int(np.ceil((xs.max() + 1 - x0) / s))
    small = np.zeros((th, w, 3), np.float32)
    mask = np.zeros((th, w), bool)
    for j in range(th):
        for i in range(w):
            ya, yb = int(round(y0 + j * s)), int(round(y0 + (j + 1) * s))
            xa, xb = int(round(x0 + i * s)), int(round(x0 + (i + 1) * s))
            bo = op[ya:yb, xa:xb]
            if bo.size == 0 or bo.mean() < 0.45:
                continue
            px = rgb[ya:yb, xa:xb][bo]
            lu = lum[ya:yb, xa:xb][bo]
            med = np.median(lu)
            dark, bright, mid = lu < med - 45, lu > med + 45, np.abs(lu - med) <= 25
            sel = px[dark] if dark.mean() >= 0.22 else px[bright] if bright.mean() >= 0.22 else px[mid] if mid.any() else px
            small[j, i] = np.median(sel, axis=0)
            mask[j, i] = True
    return small, mask


def quantize(small, mask, n):
    q = Image.fromarray(small.astype(np.uint8)).quantize(colors=n, method=Image.Quantize.MAXCOVERAGE, kmeans=8, dither=Image.Dither.NONE)
    res = np.dstack([np.asarray(q.convert('RGB')), (mask * 255).astype(np.uint8)])
    res[~mask] = 0
    return res


def neighbours4(op):
    n = np.zeros(op.shape, int)
    n[1:] += op[:-1]; n[:-1] += op[1:]; n[:, 1:] += op[:, :-1]; n[:, :-1] += op[:, 1:]
    return n


def cleanup(a):
    a = a.copy()
    h, w = a.shape[:2]
    op = a[..., 3] > 0
    for _ in range(2):  # 떠다니는 점
        kill = op & (neighbours4(op) <= 1)
        a[kill] = 0
        op &= ~kill
    key = a[..., :3].astype(int) @ np.array([65536, 256, 1])
    new = a.copy()
    for y in range(1, h - 1):  # 소금 잡음
        for x in range(1, w - 1):
            nb = [(y + dy, x + dx) for dy in (-1, 0, 1) for dx in (-1, 0, 1) if dy or dx]
            if not op[y, x] or not all(op[j, i] for j, i in nb):
                continue
            vals = [key[j, i] for j, i in nb]
            if key[y, x] in vals:
                continue
            u, c = np.unique(vals, return_counts=True)
            if c.max() >= 6:
                j, i = nb[vals.index(u[c.argmax()])]
                new[y, x] = a[j, i]
    return new


def flatten(a, passes=2):
    for _ in range(passes):
        h, w = a.shape[:2]
        op = a[..., 3] > 0
        lum = a[..., :3].astype(float) @ np.array([0.299, 0.587, 0.114])
        key = a[..., :3].astype(int) @ np.array([65536, 256, 1])
        new = a.copy()
        for y in range(1, h - 1):
            for x in range(1, w - 1):
                if not op[y, x]:
                    continue
                pts = [(y + dy, x + dx) for dy in (-1, 0, 1) for dx in (-1, 0, 1) if (dy or dx) and op[y + dy, x + dx]]
                if len(pts) < 7:
                    continue
                ks = [key[p] for p in pts]
                u, c = np.unique(ks, return_counts=True)
                if c.max() < 5 or u[c.argmax()] == key[y, x]:
                    continue
                j, i = pts[ks.index(u[c.argmax()])]
                if abs(lum[j, i] - lum[y, x]) < 22:
                    new[y, x] = a[j, i]
        a = new
    return a


def outline(a):
    a = a.copy()
    pal = sorted({tuple(p[:3]) for p in a.reshape(-1, 4) if p[3]})
    hls = {c: colorsys.rgb_to_hls(*(v / 255 for v in c)) for c in pal}

    def darker(c):
        h, l, s = hls[c]
        cand = [p for p in pal if hls[p][1] < l - 0.18 and (min(abs(hls[p][0] - h), 1 - abs(hls[p][0] - h)) < 0.06 or s < 0.15)]
        return min(cand, key=lambda p: abs(hls[p][1] - l * 0.5)) if cand else c

    op = a[..., 3] > 0
    edge = op & (neighbours4(op) < 4)
    for y, x in zip(*np.nonzero(edge)):
        c = tuple(a[y, x, :3])
        if hls[c][1] > 0.38:
            a[y, x, :3] = darker(c)
    return a


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument('src')
    ap.add_argument('out')
    ap.add_argument('--height', type=int, default=120)
    ap.add_argument('--colours', type=int, default=44)
    o = ap.parse_args()
    a = np.asarray(Image.open(o.src).convert('RGBA')).astype(np.float32)
    small, mask = to_grid(a, o.height)
    res = outline(flatten(cleanup(quantize(small, mask, o.colours))))
    Image.fromarray(res).save(o.out)
    n = len({tuple(p[:3]) for p in res.reshape(-1, 4) if p[3]})
    print(f'{o.out}: {res.shape[1]}×{res.shape[0]}도트, {n}색')


if __name__ == '__main__':
    main()
