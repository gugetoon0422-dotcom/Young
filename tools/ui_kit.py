"""UI 부품(바로크풍 장식) 다듬기: game/art/ui/kit/raw/*.png → game/art/ui/kit/*.png + kit.json

Codex 가 그린 원본(docs/UI_BRIEF.md)을 게임에서 바로 쓰도록 다듬는다.
  1. 거의 투명한 잡티(알파 < 8)를 지우고, 그림이 있는 곳만 남게 잘라 낸다.
  2. 게임 화면(1920×1080)에 맞는 크기로 줄인다(부품마다 SCALE).
  3. 9분할로 늘려 쓸 수 있게 여백 [왼, 위, 오른, 아래] 을 잰다.
     가운데 장식(문장·꽃)은 늘리면 일그러지므로 바탕 그림에서 지우고(옆의 민무늬를 복사해 메움)
     따로 잘라 `<이름>_<자리>.png` 로 둔다. 화면에서는 바탕을 9분할로 그린 다음 그 위 가운데에 얹는다.

    python3 tools/ui_kit.py            # 다듬기 + kit.json
    python3 tools/ui_kit.py --preview  # 늘려 본 시험 그림 docs/img/ui_kit_stretch.jpg 도 만든다
    python3 tools/ui_kit.py --all --raw <원본 폴더> --out <저장 폴더>   # 시안용: HOLD 까지 전부 다른 곳에
"""
import json
import sys
from pathlib import Path

import numpy as np
from PIL import Image

R = Path(__file__).resolve().parent.parent
RAW = R / 'game/art/ui/kit/raw'
OUT = R / 'game/art/ui/kit'

# 부품마다: 줄이는 배율, 늘리는 방향('x' 가로만, 'xy' 가로세로, None 늘리지 않음), 쓰임
PARTS = {
    'panel_frame':    dict(scale=0.5, axes='xy', use='창·능력치 창 테두리 (안쪽 투명)'),
    # 대화창: 디렉터가 고른 것은 개발 스레드가 다시 그린 v2(꽃 작게, 귀퉁이 섬세하게, raw/dialog_frame.png). 위 가운데 꽃은 빼 달라고 함(2026-12-03)
    'dialog_frame':   dict(scale=0.5, axes='xy', drop=('top',), use='대화창 (안쪽 짙은 판, 반투명)'),
    'title_plate':    dict(scale=0.32, axes='x', use='화면 제목, 큰 이름판'),
    'name_plate':     dict(scale=0.45, axes='x', use='대화창 이름표'),
    'button':         dict(scale=0.55, axes='x', use='버튼 (보통)'),
    'button_hover':   dict(scale=0.55, axes='x', match='button', use='버튼 (골랐을 때). button 과 크기·여백이 같다'),
    'divider_simple': dict(scale=0.6, axes='x', use='짧은 구분선'),
    'divider_floral': dict(scale=0.5, axes='x', use='큰 구분 장식'),
    'corner':         dict(scale=0.6, axes=None, use='화면 귀퉁이 장식 (왼쪽 위). 다른 귀퉁이는 뒤집어 쓴다'),
    'medallion':      dict(scale=0.5, axes=None, use='초상·아이콘 둥근 테두리 (안쪽 투명)'),
}
# 아직 게임 폴더(kit/)에 내지 않는 부품(디렉터가 고르는 중일 때 이름을 넣는다). 이름표·짧은 구분선은 2026-12-04 A안(개발 스레드 것)으로 확정
HOLD = set()
DIALOG_FILL_ALPHA = 224   # 대화창 안쪽 짙은 판의 불투명도(뒤 그림이 살짝 비치게)
MIN_RUN = 0.08            # 이보다 짧은 민무늬 구간은 장식 속 틈으로 보고 무시한다(길이 비율)


def load(name):
    src = PARTS.get(name, {}).get('src', name)   # 원본 파일 이름이 부품 이름과 다를 때
    a = np.array(Image.open(RAW / f'{src}.png').convert('RGBA')).astype(np.float32)
    a[a[..., 3] < 8] = 0
    ys, xs = np.where(a[..., 3] > 0)
    p = 4
    y0, y1 = max(0, ys.min() - p), min(a.shape[0], ys.max() + p + 1)
    x0, x1 = max(0, xs.min() - p), min(a.shape[1], xs.max() + p + 1)
    return a[y0:y1, x0:x1]


def plain_runs(a, axis):
    """늘려도 되는(옆과 똑같이 생긴) 줄들의 구간. axis 'x' = 세로줄(열) 단위"""
    b = a if axis == 'x' else a.transpose(1, 0, 2)
    # 천 결 같은 잔무늬에 흔들리지 않게 4픽셀씩 뭉개서 비교한다
    h, w = b.shape[:2]
    k = 4
    small = b[:h // k * k, :w // k * k].reshape(h // k, k, w // k, k, 4).mean(axis=(1, 3))
    small[..., :3] *= small[..., 3:4] / 255.0
    sw = small.shape[1]
    best = []
    for f in (0.3, 0.38, 0.46, 0.54, 0.62, 0.7):   # 기준 줄이 장식에 걸리지 않은 경우를 고른다
        ref = small[:, int(sw * f)]
        d = np.abs(small - ref[:, None, :]).mean(axis=(0, 2))
        plain = d < float(np.clip(np.median(d) * 3.0, 1.5, 6.0))   # 가는 선만 있는 틀은 문턱을 낮춘다
        runs, s = [], None
        for x in range(sw):
            if plain[x] and s is None:
                s = x
            if (not plain[x] or x == sw - 1) and s is not None:
                e = x if not plain[x] else x + 1
                if e - s >= sw * MIN_RUN:
                    runs.append((s * k, e * k))
                s = None
        if sum(e - s for s, e in runs) > sum(e - s for s, e in best):
            best = runs
    return best


def fill_gap(a, axis, g0, g1, w0, w1):
    """장식 구간 [g0, g1) 을 바로 옆 민무늬 구간 [w0, w1) 을 되풀이(앞뒤로 접어 가며)해 메운다"""
    n = w1 - w0
    src = [w0 + (i % n if (i // n) % 2 == 0 else n - 1 - i % n) for i in range(g1 - g0)]
    if axis == 'x':
        a[:, g0:g1] = a[:, src]
    else:
        a[g0:g1, :] = a[src, :]


def resize(a, s):
    """알파를 곱한 채로 줄여서 가장자리에 검은 테가 생기지 않게 한다"""
    h, w = a.shape[:2]
    nw, nh = max(1, round(w * s)), max(1, round(h * s))
    pm = a.copy()
    pm[..., :3] *= pm[..., 3:4] / 255.0
    chans = [np.array(Image.fromarray(pm[..., c]).resize((nw, nh), Image.LANCZOS)) for c in range(4)]
    out = np.stack(chans, -1).clip(0, 255)
    al = out[..., 3:4]
    out[..., :3] = np.where(al > 0, out[..., :3] * 255.0 / np.maximum(al, 1e-3), 0)
    out = out.clip(0, 255)
    out[out[..., 3] < 3] = 0
    return out


def save(a, path):
    Image.fromarray(a.round().astype(np.uint8), 'RGBA').save(path, optimize=True)


def dialog_alpha(a):
    """대화창 안쪽의 짙은 판만 반투명하게"""
    h, w = a.shape[:2]
    lum = a[..., :3].mean(-1)
    cy, cx = h // 2, w // 2
    # 가운데에서 바깥으로 짙은 곳이 끝나는 자리(안쪽 금줄)를 찾는다
    row, col = lum[cy], lum[:, cx]
    x0 = cx - np.argmax(row[cx::-1] > 60)
    x1 = cx + np.argmax(row[cx:] > 60)
    y0 = cy - np.argmax(col[cy::-1] > 60)
    y1 = cy + np.argmax(col[cy:] > 60)
    inner = a[y0 + 2:y1 - 1, x0 + 2:x1 - 1]
    dark = inner[..., :3].mean(-1) < 50
    # 안쪽 판은 한 가지 색으로 고르게(늘려도 얼룩이 생기지 않게), 살짝 비치게
    col = np.median(inner[dark][:, :3], axis=0)
    inner[dark, :3] = col
    inner[dark, 3] = DIALOG_FILL_ALPHA


def build(name, spec, done):
    a = load(name)
    if name == 'dialog_frame':
        dialog_alpha(a)
    axes = spec['axes'] or ''
    margin = [0, 0, 0, 0]
    pieces = {}
    for axis in 'xy':
        if axis not in axes:
            continue
        runs = plain_runs(a, axis)
        if not runs:
            raise SystemExit(f'{name}: 늘릴 수 있는 곳을 못 찾음 ({axis})')
        size = a.shape[1] if axis == 'x' else a.shape[0]
        lo, hi = runs[0][0], runs[-1][1]
        m = max(lo, size - hi)   # 좌우(위아래) 대칭 그림이라 여백도 같게 둔다
        if axis == 'x':
            margin[0], margin[2] = m, m
        else:
            margin[1], margin[3] = m, m
        # 민무늬 구간 사이의 틈 = 가운데 장식
        for (s0, e0), (s1, e1) in zip(runs, runs[1:]):
            pad = max(6, int(size * 0.06))   # 장식 가장자리의 옅은 부분까지 넉넉히
            g0, g1 = e0 - pad, s1 + pad
            key = {'x': 'center_x', 'y': 'center_y'}[axis]
            pieces[key] = (g0, g1, max(s0, m), g0)   # 메울 때 쓸 민무늬 = 왼쪽(위쪽) 구간
    # 장식 조각을 먼저 원본에서 잘라 두고, 바탕에서는 지운다
    h, w = a.shape[:2]
    orig = a.copy()
    crops = {}
    boxes = {}
    if 'center_x' in pieces:
        g0, g1, w0, w1 = pieces['center_x']
        if 'y' in axes:   # 위·아래 테두리 띠에 있는 장식만
            boxes['top'] = (slice(0, margin[1]), slice(g0, g1))
            boxes['bottom'] = (slice(h - margin[3], h), slice(g0, g1))
        else:
            boxes['center'] = (slice(0, h), slice(g0, g1))
        fill_gap(a, 'x', g0, g1, w0, w1)
    if 'center_y' in pieces:
        g0, g1, w0, w1 = pieces['center_y']
        boxes['left'] = (slice(g0, g1), slice(0, margin[0]))
        boxes['right'] = (slice(g0, g1), slice(w - margin[2], w))
        fill_gap(a, 'y', g0, g1, w0, w1)
    if axes == 'xy':
        # 테두리 띠의 늘어나는 부분은 곧은 줄뿐이라, 가운데값 한 줄로 고르게 맞춰 잔티를 없앤다
        l, t, r, b = margin
        for ys in (slice(0, t), slice(h - b, h)):
            a[ys, l:w - r] = np.median(a[ys, l:w - r], axis=1, keepdims=True)
        for xs in (slice(0, l), slice(w - r, w)):
            a[t:h - b, xs] = np.median(a[t:h - b, xs], axis=0, keepdims=True)
    # 조각에는 바탕과 달라진 곳만 남긴다(반투명한 판이 두 번 겹쳐 짙어지지 않게)
    for where, (ys, xs) in boxes.items():
        c = orig[ys, xs].copy()
        same = np.abs(c - a[ys, xs]).max(-1) < 28
        c[same] = 0
        crops[where] = c
    s = spec['scale']
    base = resize(a, s)
    mg = [round(m * s) for m in margin]
    twin = done.get(spec.get('match'))
    if twin:   # 짝 부품(보통 버튼 ↔ 고른 버튼)과 크기·여백을 똑같이 맞춰 바꿔 끼울 수 있게
        tw, th = twin['size']
        if (base.shape[1], base.shape[0]) != (tw, th):
            img = Image.fromarray(base.round().astype(np.uint8), 'RGBA').resize((tw, th), Image.LANCZOS)
            base = np.array(img).astype(np.float32)
        mg = [max(p, q) for p, q in zip(mg, twin['margin'])]
        twin['margin'] = mg
    save(base, OUT / f'{name}.png')
    info = dict(file=f'{name}.png', size=[base.shape[1], base.shape[0]], use=spec['use'])
    if axes:
        info['margin'] = mg
        info['stretch'] = '가로만 (높이는 그대로)' if axes == 'x' else '가로·세로'
    for where, c in crops.items():
        if where in spec.get('drop', ()):   # 디렉터가 빼 달라고 한 장식은 내지 않는다(바탕에서는 이미 지워짐)
            continue
        if c.size == 0 or c[..., 3].max() == 0:
            continue
        cr = resize(c, s)
        save(cr, OUT / f'{name}_{where}.png')
        info.setdefault('pieces', {})[where] = dict(file=f'{name}_{where}.png', size=[cr.shape[1], cr.shape[0]])
    return info, base


PIECE_RULE = {
    'center': '바탕의 가로 가운데, 위쪽을 바탕 위쪽에 맞춤',
    'top': '바탕의 가로 가운데, 위쪽을 바탕 위쪽에 맞춤',
    'bottom': '바탕의 가로 가운데, 아래쪽을 바탕 아래쪽에 맞춤',
    'left': '바탕의 세로 가운데, 왼쪽을 바탕 왼쪽에 맞춤',
    'right': '바탕의 세로 가운데, 오른쪽을 바탕 오른쪽에 맞춤',
}


def nine(base, margin, W, H):
    """9분할로 늘려 그리기(시험용, 게임의 NinePatchRect 와 같은 방식)"""
    img = Image.fromarray(base.round().astype(np.uint8), 'RGBA')
    w, h = img.size
    l, t, r, b = margin
    xs = [(0, l, 0, l), (l, w - r, l, W - r), (w - r, w, W - r, W)]
    ys = [(0, t, 0, t), (t, h - b, t, H - b), (h - b, h, H - b, H)]
    out = Image.new('RGBA', (W, H))
    for sx0, sx1, dx0, dx1 in xs:
        for sy0, sy1, dy0, dy1 in ys:
            if sx1 <= sx0 or sy1 <= sy0 or dx1 <= dx0 or dy1 <= dy0:
                continue
            out.alpha_composite(img.crop((sx0, sy0, sx1, sy1)).resize((dx1 - dx0, dy1 - dy0), Image.BILINEAR), (dx0, dy0))
    return out


def draw_part(kit, name, W=None, H=None):
    """부품 하나를 W×H 로 늘려 장식 조각까지 얹은 그림"""
    info = kit[name]
    base = np.array(Image.open(OUT / info['file'])).astype(np.float32)
    if 'margin' not in info:
        return Image.fromarray(base.astype(np.uint8), 'RGBA')
    W = W or info['size'][0]
    H = H if H and info['stretch'] == '가로·세로' else info['size'][1]
    out = nine(base, info['margin'], W, H)
    for where, p in info.get('pieces', {}).items():
        pc = Image.open(OUT / p['file'])
        pw, ph = pc.size
        pos = {'center': ((W - pw) // 2, 0), 'top': ((W - pw) // 2, 0), 'bottom': ((W - pw) // 2, H - ph),
               'left': (0, (H - ph) // 2), 'right': (W - pw, (H - ph) // 2)}[where]
        out.alpha_composite(pc, pos)
    return out


def preview(kit):
    """원래 크기와 늘린 크기를 나란히 그린 시험 그림"""
    rows = [('panel_frame', [(None, None), (700, 420)]), ('dialog_frame', [(None, None), (1620, 230)]),
            ('title_plate', [(None, None), (1100, None)]), ('name_plate', [(None, None), (360, None)]),
            ('button', [(None, None), (520, None)]), ('button_hover', [(None, None), (520, None)]),
            ('divider_simple', [(None, None), (1100, None)]), ('divider_floral', [(None, None), (1100, None)]),
            ('corner', [(None, None)]), ('medallion', [(None, None)])]
    tiles = []
    for name, sizes in rows:
        if name not in kit:
            continue
        for W, H in sizes:
            tiles.append(draw_part(kit, name, W, H))
    W = 1920
    x = y = 0
    rowh = 0
    pos = []
    for t in tiles:
        if x + t.width > W:
            x, y, rowh = 0, y + rowh + 24, 0
        pos.append((x, y))
        x += t.width + 24
        rowh = max(rowh, t.height)
    sheet = Image.new('RGBA', (W, y + rowh), (58, 50, 54, 255))
    for t, p in zip(tiles, pos):
        sheet.alpha_composite(t, p)
    sheet.convert('RGB').save(R / 'docs/img/ui_kit_stretch.jpg', quality=86)


def main():
    global RAW, OUT
    args = sys.argv[1:]
    if '--raw' in args:
        RAW = Path(args[args.index('--raw') + 1]).resolve()
    if '--out' in args:
        OUT = Path(args[args.index('--out') + 1]).resolve()
    OUT.mkdir(parents=True, exist_ok=True)
    kit = {}
    for name, spec in PARTS.items():
        if name in HOLD and '--all' not in args:
            continue
        info, _ = build(name, spec, kit)
        kit[name] = info
        print(name, info['size'], info.get('margin'), list(info.get('pieces', {})))
    kit['_how'] = {
        'margin': '9분할 여백 [왼, 위, 오른, 아래] (픽셀). Godot NinePatchRect 의 patch_margin 에 그대로 넣는다',
        'pieces': {k: v for k, v in PIECE_RULE.items()},
        'note': '장식 조각은 바탕을 늘려 그린 다음 그 위에 원래 크기로 얹는다. 원본은 raw/, 다시 만들기: python3 tools/ui_kit.py',
    }
    old = OUT / 'kit.json'
    if old.exists():   # 다른 도구(tools/ui_kit2.py)가 넣은 항목은 남긴다
        for k, v in json.loads(old.read_text(encoding='utf-8')).items():
            if k not in kit and k not in PARTS:
                kit[k] = v
    (OUT / 'kit.json').write_text(json.dumps(kit, ensure_ascii=False, indent=1), encoding='utf-8')
    if '--preview' in sys.argv:
        preview(kit)


if __name__ == '__main__':
    main()
