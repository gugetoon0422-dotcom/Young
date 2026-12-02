#!/usr/bin/env python3
"""카린 달리기 통짜 그림 (frame_run_0 ~ 4) — 몸 전체를 그 자세로 생성한 그림을 도트로 옮긴다.

    python3 tools/parts_src/karin/run_frames.py

원본: run_sheet.png (Higgsfield gpt_image_2_6, 2k 16:9, 작업 a27ed962).
  참고 이미지 = 디렉터가 준 카린 달리기 자세 그림 + 카린 전신 도트 예시. 한 장에 5장을 함께 그려 디자인이 흔들리지 않는다.
  윗줄 3장 = 0 발이 떨어짐 / 1 체공 / 2 착지, 아랫줄 2장 = 3 몸이 발 위를 지남 / 4 박차기.

도트로 옮기는 방법 (서 있는 카린과 같게)
  - 밀도: 머리(정수리~턱) 50도트. 서 있는 카린 머리와 같은 크기다.
  - 칸마다 원본 색의 중앙값, 색은 카린 팔레트(기본 부위가 쓰는 64색)에서 가장 가까운 색. 그래서 캐릭터 전체가 64색 안에 머문다.
  - 관절(pivot) = 캐릭터 위치 = 골반 아래 지면. 장마다 가슴 보석 위치에서 같은 거리만큼 뒤로 잡아 몸이 좌우로 흔들리지 않는다.
    지면은 그 줄의 발이 닿는 선이라, 체공 장면은 발이 지면 위로 뜬다.
"""
import json
import math
import os

import numpy as np
from PIL import Image
from scipy import ndimage

HERE = os.path.dirname(os.path.abspath(__file__))
ROOT = os.path.normpath(os.path.join(HERE, '..', '..', '..'))
OUT = os.path.join(ROOT, 'game', 'art', 'karin', '1080')
HEAD_PX = 146            # 원본에서 머리 높이(정수리~턱). 첫 장에서 잰 값
HEAD_DOTS = 50           # 서 있는 카린의 머리 높이
S = HEAD_PX / HEAD_DOTS  # 원본 픽셀 / 도트
HIP_BEHIND_GEM = 110     # 골반은 가슴 보석보다 이만큼(원본 픽셀) 뒤에 있다


def palette():
    cols = set()
    spec = json.load(open(os.path.join(OUT, 'parts.json'), encoding='utf-8'))
    for name in ('head', 'torso', 'arm_upper', 'arm_lower', 'skirt', 'leg_upper', 'leg_lower', 'drape', 'hair_seg', 'weapon'):
        if name in spec['parts']:
            im = np.asarray(Image.open(os.path.join(OUT, name + '.png')).convert('RGBA'))
            cols |= {tuple(c) for c in im[..., :3][im[..., 3] > 0]}
    return np.array(sorted(cols), np.float32)


def figures(a):
    """알파로 캐릭터 5개를 찾아 줄(위·아래) → 왼쪽부터 순서대로."""
    lab, _ = ndimage.label(ndimage.binary_dilation(a[..., 3] >= 128, iterations=12))
    boxes = []
    for o in ndimage.find_objects(lab):
        if o[0].stop - o[0].start <= 200:
            continue
        ys, xs = np.nonzero(a[o][..., 3] >= 128)          # 넓혀 찾은 범위를 실제 그림 크기로 줄인다
        boxes.append((o[1].start + xs.min(), o[0].start + ys.min(), o[1].start + xs.max() + 1, o[0].start + ys.max() + 1))
    rows = sorted({round(b[3] / 200) for b in boxes})
    out = []
    for r in rows:
        row = sorted([b for b in boxes if round(b[3] / 200) == r])
        ground = max(b[3] for b in row)          # 그 줄에서 발이 닿는 선
        out += [(b, ground) for b in row]
    return out


def gem(a, box):
    """가슴의 붉은 보석(밝고 채도 높은 빨강) 중심."""
    x0, y0, x1, y1 = box
    c = a[y0:y1, x0:x1].astype(int)
    r, g, b = c[..., 0], c[..., 1], c[..., 2]
    m = (r > 170) & (g < 70) & (b < 80) & (c[..., 3] > 200)
    lab, n = ndimage.label(m)
    sizes = ndimage.sum(m, lab, range(1, n + 1))
    k = int(np.argmax(sizes)) + 1
    ys, xs = np.nonzero(lab == k)
    return x0 + xs.mean(), y0 + ys.mean()


def to_dots(a, box, pivot, pal):
    x0, y0, x1, y1 = box
    px, py = pivot
    op = a[..., 3] >= 128
    i0, i1 = math.floor((x0 - px) / S), math.ceil((x1 - px) / S)
    j0, j1 = math.floor((y0 - py) / S), math.ceil((y1 - py) / S)
    out = np.zeros((j1 - j0, i1 - i0, 4), np.uint8)
    for j in range(j0, j1):
        for i in range(i0, i1):
            ya, yb = int(round(py + j * S)), int(round(py + (j + 1) * S))
            xa, xb = int(round(px + i * S)), int(round(px + (i + 1) * S))
            o = op[ya:yb, xa:xb]
            if o.size == 0 or o.mean() < 0.5:
                continue
            c = np.median(a[ya:yb, xa:xb][o][:, :3].astype(np.float32), axis=0)
            out[j - j0, i - i0, :3] = pal[((pal - c) ** 2).sum(1).argmin()]
            out[j - j0, i - i0, 3] = 255
    ys, xs = np.nonzero(out[..., 3])
    out = out[ys.min():ys.max() + 1, xs.min():xs.max() + 1]
    return out, [float(-i0 - xs.min()), float(-j0 - ys.min())]


def main():
    a = np.asarray(Image.open(os.path.join(HERE, 'run_sheet.png')).convert('RGBA'))
    pal = palette()
    spec_path = os.path.join(OUT, 'parts.json')
    spec = json.load(open(spec_path, encoding='utf-8'))
    for n, (box, ground) in enumerate(figures(a)):
        gx, _ = gem(a, box)
        img, pv = to_dots(a, box, (gx - HIP_BEHIND_GEM, ground), pal)
        name = f'frame_run_{n}'
        Image.fromarray(img).save(os.path.join(OUT, name + '.png'))
        spec['parts'][name] = {'size': [int(img.shape[1]), int(img.shape[0])], 'pivot': pv}
        print(f'  {name}  {img.shape[1]}×{img.shape[0]}  관절 {pv}  (지면 위로 {img.shape[0] - pv[1]:+g}도트)')
    json.dump(spec, open(spec_path, 'w', encoding='utf-8'), ensure_ascii=False, indent=1)


if __name__ == '__main__':
    main()
