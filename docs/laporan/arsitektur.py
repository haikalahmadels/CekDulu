# Gambar 1 laporan: diagram arsitektur CekDulu (dirender PIL, 300 dpi). Argumen: id|en
import sys
from PIL import Image, ImageDraw, ImageFont
en = len(sys.argv) > 1 and sys.argv[1] == 'en'
S = 3  # skala untuk 300 dpi
W, H = 1000*S, 560*S
img = Image.new('RGB', (W, H), 'white'); d = ImageDraw.Draw(img)
F = lambda s, b=False: ImageFont.truetype('C:/Windows/Fonts/' + ('timesbd.ttf' if b else 'times.ttf'), s*S)
def box(x, y, w, h, title, lines, fill='#F2F2F2', dash=False):
    d.rectangle([x*S, y*S, (x+w)*S, (y+h)*S], fill=fill, outline='black', width=2*S if not dash else S)
    d.text(((x+w/2)*S, (y+8)*S), title, font=F(17, True), fill='black', anchor='ma')
    for i, l in enumerate(lines):
        d.text(((x+w/2)*S, (y+34+i*21)*S), l, font=F(15), fill='black', anchor='ma')
def arrow(x1, y1, x2, y2, label='', both=False):
    d.line([x1*S, y1*S, x2*S, y2*S], fill='black', width=2*S)
    import math
    def head(xa, ya, xb, yb):
        a = math.atan2(yb-ya, xb-xa)
        for s in (0.45, -0.45):
            d.line([xb*S, yb*S, (xb-12*math.cos(a+s))*S, (yb-12*math.sin(a+s))*S], fill='black', width=2*S)
    head(x1, y1, x2, y2)
    if both: head(x2, y2, x1, y1)
    if label: d.text(((x1+x2)/2*S, ((y1+y2)/2-22)*S), label, font=F(14), fill='black', anchor='ma')
t = (lambda i, e: e if en else i)
# perangkat
d.rectangle([20*S, 20*S, 470*S, 540*S], outline='black', width=S)
d.text((245*S, 28*S), t('Perangkat Android (Flutter)', 'Android device (Flutter)'), font=F(18, True), fill='black', anchor='ma')
box(40, 60, 410, 80, t('Penerimaan kiriman', 'Share intake'), [t('Bagikan dari WhatsApp: teks, gambar, APK', 'Share from WhatsApp: text, image, APK')])
box(40, 160, 195, 100, 'ApkInspector', [t('Kotlin, membaca izin', 'Kotlin, reads permissions'), t('tanpa instalasi', 'without installing')])
box(255, 160, 195, 100, 'ML Kit OCR', [t('teks dari screenshot', 'text from screenshots'), t('di perangkat', 'on-device')])
box(40, 280, 410, 100, 'RiskEngine (noisy-OR)', [t('sinyal lokal + sinyal server + kombinasi', 'local + server + combination signals'), t('paket aturan bawaan untuk offline', 'bundled rules pack for offline use')])
box(40, 400, 410, 120, t('Layar hasil', 'Result screen'), [t('Aman / Waspada / Bahaya, alasan, modus,', 'Safe / Caution / Danger, reasons, scam type,'), t('langkah disarankan, PDF bukti,', 'suggested steps, evidence PDF,'), t('riwayat lokal (Drift/SQLite)', 'local history (Drift/SQLite)')])
for x in (137, 352): arrow(x, 140, x, 160)
for x in (137, 352): arrow(x, 260, x, 280)
arrow(245, 380, 245, 400)
# server
d.rectangle([560*S, 20*S, 980*S, 540*S], outline='black', width=S)
d.text((770*S, 28*S), t('Server (Laravel + MySQL)', 'Server (Laravel + MySQL)'), font=F(18, True), fill='black', anchor='ma')
box(580, 60, 380, 120, t('API penyedia sinyal', 'Signal API'), [t('tautan, hash APK, nomor & rekening,', 'links, APK hashes, phone & account,'), t('laporan, paket aturan, Pendamping', 'reports, rules pack, guardian')])
box(580, 200, 380, 80, t('Dashboard admin (Filament)', 'Admin dashboard (Filament)'), [t('moderasi laporan, aturan, modus', 'report moderation, rules, scam types')])
box(580, 300, 380, 120, t('Layanan eksternal', 'External services'), ['Google Safe Browsing, VirusTotal,', 'RDAP, Firebase Cloud Messaging'], fill='white')
box(580, 440, 380, 80, 'MySQL', [t('blind index HMAC untuk identifier', 'HMAC blind index for identifiers')], fill='white')
arrow(470, 120, 560, 120, 'REST/JSON', both=True)
img.save(f'img/gambar1_arsitektur_{"en" if en else "id"}.png', dpi=(300, 300))
