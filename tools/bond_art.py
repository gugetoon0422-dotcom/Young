"""교류 화면(초상화 복도) 그림 만들기

    python3 tools/bond_art.py

- 복도 띠: 디렉터가 준 복도 그림(assets/src/ui/bond/hall_src.webp)을 3번 시안처럼 확대해
  벽·벽등·징두리 판만 남기고, 좌우로 뒤집어 이어 붙여 끝없이 이어지는 띠로 만든다.
  뒤집는 축은 두 벽등의 한가운데(= 액자 자리)라 이음매가 액자 뒤에 숨는다.
  → game/art/ui/bond/hall.webp (높이 1080), hall.json (액자 자리 간격 등)
"""
import json
from pathlib import Path

import numpy as np
from PIL import Image, ImageFilter

R = Path(__file__).resolve().parent.parent
SRC = R / 'assets/src/ui/bond'
OUT = R / 'game/art/ui/bond'

# 원본(1672×941)에서 잰 값
SCONCE_X = (298, 835, 1370)        # 벽등 가운데
A_X0, A_X1 = 566, 1638             # 띠 한 조각: 두 벽등 사이 가운데 ~ 다음 가운데 (액자 자리 ~ 액자 자리 둘)
Y0, Y1 = 165, 715                  # 천장 장식 끝 ~ 징두리 판 아래까지
SCREEN_H = 1080


# 띠 조각 가장자리에 걸린 천장 장식(뒤집어 이으면 둘이 붙어 보임)은 옆 벽면으로 덮는다: (x0, x1, 가져올 곳까지의 거리)
PATCH = [(512, 604, -96), (1546, 1636, -96)]
PATCH_Y = (165, 248)


def clean_src(src):
    a = np.array(src).astype(np.float32)
    y0, y1 = PATCH_Y
    for x0, x1, dx in PATCH:
        block = a[y0:y1, x0 + dx:x1 + dx].copy()
        w = x1 - x0
        f = np.minimum(np.arange(w) + 1, np.arange(w)[::-1] + 1) / 8.0      # 좌우 8픽셀 부드럽게
        f = np.clip(f, 0, 1)[None, :, None]
        g = np.clip((y1 - np.arange(y0, y1)) / 8.0, 0, 1)[:, None, None]      # 아래 8픽셀 부드럽게
        m = f * g
        a[y0:y1, x0:x1] = a[y0:y1, x0:x1] * (1 - m) + block * m
    return Image.fromarray(a.round().astype(np.uint8))


def hall():
    src = clean_src(Image.open(SRC / 'hall_src.webp').convert('RGB'))
    a = src.crop((A_X0, Y0, A_X1, Y1))
    z = SCREEN_H / (Y1 - Y0)
    w = round(a.width * z)
    a = a.resize((w, SCREEN_H), Image.LANCZOS).filter(ImageFilter.UnsharpMask(radius=2, percent=60, threshold=2))
    strip = Image.new('RGB', (w * 2, SCREEN_H))
    strip.paste(a, (0, 0))
    strip.paste(a.transpose(Image.FLIP_LEFT_RIGHT), (w, 0))
    OUT.mkdir(parents=True, exist_ok=True)
    strip.save(OUT / 'hall.webp', quality=90, method=6)
    bay = strip.width / 4   # 띠 하나에 액자 자리 넷 (벽등 간격과 거의 같다)
    info = {
        'size': [strip.width, strip.height],
        'repeat': strip.width,
        'slot_gap': round(bay, 1),
        'slot0_x': 0,
        'sconce_x': [round((x - A_X0) * z, 1) for x in SCONCE_X[1:]],
        'wainscot_top_y': round((545 - Y0) * z),
        'note': '띠는 가로로 repeat 마다 되풀이된다. 액자 가운데 = slot0_x + i * slot_gap. 벽등은 액자 사이 가운데. '
                '원본 assets/src/ui/bond/hall_src.webp, 만드는 도구 tools/bond_art.py',
    }
    (OUT / 'hall.json').write_text(json.dumps(info, ensure_ascii=False, indent=1), encoding='utf-8')
    print('hall', info)
    return strip, info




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
FRAME_H = 630            # 화면에서 액자 높이(픽셀)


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

    info = {
        'frame': {'file': 'frame.png', 'size': list(frame.size), 'opening': opening},
        'portrait': {'size': [PW, PH], 'note': '구멍(opening)에 가득 차게(비율이 달라 위아래를 조금 잘라) 그린다'},
        'veil': {'file': 'veil.png', 'size': list(veil.size), 'note': '구멍 가로 가운데, 위쪽을 구멍 위 -6 에 맞춤'},
        'plaque': {'file': 'plaque.png', 'size': list(plaque.size), 'note': '액자 가로 가운데, 액자 아래 끝에서 +10'},
        'garland': {'file': 'garland.png', 'size': list(garland.size), 'note': '액자 가로 가운데, 액자 위 끝에서 -garland 높이*0.45'},
    }
    (OUT / 'bond.json').write_text(json.dumps(info, ensure_ascii=False, indent=1), encoding='utf-8')
    print('parts', info['frame'], 'veil', veil.size, 'plaque', plaque.size, 'garland', garland.size)
    return info


if __name__ == '__main__':
    hall()
    portraits()
    parts()
