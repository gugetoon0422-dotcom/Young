#!/usr/bin/env python3
"""디렉터가 Godot 편집기에서 직접 영역을 나누고 리깅하기 위한 '안 자른 부위' 그림을 만든다.

    python3 tools/make_diy_parts.py

부위 시트(assets/src/karin_parts_sheet_v2.png)의 9칸을 자르지 않고 그대로, 게임과 같은 밀도(키 236도트)의 도트로 옮긴다.
  hair 머리카락 / head 민머리 / body 몸통+치마 / arm_a 팔 A(브로치) / arm_b 팔 B / drape 긴 치마 / leg_a 다리 A / leg_b 다리 B / sword 검
출력: game/rigs/karin_diy/<이름>.png 와 place.json (각 그림의 왼쪽 위 모서리 위치. 발밑 가운데가 0,0 인 도트 좌표)
게임이 쓰는 부위 그림(game/art/karin/1080/)은 건드리지 않는다. 장면은 tools/make_diy_scene.gd 가 만든다.
"""
import json
import os
import sys

import numpy as np
from PIL import Image

HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, os.path.join(HERE, 'parts_src', 'karin'))
import cut_v2 as C  # noqa: E402  (자르는 위치·관절 좌표·도트 변환을 그대로 쓴다)

OUT = os.path.join(C.ROOT, 'game', 'rigs', 'karin_diy')


def main():
    a = C.load()
    P = C.build(a)
    where = C.standing(P)
    # 게임 부위와 같은 밀도: cut_v2.main() 과 같은 계산
    top, ground = 1e9, -1e9
    for name, (img, piv, _, _) in P.items():
        ys = np.nonzero(img[..., 3])[0]
        wx, wy = where[name]
        top = min(top, wy + ys.min() - piv[1])
        if name.startswith('leg_lower'):
            ground = max(ground, wy + ys.max() + 1 - piv[1])
    s = (ground - top) / C.HEIGHT
    an, af, ln, lf = C.ARM['near'], C.ARM['far'], C.LEG['near'], C.LEG['far']
    # 이름: (시트 칸, 칸 안의 관절, 몸통 좌표에서 그 관절이 오는 자리)
    whole = {
        'hair': ((0, 0), C.HAIR_PIVOT, where['hair_1']),
        'head': ((0, 1), C.NECK, C.COLLAR),
        'body': ((0, 2), C.PELVIS, C.PELVIS),
        'arm_a': (af['cell'], af['shoulder'], C.SHOULDER_FAR),
        'arm_b': (an['cell'], an['shoulder'], C.SHOULDER_NEAR),
        'drape': ((1, 2), C.DRAPE_TOP, C.DRAPE_AT),
        'leg_a': (lf['cell'], lf['hip'], C.HIP_FAR),
        'leg_b': (ln['cell'], ln['hip'], C.HIP_NEAR),
        'sword': ((2, 2), C.GRIP, where['weapon']),
    }
    raw = {n: C.to_dots(C.cell(a, *c), piv, s) for n, (c, piv, _) in whole.items()}
    # 모든 그림을 한 번에 같은 색 수로 줄인다(부위끼리 색이 같아지도록)
    hmax = max(r[0].shape[0] for r in raw.values())
    wsum = sum(r[0].shape[1] for r in raw.values())
    big, x, at = np.zeros((hmax, wsum, 3), np.float32), 0, {}
    for n, (sm, mk, _) in raw.items():
        h, w = mk.shape
        big[:h, x:x + w], at[n] = sm, x
        x += w
    q = np.asarray(Image.fromarray(big.astype(np.uint8)).quantize(
        colors=C.NCOL, method=Image.Quantize.MEDIANCUT, kmeans=10, dither=Image.Dither.NONE).convert('RGB'))
    os.makedirs(OUT, exist_ok=True)
    place = {}
    for n, (sm, mk, piv) in raw.items():
        h, w = mk.shape
        img = np.zeros((h, w, 4), np.uint8)
        img[..., :3] = q[:h, at[n]:at[n] + w]
        img[..., 3] = mk * 255
        img[~mk] = 0
        Image.fromarray(img).save(os.path.join(OUT, n + '.png'))
        jx, jy = whole[n][2]
        # 관절이 오는 자리(발밑 가운데 기준 도트) - 그림 안의 관절 = 그림 왼쪽 위 모서리. 도트가 화면 픽셀에 딱 맞게 정수로
        place[n] = {'size': [w, h], 'pivot': piv,
                    'pos': [round((jx - C.PELVIS[0]) / s - piv[0]), round((jy - ground) / s - piv[1])]}
    json.dump(place, open(os.path.join(OUT, 'place.json'), 'w', encoding='utf-8'), ensure_ascii=False, indent=1)
    print(f'{os.path.relpath(OUT, C.ROOT)}: {len(place)}장 (1도트 = {s:.3f}px)')
    for n, v in place.items():
        print(f'  {n:6s} {v["size"][0]:3d}×{v["size"][1]:<3d} 위치 {v["pos"]}')


if __name__ == '__main__':
    main()
