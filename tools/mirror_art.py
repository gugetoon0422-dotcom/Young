"""교류 화면 「거울과 액자의 방」 그림 다듬기 (docs/MIRROR_ROOM.md)

Codex 원본 assets/src/ui/mirror/ → game/art/ui/mirror/ 화면 크기(1920×1080) 그림과 자리 값 mirror.json

    python3 tools/mirror_art.py

구도는 디렉터가 잡아 준 배치도(2000×1125 → 화면 0.96배, 남의 그림이 들어 있어 저장소에는 두지 않음)를 그대로 따른다.
참고 그림(세로 1199×1458)을 화면 높이에 맞춰 가운데(x 516~1404)에 두고, 영주는 디렉터가 준 그림을 배치도 자리·크기 그대로,
왼쪽 아래에 앤티크 서랍함, 그 서랍을 누르면 왼쪽 가운데에 서랍 속이 열린다. 남는 양옆은 액자가 걸린 벽.
층(뒤 → 앞): room → mirror_glass → [거울 속 초상화] → mirror_frame → mirror_vines → lord → roses_left/right(흐림) → chest → drawer(열릴 때) → 물건 → 창
거울 틀은 참고 그림의 거울과 같은 모양으로 코드에서 그린다(디렉터: "레퍼런스와 100% 똑같은 모양").
"""
import json
from pathlib import Path

import numpy as np
from PIL import Image, ImageFilter
from scipy import ndimage as ndi

R = Path(__file__).resolve().parent.parent
SRC = R / 'assets/src/ui/mirror'
OUT = R / 'game/art/ui/mirror'
W, H = 1920, 1080

ROOM_CROP_Y = 150                    # 방 그림(1920×1280 으로 키운 것)에서 위를 이만큼 잘라 1080 을 남긴다
REF_S, REF_X = 1080 / 1458, 516     # 참고 그림 → 화면 (배율, 왼쪽 여백)
# 참고 그림에서 잰 거울 틀(참고 그림 좌표): 위는 반원, 아래는 네모. 바깥과 안쪽(거울 면) 선
MIRROR_OUT = dict(x0=200, x1=1038, top=40, bottom=1335)
MIRROR_IN = dict(x0=232, x1=1000, top=78, bottom=1302)
VINES_PAD = (0.07, 0.035, 0.045)     # 넝쿨 그림을 틀보다 이만큼(비율) 넓게: 옆, 위, 아래
# 앉은 영주(디렉터가 준 그림 lord_director.webp, 1024×1536 투명): 배치도에서 잰 배율과 자리.
# 그림 안 머리카락 꼭대기 (661, 22) 가 화면 (971, 682) 에 오게, 배율 0.401
LORD_SCALE, LORD_ANCHOR_SRC, LORD_ANCHOR_SCREEN = 0.401, (661, 22), (971, 682)
ROSES = {   # 앞쪽 장미(흐리게): 화면에서의 폭, 그림 아래 왼쪽/오른쪽 끝을 붙일 자리, 잘린 쪽(흐리게 사라지게)
    'roses_left': dict(w=400, anchor=('left', 470, 1100), cut='left'),
    'roses_right': dict(w=430, anchor=('right', 1450, 1100), cut='right'),
}
ROSE_BLUR = 7
ROSE_FEATHER = 90                    # 장미 그림의 잘린 가장자리를 이만큼(px) 서서히 투명하게
CHEST_X, CHEST_W, CHEST_TOP = 475, 245, 872     # 앤티크 서랍함(옆모습, 서랍이 영주 쪽): 왼쪽 x, 폭, 위 y (다리는 화면 밖으로)
DRAWER_RECT = (0, 274, 640, 615)     # 서랍 속(열렸을 때): x, y, w, h — 배치도 자리에서 더 길게(디렉터). 손잡이는 앞판 세로 가운데
ITEM_BASE = 100                      # 서랍 속 물건 기본 크기(px). 자리마다 0.9~1.1배, 조금씩 기울임
SPOT_SEED = 3                        # 흐트러진 자리 만들기(같은 값이면 늘 같은 배치)
FLOOR = (0.045, 0.075, 0.915, 0.925)  # 서랍 속 그림에서 바닥(벨벳)의 왼쪽·위·오른쪽·아래 (비율). 오른쪽 앞판은 뺀다
ITEM = 256                           # 물건 그림 한 장(정사각, 투명)

# 물건 묶음의 칸 순서 (왼쪽 위부터 줄 순서) — docs/story/characters.md "교류 화면" 표
KEEPSAKES = {
    'keepsakes_a': ['adel', 'bruno', 'karin', 'lia', 'rosetta', 'ersia', 'elli', 'bella', 'arcia'],
    'keepsakes_b': ['luna', 'selena', 'cassian', 'irene', 'neiris', 'maribel', 'tia', 'hilda'],
}
# 서랍 칸 순서 = 합류 순서 (docs/story/characters.md 합류 표)
ORDER = ['adel', 'bruno', 'karin', 'lia', 'rosetta', 'cassian', 'ersia', 'selena', 'bella', 'luna', 'maribel', 'tia',
         'elli', 'irene', 'neiris', 'hilda', 'arcia']


def trim(a, th=10, pad=0):
    ys, xs = np.where(a[..., 3] > th)
    return a[max(0, ys.min() - pad):ys.max() + 1 + pad, max(0, xs.min() - pad):xs.max() + 1 + pad]


def rgba(name):
    a = np.array(Image.open(SRC / f'{name}.png').convert('RGBA'))
    a[a[..., 3] < 6] = 0
    return a


def scale_to(a, w=None, h=None):
    im = Image.fromarray(a)
    if w is None:
        w = round(im.width * h / im.height)
    if h is None:
        h = round(im.height * w / im.width)
    return np.array(im.resize((w, h), Image.LANCZOS)), w, h


def save(a, name):
    Image.fromarray(a).save(OUT / name, optimize=True)


def grid_cells(d, cols, rows):
    """서랍 그림에서 칸(붉은 벨벳)을 찾아 칸마다 [x, y, w, h]. 금빛 칸막이가 끊는 곳으로 나눈다"""
    c = d[..., :3].astype(np.int32)
    vel = (c[..., 0] > 40) & (c[..., 0] > c[..., 1] * 2.2) & (d[..., 3] > 200)
    def runs(prof, n):
        on = prof > 0.45
        segs, start = [], None
        for i, v in enumerate(on):
            if v and start is None:
                start = i
            if not v and start is not None:
                segs.append((start, i)); start = None
        if start is not None:
            segs.append((start, len(on)))
        segs = sorted(segs, key=lambda s: s[1] - s[0], reverse=True)[:n]
        return sorted(segs)
    xs = runs(vel.mean(axis=0), cols)
    ys = runs(vel.mean(axis=1), rows)
    return [[int(x0), int(y0), int(x1 - x0), int(y1 - y0)] for (y0, y1) in ys for (x0, x1) in xs]


def arch_sd(xx, yy, x0, x1, top, bottom):
    """아치 모양(위는 반원, 아래는 네모)까지의 부호 거리: 안쪽이 음수"""
    cx, r = (x0 + x1) / 2, (x1 - x0) / 2
    cy = top + r
    side = np.maximum(x0 - xx, xx - x1)
    arch = np.hypot(xx - cx, yy - cy) - r
    return np.maximum(np.where(yy < cy, arch, side), yy - bottom)


def mirror_frame(scale=2):
    """참고 그림의 거울 틀과 같은 모양의 틀(얇은 금빛 나무 몰딩, 오른쪽 위에서 빛). (그림, 화면 x, y, 거울 면 모양(화면 크기 L))"""
    sx = lambda v: REF_X + v * REF_S
    sy = lambda v: v * REF_S
    O = [sx(MIRROR_OUT['x0']), sx(MIRROR_OUT['x1']), sy(MIRROR_OUT['top']), sy(MIRROR_OUT['bottom'])]
    I = [sx(MIRROR_IN['x0']), sx(MIRROR_IN['x1']), sy(MIRROR_IN['top']), sy(MIRROR_IN['bottom'])]
    X0, T = int(O[0]) - 4, int(O[2]) - 4
    X1, B = int(np.ceil(O[1])) + 4, int(np.ceil(O[3])) + 4
    w, h = (X1 - X0) * scale, (B - T) * scale
    yy, xx = np.mgrid[0:h, 0:w].astype(np.float32)
    gx, gy = X0 + xx / scale, T + yy / scale
    do, di = arch_sd(gx, gy, *O), arch_sd(gx, gy, *I)
    t = np.clip(-do / np.maximum(-do + di, 1e-3), 0, 1)          # 단면: 0 바깥 → 1 안쪽
    prof = np.interp(t, [0, 0.06, 0.2, 0.3, 0.45, 0.75, 0.88, 0.95, 1.0], [0.5, 0.8, 1.0, 1.18, 0.95, 0.9, 1.05, 0.7, 0.45])
    cx, cy = (O[0] + O[1]) / 2, O[2] + (O[1] - O[0]) / 2
    light = 0.88 + 0.22 * np.cos(np.arctan2(-(gy - cy), gx - cx) - np.pi / 4)
    rng = np.random.default_rng(3)
    noise = 1 + ndi.gaussian_filter(rng.normal(0, 1, (h, w)), (9 * scale, 2 * scale)) * 0.10 \
              + ndi.gaussian_filter(rng.normal(0, 1, (h, w)), 1.2 * scale) * 0.05
    col = np.array([150, 112, 62], np.float32) * (prof * light * noise)[..., None]
    col += np.exp(-((t - 0.3) / 0.05) ** 2)[..., None] * np.array([40, 32, 16]) * (np.clip(light - 0.8, 0, 1) * 1.6)[..., None]
    a = np.clip(np.minimum(-do, di) * scale + 0.5, 0, 1)
    rgba = np.dstack([np.clip(col, 0, 255), a * 255]).astype(np.uint8)
    frame = Image.fromarray(rgba).resize((X1 - X0, B - T), Image.LANCZOS)
    # 거울 면 모양(화면 크기): 안쪽 선보다 2px 넓게(틀 밑으로)
    yy, xx = np.mgrid[0:B - T, 0:X1 - X0].astype(np.float32)
    glass = np.clip(2.5 - arch_sd(X0 + xx, T + yy, *I), 0, 1)
    return frame, X0, T, glass


def scatter_spots(d):
    """서랍 바닥(붉은 벨벳)에 물건 17개를 흐트러지게 놓을 자리. 엇갈린 줄(4·4·4·5 식)에 흔들림과 기울기를 더한다"""
    h, w = d.shape[:2]                                 # 서랍 바닥(벨벳): 그림에서 눈으로 잰 비율 (나무 벽도 붉은 갈색이라 색으로는 못 가른다)
    x0, y0, x1, y1 = FLOOR[0] * w, FLOOR[1] * h, FLOOR[2] * w, FLOOR[3] * h
    rng = np.random.default_rng(SPOT_SEED)
    rows_n, per_row = 5, 4                             # 5줄 × 4 = 20자리(앞 17개를 씀), 줄마다 옆으로 엇갈리게
    m = ITEM_BASE * 0.55 + 4                           # 벽에서 띄우는 거리
    spots = []
    for r in range(rows_n):
        cy = y0 + m + (y1 - y0 - 2 * m) * r / (rows_n - 1)
        shift = 0.22 if r % 2 else -0.22
        for i in range(per_row):
            t = min(1.0, max(0.0, (i + 0.5 + shift) / per_row))
            cx = x0 + m + (x1 - x0 - 2 * m) * t
            jx, jy = rng.uniform(-12, 12), rng.uniform(-9, 9)
            size = ITEM_BASE * rng.uniform(0.9, 1.1)
            ang = rng.uniform(-26, 26)
            spots.append([int(round(cx + jx)), int(round(cy + jy)), int(round(size)), int(round(ang))])
    order = rng.permutation(len(spots))                  # 합류 순서와 자리를 섞어 정돈돼 보이지 않게
    return [spots[i] for i in order][:len(ORDER)]


def main():
    OUT.mkdir(parents=True, exist_ok=True)
    for old in ('tray.png', 'tray.png.import', 'slot_empty.png', 'slot_empty.png.import'):   # 쟁반 안은 버림(서랍으로 바뀜)
        (OUT / old).unlink(missing_ok=True)
    info = {'_note': '교류 화면 「거울과 액자의 방」. 좌표는 1920×1080 화면 기준. 층 순서와 움직임은 docs/MIRROR_ROOM.md'}

    # 방 (배경): 정원 분위기 — 양옆 창문과 흰 장미 넝쿨, 가운데 붉은 벽
    room = Image.open(SRC / 'room_garden.png').convert('RGB').resize((W, round(1024 * W / 1536)), Image.LANCZOS)
    room.crop((0, ROOM_CROP_Y, W, ROOM_CROP_Y + H)).save(OUT / 'room.webp', quality=90, method=6)

    # 거울 틀(참고 그림과 같은 모양) + 거울 면
    frame, fx, fy, glass = mirror_frame()
    fw, fh = frame.size
    frame.save(OUT / 'mirror_frame.png', optimize=True)
    gy, gx = np.where(glass > 0.5)
    gbox = [int(gx.min()), int(gy.min()), int(gx.max() - gx.min() + 1), int(gy.max() - gy.min() + 1)]
    tex = np.array(Image.open(SRC / 'mirror_glass.png').convert('RGB').resize((fw, fh), Image.LANCZOS))
    m = (glass * 255).astype(np.uint8)
    save(np.dstack([tex, m]), 'mirror_glass.png')
    Image.fromarray(m).save(OUT / 'mirror_mask.png', optimize=True)
    info['mirror'] = {'frame': [fx, fy, fw, fh], 'glass': [fx + gbox[0], fy + gbox[1], gbox[2], gbox[3]],
                      'files': 'mirror_glass.png 와 mirror_frame.png 는 같은 자리(frame)에. mirror_mask.png = 거울 면 모양(흰색)'}

    # 거울을 감싼 흰 장미 넝쿨 (틀 위에)
    if (SRC / 'mirror_vines.png').exists():
        v = trim(rgba('mirror_vines'))
        px, pt, pb = VINES_PAD
        vw, vh = round(fw * (1 + 2 * px)), round(fh * (1 + pt + pb))
        v = np.array(Image.fromarray(v).resize((vw, vh), Image.LANCZOS))
        save(v, 'mirror_vines.png')
        info['vines'] = [fx - round(fw * px), fy - round(fh * pt), vw, vh]

    # 앉은 영주 (디렉터 그림, 배치도 자리·크기 그대로)
    src = np.array(Image.open(SRC / 'lord_director.webp').convert('RGBA'))
    src[src[..., 3] >= 250, 3] = 255
    src[src[..., 3] < 6] = 0
    ys, xs = np.where(src[..., 3] > 10)
    x0, y0 = xs.min(), ys.min()
    lord = src[y0:ys.max() + 1, x0:xs.max() + 1]
    lord, lw, lh = scale_to(lord, w=round(lord.shape[1] * LORD_SCALE))
    (ax, ay), (bx, by) = LORD_ANCHOR_SRC, LORD_ANCHOR_SCREEN
    lx, ly = round(bx - (ax - x0) * LORD_SCALE), round(by - (ay - y0) * LORD_SCALE)
    lord = lord[:max(1, H - ly)]                                   # 화면 아래로 나가는 부분은 잘라 둔다
    save(lord, 'lord.png')
    info['lord'] = [lx, ly, lw, lord.shape[0]]

    # 앤티크 서랍함 (누르면 서랍 속이 열린다)
    for old in ('side_table.png', 'side_table.png.import'):
        (OUT / old).unlink(missing_ok=True)
    if (SRC / 'chest_side.png').exists():
        ch = trim(rgba('chest_side'))
        ch, cw, chh = scale_to(ch, w=CHEST_W)
        ch = ch[:max(1, H - CHEST_TOP)]
        save(ch, 'chest.png')
        info['chest'] = {'rect': [CHEST_X, CHEST_TOP, cw, ch.shape[0]],
                         'note': '이 그림의 불투명한 곳을 누르면 서랍 속이 열린다. 마우스를 올리면 윤곽에 금빛'}

    # 앞쪽 장미 (흐리게)
    info['roses'] = {}
    for name, cfg in ROSES.items():
        p = SRC / f'{name}.png'
        if not p.exists():
            continue
        r = trim(rgba(name))
        r, rw, rh = scale_to(r, w=cfg['w'])
        f = np.clip(np.arange(rw) / ROSE_FEATHER, 0, 1)
        f = f if cfg['cut'] == 'left' else f[::-1]
        r = r.copy()
        r[..., 3] = (r[..., 3] * (f * f * (3 - 2 * f))[None, :]).astype(np.uint8)
        im = Image.fromarray(r)
        pad = ROSE_BLUR * 3
        big = Image.new('RGBA', (rw + pad * 2, rh + pad * 2))
        big.alpha_composite(im, (pad, pad))
        big = big.filter(ImageFilter.GaussianBlur(ROSE_BLUR))
        big.save(OUT / f'{name}.png', optimize=True)
        side, ax, ay = cfg['anchor']
        x = ax - pad if side == 'left' else ax - rw - pad
        info['roses'][name] = [x, ay - rh - pad, big.width, big.height]

    # 서랍 속 (칸 없이 물건이 흐트러져 놓임)
    for old in ('drawer.png', 'drawer.png.import'):
        (OUT / old).unlink(missing_ok=True)
    if (SRC / 'drawer_long.png').exists():
        d = trim(rgba('drawer_long'))
        dx, dy, dw, dh = DRAWER_RECT
        d = np.array(Image.fromarray(d).resize((dw, dh), Image.LANCZOS))
        save(d, 'drawer_open.png')
        info['drawer'] = {'size': [dw, dh], 'open_x': dx, 'closed_x': -dw, 'y': dy,
                          'spots': scatter_spots(d), 'order': ORDER,
                          'note': 'spots = 물건 자리 [가운데 x, 가운데 y, 크기, 기울기(도)] (서랍 그림 기준). '
                                  'order 의 n 번째 귀족이 n 번째 자리. 인연이 아직이면 그 자리는 비워 둔다(벨벳만)'}
    info['ask'] = [1300, 430, 540, 210]   # 물음 창 (오른쪽 액자 벽 위)

    # 귀족별 물건
    items = []
    (OUT / 'items').mkdir(exist_ok=True)
    for sheet, keys in KEEPSAKES.items():
        p = SRC / f'{sheet}.png'
        if not p.exists():
            continue
        em = rgba(sheet)
        h, w = em.shape[:2]
        for i, k in enumerate(keys):
            r, cc = divmod(i, 3)
            cell = em[r * h // 3:(r + 1) * h // 3, cc * w // 3:(cc + 1) * w // 3].copy()
            lab, n = ndi.label(cell[..., 3] > 0)
            if n > 1:   # 칸 가장자리에 걸친 이웃 조각은 버린다
                keep = []
                for j in range(1, n + 1):
                    yy, xx = np.where(lab == j)
                    if not (yy.min() == 0 or xx.min() == 0 or yy.max() == cell.shape[0] - 1 or xx.max() == cell.shape[1] - 1):
                        keep.append(j)
                cell[~np.isin(lab, keep)] = 0
            if cell[..., 3].max() == 0:
                continue
            cell = trim(cell)
            s = (ITEM - 16) / max(cell.shape[:2])
            img = Image.fromarray(cell).resize((max(1, round(cell.shape[1] * s)), max(1, round(cell.shape[0] * s))), Image.LANCZOS)
            sq = Image.new('RGBA', (ITEM, ITEM))
            sq.alpha_composite(img, ((ITEM - img.width) // 2, (ITEM - img.height) // 2))
            sq.save(OUT / 'items' / f'{k}.png', optimize=True)
            items.append(k)
    info['items'] = {'size': ITEM, 'keys': items, 'note': '물건 한 장 = 정사각 투명(256). 서랍 속 자리(spots)의 크기로 줄이고 기울여 그린다'}
    old = OUT / 'mirror.json'
    if old.exists():   # 다른 도구가 넣은 칸(영상 "video" 등)은 그대로 둔다
        for k, v in json.loads(old.read_text(encoding='utf-8')).items():
            info.setdefault(k, v)
    (OUT / 'mirror.json').write_text(json.dumps(info, ensure_ascii=False, indent=1), encoding='utf-8')
    print(json.dumps({k: v for k, v in info.items() if k not in ('_note', 'items')}, ensure_ascii=False))


if __name__ == '__main__':
    main()
