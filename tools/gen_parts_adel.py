#!/usr/bin/env python3
"""전투 캐릭터 제작 방식 시험용: 아델하이트의 부위별 그림을 만든다.

본 제작에서는 일러스트 스레드가 그린 부위 그림이 이 자리에 들어간다.
여기서 만드는 그림은 뼈대·동작을 시험하기 위한 임시 그림이다.
출력: game/art/adel/*.png  (부위마다 한 장, 투명 배경)
"""
import os
from PIL import Image, ImageDraw, ImageFilter

S = 3  # 슈퍼샘플 배율
OUT = os.path.join(os.path.dirname(__file__), '..', 'game', 'art', 'adel')
os.makedirs(OUT, exist_ok=True)

LINE = (74, 16, 40, 255)
SKIN, SKIN_SH = (255, 232, 220, 255), (244, 200, 190, 255)
HAIR, HAIR_SH, HAIR_HI = (196, 26, 92, 255), (140, 16, 68, 255), (255, 110, 160, 255)
WINE, WINE_SH = (146, 28, 60, 255), (100, 14, 40, 255)
CREAM, CREAM_SH = (246, 232, 208, 255), (222, 200, 170, 255)
GOLD = (236, 196, 104, 255)
STEEL, STEEL_SH = (238, 246, 255, 255), (170, 190, 215, 255)


class Part:
    def __init__(self, w, h):
        self.w, self.h = w, h
        self.im = Image.new('RGBA', (w * S, h * S), (0, 0, 0, 0))
        self.d = ImageDraw.Draw(self.im)

    def _p(self, pts):
        return [(x * S, y * S) for x, y in pts]

    def poly(self, pts, fill, line=LINE, lw=4):
        self.d.polygon(self._p(pts), fill=fill)
        if line:
            self.d.line(self._p(pts + [pts[0]]), fill=line, width=int(lw * S), joint='curve')

    def ell(self, box, fill, line=LINE, lw=4):
        x0, y0, x1, y1 = box
        self.d.ellipse((x0 * S, y0 * S, x1 * S, y1 * S), fill=fill, outline=line, width=int(lw * S) if line else 0)

    def line(self, pts, fill, lw):
        self.d.line(self._p(pts), fill=fill, width=int(lw * S), joint='curve')

    def arc(self, box, a0, a1, fill, lw):
        x0, y0, x1, y1 = box
        self.d.arc((x0 * S, y0 * S, x1 * S, y1 * S), a0, a1, fill=fill, width=int(lw * S))

    def save(self, name):
        out = self.im.resize((self.w, self.h), Image.LANCZOS)
        out.save(os.path.join(OUT, name + '.png'))


def curve(p0, p1, p2, n=14):
    """2차 베지어 곡선의 점들"""
    return [((1 - t) ** 2 * p0[0] + 2 * (1 - t) * t * p1[0] + t * t * p2[0],
             (1 - t) ** 2 * p0[1] + 2 * (1 - t) * t * p1[1] + t * t * p2[1]) for t in [i / n for i in range(n + 1)]]


# ── 머리 (얼굴). 오른쪽을 보는 반측면. 목 관절은 (95, 178) ──
p = Part(190, 190)
p.ell((22, 28, 168, 172), SKIN)
p.ell((14, 96, 40, 130), SKIN)                                     # 귀
p.ell((100, 120, 150, 168), SKIN_SH, line=None)                    # 턱 그림자 느낌
p.ell((24, 30, 166, 166), SKIN, line=None)
for cx in (78, 132):                                               # 눈
    w = 20 if cx == 78 else 17
    p.ell((cx - w, 88, cx + w, 138), (255, 255, 255, 255), line=None)
    p.ell((cx - w + 3, 92, cx + w - 3, 138), (255, 90, 150, 255), line=None)
    p.ell((cx - w + 7, 100, cx + w - 7, 134), (150, 20, 80, 255), line=None)
    p.ell((cx - 3, 96, cx + 9, 110), (255, 255, 255, 255), line=None)
    p.ell((cx - 9, 122, cx - 3, 130), (255, 200, 225, 255), line=None)
    p.arc((cx - w - 3, 82, cx + w + 3, 132), 185, 355, LINE, 5)
    p.line([(cx - w - 6, 74), (cx + w + 2, 70)], HAIR_SH, 3)       # 눈썹
p.ell((40, 134, 66, 148), (255, 150, 170, 150), line=None)         # 홍조
p.ell((136, 134, 160, 148), (255, 150, 170, 150), line=None)
p.arc((96, 140, 122, 160), 20, 160, (190, 60, 90, 255), 3)         # 입
p.save('head')

# ── 앞머리. 머리와 같은 좌표계 (190x190) ──
p = Part(190, 190)
bang = curve((14, 104), (10, 10), (96, 12)) + curve((96, 12), (180, 14), (170, 92))
bang += [(158, 62), (146, 86), (130, 60), (116, 84), (100, 58), (84, 84), (70, 60), (54, 88), (42, 64), (30, 100)]
p.poly(bang, HAIR)
p.arc((44, 22, 150, 90), 200, 330, HAIR_HI, 5)                     # 윤기
p.save('hair_front')

# ── 뒷머리: 길고 굽이치는 머리. 위쪽 가운데(130, 40)가 머리 중심에 붙는다 ──
p = Part(260, 340)
back = curve((60, 60), (40, 0), (130, 6)) + curve((130, 6), (220, 0), (204, 70))
back += curve((204, 70), (250, 130), (214, 180)) + curve((214, 180), (256, 240), (206, 286))
back += curve((206, 286), (190, 330), (150, 318)) + curve((150, 318), (120, 338), (96, 312))
back += curve((96, 312), (50, 322), (48, 270)) + curve((48, 270), (6, 220), (42, 170)) + curve((42, 170), (10, 110), (60, 60))
p.poly(back, HAIR_SH)
for x0, y0 in ((90, 110), (140, 130), (176, 110)):
    p.line(curve((x0, y0), (x0 + 30, y0 + 60), (x0 - 6, y0 + 110)) + curve((x0 - 6, y0 + 110), (x0 - 20, y0 + 150), (x0 + 10, y0 + 180)), HAIR, 9)
p.save('hair_back')

# ── 옆머리 한 가닥: 위(30, 8)가 관절 ──
p = Part(60, 210)
lock = curve((16, 8), (2, 60), (22, 100)) + curve((22, 100), (40, 150), (26, 204))
lock += curve((26, 204), (58, 150), (42, 100)) + curve((42, 100), (30, 50), (46, 8))
p.poly(lock, HAIR)
p.line(curve((30, 20), (22, 60), (32, 100)), HAIR_HI, 3)
p.save('hair_lock')

# ── 몸통: 와인색 보디스. 아래 가운데(50, 112)가 골반 관절 ──
p = Part(100, 120)
p.poly([(26, 14), (74, 14), (84, 60), (72, 112), (28, 112), (16, 60)], WINE)
p.poly([(30, 14), (70, 14), (64, 34), (50, 40), (36, 34)], CREAM, lw=3)     # 가슴 레이스
p.line([(50, 42), (50, 110)], GOLD, 3)
for y in (54, 68, 82, 96):
    p.ell((46, y - 4, 54, y + 4), GOLD, line=None)
p.ell((43, 20, 57, 36), (255, 110, 150, 255), lw=2)                         # 장미 브로치
p.poly([(18, 98), (82, 98), (86, 112), (14, 112)], WINE_SH, lw=3)
p.save('torso')

# ── 치마: 크림색 종 모양 + 와인색 단. 위 가운데(120, 10)가 허리 ──
p = Part(240, 150)
sk = [(92, 8), (148, 8)] + curve((148, 8), (214, 50), (232, 124)) + [(232, 138), (8, 138), (8, 124)] + curve((8, 124), (26, 50), (92, 8))
p.poly(sk, CREAM)
p.poly([(8, 116), (232, 116), (232, 138), (8, 138)], WINE, lw=3)
p.line([(8, 120), (232, 120)], GOLD, 2)
p.poly([(112, 10), (128, 10), (150, 116), (90, 116)], WINE, lw=2)            # 가운데 와인색 패널
for x0, x1 in ((70, 40), (170, 200)):
    p.line([(x0, 30), (x1, 114)], CREAM_SH, 3)
p.save('skirt')

# ── 팔 위쪽: 퍼프 소매. 위 가운데(26, 10)가 어깨 ──
p = Part(52, 76)
p.ell((2, 2, 50, 56), CREAM)
p.poly([(14, 46), (38, 46), (36, 72), (16, 72)], CREAM, lw=3)
p.poly([(12, 56), (40, 56), (40, 64), (12, 64)], WINE, lw=2)
p.save('arm_upper')

# ── 팔 아래쪽 + 손. 위 가운데(17, 6)가 팔꿈치 ──
p = Part(34, 72)
p.poly([(8, 4), (26, 4), (24, 50), (10, 50)], SKIN, lw=3)
p.poly([(4, 2), (30, 2), (30, 14), (4, 14)], CREAM, lw=2)                    # 레이스 소맷단
p.ell((6, 44, 28, 68), SKIN, lw=3)
p.save('arm_lower')

# ── 다리 위쪽. 위 가운데(18, 6) ──
p = Part(36, 84)
p.poly([(6, 4), (30, 4), (27, 80), (9, 80)], CREAM_SH, lw=3)
p.save('leg_upper')

# ── 다리 아래쪽 + 구두(오른쪽을 향함). 위 가운데(18, 6)가 무릎 ──
p = Part(56, 96)
p.poly([(9, 4), (27, 4), (26, 70), (10, 70)], CREAM_SH, lw=3)
p.poly([(6, 64), (30, 64), (50, 82), (50, 92), (6, 92)], WINE, lw=3)
p.ell((22, 70, 34, 80), GOLD, lw=2)
p.save('leg_lower')

# ── 세검: 아래를 향해 그림. 손잡이 (15, 20)가 손에 붙는다 ──
p = Part(30, 230)
p.poly([(12, 2), (18, 2), (18, 30), (12, 30)], WINE_SH, lw=2)
p.ell((1, 22, 29, 42), GOLD, lw=3)
p.poly([(9, 36), (21, 36), (15, 226)], STEEL, lw=2.5)
p.line([(15, 44), (15, 190)], STEEL_SH, 2)
p.save('rapier')

print('wrote parts to', os.path.normpath(OUT))
