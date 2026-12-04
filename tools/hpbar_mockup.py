"""체력바 시안: 칸으로 나눈 게이지 + 맞으면 잔상이 한 박자 늦게 따라 내려옴 (움직이는 그림)

    python3 tools/hpbar_mockup.py
→ docs/img/hp_bar_demo.webp (움직임), docs/img/hp_bar_steps.jpg (단계별 정지 그림),
  docs/img/hp_bar_kinds.webp (체력·성문·보스 게이지의 흐르는 무늬)
게이지 틀은 game/art/ui/kit/gauge_frame.png (UI 2차). 동작 규칙은 docs/UI_V2.md "체력바".
"""
import json
from pathlib import Path

import numpy as np
from PIL import Image, ImageDraw, ImageFont

R = Path(__file__).resolve().parent.parent
K = R / 'game/art/ui/kit'
KIT = json.loads((K / 'kit.json').read_text(encoding='utf-8'))
GOTB = lambda n: ImageFont.truetype(str(R / 'game/fonts/NexonLv1Gothic-Bold.otf'), n)
DNF = lambda n: ImageFont.truetype(str(R / 'game/fonts/DNFForgedBlade-Medium.otf'), n)

# 규칙 (docs/UI_V2.md 와 같은 값)
SEGMENTS = 10          # 칸 수: 한 칸 = 10%
GAP = 3                # 칸 사이 틈(px)
TRAIL_DELAY = 0.40     # 맞고 나서 잔상이 움직이기 시작할 때까지(초) = "한 박자"
TRAIL_TIME = 0.45      # 잔상이 새 체력까지 내려오는 시간(초), 처음 빠르고 끝에 느리게
HEAL_TIME = 0.35       # 회복할 때 체력이 차오르는 시간(초)
FLASH = 0.12           # 맞은 순간 줄어든 부분이 하얗게 번쩍이는 시간(초)
FLOW_SPEED = 64        # 무늬가 흐르는 빠르기(px/초, 차오른 끝 쪽으로). 안쪽 높이 18px 이면 512px 한 바퀴 = 8초

HP_TOP, HP_BOT = (236, 84, 102), (150, 18, 34)       # 체력(진홍→장미)
TRAIL = (246, 226, 166)                               # 잔상(밝은 금빛 상아)
EMPTY = (20, 10, 14)

# 게이지 종류별: 흐르는 무늬, (무늬가 없을 때의) 위·아래 색, 잔상 색, 칸 수
KINDS = {
    'hp':   dict(flow='flow_crimson', top=HP_TOP, bot=HP_BOT, trail=TRAIL, seg=10),
    'gate': dict(flow='flow_gold', top=(246, 226, 166), bot=(190, 150, 80), trail=(230, 150, 60), seg=10),
    'boss': dict(flow='flow_rift', top=(176, 96, 230), bot=(80, 30, 130), trail=(244, 234, 214), seg=20),
}


def nine_x(name, w):
    info = KIT[name]
    img = Image.open(K / info['file']).convert('RGBA')
    l, _, r, _ = info['margin']
    out = Image.new('RGBA', (w, img.height))
    out.alpha_composite(img.crop((0, 0, l, img.height)), (0, 0))
    out.alpha_composite(img.crop((l, 0, img.width - r, img.height)).resize((w - l - r, img.height)), (l, 0))
    out.alpha_composite(img.crop((img.width - r, 0, img.width, img.height)), (w - r, 0))
    return out


class Bar:
    """체력바 한 개의 상태: hp(진짜) · trail(잔상) · shown(화면의 체력, 회복 때만 천천히 오름)"""

    def __init__(self):
        self.hp = 1.0
        self.shown = 1.0
        self.trail = 1.0
        self.wait = 0.0
        self.from_ = 1.0
        self.t = 0.0
        self.flash = 0.0
        self.flash_from = 1.0

    def damage(self, amount):
        self.flash_from = max(self.flash_from if self.flash > 0 else self.shown, self.shown)
        self.hp = max(0.0, self.hp - amount)
        self.shown = self.hp                  # 진짜 체력은 바로 내려간다
        self.trail = max(self.trail, self.flash_from)
        self.wait = TRAIL_DELAY               # 맞을 때마다 한 박자를 다시 센다
        self.t = -1.0
        self.flash = FLASH

    def heal(self, amount):
        self.hp = min(1.0, self.hp + amount)

    def step(self, dt):
        if self.flash > 0:
            self.flash = max(0.0, self.flash - dt)
        if self.shown < self.hp:              # 회복: 천천히 차오른다
            self.shown = min(self.hp, self.shown + dt / HEAL_TIME * 0.35)
            self.trail = max(self.trail, self.shown)
        if self.wait > 0:
            self.wait -= dt
            if self.wait <= 0:
                self.from_ = self.trail
                self.t = 0.0
        elif self.t >= 0 and self.trail > self.shown:
            self.t += dt
            u = min(1.0, self.t / TRAIL_TIME)
            u = 1 - (1 - u) ** 3              # 처음 빠르고 끝에 느리게
            self.trail = self.from_ + (self.shown - self.from_) * u
            if u >= 1.0:
                self.t = -1.0
        if self.trail < self.shown:
            self.trail = self.shown


_TEX = {}


def flow_tex(name, ih):
    """흐르는 무늬(가로로 이어지는 띠)를 게이지 안쪽 높이에 맞춰 비율 그대로 줄인 배열"""
    key = (name, ih)
    if key not in _TEX:
        p = K / f'{name}.png'
        if p.exists():
            im = Image.open(p).convert('RGB')
            _TEX[key] = np.array(im.resize((round(im.width * ih / im.height), ih), Image.LANCZOS)).astype(np.float32)
        else:
            _TEX[key] = None
    return _TEX[key]


def draw_bar(w, bar, label=None, t=0.0, kind='hp', speed=FLOW_SPEED):
    kd = KINDS[kind]
    flow, SEGMENTS, trail_col = kd['flow'], kd['seg'], kd['trail']
    fr = nine_x('gauge_frame', w)
    i0, i1 = KIT['gauge_frame']['inner']
    ml = KIT['gauge_frame']['margin'][0]
    x0, x1 = ml - 8, w - ml + 8
    iw, ih = x1 - x0, i1 - i0 + 2
    img = Image.new('RGBA', fr.size)
    a = np.zeros((ih, iw, 4), np.uint8)
    a[..., :3] = EMPTY
    a[..., 3] = 190
    seg_w = (iw - GAP * (SEGMENTS - 1)) / SEGMENTS
    tt = np.linspace(0, 1, ih)[:, None]
    hp_col = (np.array(kd['top']) * (1 - tt) + np.array(kd['bot']) * tt)
    tex = flow_tex(flow, ih) if flow else None
    shade = (1.15 - 0.35 * tt)            # 위는 밝게 아래는 어둡게(유리관 느낌)
    head_x = None
    for s in range(SEGMENTS):
        sx0 = int(round(s * (seg_w + GAP)))
        sx1 = int(round(sx0 + seg_w))
        for x in range(sx0, sx1):
            k = (s + (x - sx0) / seg_w) / SEGMENTS    # 이 세로줄의 비율 위치
            if k < bar.shown:
                if tex is not None:   # 무늬가 왼쪽에서 오른쪽(차오른 끝 쪽)으로 흐른다
                    col = tex[:, int(x - t * speed) % tex.shape[1]] * shade
                    a[:, x, :3] = np.clip(col, 0, 255)
                else:
                    a[:, x, :3] = hp_col
                a[:, x, 3] = 255
                head_x = x
            elif k < bar.trail:
                a[:, x, :3] = trail_col
                a[:, x, 3] = 255
            if bar.flash > 0 and bar.shown <= k < bar.flash_from:   # 막 잃은 부분이 하얗게 번쩍
                a[:, x, :3] = 255
                a[:, x, 3] = 255
        a[: max(1, ih // 4), sx0:sx1, :3] = np.minimum(255, a[: max(1, ih // 4), sx0:sx1, :3].astype(int) + 30)   # 칸 윗부분 윤기
    img.alpha_composite(Image.fromarray(a), (x0, i0 - 1))
    hp = K / 'bar_head.png'
    if head_x is not None and hp.exists() and flow:   # 차오른 끝의 빛(천천히 숨 쉼)
        hs = int(ih * 3.4)
        hd = Image.open(hp).convert('RGBA').resize((hs, hs), Image.LANCZOS)
        ha = np.array(hd).astype(np.float32)
        ha[..., 3] *= 0.75 + 0.2 * np.sin(t * 5.0)
        img.alpha_composite(Image.fromarray(ha.astype(np.uint8)), (int(x0 + head_x - hs / 2), int(i0 - 1 + ih / 2 - hs / 2)))
    img.alpha_composite(fr)
    return img


def backdrop(W, H):
    bg = np.zeros((H, W, 3), np.float32)
    bg[:] = np.linspace(np.array([58, 56, 92]), np.array([120, 92, 128]), W)[None, :, :]
    return Image.fromarray(bg.astype(np.uint8)).convert('RGBA')


def scene(bar, w=520, caption='', t=0.0):
    img = backdrop(760, 170)
    d = ImageDraw.Draw(img)
    d.text((40, 36), '아델린', font=DNF(30), fill=(244, 234, 214), stroke_width=3, stroke_fill=(30, 6, 10))
    img.alpha_composite(draw_bar(w, bar, t=t), (34, 70))
    if caption:
        d.text((40, 140), caption, font=GOTB(19), fill=(246, 226, 166), stroke_width=2, stroke_fill=(20, 6, 8))
    return img


def kinds_clip():
    """체력·성문·보스 게이지가 나란히 흐르는 짧은 그림 (무늬 한 바퀴 = 이음매 없이 반복)"""
    rows = [('hp', '아델린 · 체력', 560, 0.72), ('gate', '성문', 560, 0.86), ('boss', '균열의 군주 · 보스', 800, 0.58)]
    bars = []
    for kind, name, w, v in rows:
        b = Bar()
        b.hp = b.shown = b.trail = v
        bars.append(b)
    fps = 15
    ih = KIT['gauge_frame']['inner'][1] - KIT['gauge_frame']['inner'][0] + 2
    tile = flow_tex(KINDS['hp']['flow'], ih).shape[1]
    n = round(tile / FLOW_SPEED * fps)                 # 무늬가 딱 한 바퀴 도는 길이
    frames = []
    for f in range(n):
        t = f / fps
        img = backdrop(900, 330)
        d = ImageDraw.Draw(img)
        for i, ((kind, name, w, v), b) in enumerate(zip(rows, bars)):
            y = 16 + i * 104
            d.text((40, y), name, font=DNF(24), fill=(244, 234, 214), stroke_width=3, stroke_fill=(30, 6, 10))
            img.alpha_composite(draw_bar(w, b, t=t, kind=kind), (34, y + 32))
        frames.append(img.convert('RGB'))
    frames[0].save(R / 'docs/img/hp_bar_kinds.webp', save_all=True, append_images=frames[1:], duration=int(1000 / fps), loop=0, quality=80, method=4)
    print('kinds frames', len(frames))


def main():
    fps = 30
    events = [(0.8, 'dmg', 0.18, '맞음 -18%: 체력은 바로 내려가고 잃은 만큼 금빛 잔상이 남는다'),
              (2.2, 'dmg', 0.07, '연달아 맞으면 잔상이 기다렸다가 한꺼번에 따라 내려온다'),
              (2.45, 'dmg', 0.07, '연달아 맞으면 잔상이 기다렸다가 한꺼번에 따라 내려온다'),
              (2.7, 'dmg', 0.07, '연달아 맞으면 잔상이 기다렸다가 한꺼번에 따라 내려온다'),
              (4.4, 'heal', 0.15, '회복 +15%: 체력이 천천히 차오른다'),
              (5.8, 'dmg', 0.33, '크게 맞음 -33%')]
    bar = Bar()
    frames, cap, steps = [], '처음: 한 칸 = 10%, 숫자 대신 칸으로 본다', []
    n = int(7.4 * fps)
    ei = 0
    for f in range(n):
        tt = f / fps
        while ei < len(events) and events[ei][0] <= tt:
            _, kind, amt, c = events[ei]
            (bar.damage if kind == 'dmg' else bar.heal)(amt)
            cap = c
            ei += 1
        bar.step(1 / fps)
        im = scene(bar, caption=cap, t=tt)
        frames.append(im.convert('RGB'))
        if f in (int(0.5 * fps), int(0.85 * fps), int(1.25 * fps), int(1.7 * fps), int(3.0 * fps), int(3.6 * fps)):
            steps.append(im.convert('RGB'))
    frames[0].save(R / 'docs/img/hp_bar_demo.webp', save_all=True, append_images=frames[1:], duration=int(1000 / fps), loop=0, quality=82, method=4)
    labels = ['처음', '맞은 순간(번쩍)', '한 박자 기다림', '잔상이 따라 내려옴', '연달아 맞음', '잔상이 한꺼번에']
    out = Image.new('RGB', (760 * 2, 190 * 3), (20, 16, 20))
    d = ImageDraw.Draw(out)
    for i, (im, lab) in enumerate(zip(steps, labels)):
        x, y = (i % 2) * 760, (i // 2) * 190
        out.paste(im, (x, y))
        d.text((x + 560, y + 40), f'{i + 1}. {lab}', font=GOTB(20), fill=(255, 255, 255), stroke_width=2, stroke_fill=(0, 0, 0))
    out.save(R / 'docs/img/hp_bar_steps.jpg', quality=88)
    print('frames', len(frames))
    kinds_clip()


if __name__ == '__main__':
    main()
