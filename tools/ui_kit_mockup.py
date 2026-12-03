"""UI 부품 시안: 메뉴 화면에 부품을 붙여 본 그림 (docs/img/ui_kit_menu_mockup.jpg)

    python3 tools/ui_kit.py --all --out /tmp/kit_all          # 보류 중인 부품까지 모두 다듬은 폴더
    python3 tools/ui_kit_mockup.py /tmp/kit_all docs/img/ui_kit_menu_mockup.jpg
"""
import sys, json
from pathlib import Path
import numpy as np
from PIL import Image, ImageDraw, ImageFont, ImageOps
sys.path.insert(0, str(Path(__file__).resolve().parent))
import ui_kit as U
R = Path(__file__).resolve().parent.parent / 'game'
KIT = Path(sys.argv[1]); OUTP = sys.argv[2]
U.OUT = KIT
kit = json.loads((KIT / 'kit.json').read_text())
T = lambda s: ImageFont.truetype(str(R / 'fonts/NanumMyeongjoBold.ttf'), s)
G = lambda s: ImageFont.truetype(str(R / 'fonts/NexonLv1Gothic-Bold.otf'), s)
W, H = 1920, 1080
bg = np.zeros((H, W, 3), np.float32)
top, bot = np.array([34, 22, 28]), np.array([14, 10, 12])
for y in range(H):
    bg[y] = top + (bot - top) * (y / H)
img = Image.fromarray(bg.astype(np.uint8)).convert('RGBA')
fab = Image.open(R / 'ui/fabric_overlay.png').convert('RGBA').resize((W, H))
fa = np.array(fab).astype(np.float32); fa[..., 3] *= 0.22
img.alpha_composite(Image.fromarray(fa.astype(np.uint8)))
d = ImageDraw.Draw(img)
def put(name, x, y, w=None, h=None):
    p = U.draw_part(kit, name, w, h); img.alpha_composite(p, (int(x), int(y))); return p
def ctext(cx, y, s, f, col):
    w = d.textlength(s, font=f); d.text((cx - w / 2 + 2, y + 2), s, font=f, fill=(0, 0, 0, 150)); d.text((cx - w / 2, y), s, font=f, fill=col)
# 귀퉁이
c = Image.open(KIT / 'corner.png')
img.alpha_composite(c, (14, 14)); img.alpha_composite(ImageOps.mirror(c), (W - c.width - 14, 14))
img.alpha_composite(ImageOps.flip(c), (14, H - c.height - 14)); img.alpha_composite(ImageOps.flip(ImageOps.mirror(c)), (W - c.width - 14, H - c.height - 14))
# 제목판
tp = put('title_plate', (W - 760) / 2, 46, 760)
ctext(W / 2, 46 + tp.height / 2 - 22, '귀족  관리', T(38), (240, 224, 190))
# 메달 초상
faces = [('adel', '아델린', 486, 214, 118), ('karin', '카린', 512, 150, 132), ('elli', '엘리아나', 507, 200, 120), ('bella', '벨라', 550, 169, 118), ('lia', '리아', 517, 169, 118)]
md = Image.open(KIT / 'medallion.png'); ms = 210
md = md.resize((ms, int(md.height * ms / md.width)), Image.LANCZOS)
for i, (k, nm, fx, fy, fr) in enumerate(faces):
    x = 250 + i * 290; y = 210
    il = Image.open(R / f'illust/{k}.webp').convert('RGBA')
    r = fr * 1.25
    face = il.crop((fx - r, fy - r, fx + r, fy + r)).resize((150, 150), Image.LANCZOS)
    mask = Image.new('L', (150, 150), 0); ImageDraw.Draw(mask).ellipse((0, 0, 149, 149), fill=255)
    disc = Image.new('RGBA', (150, 150), (40, 16, 22, 255)); disc.alpha_composite(face)
    disc.putalpha(mask)
    img.alpha_composite(disc, (x + (ms - 150) // 2, y + (md.height - 150) // 2 + 4))
    img.alpha_composite(md, (x, y))
    ctext(x + ms / 2, y + md.height + 6, nm, T(30), (240, 224, 190) if i else (255, 236, 170))
# 큰 구분 장식
put('divider_floral', (W - 1100) / 2, 520, 1100)
# 버튼
labels = ['출전 편성', '귀족 도감', '장비', '교류', '돌아가기']
for i, s in enumerate(labels):
    name = 'button_hover' if i == 1 else 'button'
    y = 676 + i * 78
    p = put(name, 170, y, 560)
    ctext(170 + 280, y + p.height / 2 - 18, s, G(30), (255, 232, 170) if i == 1 else (238, 230, 220))
# 창 테두리 + 내용
px, py, pw, ph = 1010, 630, 760, 410
panel = Image.new('RGBA', (pw - 60, ph - 60), (14, 10, 12, 200)); img.alpha_composite(panel, (px + 30, py + 30))
put('panel_frame', px, py, pw, ph)
d.text((px + 120, py + 70), '아델린', font=T(40), fill=(240, 224, 190))
d.text((px + 280, py + 84), '하르트발 왕국 · 조종형', font=G(22), fill=(216, 192, 140))
put('divider_simple', px + 110, py + 128, pw - 220)
for j, (a, b) in enumerate([('체력', '100'), ('공격력', '100'), ('이동 속도', '600'), ('공격 속도', '100')]):
    yy = py + 172 + j * 38
    d.text((px + 140, yy), a, font=G(24), fill=(200, 190, 180)); d.text((px + 360, yy), b, font=G(24), fill=(244, 239, 230))
img.convert('RGB').save(OUTP, quality=88)
