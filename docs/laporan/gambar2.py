# Gambar 2 laporan: gabungkan tangkapan layar (a) hasil, (b) OCR, (c) dashboard. Sumber di img/ss_*.
from PIL import Image, ImageDraw, ImageFont
F = ImageFont.truetype('C:/Windows/Fonts/times.ttf', 44)
a, b, c = (Image.open(f'img/{n}').convert('RGB') for n in ('ss_hasil.png', 'ss_ocr.png', 'ss_admin.jpg'))
W, gap, lab = 1800, 40, 70
ph = 1150
a, b = (im.resize((im.width * ph // im.height, ph)) for im in (a, b))
c = c.resize((W, c.height * W // c.width))
H = ph + lab + gap + c.height + lab
out = Image.new('RGB', (W, H), 'white'); d = ImageDraw.Draw(out)
x0 = (W - a.width - b.width - 120) // 2
for im, x, t in ((a, x0, '(a)'), (b, x0 + a.width + 120, '(b)')):
    out.paste(im, (x, 0)); d.rectangle([x, 0, x + im.width - 1, ph - 1], outline='#999999', width=2)
    d.text((x + im.width // 2, ph + 12), t, font=F, fill='black', anchor='ma')
y = ph + lab + gap
out.paste(c, (0, y)); d.rectangle([0, y, W - 1, y + c.height - 1], outline='#999999', width=2)
d.text((W // 2, y + c.height + 12), '(c)', font=F, fill='black', anchor='ma')
out.save('img/gambar2_aplikasi.png', dpi=(300, 300))
print(out.size)
