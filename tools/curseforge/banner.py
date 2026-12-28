# The CurseForge page's banner (v0.61): the wolf, the name, what it does for you, its hourly prices.
# python3 tools/curseforge/banner.py <logo png> <out png>
import sys
from PIL import Image, ImageDraw, ImageFont
W, H, S = 1200, 300, 2
img = Image.new("RGB", (W * S, H * S))
d = ImageDraw.Draw(img)
for y in range(H * S):
    t = y / (H * S); d.line([(0, y), (W * S, y)], fill=(int(46 - 18 * t), int(34 - 14 * t), int(22 - 9 * t)))
d.rounded_rectangle([6 * S, 6 * S, (W - 6) * S, (H - 6) * S], radius=26 * S, outline=(201, 160, 82), width=4 * S)
F = "/usr/share/fonts/truetype/google-fonts/"
bold = lambda n: ImageFont.truetype(F + "Poppins-Bold.ttf", n * S)
reg = lambda n: ImageFont.truetype(F + "Poppins-Regular.ttf", n * S)
med = lambda n: ImageFont.truetype(F + "Poppins-Medium.ttf", n * S)
logo = Image.open(sys.argv[1]).convert("RGBA").resize((200 * S, 200 * S), Image.LANCZOS)
img.paste(logo, (40 * S, 50 * S), logo)
x = 272 * S
d.text((x, 34 * S), "WOLF  ·  FOR WOW FOREVER", font=med(22), fill=(201, 160, 82))
d.text((x, 64 * S), "Know what to buy, sell and craft.", font=bold(46), fill=(246, 236, 214))
d.text((x, 132 * S), "And see how often Wolf gets it right.", font=reg(28), fill=(214, 198, 170))
cx = x
for chip in ["Hourly auction house prices", "Works with Auctionator", "Free"]:
    w = d.textlength(chip, font=med(22)) + 36 * S
    d.rounded_rectangle([cx, 196 * S, cx + w, 246 * S], radius=14 * S, fill=(70, 156, 66) if chip == "Hourly auction house prices" else (62, 50, 34), outline=(150, 214, 120) if chip == "Hourly auction house prices" else (120, 96, 60), width=2 * S)
    d.text((cx + 18 * S, 205 * S), chip, font=med(22), fill=(255, 255, 255))
    cx += w + 14 * S
img.resize((W, H), Image.LANCZOS).save(sys.argv[2], optimize=True)
