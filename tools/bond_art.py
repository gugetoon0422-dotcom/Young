"""교류 화면(초상화 복도) 그림 만들기

    python3 tools/bond_art.py

- 복도 띠: 디렉터가 준 복도 벽 그림(assets/src/ui/bond/hall_src.webp, 2026-12-04 교체본)에서
  양 끝 기둥의 가운데~가운데를 한 칸으로 잘라 화면 높이에 맞게 키운다. 칸을 옆으로 이으면
  반쪽 기둥 둘이 붙어 기둥 하나가 되므로, 끝없이 이어지는 복도가 된다.
  한 칸에는 아치 벽감 둘(액자 자리)과 가운데 벽등 하나가 있다.
  → game/art/ui/bond/hall.webp (한 칸, 높이 1080), hall.json (액자·벽등·기둥 자리)
"""
import json
from pathlib import Path

import numpy as np
from PIL import Image, ImageFilter

R = Path(__file__).resolve().parent.parent
SRC = R / 'assets/src/ui/bond'
OUT = R / 'game/art/ui/bond'

# 원본(1672×941)에서 잰 값
PILLAR_X = (25, 1645)              # 양 끝 기둥 가운데 = 한 칸의 양 끝
NICHE_X = (315, 1355)              # 아치 벽감 가운데 = 액자 자리
SCONCE_X = 835                     # 벽등 가운데
WAINSCOT_Y = 640                   # 징두리 판 위 끝
Y0, Y1 = 75, 906                   # 아치 장식 아래 ~ 바닥 바로 위
SCREEN_H = 1080


def hall():
    src = Image.open(SRC / 'hall_src.webp').convert('RGB')
    x0, x1 = PILLAR_X
    a = src.crop((x0, Y0, x1, Y1))
    z = SCREEN_H / (Y1 - Y0)
    w = round(a.width * z)
    tile = a.resize((w, SCREEN_H), Image.LANCZOS).filter(ImageFilter.UnsharpMask(radius=2, percent=50, threshold=2))
    OUT.mkdir(parents=True, exist_ok=True)
    tile.save(OUT / 'hall.webp', quality=90, method=6)
    info = {
        'size': [tile.width, tile.height],
        'repeat': tile.width,
        'slots_x': [round((x - x0) * z, 1) for x in NICHE_X],
        'sconce_x': round((SCONCE_X - x0) * z, 1),
        'pillar_x': 0,
        'wainscot_top_y': round((WAINSCOT_Y - Y0) * z),
        'note': '한 칸(기둥 가운데~기둥 가운데)을 가로로 되풀이해 그린다. 칸마다 액자 자리 둘(slots_x), 가운데에 벽등. '
                'i 번째 귀족의 액자 가운데 x = (i // 2) * repeat + slots_x[i % 2]. '
                '원본 assets/src/ui/bond/hall_src.webp, 만드는 도구 tools/bond_art.py',
    }
    (OUT / 'hall.json').write_text(json.dumps(info, ensure_ascii=False, indent=1), encoding='utf-8')
    print('hall', {k: v for k, v in info.items() if k != 'note'})
    return tile, info


# ---------------------------------------------------------------- 초상화
# 액자 안에 들어갈 그림: 대화 일러스트에서 머리~허리를 잘라 내고, 나라 색의 어두운 유화풍 바탕을 깐다.
# → game/art/ui/bond/portrait_<키>.webp (600×900, 2:3)
PW, PH = 600, 900
NEUTRAL = ('3a3440', '7a7284')   # 나라가 없는 인물(용족 등)


def chars():
    import re
    s = (R / 'game/scripts/chars.gd').read_text(encoding='utf-8')
    pat = r'^\t"(\w+)": \{"nation": "(\w*)".*?"face": \[(\d+), (\d+), (\d+)\]'
    return [(k, n, int(x), int(y), int(r)) for k, n, x, y, r in re.findall(pat, s, re.S | re.M)]


def _hex(h):
    h = h.lstrip('#')
    return np.array([int(h[i:i + 2], 16) for i in (0, 2, 4)], np.float32)


def backdrop(top, bottom, head):
    """어두운 유화풍 바탕: 위는 나라 색을 어둡게, 아래로 더 어둡게, 머리 뒤에 은은한 빛"""
    yy, xx = np.mgrid[0:PH, 0:PW].astype(np.float32)
    t = (yy / PH)[..., None]
    base = (top * 0.55) * (1 - t) + (top * 0.18) * t
    hx, hy = head
    d = np.sqrt(((xx - hx) / (PW * 0.55)) ** 2 + ((yy - hy) / (PH * 0.42)) ** 2)[..., None]
    glow = np.clip(1 - d, 0, 1) ** 1.6
    img = base * (1 - glow * 0.75) + (bottom * 0.9 + 30) * glow * 0.75
    fab = Image.open(R / 'assets/src/ui/fabric.webp').convert('L').resize((PW, PH))
    f = np.array(fab).astype(np.float32)
    f = (f / max(f.mean(), 1.0))[..., None]
    img = img * (0.86 + 0.14 * np.clip(f, 0.5, 1.5))
    return np.clip(img, 0, 255)


def portrait(key, nation, fx, fy, fr, nations):
    src = Image.open(R / f'game/illust/{key}.webp').convert('RGBA')
    w = fr * 4.3
    h = w * PH / PW
    x0, y0 = fx - w / 2, fy - fr * 1.7
    if src.getchannel('A').getextrema()[0] == 255:   # 배경이 칠해진 그림(로제타 등)은 그림 밖으로 나가지 않게
        y0 = max(0.0, y0)
    crop = src.crop((round(x0), round(y0), round(x0 + w), round(y0 + h))).resize((PW, PH), Image.LANCZOS)
    col = nations.get(nation) if nation else None
    top, bottom = (_hex(col['top']), _hex(col['bottom'])) if col else (_hex(NEUTRAL[0]), _hex(NEUTRAL[1]))
    head = ((fx - x0) / w * PW, (fy - y0) / h * PH)
    bg = Image.fromarray(backdrop(top, bottom, head).round().astype(np.uint8)).convert('RGBA')
    sh = Image.new('RGBA', crop.size, (0, 0, 0, 0))   # 인물 뒤의 옅은 그림자
    sh.putalpha(crop.getchannel('A').point(lambda v: int(v * 0.35)).filter(ImageFilter.GaussianBlur(14)))
    bg.alpha_composite(sh, (10, 8))
    bg.alpha_composite(crop)
    a = np.array(bg.convert('RGB')).astype(np.float32)
    # 유화 느낌: 가장자리를 어둡게, 따뜻한 니스 빛
    yy, xx = np.mgrid[0:PH, 0:PW].astype(np.float32)
    v = np.sqrt(((xx - PW / 2) / (PW * 0.62)) ** 2 + ((yy - PH * 0.42) / (PH * 0.62)) ** 2)
    a *= np.clip(1.08 - v ** 2 * 0.55, 0.45, 1.0)[..., None]
    a *= np.array([1.0, 0.97, 0.9], np.float32)
    out = Image.fromarray(np.clip(a, 0, 255).round().astype(np.uint8))
    out.save(OUT / f'portrait_{key}.webp', quality=90, method=6)
    return out


def portraits():
    nations = json.loads((R / 'game/art/ui/nations.json').read_text(encoding='utf-8'))
    done = []
    for key, nation, fx, fy, fr in chars():
        if (R / f'game/illust/{key}.webp').exists():
            portrait(key, nation, fx, fy, fr, nations)
            done.append(key)
    print('portraits', done)
    return done


# ---------------------------------------------------------------- 액자 부품
# Codex 원본(assets/src/ui/bond/raw/) → 화면 크기로 줄여 game/art/ui/bond/<이름>.png, 자리 값은 bond.json
FRAME_H = 570            # 화면에서 액자 높이(픽셀). 아치 벽감 안에 들어가는 크기


def _trim(im, pad=2):
    a = np.array(im)
    a[a[..., 3] < 8] = 0
    ys, xs = np.where(a[..., 3] > 0)
    return Image.fromarray(a).crop((max(0, xs.min() - pad), max(0, ys.min() - pad), xs.max() + pad + 1, ys.max() + pad + 1))


def _scale(im, s):
    return im.resize((max(1, round(im.width * s)), max(1, round(im.height * s))), Image.LANCZOS)


def parts():
    raw = SRC / 'raw'   # Codex 원본 (게임 폴더 밖에 둔다)
    frame = _trim(Image.open(raw / 'portrait_frame.png').convert('RGBA'))
    s = FRAME_H / frame.height
    frame = _scale(frame, s)
    a = np.array(frame)[..., 3]
    cy, cx = a.shape[0] // 2, a.shape[1] // 2
    # 안쪽 구멍: 가운데에서 바깥으로 처음 불투명해지는 곳
    ox0 = cx - int(np.argmax(a[cy, cx::-1] > 128)) + 1
    ox1 = cx + int(np.argmax(a[cy, cx:] > 128))
    oy0 = cy - int(np.argmax(a[cy::-1, cx] > 128)) + 1
    oy1 = cy + int(np.argmax(a[cy:, cx] > 128))
    opening = [ox0 - 3, oy0 - 3, ox1 - ox0 + 6, oy1 - oy0 + 6]   # 그림은 틀 밑으로 3픽셀 들어가게
    frame.save(OUT / 'frame.png', optimize=True)

    veil = _trim(Image.open(raw / 'veil.png').convert('RGBA'))
    vs = max((opening[2] + 16) / veil.width, (opening[3] + 14) / veil.height)   # 구멍을 다 덮게
    veil = _scale(veil, vs)
    veil.save(OUT / 'veil.png', optimize=True)

    plaque = _scale(_trim(Image.open(raw / 'name_plaque.png').convert('RGBA')), 1.0)
    plaque = _scale(plaque, 300 / plaque.width)
    plaque.save(OUT / 'plaque.png', optimize=True)

    garland = _trim(Image.open(raw / 'rose_garland.png').convert('RGBA'))
    garland = _scale(garland, frame.width * 0.78 / garland.width)
    garland.save(OUT / 'garland.png', optimize=True)

    # 둘도 없는 사이: 액자 둘레에 번지는 금빛. 액자 모양을 넓혀 흐리게 한 것(액자 뒤에 그린다)
    G = 90
    fa = np.zeros((frame.height + 2 * G, frame.width + 2 * G), np.float32)
    fa[G:G + frame.height, G:G + frame.width] = (np.array(frame)[..., 3] > 40)
    from scipy import ndimage as ndi
    halo = ndi.gaussian_filter(ndi.binary_dilation(fa > 0, iterations=18).astype(np.float32), 26)
    halo = np.clip(halo / max(halo.max(), 1e-3), 0, 1) ** 1.3
    yy, xx = np.mgrid[0:fa.shape[0], 0:fa.shape[1]].astype(np.float32)   # 위쪽이 조금 더 밝게
    halo *= 0.8 + 0.2 * (1 - yy / fa.shape[0])
    glow = np.zeros(fa.shape + (4,), np.uint8)
    glow[..., 0], glow[..., 1], glow[..., 2] = 255, 214, 140
    glow[..., 3] = np.clip(halo * 235, 0, 255).astype(np.uint8)
    Image.fromarray(glow, 'RGBA').save(OUT / 'glow.png', optimize=True)
    info = {
        'glow': {'file': 'glow.png', 'size': [fa.shape[1], fa.shape[0]], 'offset': [-G, -G],
                 'note': '둘도 없는 사이(5단계)에서 액자보다 먼저(뒤에) 그린다. offset = 액자 왼쪽 위 기준. 천천히 밝기를 85~100% 로 숨 쉬게 하면 좋다'},
        'frame': {'file': 'frame.png', 'size': list(frame.size), 'opening': opening},
        'portrait': {'size': [PW, PH], 'note': '구멍(opening)에 가득 차게(비율이 달라 위아래를 조금 잘라) 그린다'},
        'veil': {'file': 'veil.png', 'size': list(veil.size), 'note': '구멍 가로 가운데, 위쪽을 구멍 위 -6 에 맞춤'},
        'plaque': {'file': 'plaque.png', 'size': list(plaque.size), 'note': '액자 가로 가운데, 액자 아래 끝에서 +10'},
        'garland': {'file': 'garland.png', 'size': list(garland.size), 'note': '액자 가로 가운데, 액자 위 끝에서 -garland 높이*0.45'},
    }
    (OUT / 'bond.json').write_text(json.dumps(info, ensure_ascii=False, indent=1), encoding='utf-8')
    print('parts', info['frame'], 'veil', veil.size, 'plaque', plaque.size, 'garland', garland.size)
    return info


# ---------------------------------------------------------------- 영주
# 디렉터가 준 영주 그림(assets/src/lord/): 앞모습 1장 + 3/4·옆·뒤 돌려 본 그림.
# 돌려 본 그림에서 배경을 딴 것(assets/src/lord/cut/, tools/illust_cutout.py)을 복도 크기로 줄인다.
# → game/art/ui/bond/lord_<side|back|q34>.png (발바닥이 그림 아래 끝)
LORD_H = 640              # 화면에서 영주 키(머리 꼭대기~발바닥)


def _no_floor_shadow(im):
    """발밑의 옅은 회색 그림자를 지운다(부츠는 검어서 남는다)"""
    a = np.array(im).astype(np.float32)
    ys = np.where(a[..., 3] > 200)[0]
    foot = ys.max()
    band = a[foot - 40:]
    lum = band[..., :3].mean(-1)
    band[(lum > 70) & (band[..., 3] < 235), 3] = 0
    a[foot - 40:] = band
    return Image.fromarray(a.round().astype(np.uint8))


def lord():
    out = {}
    for view in ('side', 'back', 'q34'):
        im = _trim(_no_floor_shadow(Image.open(SRC.parent.parent / 'lord/cut' / f'{view}.png').convert('RGBA')), pad=0)
        im = _scale(im, LORD_H / im.height)
        im.save(OUT / f'lord_{view}.png', optimize=True)
        out[view] = list(im.size)
    print('lord', out)
    return out


# 걷기: Codex 가 영주 옆모습 걷기 8장을 한 줄로 그린 것(assets/src/lord/walk_sheet_b.png, 오른쪽을 봄)에서 배경을 딴 그림
# (assets/src/lord/cut/walk_sheet_b.png)을 한 장씩 잘라, 머리 위치와 발바닥 줄을 맞춰 같은 크기 캔버스에 담는다.
# → game/art/ui/bond/lord_walk_<0~7>.png, lord.json (기준점 = 머리 가운데 x · 발바닥 y)
WALK_CUTS = [0, 300, 545, 800, 1081, 1399, 1629, 1897, 2172]   # 장 사이 빈 세로줄(재어 둔 값)
WALK_FPS = 10


def walk():
    sheet = Image.open(SRC.parent.parent / 'lord/cut/walk_sheet_b.png').convert('RGBA')
    a = np.array(sheet)
    a[a[..., 3] < 8] = 0
    frames = []
    for x0, x1 in zip(WALK_CUTS, WALK_CUTS[1:]):
        f = a[:, x0:x1].copy()
        from scipy import ndimage as ndi
        lab, n = ndi.label(f[..., 3] > 0)
        if n > 1:   # 옆 장에서 넘어온 부스러기는 버린다
            sizes = ndi.sum(np.ones(lab.shape), lab, range(1, n + 1))
            keep = 1 + int(np.argmax(sizes))
            big = ndi.binary_dilation(lab == keep, iterations=3)
            f[~big] = 0
        ys, xs = np.where(f[..., 3] > 40)
        top, foot = ys.min(), ys.max()
        h = foot - top
        head = f[top:top + int(h * 0.12), :, 3] > 40
        hx = np.where(head)[1].mean()
        frames.append((f, hx, foot, top))
    hmax = max(fo - t for _, _, fo, t in frames)
    s = LORD_H / hmax
    # 같은 캔버스: 기준점(머리 x, 발바닥 y)을 맞춘다
    left = max(hx for _, hx, _, _ in frames)
    right = max(f.shape[1] - hx for f, hx, _, _ in frames)
    up = max(fo for _, _, fo, _ in frames)
    cw, ch = int(left + right) + 4, int(up) + 4
    ax, ay = int(left) + 2, int(up) + 2
    out = []
    for i, (f, hx, foot, _) in enumerate(frames):
        c = Image.new('RGBA', (cw, ch))
        c.alpha_composite(Image.fromarray(f), (int(round(ax - hx)), int(ay - foot)))
        c = _scale(c, s)
        c.save(OUT / f'lord_walk_{i}.png', optimize=True)
        out.append(c)
    # 한 바퀴(8장)에 나아가는 거리: 첫 장(발 디딤) 두 발 사이 거리의 두 배쯤
    f0 = np.array(out[0])[..., 3]
    low = f0[-int(f0.shape[0] * 0.06):] > 60
    xs = np.where(low.any(0))[0]
    step = (xs.max() - xs.min()) * 0.75
    info = {'frames': [f'lord_walk_{i}.png' for i in range(8)], 'size': list(out[0].size),
            'anchor': [round(ax * s), round(ay * s)], 'fps': WALK_FPS, 'faces': 'right',
            'speed': round(2 * step * WALK_FPS / 8),
            'stand': {'side': 'lord_side.png (왼쪽을 봄)', 'back': 'lord_back.png', 'q34': 'lord_q34.png'},
            'note': 'anchor = 그림 안의 머리 가운데 x · 발바닥 y. 걷기 그림은 오른쪽을 보므로 왼쪽으로 걸을 때 좌우로 뒤집는다. '
                    'speed = 발이 미끄러져 보이지 않는 걷는 빠르기(px/초)'}
    (OUT / 'lord.json').write_text(json.dumps(info, ensure_ascii=False, indent=1), encoding='utf-8')
    print('walk', info['size'], 'anchor', info['anchor'], 'speed', info['speed'])
    return out, info


if __name__ == '__main__':
    hall()
    portraits()
    parts()
    lord()
    walk()
