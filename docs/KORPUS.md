# Korpus Uji & Kalibrasi Bobot (PRD §10)

Korpus: `frontend/test/fixtures/corpus.json`. Uji: `frontend/test/domain/corpus_test.dart` (dijalankan bersama `flutter test`; gagal bila target §10.2 tidak tercapai). Semua sampel fiktif, tanpa malware atau nomor sungguhan.

| Kategori | Berbahaya | Normal | Cara dinilai |
|---|---|---|---|
| APK (laporan manifest tiruan) | 8 | 8 | Offline, tanpa VirusTotal |
| Link | 12 | 13 | Dengan sinyal server **simulasi** (yang akan dihasilkan DomainInspector, RDAP, Safe Browsing) |
| Teks | 15 | 15 | Offline penuh (kasus terburuk) |
| Screenshot | – | – | Diukur di HP (OCR), tidak di uji unit |

Sampel normal sengaja memuat kasus sulit: aplikasi SMS asli, pengelola sandi yang memakai Accessibility, Telegram, notifikasi OTP resmi bank, dan pesan transfer antar-keluarga.

## Hasil

| Metrik | Target | Sebelum kalibrasi | `bundled-6` | Sesudah (aturan `2026.12.06-bundled-7`) |
|---|---|---|---|---|
| Deteksi sampel berbahaya (≥ Waspada) | ≥ 90% | 87,9% | 97,0% | **97,1%** |
| Sampel berbahaya → Bahaya | ≥ 75% | 54,5% | 75,8% | **77,1%** |
| Positif palsu Bahaya | ≤ 5% | 6,1% | 0% | **0%** |
| Positif palsu ≥ Waspada | ≤ 15% | 9,1% | 9,1% | **8,3%** |

`bundled-7` menambah 5 sampel link (2 berbahaya, 3 normal) dari uji di HP: link pinjol ilegal sebelumnya hanya Aman 28. Dengan sampel itu saja, `bundled-6` turun ke 71,4% untuk Berbahaya → Bahaya.

## Perubahan kalibrasi

- `APK_ACCESSIBILITY` 0,60 → 0,50; `APK_SMS_RECEIVE`/`READ` 0,45 → 0,30; `APK_SMS_SEND` 0,35 → 0,20. Tiga izin SMS adalah satu kemampuan; aplikasi SMS dan pengelola sandi asli sebelumnya jatuh ke Bahaya. Aplikasi jahat tetap Bahaya melalui kombinasi.
- `TXT_FILE_LURE` 0,25 → 0,35: bujukan membuka file kini minimal Waspada.
- Pola baru: OTP "yang masuk ke HP" dan "kirimkan kodenya"; desakan "cuma hari ini", "paling lambat"; sinyal baru `TXT_NEW_NUMBER` ("ini nomor baru aku").
- Kombinasi baru: `COMBO_FEE_CHANGE`, `COMBO_PRIZE_FEE`, `COMBO_NEW_NUMBER_MONEY`, `COMBO_IP_LOGIN`, `COMBO_APK_FROM_NEW_SITE`; `COMBO_PAY_REPORTED` kini juga berlaku untuk nomor terverifikasi.
- Analisis link lokal kini mengenali link langsung ke `.apk` dan halaman login di alamat IP tanpa server.
- `bundled-7`: sinyal `LINK_LOAN_UNLICENSED` (0,25) untuk domain berkata pinjaman (`loan_domain_keywords`) yang bukan situs pinjol berizin di daftar OJK maupun situs resmi merek (mis. dana.id). Sendirian tetap Aman, agar situs seperti danamon.co.id tidak tertandai. Kombinasi `COMBO_LOAN_NEW_SITE` (0,6): domain itu + domain sangat baru atau akhiran berisiko → Bahaya. Nama pinjol tanpa link tetap Waspada (PRD F-07).

## Yang masih lolos (dicatat jujur)

- "DP dulu 50% ke rekening…" tanpa nomor yang pernah dilaporkan: Aman 28. Pesan jual-beli tidak bisa dibedakan dari transaksi wajar tanpa data laporan.
- Telegram dan aplikasi SMS asli: Waspada (izin luas, dipasang di luar Play Store).

## Diukur di HP (15 Des 2026)

HP Android arm64, build release, server lokal lewat `adb reverse`.

| Metrik (PRD §10.2) | Target | Hasil | Cara ukur |
|---|---|---|---|
| Ekstraksi entitas dari screenshot (OCR) | ≥ 85% | **17/17 (100%)**, 0 entitas salah tambah | 8 screenshot fiktif di `tools/corpus/images/`, kunci di `ground_truth.json`; dibandingkan dengan layar "Periksa hasil baca" |
| File APK dipilih → hasil tampil | ≤ 5 dtk | **±1,1 dtk** (APK asli 37 MB), ±0,3 dtk (APK tiruan 1 KB) | Rekaman layar, bingkai pertama hasil |

Sebelum perbaikan, OCR 14/17 (82%). Teks hasil OCR sudah benar; yang gagal adalah ekstraktor: link terpotong di tanda hubung saat pindah baris (`bca-tarif-` / `baru.click`) dan spasi setelah titik (`rupiahkilat. app/apk`). Keduanya kini disambung di `EntityExtractor.links`. Screenshot uji berupa render bersih: screenshot sungguhan (terkompresi, mode gelap, emoji) kemungkinan lebih rendah.

### Skenario demo wajib (PRD §10.3)

| # | Skenario | Hasil |
|---|---|---|
| 1 | APK undangan palsu | Bahaya 100, modus "APK berkedok undangan pernikahan", PDF bukti |
| 2 | Pesan berisi link phishing + rekening | Bahaya 85; link "Ditandai berbahaya oleh Google", rekening "Sudah dilaporkan banyak orang" |
| 3 | Screenshot iklan pinjol | 4 entitas terbaca, bisa dikoreksi; DanaKilat "Pinjol tidak terdaftar di OJK" |
| 4 | Rekening terverifikasi dilaporkan | Bahaya 85, ±2,5 dtk |
| 5 | Melapor → moderator meninjau | Laporan masuk antrean Filament, diterima moderator, status di HP "Diterima" |
| 6 | Mode Pendamping | Notifikasi FCM tiba di HP pendamping; peringatan tampil dengan modus. HP A disimulasikan lewat API akun Sri (hanya ada satu HP) |
| 7 | Mode offline | Bahaya 100 dengan **keyakinan sedang** |

Ditemukan saat uji: (a) di build release, ikon notifikasi terbuang oleh pemangkasan sumber daya sehingga push tidak pernah aktif; diperbaiki dengan `res/raw/keep.xml`. (b) Bobot di database server masih dari sebelum kalibrasi, sehingga HP yang online mengunduh aturan lama.

**Setelah mengubah `default_rules_pack.json`**, salin ke `backend/resources/rules/` lalu jalankan `php artisan db:seed --class=RulesSeeder` agar server menerbitkan versi baru dengan bobot yang sama.
