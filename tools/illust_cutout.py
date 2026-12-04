"""단색 배경(검정 등) 대화 일러스트의 배경을 따서 투명하게 만든다.

    python3 tools/illust_cutout.py docs/story/ref/ersia.webp game/illust/ersia.webp
    python3 tools/illust_cutout.py --near 6 --pocket-min 2500 <어두운 갑옷 그림> <결과>   # 어두운 옷이 배경색에 가까울 때

1. 배경색: 그림 테두리의 가운데값.
2. 배경 = 배경색과 아주 가까운 픽셀 중 (가) 테두리에 이어진 것 + (나) 테두리와 떨어져 있어도
   넓고 고르게 배경색인 구멍(머리카락과 망토 사이 같은 곳).
3. 가장자리: 배경에서 몇 픽셀 안쪽까지는 "배경 위에 반쯤 겹친 색"으로 보고 알파를 풀어낸다.
   알파 = (지금 색 - 배경색) / (안쪽 색 - 배경색), 색은 배경을 걷어 낸 값으로 되돌린다.
   그래서 머리카락 끝에 검은 테두리가 남지 않는다.
"""
import sys

import numpy as np
from PIL import Image
from scipy import ndimage as ndi

NEAR = 16.0       # 배경색과 이만큼(0~255) 안쪽이면 배경 후보
POCKET_MIN = 6    # 테두리와 떨어진 배경 후보 덩어리가 이보다 넓으면 구멍으로 본다(픽셀 수, 머리카락 사이 틈까지)
POCKET_FLAT = 9.0 # 그 덩어리의 차이(가운데값)가 이보다 작아야(고르게 배경색) 구멍으로 본다
EDGE = 4          # 가장자리로 보고 알파를 풀어 낼 폭(픽셀)


def cutout(src, dst):
    im = np.array(Image.open(src).convert('RGB')).astype(np.float32)
    h, w = im.shape[:2]
    border = np.concatenate([im[0], im[-1], im[:, 0], im[:, -1]])
    bg = np.median(border, axis=0)
    d = np.abs(im - bg).max(-1)

    cand = d < NEAR
    lab, n = ndi.label(cand)
    edge_labels = set(np.unique(np.concatenate([lab[0], lab[-1], lab[:, 0], lab[:, -1]]))) - {0}
    area = ndi.sum(np.ones_like(d), lab, index=np.arange(1, n + 1))
    mean_d = ndi.median(d, lab, index=np.arange(1, n + 1))   # 가운데값: 테두리 선이 붙어 있어도 흔들리지 않게
    # 덩어리 둘레(2픽셀) 밝기의 가운데값: 밝은 머리카락 사이의 틈은 둘레가 밝다
    ring = ndi.grey_dilation(lab, size=5)
    ring[lab > 0] = 0
    ring_d = ndi.median(d, ring, index=np.arange(1, n + 1))
    keep = np.zeros(n + 1, bool)
    for i in range(1, n + 1):
        flat = mean_d[i - 1] < POCKET_FLAT or (mean_d[i - 1] < POCKET_FLAT + 4 and ring_d[i - 1] > 120)
        if i in edge_labels or (area[i - 1] >= POCKET_MIN and flat):
            keep[i] = True
    bgm = keep[lab]

    # 가장자리 폭: 배경에서 EDGE 픽셀 안
    dist = ndi.distance_transform_edt(~bgm)
    edge = (dist > 0) & (dist <= EDGE)
    inner = dist > EDGE
    # 안쪽 색: 가장자리 각 픽셀에서 가장 가까운 안쪽 픽셀의 색
    _, (iy, ix) = ndi.distance_transform_edt(~inner, return_indices=True)
    fg = im[iy, ix]
    num = ((im - bg) * (fg - bg)).sum(-1)
    den = ((fg - bg) ** 2).sum(-1)
    a_edge = np.clip(num / np.maximum(den, 1.0), 0.0, 1.0)
    # 배경과 거의 같은 색인데 안쪽 색도 어두우면(어두운 옷 가장자리) 알파를 너무 깎지 않게
    a_edge = np.where(den < 30.0 ** 2, np.clip(d / 30.0, 0.0, 1.0), a_edge)

    alpha = np.where(bgm, 0.0, np.where(edge, a_edge, 1.0))
    # 색은 배경을 걷어 낸 값으로: c = a*f + (1-a)*bg → f = bg + (c-bg)/a
    out = im.copy()
    m = edge & (alpha > 0.02)
    out[m] = np.clip(bg + (im[m] - bg) / alpha[m][:, None], 0, 255)
    rgba = np.dstack([out, alpha * 255.0]).round().astype(np.uint8)
    rgba[alpha <= 0.02] = 0
    Image.fromarray(rgba, 'RGBA').save(dst, quality=92, method=6)   # 알파는 손실 없이(webp 기본), 색만 살짝 압축
    print(f'{dst}: 배경색 {bg.round().astype(int).tolist()}, 구멍 {int(keep.sum()) - len(edge_labels)}개, 투명 {float((alpha == 0).mean()):.1%}')


if __name__ == '__main__':
    args = sys.argv[1:]
    if '--near' in args:   # 어두운 옷이 어두운 배경과 가까울 때는 문턱을 낮춘다
        i = args.index('--near')
        NEAR = float(args[i + 1])
        del args[i:i + 2]
    if '--pocket-min' in args:   # 어두운 갑옷처럼 안쪽 그림자가 배경색에 가까우면, 넓은 틈만 구멍으로 본다
        i = args.index('--pocket-min')
        POCKET_MIN = int(args[i + 1])
        del args[i:i + 2]
    cutout(args[0], args[1])
