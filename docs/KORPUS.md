# Korpus Uji & Kalibrasi Bobot (PRD §10)

Korpus: `frontend/test/fixtures/corpus.json`. Uji: `frontend/test/domain/corpus_test.dart` (dijalankan bersama `flutter test`; gagal bila target §10.2 tidak tercapai). Semua sampel fiktif, tanpa malware atau nomor sungguhan.

| Kategori | Berbahaya | Normal | Cara dinilai |
|---|---|---|---|
| APK (laporan manifest tiruan) | 8 | 8 | Offline, tanpa VirusTotal |
| Link | 10 | 10 | Dengan sinyal server **simulasi** (yang akan dihasilkan DomainInspector, RDAP, Safe Browsing) |
| Teks | 15 | 15 | Offline penuh (kasus terburuk) |
| Screenshot | – | – | Diukur di HP (OCR), tidak di uji unit |

Sampel normal sengaja memuat kasus sulit: aplikasi SMS asli, pengelola sandi yang memakai Accessibility, Telegram, notifikasi OTP resmi bank, dan pesan transfer antar-keluarga.

## Hasil

| Metrik | Target | Sebelum kalibrasi | Sesudah (aturan `2026.12.06-bundled-6`) |
|---|---|---|---|
| Deteksi sampel berbahaya (≥ Waspada) | ≥ 90% | 87,9% | **97,0%** |
| Sampel berbahaya → Bahaya | ≥ 75% | 54,5% | **75,8%** |
| Positif palsu Bahaya | ≤ 5% | 6,1% | **0%** |
| Positif palsu ≥ Waspada | ≤ 15% | 9,1% | **9,1%** |

## Perubahan kalibrasi

- `APK_ACCESSIBILITY` 0,60 → 0,50; `APK_SMS_RECEIVE`/`READ` 0,45 → 0,30; `APK_SMS_SEND` 0,35 → 0,20. Tiga izin SMS adalah satu kemampuan; aplikasi SMS dan pengelola sandi asli sebelumnya jatuh ke Bahaya. Aplikasi jahat tetap Bahaya melalui kombinasi.
- `TXT_FILE_LURE` 0,25 → 0,35: bujukan membuka file kini minimal Waspada.
- Pola baru: OTP "yang masuk ke HP" dan "kirimkan kodenya"; desakan "cuma hari ini", "paling lambat"; sinyal baru `TXT_NEW_NUMBER` ("ini nomor baru aku").
- Kombinasi baru: `COMBO_FEE_CHANGE`, `COMBO_PRIZE_FEE`, `COMBO_NEW_NUMBER_MONEY`, `COMBO_IP_LOGIN`, `COMBO_APK_FROM_NEW_SITE`; `COMBO_PAY_REPORTED` kini juga berlaku untuk nomor terverifikasi.
- Analisis link lokal kini mengenali link langsung ke `.apk` dan halaman login di alamat IP tanpa server.

## Yang masih lolos (dicatat jujur)

- "DP dulu 50% ke rekening…" tanpa nomor yang pernah dilaporkan: Aman 28. Pesan jual-beli tidak bisa dibedakan dari transaksi wajar tanpa data laporan.
- Telegram dan aplikasi SMS asli: Waspada (izin luas, dipasang di luar Play Store).
