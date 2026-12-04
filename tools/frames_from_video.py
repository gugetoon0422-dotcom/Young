#!/usr/bin/env python3
"""스프라이트 사이트에서 받은 동작 영상(단색 배경)에서 장을 골라 게임 규격 도트의 통짜 그림 동작으로 넣는다.

    python3 tools/frames_from_video.py <영상.mp4 또는 시트 그림> <캐릭터 키> --px-per-dot 3.145 --pivot-x 758 --ground 1509 \
        --anim g1:0=9,0.04=12,0.08=23 --anim idle:0=0 [--loop idle=1.0] [--colours 48] [--grid 5x5] [--palette keep]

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
from scipy import ndimage

ROOT = os.path.normpath(os.path.join(os.path.dirname(os.path.abspath(__file__)), '..'))


def read_sheet(path, want, grid, up=1):
    """투명 배경의 시트 그림(가로 grid[0]칸 × 세로 grid[1]칸)에서 칸을 꺼낸다. 장 번호는 왼쪽 위부터 가로로."""
    a = np.asarray(Image.open(path).convert('RGBA'))
    cw, ch = a.shape[1] // grid[0], a.shape[0] // grid[1]
    out = {}
    for i in want:
        c = a[(i // grid[0]) * ch:(i // grid[0] + 1) * ch, (i % grid[0]) * cw:(i % grid[0] + 1) * cw]
        if up > 1:   # 인물이 작게 찍힌 시트는 부드럽게 키운 뒤 찍는다(--px-per-dot, --pivot-x, --ground 는 키운 뒤의 화소)
            big = Image.fromarray(c).resize((c.shape[1] * up, c.shape[0] * up), Image.LANCZOS)
            c = np.asarray(big)
        out[i] = (c[..., :3].copy(), c[..., 3] >= 128)
    return out


def read_frames(path, want, hole_thr=9, hole_min=600, hole_small=0):
    cap, out, i = cv2.VideoCapture(path), {}, 0
    while True:
        ok, fr = cap.read()
        if not ok:
            break
        if i in want:
            rgb = cv2.cvtColor(fr, cv2.COLOR_BGR2RGB)
            near = (np.abs(rgb.astype(int) - rgb[4, 4].astype(int)).max(2) <= hole_thr).astype(np.uint8)
            h, w = near.shape
            m = np.zeros((h + 2, w + 2), np.uint8)
            for x in range(0, w, 16):
                for y in (0, h - 1):
                    if near[y, x] == 1:
                        cv2.floodFill(near, m, (x, y), 2)
            # 팔과 몸 사이처럼 둘러싸인 곳에 남은 배경색도 지운다(테두리에 닿지 않아 위에서 못 지운 덩어리)
            lab, n = ndimage.label(near == 1)
            if n:
                sizes = ndimage.sum(near == 1, lab, range(1, n + 1))
                big = np.isin(lab, 1 + np.nonzero(sizes >= hole_min)[0])
                near[big] = 2
                if hole_small > 0:   # 작은 덩어리: 둘레가 붉은 머리카락·망토이거나 외곽선이면 구멍. 갑옷·칼날의 반짝임은 둘레가 회색이다
                    c = rgb.astype(int)
                    lum = c @ np.array([299, 587, 114]) // 1000
                    reddish = c[..., 0] - c[..., 1] > 30
                    gray = (c.max(2) - c.min(2) < 30) & (lum > 120)
                    for k in np.nonzero((sizes >= hole_small) & (sizes < hole_min))[0] + 1:
                        comp = lab == k
                        ring = ndimage.binary_dilation(comp, iterations=3) & ~comp & (near != 1)
                        if not ring.any():
                            continue
                        if reddish[ring].mean() > 0.2 or ((lum[ring] < 110).mean() > 0.4 and gray[ring].mean() < 0.3):
                            near[comp] = 2
            al = cv2.morphologyEx((near != 2).astype(np.uint8), cv2.MORPH_OPEN, np.ones((3, 3), np.uint8)).astype(bool)
            # 가장자리 2화소는 배경색이 섞여 있다(흰 배경이면 하얀 테두리가 된다). 그 색은 안쪽의 가장 가까운 색으로 바꾼다
            core = ndimage.binary_erosion(al, iterations=2)
            if core.any():
                fringe = al & ~core
                idx = ndimage.distance_transform_edt(~core, return_distances=False, return_indices=True)
                rgb = rgb.copy()
                rgb[fringe] = rgb[idx[0][fringe], idx[1][fringe]]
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
    ap.add_argument('--ground', required=True, help='지면의 화소 높이. bottom 이면 장마다 그림의 맨 아래를 지면으로(공중 자세용)')
    ap.add_argument('--upscale', type=int, default=1, help='시트 칸을 이 배수로 키운 뒤 찍는다(인물이 작은 시트용)')
    ap.add_argument('--hole-thr', type=int, default=9, help='배경색으로 볼 범위(배경색과의 차이). 흰 배경 영상은 20 쯤')
    ap.add_argument('--hole-min', type=int, default=600, help='몸 안에 둘러싸인 배경색 덩어리를 이 화소 수 이상이면 지운다')
    ap.add_argument('--hole-small', type=int, default=0, help='이 화소 수 이상의 작은 배경색 덩어리도, 둘레가 외곽선이면 지운다(0 이면 안 함)')
    ap.add_argument('--clear-white', action='store_true', help='머리카락·망토 사이에 갇힌 흰 칸 덩어리를 비운다(흰 배경 영상용)')
    ap.add_argument('--dark-edge', action='store_true', help='바깥 테두리에 밝게 남은 칸을 외곽선 색으로(흰 배경 영상용)')
    ap.add_argument('--drop-specks', type=int, default=0, help='이 칸 수보다 작은 떨어진 조각을 지운다')
    ap.add_argument('--halo-frames', default='', help='섬광 둘레 회색 번짐을 지울 영상 장 번호들')
    ap.add_argument('--halo-x', type=float, default=70, help='그 장에서 지면 기준점보다 이만큼(도트) 앞쪽만 지운다')
    ap.add_argument('--grid', default='', help='시트 그림일 때 칸 수, 예: 5x5')
    ap.add_argument('--palette', default='', help='keep 이면 이 캐릭터의 기존 frame_* 그림에 쓰인 색만 쓴다(색 수를 늘리지 않게)')
    ap.add_argument('--anim', action='append', required=True)
    ap.add_argument('--loop', action='append', default=[])
    ap.add_argument('--colours', type=int, default=48)
    a = ap.parse_args()
    anims = {}
    for spec in a.anim:
        name, keys = spec.split(':')
        anims[name] = [(float(k.split('=')[0]), int(k.split('=')[1])) for k in keys.split(',')]
    loops = {s.split('=')[0]: float(s.split('=')[1]) for s in a.loop}
    want = {f for ks in anims.values() for _, f in ks}
    src = read_sheet(a.video, want, [int(v) for v in a.grid.split('x')], a.upscale) if a.grid else read_frames(a.video, want, a.hole_thr, a.hole_min, a.hole_small)
    dots = {f: dot(rgb, al, a.px_per_dot, a.pivot_x, (np.nonzero(al)[0].max() + 1) if a.ground == 'bottom' else float(a.ground))
            for f, (rgb, al) in src.items()}
    # 사이트가 넣은 이펙트 찌꺼기 정리
    from scipy import ndimage
    halo = {int(v) for v in a.halo_frames.split(',') if v}
    for f, (d, piv) in dots.items():
        if f in halo:     # 섬광 둘레의 회색 번짐: 손보다 앞쪽(--halo-x 도트 너머)의 회색 칸을 지운다. 밝은 섬광 심은 남는다
            rgb = d[..., :3].astype(int)
            gray = (rgb.max(2) - rgb.min(2) < 34) & (rgb.max(2) < 215)
            xs = np.arange(d.shape[1])[None, :] - piv[0]
            d[gray & (xs > a.halo_x)] = 0
        if a.drop_specks > 0:   # 몸에서 떨어져 떠다니는 작은 조각(불티 등)
            lab, n = ndimage.label(d[..., 3] > 0)
            if n > 1:
                sizes = ndimage.sum(d[..., 3] > 0, lab, range(1, n + 1))
                for k, sz in enumerate(sizes, 1):
                    if sz < a.drop_specks:
                        d[lab == k] = 0
    if a.clear_white:   # 머리카락 사이 같은 곳에 남은 흰 칸 덩어리: 둘레가 밝은 회색(갑옷·칼날의 반짝임)이 아니면 비운다
        for f, (d, piv) in dots.items():
            al = d[..., 3] > 0
            c = d[..., :3].astype(int)
            lum = c @ np.array([0.299, 0.587, 0.114])
            sat = c.max(2) - c.min(2)
            white = al & (c.min(2) > 205) & (sat < 35)
            red = al & (c[..., 0] > c[..., 1] + 45) & (c[..., 0] > 110)   # 머리카락·망토
            dark = al & (lum < 90)                                        # 외곽선
            lab, n = ndimage.label(white)
            for k in range(1, n + 1):
                comp = lab == k
                ring = ndimage.binary_dilation(comp, iterations=2) & ~comp
                if not ring.any():
                    continue
                light = al & (lum > 150) & (sat < 45) & ~white                 # 갑옷·칼날
                if red[ring].mean() >= 0.2 and light[ring].mean() < 0.6:
                    d[comp] = 0
    if a.dark_edge:   # 바깥 테두리 칸이 밝게 남은 곳(배경색이 섞인 곳)을 그림의 외곽선 색으로
        for f, (d, piv) in dots.items():
            al = d[..., 3] > 0
            edge = al & ~ndimage.binary_erosion(al)
            rgb = d[..., :3].astype(int)
            lum = rgb @ np.array([0.299, 0.587, 0.114])
            sat = rgb.max(2) - rgb.min(2)
            dark = np.median(rgb[edge & (lum < np.percentile(lum[edge], 20))], axis=0).astype(np.uint8)
            d[edge & (lum > 150) & (sat < 60), :3] = dark
    # 모든 장을 한 번에 같은 색으로
    order = sorted(dots)
    hmax, wsum = max(dots[f][0].shape[0] for f in order), sum(dots[f][0].shape[1] for f in order)
    big, x, at = np.zeros((hmax, wsum, 3), np.uint8), 0, {}
    for f in order:
        d = dots[f][0]
        big[:d.shape[0], x:x + d.shape[1]], at[f] = d[..., :3], x
        x += d.shape[1]
    out_dir = os.path.join(ROOT, 'game', 'art', a.key, '1080')
    if a.palette == 'keep':
        import glob
        pal = set()
        for f in glob.glob(os.path.join(out_dir, 'frame_*.png')):
            im = np.asarray(Image.open(f).convert('RGBA'))
            pal |= {tuple(c) for c in im[im[..., 3] > 0][:, :3]}
        pal = np.array(sorted(pal), dtype=int)
        flat = big.reshape(-1, 3).astype(int)
        idx = np.concatenate([np.argmin(((flat[i:i + 20000, None, :] - pal[None]) ** 2).sum(2), axis=1)
                              for i in range(0, len(flat), 20000)])
        q = pal[idx].reshape(big.shape).astype(np.uint8)
    else:
        q = np.asarray(Image.fromarray(big).quantize(colors=a.colours, method=Image.Quantize.MEDIANCUT, kmeans=8,
                                                     dither=Image.Dither.NONE).convert('RGB'))
    spec_path = os.path.join(out_dir, 'parts.json')
    spec = json.load(open(spec_path, encoding='utf-8'))
    fa = spec.setdefault('frame_anims', {})
    for name, keys in anims.items():
        for old in [p for p in spec['parts'] if p.startswith(f'frame_{name}_')]:
            del spec['parts'][old]
            if int(old.rsplit('_', 1)[1]) >= len(keys):   # 장 수가 줄어 쓰지 않게 된 예전 그림은 지운다
                for ext in ('.png', '.png.import'):
                    if os.path.exists(os.path.join(out_dir, old + ext)):
                        os.remove(os.path.join(out_dir, old + ext))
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
