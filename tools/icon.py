import os
import random
from PIL import Image, ImageDraw

S = 1024
RED = (179, 38, 30, 255)

img = Image.new('RGBA', (S, S), (0, 0, 0, 0))
d = ImageDraw.Draw(img, 'RGBA')
d.rounded_rectangle((0, 0, S - 1, S - 1), radius=220, fill=(92, 58, 30, 255))
d.rounded_rectangle((52, 52, S - 53, S - 53), radius=170, fill=(46, 27, 12, 255))

mask = Image.new('L', (S, S), 0)
ImageDraw.Draw(mask).rounded_rectangle(
    (78, 78, S - 79, S - 79), radius=150, fill=255)
cork = Image.new('RGBA', (S, S), (185, 139, 92, 255))
cd = ImageDraw.Draw(cork)
random.seed(7)
for _ in range(1800):
    x = random.randint(70, S - 70)
    y = random.randint(70, S - 70)
    r = random.randint(2, 7)
    c = random.choice([(150, 105, 62, 255), (208, 168, 120, 255),
                       (122, 82, 46, 255)])
    cd.ellipse((x - r, y - r, x + r, y + r), fill=c)
img.paste(cork, (0, 0), mask)


def curve(p0, p1, sag):
    mx = (p0[0] + p1[0]) / 2
    my = (p0[1] + p1[1]) / 2 + sag
    pts = []
    for i in range(41):
        t = i / 40
        x = (1 - t) ** 2 * p0[0] + 2 * (1 - t) * t * mx + t ** 2 * p1[0]
        y = (1 - t) ** 2 * p0[1] + 2 * (1 - t) * t * my + t ** 2 * p1[1]
        pts.append((x, y))
    return pts


def note(cx, cy, w, h, angle, color):
    pad = 60
    layer = Image.new('RGBA', (w + pad * 2, h + pad * 2), (0, 0, 0, 0))
    ld = ImageDraw.Draw(layer, 'RGBA')
    ld.rectangle((pad + 8, pad + 12, pad + w + 8, pad + h + 12),
                 fill=(0, 0, 0, 90))
    ld.rectangle((pad, pad, pad + w, pad + h), fill=color)
    ld.rectangle((pad + 36, pad + 70, pad + w - 36, pad + 86),
                 fill=(60, 44, 28, 255))
    ld.rectangle((pad + 36, pad + 112, pad + w - 100, pad + 128),
                 fill=(60, 44, 28, 200))
    layer = layer.rotate(angle, resample=Image.BICUBIC, expand=True)
    img.paste(layer, (cx - layer.width // 2, cy - layer.height // 2), layer)


def pin(x, y):
    d.ellipse((x - 30, y - 26, x + 42, y + 46), fill=(0, 0, 0, 90))
    d.ellipse((x - 36, y - 36, x + 36, y + 36), fill=RED)
    d.ellipse((x - 18, y - 24, x - 2, y - 8), fill=(232, 128, 118, 255))


a = (362, 300)
b = (684, 560)
d.line(curve(a, b, 120), fill=RED, width=16, joint='curve')
note(360, 420, 330, 250, 6, (244, 235, 208, 255))
note(680, 680, 330, 250, -5, (242, 212, 92, 255))
pin(*a)
pin(*b)

res = 'android/app/src/main/res'
sizes = {'mdpi': 48, 'hdpi': 72, 'xhdpi': 96, 'xxhdpi': 144, 'xxxhdpi': 192}
for name, px in sizes.items():
    folder = os.path.join(res, 'mipmap-' + name)
    os.makedirs(folder, exist_ok=True)
    img.resize((px, px), Image.LANCZOS).save(
        os.path.join(folder, 'ic_launcher.png'))

os.makedirs(os.path.join(res, 'drawable'), exist_ok=True)
xml = '''<vector xmlns:android="http://schemas.android.com/apk/res/android"
    android:width="24dp"
    android:height="24dp"
    android:viewportWidth="24"
    android:viewportHeight="24">
  <path
      android:fillColor="#FFFFFFFF"
      android:fillType="evenOdd"
      android:pathData="M3,3h18v18H3z M5.5,5.5v13h13v-13z" />
  <path
      android:fillColor="#FFFFFFFF"
      android:pathData="M8.5,10h7v5.5h-7z" />
  <path
      android:fillColor="#FFFFFFFF"
      android:pathData="M12,9.6m-1.5,0a1.5,1.5 0 1,0 3,0a1.5,1.5 0 1,0 -3,0" />
</vector>
'''
with open(os.path.join(res, 'drawable', 'ic_notif.xml'), 'w') as f:
    f.write(xml)
os.makedirs(os.path.join(res, 'drawable-nodpi'), exist_ok=True)
img.resize((192, 192), Image.LANCZOS).save(
    os.path.join(res, 'drawable-nodpi', 'ic_large.png'))
import subprocess
subprocess.run(['python3', 'tools/widget.py'], check=True)