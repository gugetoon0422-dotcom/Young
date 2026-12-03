#!/usr/bin/env python3
"""도감 배경에 얇게 깔 천 질감 그림을 만든다.
디렉터가 준 천 사진(assets/src/ui/fabric.webp)에서 주름과 올의 밝고 어두움만 뽑아,
밝은 곳은 흰색·어두운 곳은 검은색의 반투명 그림(1920×1080)으로 만든다. 어떤 색 위에 얹어도 질감만 더해진다.
출력: game/ui/fabric_overlay.png
"""
import os
import numpy as np
from PIL import Image, ImageFilter

R = os.path.join(os.path.dirname(__file__), '..')
W, H = 1920, 1080
src = Image.open(os.path.join(R, 'assets/src/ui/fabric.webp')).convert('L')
sc = max(W / src.width, H / src.height)
src = src.resize((round(src.width * sc), round(src.height * sc)), Image.LANCZOS)
x0, y0 = (src.width - W) // 2, (src.height - H) // 2
src = src.crop((x0, y0, x0 + W, y0 + H))
a = np.asarray(src, np.float32)
low = np.asarray(src.filter(ImageFilter.GaussianBlur(22)), np.float32)
fold = low / low.mean() - 1.0            # 큰 주름: 평균보다 밝으면 +, 어두우면 -
weave = (a - low) / 255.0                # 천의 올
d = np.clip(fold * 0.3 + weave * 1.6, -1.0, 1.0)   # 큰 주름은 약하게, 올은 또렷하게
out = np.zeros((H, W, 4), np.uint8)
out[..., :3] = np.where(d[..., None] > 0, 255, 0)
out[..., 3] = np.clip(np.abs(d) * 255, 0, 255).astype(np.uint8)
os.makedirs(os.path.join(R, 'game/ui'), exist_ok=True)
Image.fromarray(out, 'RGBA').save(os.path.join(R, 'game/ui/fabric_overlay.png'))
print('wrote game/ui/fabric_overlay.png')
