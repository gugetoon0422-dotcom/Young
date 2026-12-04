#!/usr/bin/env python3
"""받은 맵 배경 그림을 1080 높이로 맞춰 기준선을 겹치고, 지면 선과 발판처럼 보이는 가로선을 잰다.

    python3 tools/map/check_map.py handoff/map/받은그림/gate_bg.png

확인 그림은 handoff/map/검수/<이름>_check.png 에 생긴다. 규칙은 docs/MAP_RULES.md, 순서는 docs/MAPS.md 5장.
"""
import os
import sys

import numpy as np
from PIL import Image

ROOT = os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
GROUND, TIERS, HUD = 870, (690, 510, 330), 120


def edge_rows(img):
    """줄마다 위아래 밝기 차이가 큰 칸의 비율(0~1). 길게 이어진 가로선일수록 크다."""
    lum = np.asarray(img.convert("L"), np.float32)
    d = np.abs(lum[2:] - lum[:-2])
    r = np.zeros(lum.shape[0])
    r[1:-1] = (d > 18).mean(1)
    return r


def main(path):
    src = Image.open(path).convert("RGB")
    w, h = src.size
    print(f"{os.path.basename(path)}: {w}x{h}, 비율 {w / h:.3f} (16:9 = 1.778)")
    img = src.resize((round(w * 1080 / h), 1080), Image.LANCZOS)
    rows = edge_rows(img)

    lo, hi = GROUND - 60, GROUND + 60
    gy = lo + int(np.argmax(rows[lo:hi]))
    print(f"지면 선으로 보이는 줄: y {gy} (기준 870, 차이 {gy - GROUND:+d}), 가로로 이어진 정도 {rows[gy]:.0%}")
    # 기울기: 왼쪽 1/4 과 오른쪽 1/4 에서 따로 찾은 지면 줄의 차이
    q = img.width // 4
    gl = lo + int(np.argmax(edge_rows(img.crop((0, 0, q, 1080)))[lo:hi]))
    gr = lo + int(np.argmax(edge_rows(img.crop((img.width - q, 0, img.width, 1080)))[lo:hi]))
    print(f"왼쪽 y {gl} / 오른쪽 y {gr} → 기울기 {gr - gl:+d}도트")
    ok = abs(gy - GROUND) <= 12 and abs(gr - gl) <= 4
    for t in TIERS:
        a = t - 20 + int(np.argmax(rows[t - 20:t + 20]))
        warn = rows[a] > 0.35
        ok = ok and not warn
        print(f"발판 높이 y {t} 근처: 가장 긴 가로선 y {a}, {rows[a]:.0%}" + ("  ← 발판처럼 보일 수 있음" if warn else ""))
    busy = float(rows[:HUD].mean())
    print(f"HUD 자리(y 0~120)의 복잡한 정도 {busy:.0%}" + ("  ← 무언가 그려져 있음" if busy > 0.12 else ""))
    print("결과: " + ("수치는 통과. 사람·글자는 눈으로 확인" if ok else "확인 필요"))

    out = img.convert("RGBA")
    grid = Image.open(os.path.join(ROOT, "docs/img/map_grid_overlay.png")).convert("RGBA")
    for x in range(0, out.width, grid.width):
        out.alpha_composite(grid.crop((0, 0, min(grid.width, out.width - x), 1080)), (x, 0))
    d = os.path.join(ROOT, "handoff/map/검수")
    os.makedirs(d, exist_ok=True)
    dst = os.path.join(d, os.path.splitext(os.path.basename(path))[0] + "_check.png")
    out.convert("RGB").save(dst)
    print("확인 그림:", os.path.relpath(dst, ROOT))


if __name__ == "__main__":
    if len(sys.argv) != 2:
        sys.exit(__doc__)
    main(sys.argv[1])
