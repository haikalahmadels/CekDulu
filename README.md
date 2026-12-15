# CekDulu

Aplikasi Android (Flutter) untuk memeriksa risiko penipuan pada file APK, link, pesan, nomor HP/rekening, dan screenshot sebelum pengguna bertindak. Backend Laravel + MySQL berjalan lokal.

Dokumen acuan: [`docs/PRD.md`](docs/PRD.md), [`docs/ARCHITECTURE.md`](docs/ARCHITECTURE.md), [`docs/ERD.md`](docs/ERD.md), [`docs/API.md`](docs/API.md), [`docs/DESIGN.md`](docs/DESIGN.md).

## Struktur

| Folder | Isi |
|---|---|
| `frontend/` | Aplikasi Flutter (Android) |
| `backend/` | Laravel API |
| `tools/corpus/` | Korpus uji: APK tiruan (hanya manifest) dan gambar iklan fiktif |
| `tools/fixtures/` | Kasus uji bersama PHP & Dart (normalisasi nomor) |
| `docs/database/` | Script SQL MySQL: `cekdulu_schema.sql` (29 tabel, tanpa data) dan `cekdulu.sql` (skema + data seeder) |

## Menjalankan secara lokal

Prasyarat: PHP 8.3+, Composer, MySQL 8 (Laragon), Flutter stable, JDK 17, Android SDK platform-tools (`adb`).

```bash
# Backend
cd backend
composer install
cp .env.example .env            # isi SAFE_BROWSING_API_KEY dan VIRUSTOTAL_API_KEY, atau biarkan CEKDULU_FAKE_EXTERNALS=true
php artisan key:generate
php artisan cekdulu:generate-hmac-key
php artisan migrate --seed
php artisan serve --host=127.0.0.1 --port=8000

# HP lewat USB (debug USB aktif)
adb reverse tcp:8000 tcp:8000

# Aplikasi
cd frontend
flutter run --dart-define=API_BASE_URL=http://127.0.0.1:8000/api/v1
```

Tes: `cd backend && ./vendor/bin/pest` · `cd frontend && flutter test`.

### Notifikasi pendamping (opsional, FCM)

Tanpa langkah ini aplikasi tetap jalan; pendamping melihat peringatan saat membuka tab Pendamping (polling).

1. Firebase console → proyek → aplikasi Android dengan package `id.cekdulu.app` → unduh `google-services.json` ke `frontend/android/app/`.
2. Project settings → Service accounts → *Generate new private key* → simpan sebagai `backend/storage/app/private/firebase-service-account.json`, lalu di `backend/.env`: `FCM_CREDENTIALS="<path absolut ke file itu>"`.

Kedua file diabaikan git; jangan dibagikan. Di HP dengan penghemat baterai agresif (mis. Transsion/Xiaomi), set baterai CekDulu ke "Tidak dibatasi" agar notifikasi tidak tertunda saat aplikasi di latar belakang.

Dashboard admin (Filament): `http://127.0.0.1:8000/admin`, masuk dengan akun admin atau moderator di bawah. Perubahan sinyal, modus, atau impor CSV pinjol menerbitkan versi aturan baru; aplikasi mengunduhnya saat dibuka.

## Akun demo (lokal)

Dibuat oleh `UserSeeder`; kata sandi = `DEMO_PASSWORD` di `.env`, atau nilai bawaan di `backend/database/seeders/UserSeeder.php`. Umur akun dimundurkan 3 hari agar bisa langsung melapor.

| Email | Peran |
|---|---|
| `demo@cekdulu.test` | Pengguna (skenario demo 5); pendamping di skenario 6 |
| `sri@cekdulu.test` | Pengguna yang didampingi (skenario demo 6) |
| `moderator@cekdulu.test` | Moderator (dashboard M5) |
| `admin@cekdulu.test` | Admin (dashboard M5) |

## Data demo (fiktif)

Dibuat oleh `DemoIdentifierSeeder` dari laporan akun-akun fiktif, lalu statusnya dihitung `RecomputeIdentifierStatus`. Semua nomor fiktif, hanya untuk demo lokal.

| Jenis | Nomor | Status |
|---|---|---|
| Rekening BCA | 999-000-1234 | Terverifikasi dilaporkan (7 pelapor) |
| Rekening BRI | 9999 0100 0123 456 | Dilaporkan 2 orang |
| Nomor HP | 0899-9000-1111 | Dilaporkan 1 orang |
| Nomor HP | 0899-9000-2222 | Sedang ditinjau ulang |
| DANA | 0899-9000-3333 | Disanggah & dibersihkan |

Link uji Safe Browsing resmi Google: `http://testsafebrowsing.appspot.com/s/phishing.html`.

APK tiruan untuk uji: `tools/corpus/apk/build.sh` (hasil di `tools/corpus/apk/out/`).

Daftar pinjol berizin: 94 penyelenggara dari [Direktori LPBBTI OJK Agustus 2026](https://www.ojk.go.id/id/kanal/iknb/data-dan-statistik/direktori/fintech/Pages/Direktori-LPBBTI-Agustus-2026.aspx) (data per 14 Agustus 2026), disimpan di `backend/database/data/ojk_lpbbti_2026-08-14.csv` dan paket aturan.
