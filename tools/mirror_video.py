"""교류 화면을 디렉터의 움직이는 영상으로 (2026-12-05)

디렉터 영상 assets/src/video/bond/bond_room_director.mp4 (3840×2160, 24fps, 14.2초, 소리 없음)
→ assets/src/video/bond/bond_loop.mp4 (1920×1080, 끝 0.5초를 처음으로 섞어 이음매 없이 반복, tools/video_loop.py)
→ game/video/bond_loop.ogv (게임용)
→ game/art/ui/mirror/mirror_mask_video.png  거울 면 모양(영주·의자는 뺌) — 초상화를 이 모양으로 잘라 영상 위에 그린다
→ game/art/ui/mirror/chest_video.png        영상에 없는 서랍함(누르면 서랍)
→ mirror.json 의 "video" 칸, docs/img/mirror_video_idle.jpg · mirror_video_pick.jpg (시안)

    python3 tools/video_loop.py assets/src/video/bond/bond_room_director.mp4 assets/src/video/bond/bond_loop.mp4 --k 12
    ffmpeg -i assets/src/video/bond/bond_loop.mp4 -c:v libtheora -q:v 8 -an game/video/bond_loop.ogv
    python3 tools/mirror_video.py

영상 안에 방·거울·넝쿨·영주·앞쪽 장미가 다 들어 있으므로, 영상을 쓸 때는 room·mirror_glass·mirror_frame·mirror_vines·lord·roses 를 그리지 않는다.
"""
import json
import subprocess
from pathlib import Path

import numpy as np
from PIL import Image, ImageDraw, ImageFilter, ImageFont
from scipy import ndimage as ndi

R = Path(__file__).resolve().parent.parent
M = R / 'game/art/ui/mirror'
LOOP = R / 'assets/src/video/bond/bond_loop.mp4'
W, H = 1920, 1080
ARCH = (664, 1250, 174, 986)         # 영상 속 거울 면을 둘러싼 아치(바깥 한계): 왼쪽 x, 오른쪽 x, 위 y, 아래 y
CHEST = (500, 850, 300)              # 서랍함: 왼쪽 x, 위 y, 폭 (다리는 화면 밖)
SAMPLE_EVERY = 30                    # 거울 모양을 잴 때 몇 장마다 볼지(영주가 조금 움직여서 여러 장의 공통 부분을 쓴다)


def frames(every):
    p = subprocess.Popen(['ffmpeg', '-v', 'error', '-i', str(LOOP), '-vf', f"select='not(mod(n\\,{every}))'", '-vsync', '0',
                          '-f', 'rawvideo', '-pix_fmt', 'rgb24', '-'], stdout=subprocess.PIPE)
    n = W * H * 3
    while True:
        b = p.stdout.read(n)
        if len(b) < n:
            break
        yield np.frombuffer(b, np.uint8).reshape(H, W, 3)
    p.wait()


def arch_sd(xx, yy, x0, x1, top, bottom):
    cx, r = (x0 + x1) / 2, (x1 - x0) / 2
    cy = top + r
    side = np.maximum(x0 - xx, xx - x1)
    arch = np.hypot(xx - cx, yy - cy) - r
    return np.maximum(np.where(yy < cy, arch, side), yy - bottom)


def glass_mask():
    yy, xx = np.mgrid[0:H, 0:W].astype(np.float32)
    geo = arch_sd(xx, yy, *ARCH) <= 2
    acc, dark, first = None, np.zeros((H, W), bool), None
    for f in frames(SAMPLE_EVERY):
        if first is None:
            first = f.copy()
        a = f.astype(np.float32) / 255
        mx, mn = a.max(-1), a.min(-1)
        sat = (mx - mn) / np.maximum(mx, 1e-3)
        g = ndi.binary_opening((mx > 0.55) & (sat < 0.32) & geo, iterations=1)   # 밝고 색이 옅은 유리
        lab, _ = ndi.label(g)
        g = lab == lab[500, 950]
        acc = g if acc is None else (acc & g)
        dark |= (mx < 0.42) & geo
    m = ndi.binary_closing(acc, iterations=4)
    m = ndi.binary_fill_holes(m) | m
    dark = ndi.binary_opening(dark, iterations=2)                 # 영주·의자: 어두운 큰 덩어리
    lab, n = ndi.label(dark)
    sizes = ndi.sum(dark, lab, range(1, n + 1))
    lord = ndi.binary_dilation(np.isin(lab, [i + 1 for i, s in enumerate(sizes) if s > 3000]), iterations=4)
    m = m & ~lord & geo
    return ndi.gaussian_filter(m.astype(np.float32), 1.2), first


def main():
    soft, first = glass_mask()
    ys, xs = np.where(soft > 0.02)
    x0, y0, x1, y1 = xs.min() - 2, ys.min() - 2, xs.max() + 3, ys.max() + 3
    Image.fromarray((soft[y0:y1, x0:x1] * 255).astype(np.uint8)).save(M / 'mirror_mask_video.png', optimize=True)
    hard = soft > 0.5
    gy, gx = np.where(hard)
    glass = [int(gx.min()), int(gy.min()), int(gx.max() - gx.min() + 1), int(gy.max() - gy.min() + 1)]

    ch = Image.open(R / 'assets/src/ui/mirror/chest_side.png').convert('RGBA')
    a = np.array(ch)
    yy, xx = np.where(a[..., 3] > 10)
    ch = ch.crop((xx.min(), yy.min(), xx.max() + 1, yy.max() + 1))
    cx, cy, cw = CHEST
    ch = ch.resize((cw, round(ch.height * cw / ch.width)), Image.LANCZOS)
    ch = ch.crop((0, 0, ch.width, min(ch.height, H - cy)))
    ch.save(M / 'chest_video.png', optimize=True)

    j = json.loads((M / 'mirror.json').read_text(encoding='utf-8'))
    j['video'] = {
        'file': 'res://video/bond_loop.ogv', 'size': [W, H], 'fps': 24, 'loop': True,
        'mask': 'mirror_mask_video.png', 'mask_rect': [int(x0), int(y0), int(x1 - x0), int(y1 - y0)],
        'glass': glass, 'chest': 'chest_video.png', 'chest_rect': [cx, cy, ch.width, ch.height],
        'skip': ['room', 'mirror_glass', 'mirror_frame', 'vines', 'lord', 'roses', 'chest'],
        'note': '영상이 있으면 이 값을 쓴다. 영상 → 거울 속 초상화(mask 모양, mask_rect 자리) → chest_video → 서랍 속 → 물건 → 창. '
                'skip 의 그림은 영상 안에 이미 있으므로 그리지 않는다. 영상을 못 읽으면 예전 그림 층으로 돌아간다',
    }
    (M / 'mirror.json').write_text(json.dumps(j, ensure_ascii=False, indent=1), encoding='utf-8')

    # 시안: 처음 / 서랍 열고 아델린 고름
    base = Image.fromarray(first).convert('RGBA')
    sh = Image.new('RGBA', ch.size, (40, 10, 14, 0))
    sh.putalpha(ch.getchannel('A').point(lambda v: int(v * 0.35)).filter(ImageFilter.GaussianBlur(10)))
    base.alpha_composite(sh, (cx - 14, cy + 10))
    base.alpha_composite(ch, (cx, cy))
    base.convert('RGB').save(R / 'docs/img/mirror_video_idle.jpg', quality=88)

    pick = Image.fromarray(first).convert('RGBA')
    por = Image.open(R / 'game/art/ui/bond/portrait_adel.webp').convert('RGB')
    gx0, gy0, gw, gh = glass
    s = max(gw / por.width, gh / por.height) * 1.02
    por = por.resize((round(por.width * s), round(por.height * s)), Image.LANCZOS)
    canvas = Image.new('RGB', (W, H))
    canvas.paste(por, (gx0 + (gw - por.width) // 2, gy0 + (gh - por.height) // 2))
    v = np.hypot((np.mgrid[0:H, 0:W][1] - (gx0 + gw / 2)) / (gw * 0.62), (np.mgrid[0:H, 0:W][0] - (gy0 + gh / 2)) / (gh * 0.62))
    alpha = soft * np.clip(1.25 - v * v, 0, 1) * 0.88
    mix = np.array(canvas).astype(np.float32) * 0.82 + first.astype(np.float32) * 0.18
    pick.alpha_composite(Image.fromarray(np.dstack([np.clip(mix, 0, 255), alpha * 255]).astype(np.uint8)))
    pick.alpha_composite(sh, (cx - 14, cy + 10))
    pick.alpha_composite(ch, (cx, cy))
    dj = j['drawer']
    dr = Image.open(M / 'drawer_open.png').convert('RGBA')
    pick.alpha_composite(dr, (dj['open_x'], dj['y']))
    for i, (scx, scy, ss, ang) in enumerate(dj['spots']):
        key = dj['order'][i]
        if key not in ('adel', 'bruno', 'karin', 'lia', 'rosetta'):
            continue
        it = Image.open(M / 'items' / f'{key}.png').convert('RGBA').resize((ss, ss), Image.LANCZOS).rotate(ang, Image.BICUBIC, expand=True)
        pick.alpha_composite(it, (dj['open_x'] + scx - it.width // 2, dj['y'] + scy - it.height // 2))
    x, y, w, h = j.get('ask', [1300, 430, 540, 210])
    d = ImageDraw.Draw(pick)
    d.rounded_rectangle([x, y, x + w, y + h], 18, fill=(40, 8, 14, 225), outline=(216, 192, 140), width=2)
    f = ImageFont.truetype(str(R / 'game/fonts/DNFForgedBlade-Medium.otf'), 30)
    d.text((x + w // 2, y + 60), '로웬 아델린과', font=f, fill=(244, 234, 214), anchor='mm')
    d.text((x + w // 2, y + 100), '교류하시겠습니까?', font=f, fill=(244, 234, 214), anchor='mm')
    pick.convert('RGB').save(R / 'docs/img/mirror_video_pick.jpg', quality=88)
    print('mask_rect', j['video']['mask_rect'], 'glass', glass, 'chest', j['video']['chest_rect'])


if __name__ == '__main__':
    main()
