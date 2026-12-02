# API — CekDulu

> Spesifikasi REST API backend Laravel untuk aplikasi mobile CekDulu.

| Atribut | Nilai |
|---|---|
| Versi dokumen | 1.0 (Draft) |
| Tanggal | 2 Desember 2026 |
| Versi API | `v1` |
| Acuan | `PRD.md`, `ARCHITECTURE.md`, `ERD.md` v1.0 |

---

## Daftar Isi

1. [Konvensi Umum](#1-konvensi-umum)
2. [Autentikasi](#2-autentikasi)
3. [Format Respons & Error](#3-format-respons--error)
4. [Rate Limit](#4-rate-limit)
5. [Ringkasan Endpoint](#5-ringkasan-endpoint)
6. [Sistem](#6-sistem)
7. [Paket Aturan](#7-paket-aturan)
8. [Sinyal (Pemeriksaan)](#8-sinyal-pemeriksaan)
9. [Akun](#9-akun)
10. [Perangkat](#10-perangkat)
11. [Laporan](#11-laporan)
12. [Sanggahan](#12-sanggahan)
13. [Mode Pendamping](#13-mode-pendamping)
14. [Telemetri](#14-telemetri)
15. [Push Notification (FCM)](#15-push-notification-fcm)
16. [Lampiran: Normalisasi Identifier](#16-lampiran-normalisasi-identifier)

---

## 1. Konvensi Umum

| Hal | Ketentuan |
|---|---|
| Base URL (dev) | `http://127.0.0.1:8000/api/v1` (HP via `adb reverse`) · `http://10.0.2.2:8000/api/v1` (emulator) |
| Format | JSON (`Content-Type: application/json`), kecuali unggah berkas (`multipart/form-data`) |
| Penamaan field | `snake_case` |
| Waktu | ISO 8601 UTC, mis. `2026-12-02T08:15:30Z`; tanggal saja: `YYYY-MM-DD` |
| ID publik | `uuid` untuk laporan & sanggahan; ID numerik untuk sumber daya lain yang dilindungi otorisasi |
| Bahasa pesan | Bahasa Indonesia, siap ditampilkan ke pengguna |
| Paginasi | Berbasis halaman: `?page=1&per_page=20` (maks. `per_page` = 50) |

### Header Permintaan

| Header | Wajib | Keterangan |
|---|---|---|
| `Accept: application/json` | Ya | Memastikan error dikembalikan sebagai JSON |
| `Authorization: Bearer <token>` | Untuk endpoint 🔒 | Token Sanctum |
| `X-Device-Id: <uuid>` | Ya | UUID perangkat dari `app_settings.device_id`; dipakai untuk rate limit tamu dan manajemen token |
| `X-App-Version: 1.0.0` | Ya | Versi aplikasi |
| `If-None-Match: "<etag>"` | Opsional | Khusus `GET /rules/pack` |

### Legenda

- 🔓 Publik (tanpa token)
- 🔒 Wajib login (peran apa pun)

---

## 2. Autentikasi

- Aplikasi mobile memakai **Sanctum personal access token**.
- Token dibuat saat registrasi/login, berlaku **30 hari**, nama token = `X-Device-Id`.
- Login ulang dari perangkat yang sama **mencabut token lama** perangkat tersebut.
- Akun dengan `is_active = false` ditolak dengan `ACCOUNT_INACTIVE` (403) di semua endpoint 🔒.
- Respons `401 UNAUTHENTICATED` → aplikasi menghapus token lokal dan mengarahkan ke login.
- Dashboard admin (Filament) memakai **session web** di `/admin` dan **bukan** bagian dari API ini.

---

## 3. Format Respons & Error

### 3.1 Sukses

Objek tunggal:

```json
{
  "data": { "...": "..." }
}
```

Daftar berpaginasi:

```json
{
  "data": [ { "...": "..." } ],
  "meta": { "current_page": 1, "per_page": 20, "total": 42, "last_page": 3 }
}
```

### 3.2 Error

```json
{
  "error": {
    "code": "VALIDATION_FAILED",
    "message": "Data yang dikirim belum valid.",
    "details": {
      "fields": {
        "email": ["Email sudah terdaftar."]
      }
    }
  }
}
```

### 3.3 Kode Error

| HTTP | `code` | Arti |
|---|---|---|
| 400 | `BAD_REQUEST` | Permintaan tidak dapat diproses (format salah) |
| 401 | `UNAUTHENTICATED` | Token tidak ada/tidak valid/kedaluwarsa |
| 401 | `INVALID_CREDENTIALS` | Email atau kata sandi salah |
| 403 | `FORBIDDEN` | Tidak berhak atas sumber daya ini |
| 403 | `ACCOUNT_INACTIVE` | Akun dinonaktifkan admin |
| 403 | `ACCOUNT_TOO_NEW` | Akun berumur < 24 jam (khusus laporan) |
| 404 | `NOT_FOUND` | Sumber daya tidak ditemukan |
| 409 | `DUPLICATE_REPORT` | Sudah pernah melaporkan identifier ini |
| 409 | `DISPUTE_ALREADY_PENDING` | Sudah ada sanggahan yang sedang ditinjau untuk identifier ini |
| 409 | `ALREADY_LINKED` | Sudah terhubung sebagai pendamping |
| 409 | `GUARDIAN_LIMIT_REACHED` | Batas pendamping (3) atau orang didampingi (5) tercapai |
| 410 | `INVITE_INVALID_OR_EXPIRED` | Kode undangan salah atau kedaluwarsa |
| 413 | `PAYLOAD_TOO_LARGE` | Berkas/batch melebihi batas |
| 415 | `UNSUPPORTED_MEDIA` | Tipe berkas tidak didukung |
| 422 | `VALIDATION_FAILED` | Validasi field gagal (lihat `details.fields`) |
| 422 | `SELF_GUARDIAN_NOT_ALLOWED` | Tidak bisa menjadi pendamping diri sendiri |
| 429 | `RATE_LIMITED` | Terlalu banyak permintaan (`details.retry_after` dalam detik) |
| 429 | `DAILY_REPORT_LIMIT` | Batas 5 laporan per hari tercapai |
| 500 | `INTERNAL_ERROR` | Kesalahan server (tanpa detail internal) |
| 503 | `SERVICE_UNAVAILABLE` | Server sedang tidak dapat melayani |

> Kegagalan **layanan eksternal** (Safe Browsing, RDAP, VirusTotal) **tidak** menghasilkan error HTTP; endpoint sinyal tetap `200` dengan status sumber `failed` (lihat §8).

---

## 4. Rate Limit

| Limiter | Batas | Kunci | Endpoint |
|---|---|---|---|
| `signals` | 60/menit | user ID atau `X-Device-Id` + IP | `/signals/*` |
| `rules` | 30/menit | `X-Device-Id` + IP | `/rules/*` |
| `auth` | 5/menit | IP + email | `/auth/login`, `/auth/register`, `/auth/forgot-password`, `/auth/reset-password` |
| `reports` | 5/hari | user ID | `POST /reports` |
| `disputes` | 3/hari | user ID | `POST /disputes` |
| `guardian-invite` | 5/jam | user ID | `POST /guardian/invites` |
| `guardian-redeem` | 5/10 menit | user ID | `POST /guardian/invites/redeem` |
| `guardian-alert` | 30/jam | user ID | `POST /guardian/alerts` |
| `telemetry` | 120/jam | `X-Device-Id` + IP | `/telemetry/*` |
| `api` (default) | 120/menit | user ID atau IP | Lainnya |

Setiap respons menyertakan `X-RateLimit-Limit` dan `X-RateLimit-Remaining`; respons 429 menyertakan `Retry-After`.

---

## 5. Ringkasan Endpoint

| Metode | Path | Akses | Fungsi | PRD |
|---|---|---|---|---|
| GET | `/health` | 🔓 | Cek koneksi | M0 |
| GET | `/rules/version` | 🔓 | Versi paket aturan terbaru | §7.6 |
| GET | `/rules/pack` | 🔓 | Unduh paket aturan | §7.6 |
| POST | `/signals/batch` | 🔓 | Sinyal tautan, identifier, hash APK | F-03, F-04, F-05, F-08 |
| POST | `/auth/register` | 🔓 | Registrasi | F-12 |
| POST | `/auth/login` | 🔓 | Login | F-12 |
| POST | `/auth/logout` | 🔒 | Logout perangkat ini | F-12 |
| GET | `/auth/me` | 🔒 | Profil | F-12 |
| PATCH | `/auth/me` | 🔒 | Ubah profil | F-12 |
| PUT | `/auth/password` | 🔒 | Ganti kata sandi | F-12 |
| DELETE | `/auth/me` | 🔒 | Hapus akun & semua data | F-12 |
| POST | `/auth/forgot-password` | 🔓 | Minta token reset | F-12 |
| POST | `/auth/reset-password` | 🔓 | Reset kata sandi | F-12 |
| PUT | `/devices/fcm-token` | 🔒 | Daftarkan/ubah token FCM | F-14 |
| DELETE | `/devices/{device_id}` | 🔒 | Hapus token FCM perangkat | F-14 |
| POST | `/reports` | 🔒 | Buat laporan | F-13 |
| GET | `/reports/mine` | 🔒 | Laporan saya | F-13 |
| GET | `/reports/{uuid}` | 🔒 | Detail laporan saya | F-13 |
| DELETE | `/reports/{uuid}` | 🔒 | Tarik laporan | F-13 |
| POST | `/disputes` | 🔒 | Ajukan sanggahan | F-13 |
| GET | `/disputes/mine` | 🔒 | Sanggahan saya | F-13 |
| GET | `/disputes/{uuid}` | 🔒 | Detail sanggahan saya | F-13 |
| GET | `/guardian/overview` | 🔒 | Ringkasan pendampingan | F-14 |
| PATCH | `/guardian/settings` | 🔒 | Ambang & jeda | F-14 |
| POST | `/guardian/invites` | 🔒 | Buat kode undangan | F-14 |
| DELETE | `/guardian/invites/{id}` | 🔒 | Batalkan undangan | F-14 |
| POST | `/guardian/invites/redeem` | 🔒 | Tukar kode (calon pendamping) | F-14 |
| POST | `/guardian/links/{id}/approve` | 🔒 | Setujui pendamping | F-14 |
| POST | `/guardian/links/{id}/decline` | 🔒 | Tolak pendamping | F-14 |
| DELETE | `/guardian/links/{id}` | 🔒 | Putus pendampingan | F-14 |
| POST | `/guardian/alerts` | 🔒 | Kirim peringatan (dari yang didampingi) | F-14 |
| GET | `/guardian/alerts` | 🔒 | Daftar peringatan (pendamping) | F-14 |
| POST | `/guardian/alerts/{id}/read` | 🔒 | Tandai dibaca | F-14 |
| POST | `/telemetry/events` | 🔓 | Statistik anonim | F-17 |

**Total: 34 endpoint.**

---

## 6. Sistem

### `GET /health` 🔓

Memeriksa koneksi aplikasi ↔ backend (dipakai di layar pengaturan & saat debugging).

**200**
```json
{
  "data": {
    "status": "ok",
    "time": "2026-12-02T08:15:30Z",
    "rules_version": "2026.12.02-7",
    "fake_externals": false
  }
}
```

---

## 7. Paket Aturan

### `GET /rules/version` 🔓

Ringan; dipanggil setiap aplikasi dibuka (bila online).

**200**
```json
{
  "data": {
    "version": "2026.12.02-7",
    "checksum": "9f2c…e41a",
    "published_at": "2026-12-02T07:00:00Z"
  }
}
```

### `GET /rules/pack` 🔓

Mengembalikan paket aturan lengkap. Mendukung cache HTTP.

| Header permintaan | Keterangan |
|---|---|
| `If-None-Match: "9f2c…e41a"` | Checksum yang dimiliki perangkat |

**304 Not Modified** — paket tidak berubah (tanpa body).

**200** — header `ETag: "<checksum>"`; body adalah paket aturan (tidak dibungkus `data`, agar dapat disimpan apa adanya):

```json
{
  "version": "2026.12.02-7",
  "checksum": "9f2c…e41a",
  "thresholds": { "caution": 30, "danger": 70, "override_min": 85 },
  "signals": [
    {
      "code": "APK_SMS_RECEIVE",
      "category": "apk",
      "title": "Bisa membaca SMS masuk",
      "explanation": "Aplikasi ini bisa menangkap SMS masuk, termasuk kode OTP bank Anda.",
      "technical_note": "Meminta izin android.permission.RECEIVE_SMS",
      "weight": 0.45,
      "override": false,
      "modus": ["MOD_APK_UNDANGAN", "MOD_APK_KURIR", "MOD_APK_TAGIHAN"]
    }
  ],
  "combos": [
    {
      "code": "COMBO_OTP_STEALER",
      "weight": 0.85,
      "title": "Pola pencuri kode OTP",
      "explanation": "Aplikasi ini bisa membaca SMS sekaligus melihat layar atau notifikasi.",
      "all_of": [["APK_SMS_RECEIVE", "APK_SMS_READ"], ["APK_ACCESSIBILITY", "APK_NOTIF_LISTENER"]],
      "modus": ["MOD_APK_UNDANGAN", "MOD_APK_KURIR"]
    }
  ],
  "text_patterns": [
    { "signal": "TXT_OTP_REQUEST", "patterns": ["(kirim|sebut|bagikan)(kan)?\\s+(kode\\s+)?(otp|verifikasi)"] }
  ],
  "keyword_lists": {
    "lure_keywords": ["undangan", "resi", "paket", "tilang", "surat", "tagihan", "foto", "dokumen"],
    "risky_tlds": ["xyz", "top", "icu", "click"],
    "url_shorteners": ["bit.ly", "s.id", "tinyurl.com"],
    "free_hosting_domains": ["blogspot.com", "weebly.com"],
    "credential_path_keywords": ["login", "verifikasi", "update-data", "klaim"],
    "lending_context_keywords": ["pinjaman", "pinjol", "dana cair", "limit kredit"]
  },
  "lure_modus": { "undangan": "MOD_APK_UNDANGAN", "resi": "MOD_APK_KURIR", "tilang": "MOD_APK_TAGIHAN" },
  "brands": [
    {
      "name": "BCA",
      "category": "bank",
      "keywords": ["bca", "klikbca"],
      "official_domains": ["bca.co.id", "klikbca.com"],
      "official_packages": ["…"]
    }
  ],
  "institutions": [
    {
      "code": "014",
      "name": "PT Bank Central Asia Tbk",
      "short_name": "BCA",
      "type": "bank",
      "account_length": { "min": 10, "max": 10 },
      "ocr_keywords": ["bca", "bank central asia"]
    }
  ],
  "lenders": {
    "source_date": "2026-11-01",
    "items": [
      { "name": "…", "normalized": "…", "company_name": "…", "status": "berizin" }
    ]
  },
  "modus": [
    {
      "code": "MOD_APK_UNDANGAN",
      "title": "APK berkedok undangan pernikahan",
      "summary": "…",
      "characteristics": "…",
      "prevention": "…",
      "if_victim": "…",
      "example_message": "…",
      "icon": "mail"
    }
  ],
  "report_channels": [
    { "key": "cekrekening", "name": "CekRekening.id (Komdigi)", "url": "https://cekrekening.id", "applies_to": ["bank_account", "ewallet"] },
    { "key": "aduannomor", "name": "AduanNomor.id (Komdigi)", "url": "https://aduannomor.id", "applies_to": ["phone"] }
  ]
}
```

> Nilai `account_length`, `official_packages`, daftar pinjol, dan kanal pelaporan pada contoh hanya ilustrasi; nilai sebenarnya berasal dari seeder yang sudah diverifikasi.

Seluruh data referensi (modus, merek, lembaga keuangan, pinjol, kanal pelaporan) dikirim **dalam paket ini**, sehingga aplikasi tidak memerlukan endpoint referensi terpisah dan semuanya tersedia offline.

---

## 8. Sinyal (Pemeriksaan)

### `POST /signals/batch` 🔓

Satu permintaan untuk semua kebutuhan sinyal server dalam satu pemeriksaan (multi-entitas). **Server tidak menghitung skor** — hanya mengembalikan sinyal (lihat ARCHITECTURE ADR-002). Server juga **tidak menyimpan** permintaan ini dikaitkan dengan pengguna.

**Request**

```json
{
  "urls": [
    { "ref": "e1", "url": "https://bit.ly/promo-bca-2026" }
  ],
  "identifiers": [
    { "ref": "e2", "type": "bank_account", "value": "1234567890", "institution_code": "014" },
    { "ref": "e3", "type": "phone", "value": "0812-3456-7890" }
  ],
  "apk_hashes": [
    { "ref": "e4", "sha256": "3f7a…c9d2" }
  ]
}
```

| Field | Aturan validasi |
|---|---|
| `urls` | Opsional, maks. **10** item |
| `urls.*.ref` | Wajib, string ≤ 20, unik dalam permintaan |
| `urls.*.url` | Wajib, ≤ 2.048 karakter; skema `http`/`https` (bila tanpa skema, dianggap `http://`) |
| `identifiers` | Opsional, maks. **10** item |
| `identifiers.*.type` | Wajib: `phone`, `bank_account`, `ewallet` |
| `identifiers.*.value` | Wajib, ≤ 30 karakter; dinormalisasi server (§16) |
| `identifiers.*.institution_code` | Wajib untuk `bank_account` & `ewallet`; harus ada di `financial_institutions` |
| `apk_hashes` | Opsional, maks. **3** item |
| `apk_hashes.*.sha256` | Wajib, 64 karakter heksadesimal |
| (keseluruhan) | Minimal satu dari tiga array terisi |

**Perilaku**
- Setiap item diproses secara independen; kegagalan satu item tidak menggagalkan item lain.
- Batas waktu total di server: **10 detik**; item yang belum selesai dikembalikan dengan `status: "timeout"`.
- Hasil tautan di-cache 6 jam, hasil hash 24 jam (lihat `cached` pada respons).
- Nilai identifier **tidak dicatat di log**.

**200**

```json
{
  "data": {
    "results": [
      {
        "ref": "e1",
        "kind": "url",
        "status": "ok",
        "cached": false,
        "signals": [
          {
            "code": "LINK_SHORTENER",
            "confidence": 1.0,
            "evidence": { "shortener": "bit.ly" }
          },
          {
            "code": "LINK_BRAND_IMPERSONATION",
            "confidence": 0.9,
            "evidence": { "brand": "BCA", "domain": "bca-promo-hadiah.xyz" }
          },
          {
            "code": "LINK_DOMAIN_VERY_NEW",
            "confidence": 1.0,
            "evidence": { "registered_at": "2026-11-28", "age_days": 4 }
          },
          {
            "code": "LINK_RISKY_TLD",
            "confidence": 1.0,
            "evidence": { "tld": "xyz" }
          }
        ],
        "sources": { "fetch": "ok", "safe_browsing": "ok", "rdap": "ok", "domain_inspector": "ok" },
        "url_info": {
          "input_url": "https://bit.ly/promo-bca-2026",
          "final_url": "https://bca-promo-hadiah.xyz/klaim",
          "final_domain": "bca-promo-hadiah.xyz",
          "redirect_chain": [
            { "url": "https://bit.ly/promo-bca-2026", "status": 301 },
            { "url": "https://bca-promo-hadiah.xyz/klaim", "status": 200 }
          ],
          "is_https": true,
          "downloads_apk": false
        }
      },
      {
        "ref": "e2",
        "kind": "identifier",
        "status": "ok",
        "cached": false,
        "signals": [
          {
            "code": "ID_VERIFIED_REPORTED",
            "confidence": 1.0,
            "evidence": { "reporter_count": 7 }
          }
        ],
        "sources": { "local_reports": "ok" },
        "identifier_info": {
          "type": "bank_account",
          "institution": { "code": "014", "short_name": "BCA" },
          "masked": "123****890",
          "status": "verified",
          "reporter_count": 7,
          "top_modus": "MOD_JUAL_BELI",
          "last_reported_at": "2026-11-30T10:12:00Z",
          "external_checks": [
            { "name": "CekRekening.id", "url": "https://cekrekening.id" },
            { "name": "Kredibel", "url": "https://www.kredibel.com" }
          ]
        }
      },
      {
        "ref": "e3",
        "kind": "identifier",
        "status": "ok",
        "cached": false,
        "signals": [],
        "sources": { "local_reports": "ok" },
        "identifier_info": {
          "type": "phone",
          "institution": null,
          "masked": "0812****7890",
          "status": "none",
          "reporter_count": 0,
          "top_modus": null,
          "last_reported_at": null,
          "external_checks": [
            { "name": "AduanNomor.id", "url": "https://aduannomor.id" }
          ]
        }
      },
      {
        "ref": "e4",
        "kind": "apk_hash",
        "status": "ok",
        "cached": true,
        "signals": [],
        "sources": { "virustotal": "not_found" },
        "hash_info": {
          "found": false,
          "malicious_count": null,
          "suspicious_count": null
        }
      }
    ]
  }
}
```

**Nilai `status` per item**

| Nilai | Arti | Dampak di RiskEngine |
|---|---|---|
| `ok` | Semua sumber berhasil | Keyakinan dapat Tinggi |
| `partial` | Sebagian sumber gagal | Keyakinan maks. Sedang |
| `failed` | Semua sumber gagal | Hanya sinyal lokal |
| `timeout` | Melebihi batas waktu | Hanya sinyal lokal |
| `invalid` | Nilai tidak valid setelah normalisasi (mis. URL ke IP privat) | Item ditandai; untuk URL ke IP privat dikirim sinyal `LINK_IP_HOST` |

**Nilai `sources.*`**: `ok`, `failed`, `not_found` (sumber berjalan tetapi data tidak ada), `skipped` (tidak relevan atau `CEKDULU_FAKE_EXTERNALS`).

**Kode sinyal yang dapat dikembalikan server**

| Jenis | Kode |
|---|---|
| URL | `LINK_SAFEBROWSING`, `LINK_TYPOSQUAT`, `LINK_BRAND_IMPERSONATION`, `LINK_APK_DOWNLOAD`, `LINK_HOMOGRAPH`, `LINK_DOMAIN_VERY_NEW`, `LINK_DOMAIN_NEW`, `LINK_IP_HOST`, `LINK_FREE_HOSTING_BRAND`, `LINK_RISKY_TLD`, `LINK_SHORTENER`, `LINK_LONG_REDIRECT`, `LINK_NO_HTTPS`, `LINK_CREDENTIAL_PATH`, `LINK_UNREACHABLE`, `INFO_OFFICIAL_DOMAIN` |
| Identifier | `ID_VERIFIED_REPORTED`, `ID_REPORTED_2`, `ID_REPORTED_1`, `ID_UNDER_REVIEW`, `PHONE_FOREIGN` |
| Hash APK | `APK_VT_MALICIOUS`, `APK_VT_FLAGGED` |

> Beberapa sinyal URL (`LINK_SHORTENER`, `LINK_RISKY_TLD`, `LINK_IP_HOST`, `LINK_HOMOGRAPH`, `LINK_CREDENTIAL_PATH`) juga dideteksi **lokal** di perangkat untuk mode offline. Jika sinyal dengan kode sama datang dari lokal dan server, RiskEngine memakai **satu** saja (keyakinan tertinggi) agar tidak dihitung ganda.

**Error:** `422 VALIDATION_FAILED`, `413 PAYLOAD_TOO_LARGE` (melebihi jumlah item), `429 RATE_LIMITED`.

---

## 9. Akun

### Objek `User`

```json
{
  "id": 15,
  "name": "Sri Wahyuni",
  "email": "sri@example.com",
  "contact_phone": "+6281234567890",
  "role": "user",
  "created_at": "2026-11-20T03:00:00Z",
  "can_report": true,
  "can_report_at": null,
  "guardian": {
    "alert_threshold": "danger",
    "paused_until": null
  }
}
```

- `contact_phone`: opsional; hanya ditampilkan ke **pendamping aktif** untuk tombol Telepon/WhatsApp.
- `can_report` = `false` bila akun berumur < 24 jam; `can_report_at` berisi waktu mulai boleh melapor.

### `POST /auth/register` 🔓

**Request**
```json
{
  "name": "Sri Wahyuni",
  "email": "sri@example.com",
  "password": "rahasia123",
  "password_confirmation": "rahasia123",
  "contact_phone": "081234567890"
}
```

| Field | Validasi |
|---|---|
| `name` | Wajib, 2–100 karakter |
| `email` | Wajib, format email, unik |
| `password` | Wajib, min. 8 karakter, mengandung huruf & angka, `confirmed` |
| `contact_phone` | Opsional, nomor HP valid (dinormalisasi ke E.164) |

**201**
```json
{
  "data": {
    "token": "15|aBcD…",
    "token_expires_at": "2027-01-01T08:15:30Z",
    "user": { "…": "objek User" }
  }
}
```

### `POST /auth/login` 🔓

**Request**
```json
{ "email": "sri@example.com", "password": "rahasia123" }
```

**200** — sama seperti registrasi.
**Error:** `401 INVALID_CREDENTIALS`, `403 ACCOUNT_INACTIVE`, `429 RATE_LIMITED`.

### `POST /auth/logout` 🔒

Mencabut token saat ini dan menghapus token FCM perangkat (`X-Device-Id`).
**204 No Content**

### `GET /auth/me` 🔒

**200** — `{ "data": User }`

### `PATCH /auth/me` 🔒

**Request** (semua opsional)
```json
{ "name": "Sri W.", "contact_phone": "081234567890" }
```
Kirim `"contact_phone": null` untuk menghapus nomor.
**200** — `{ "data": User }`

### `PUT /auth/password` 🔒

**Request**
```json
{
  "current_password": "rahasia123",
  "password": "baru45678",
  "password_confirmation": "baru45678"
}
```
**204** — seluruh token **lain** milik pengguna dicabut.
**Error:** `422 VALIDATION_FAILED` (`current_password` salah).

### `DELETE /auth/me` 🔒

Menghapus akun dan seluruh data terkait (ERD §6.1).

**Request**
```json
{ "password": "rahasia123", "confirmation": "HAPUS" }
```
**204 No Content**

### `POST /auth/forgot-password` 🔓

**Request** — `{ "email": "sri@example.com" }`
**202** — selalu sukses (tidak membocorkan apakah email terdaftar).
```json
{ "data": { "message": "Jika email terdaftar, tautan reset telah dikirim." } }
```
> Lingkungan lokal: email dikirim ke log/Mailpit; berisi token reset.

### `POST /auth/reset-password` 🔓

**Request**
```json
{
  "email": "sri@example.com",
  "token": "…",
  "password": "baru45678",
  "password_confirmation": "baru45678"
}
```
**204** — seluruh token pengguna dicabut.
**Error:** `422 VALIDATION_FAILED` (token tidak valid/kedaluwarsa).

---

## 10. Perangkat

### `PUT /devices/fcm-token` 🔒

Dipanggil setelah login dan setiap kali FCM memberikan token baru (`onTokenRefresh`).

**Request**
```json
{ "device_id": "6a1f…-uuid", "fcm_token": "fGx…:APA91b…" }
```

| Field | Validasi |
|---|---|
| `device_id` | Wajib, UUID, harus sama dengan `X-Device-Id` |
| `fcm_token` | Wajib, ≤ 512 karakter |

**204** — upsert berdasarkan `(user_id, device_id)`; bila token yang sama terdaftar pada pengguna lain, baris lama dihapus.

### `DELETE /devices/{device_id}` 🔒

**204** — menghapus token FCM perangkat milik pengguna.

---

## 11. Laporan

### Objek `Report`

```json
{
  "uuid": "4b1d…",
  "identifier": {
    "type": "bank_account",
    "institution": { "code": "014", "short_name": "BCA" },
    "masked": "123****890",
    "status": "reported"
  },
  "modus": { "code": "MOD_JUAL_BELI", "title": "Penipuan jual-beli online" },
  "chronology": "Saya transfer DP untuk HP bekas, penjual langsung memblokir.",
  "incident_date": "2026-11-29",
  "status": "pending",
  "status_label": "Menunggu peninjauan",
  "evidence_count": 2,
  "created_at": "2026-12-01T11:00:00Z",
  "reviewed_at": null
}
```

`status_label` ditentukan server:

| `status` laporan | `identifier.status` | `status_label` |
|---|---|---|
| `pending` | selain `verified` | Menunggu peninjauan |
| `pending`/`accepted` | `verified` | Terverifikasi |
| `accepted` | selain `verified` | Diterima |
| `rejected` | apa pun | Ditolak |
| `archived` | `cleared` | Diarsipkan (nomor telah disanggah) |

> Catatan internal moderator (`review_note`) **tidak** dikirim ke pelapor.

### `POST /reports` 🔒

`Content-Type: multipart/form-data`

| Field | Tipe | Validasi |
|---|---|---|
| `identifier_type` | string | Wajib: `phone`, `bank_account`, `ewallet` |
| `identifier_value` | string | Wajib, ≤ 30, valid setelah normalisasi |
| `institution_code` | string | Wajib untuk `bank_account`/`ewallet` |
| `modus_code` | string | Wajib, kode modus yang ada |
| `chronology` | string | Wajib, 20–2.000 karakter |
| `incident_date` | date | Opsional, ≤ hari ini |
| `evidence_consent` | boolean | Wajib `true` bila `evidence[]` dikirim |
| `evidence[]` | file | Opsional, maks. 3 berkas; `jpg`/`png`/`webp`; ≤ 5 MB per berkas |

**Pemeriksaan bisnis (urutan):**
1. Akun aktif → `403 ACCOUNT_INACTIVE`
2. Umur akun ≥ 24 jam → `403 ACCOUNT_TOO_NEW`
3. Belum mencapai 5 laporan hari ini → `429 DAILY_REPORT_LIMIT`
4. Belum pernah melaporkan identifier ini → `409 DUPLICATE_REPORT`

**Efek samping:** identifier dibuat bila belum ada; `RecomputeIdentifierStatusJob` dijalankan; EXIF bukti dibuang.

**201** — `{ "data": Report }`

### `GET /reports/mine` 🔒

Query: `status` (opsional), `page`, `per_page`.
**200** — daftar `Report` berpaginasi, terbaru lebih dulu.

### `GET /reports/{uuid}` 🔒

Hanya pemilik laporan. **200** — `{ "data": Report }`. **Error:** `404 NOT_FOUND` (juga untuk laporan milik orang lain, agar tidak membocorkan keberadaan).

### `DELETE /reports/{uuid}` 🔒

Menarik laporan (hanya status `pending`). Bukti dihapus; status identifier dihitung ulang.
**204**. **Error:** `422 VALIDATION_FAILED` bila laporan sudah ditinjau ("Laporan yang sudah ditinjau tidak dapat ditarik.").

---

## 12. Sanggahan

### Objek `Dispute`

```json
{
  "uuid": "8c2e…",
  "identifier": {
    "type": "phone",
    "institution": null,
    "masked": "0812****7890",
    "status": "under_review"
  },
  "reason": "Nomor ini milik saya sejak 2019 dan tidak pernah dipakai untuk berjualan.",
  "status": "pending",
  "status_label": "Sedang ditinjau",
  "evidence_count": 1,
  "created_at": "2026-12-02T01:00:00Z",
  "reviewed_at": null
}
```

### `POST /disputes` 🔒

`Content-Type: multipart/form-data`

| Field | Tipe | Validasi |
|---|---|---|
| `identifier_type` | string | Wajib |
| `identifier_value` | string | Wajib |
| `institution_code` | string | Wajib untuk `bank_account`/`ewallet` |
| `reason` | string | Wajib, 20–2.000 karakter |
| `contact_note` | string | Opsional, ≤ 255 |
| `evidence_consent` | boolean | Wajib `true` bila `evidence[]` dikirim |
| `evidence[]` | file | Opsional, maks. 3; `jpg`/`png`/`webp`; ≤ 5 MB |

**Aturan:**
- Identifier harus sudah ada dengan status `reported` atau `verified` → bila tidak, `404 NOT_FOUND` ("Nomor ini belum pernah dilaporkan").
- Hanya satu sanggahan `pending` per identifier → `409 DISPUTE_ALREADY_PENDING`.
- Efek: status identifier → `under_review` (melalui `RecomputeIdentifierStatus`).

**201** — `{ "data": Dispute }`

### `GET /disputes/mine` 🔒 · `GET /disputes/{uuid}` 🔒

Sama polanya dengan laporan.

---

## 13. Mode Pendamping

Istilah: **protected** = pengguna yang didampingi; **guardian** = pendamping.

### Objek `GuardianLink`

```json
{
  "id": 31,
  "status": "active",
  "role": "guardian",
  "counterpart": {
    "id": 15,
    "name": "Sri Wahyuni",
    "contact_phone": "+6281234567890"
  },
  "approved_at": "2026-12-02T02:00:00Z",
  "created_at": "2026-12-02T01:58:00Z"
}
```

- `role`: peran **pemanggil** pada tautan ini (`guardian` atau `protected`).
- `counterpart.contact_phone` hanya diisi bila pemanggil adalah **guardian** dan tautan **active**.

### `GET /guardian/overview` 🔒

Dipakai layar Mode Pendamping dan sebagai **polling** cadangan.

**200**
```json
{
  "data": {
    "as_protected": {
      "alert_threshold": "danger",
      "paused_until": null,
      "active_invite": {
        "id": 12,
        "expires_at": "2026-12-02T08:25:30Z"
      },
      "links": [ { "…": "GuardianLink (role: protected)" } ],
      "pending_approvals": [ { "…": "GuardianLink berstatus pending_approval" } ]
    },
    "as_guardian": {
      "links": [ { "…": "GuardianLink (role: guardian)" } ],
      "unread_alert_count": 2
    },
    "limits": { "max_guardians": 3, "max_protected": 5 }
  }
}
```

> `active_invite` tidak memuat kode (kode hanya ditampilkan sekali saat dibuat).

### `PATCH /guardian/settings` 🔒

**Request** (semua opsional)
```json
{ "alert_threshold": "caution", "paused_until": "2026-12-03T00:00:00Z" }
```
- `alert_threshold`: `danger` | `caution`
- `paused_until`: waktu di masa depan (maks. 7 hari) atau `null` untuk melanjutkan.

**200** — `{ "data": { "alert_threshold": "caution", "paused_until": "…" } }`

### `POST /guardian/invites` 🔒

Dibuat oleh **protected**. Undangan aktif sebelumnya otomatis dibatalkan.

**201**
```json
{
  "data": {
    "id": 12,
    "code": "483920",
    "qr_payload": "cekdulu://guardian/join?t=1c9e…-uuid",
    "expires_at": "2026-12-02T08:25:30Z"
  }
}
```
**Error:** `409 GUARDIAN_LIMIT_REACHED` (sudah 3 pendamping aktif), `429 RATE_LIMITED`.

### `DELETE /guardian/invites/{id}` 🔒

Hanya pembuat. **204**

### `POST /guardian/invites/redeem` 🔒

Dipanggil oleh **calon guardian**. Isi salah satu field.

**Request**
```json
{ "code": "483920" }
```
atau
```json
{ "qr_token": "1c9e…-uuid" }
```

**201** — tautan dibuat dengan status `pending_approval`; protected menerima push `guardian_link_request`.
```json
{ "data": { "…": "GuardianLink (role: guardian, status: pending_approval)" } }
```

**Error:** `410 INVITE_INVALID_OR_EXPIRED`, `422 SELF_GUARDIAN_NOT_ALLOWED`, `409 ALREADY_LINKED`, `409 GUARDIAN_LIMIT_REACHED`, `429 RATE_LIMITED`.

### `POST /guardian/links/{id}/approve` 🔒

Hanya **protected** pada tautan tersebut; status harus `pending_approval`.
**200** — `{ "data": GuardianLink }` (status `active`); guardian menerima push `guardian_link_approved`.

### `POST /guardian/links/{id}/decline` 🔒

Hanya **protected**; status harus `pending_approval`. **204** (tautan → `revoked`).

### `DELETE /guardian/links/{id}` 🔒

Dapat dilakukan **kedua pihak** untuk tautan `active`. **204** (tautan → `revoked`, `revoked_by` = pemanggil); pihak lain menerima push `guardian_link_revoked`.

### `POST /guardian/alerts` 🔒

Dikirim oleh perangkat **protected** setelah pemeriksaan yang memenuhi ambang. Juga dikirim ulang dari `outbox` saat online.

**Request**
```json
{
  "client_event_id": "a7d3…-uuid",
  "scan_type": "apk",
  "level": "danger",
  "modus_codes": ["MOD_APK_UNDANGAN"],
  "occurred_at": "2026-12-02T08:10:00Z"
}
```

| Field | Validasi |
|---|---|
| `client_event_id` | Wajib, UUID |
| `scan_type` | Wajib: `apk`, `link`, `identifier`, `text`, `image` |
| `level` | Wajib: `caution`, `danger` |
| `modus_codes` | Array, maks. 2, kode modus yang ada |
| `occurred_at` | Wajib, ≤ sekarang, ≥ sekarang − 24 jam |

> Payload **dilarang** berisi isi pesan, nomor, tautan, atau nama berkas — validasi menolak field tambahan.

**Logika server:**
1. `client_event_id` sudah ada → **200** dengan data lama (idempoten).
2. Pengguna sedang dijeda (`paused_until` > sekarang) → **202** `{"data": {"dispatched": false, "reason": "paused"}}`.
3. Level di bawah ambang pengguna → **202** `{"dispatched": false, "reason": "below_threshold"}`.
4. Tidak ada pendamping aktif → **202** `{"dispatched": false, "reason": "no_guardians"}`.
5. Selain itu: simpan alert + recipients, jalankan `SendGuardianAlertPush` → **202**:

```json
{ "data": { "id": 88, "dispatched": true, "recipient_count": 2 } }
```

### `GET /guardian/alerts` 🔒

Untuk **guardian**. Query: `unread_only` (bool), `protected_user_id` (opsional), `page`, `per_page`.

**200**
```json
{
  "data": [
    {
      "id": 88,
      "protected_user": { "id": 15, "name": "Sri Wahyuni", "contact_phone": "+6281234567890" },
      "scan_type": "apk",
      "level": "danger",
      "modus": [ { "code": "MOD_APK_UNDANGAN", "title": "APK berkedok undangan pernikahan" } ],
      "message": "Ibu Sri Wahyuni baru saja memeriksa file APK dengan risiko BAHAYA.",
      "occurred_at": "2026-12-02T08:10:00Z",
      "read_at": null
    }
  ],
  "meta": { "current_page": 1, "per_page": 20, "total": 1, "last_page": 1 }
}
```

Hanya peringatan dari tautan yang **masih aktif** yang ditampilkan.

### `POST /guardian/alerts/{id}/read` 🔒

Hanya penerima. **204**

---

## 14. Telemetri

### `POST /telemetry/events` 🔓

Statistik anonim untuk dasbor admin. Dikirim berkala dari `outbox` (tidak setiap pemeriksaan), dan **tidak dikirim** bila pengguna menonaktifkannya (PRD F-17).

**Request**
```json
{
  "events": [
    {
      "day": "2026-12-02",
      "scan_type": "apk",
      "level": "danger",
      "confidence": "medium",
      "offline": true,
      "modus_codes": ["MOD_APK_UNDANGAN"]
    }
  ]
}
```

| Field | Validasi |
|---|---|
| `events` | Wajib, 1–50 item |
| `events.*.day` | Tanggal, dalam rentang 7 hari terakhir |
| `events.*.scan_type` | `apk`, `link`, `identifier`, `text`, `image` |
| `events.*.level` | `safe`, `caution`, `danger` |
| `events.*.confidence` | `low`, `medium`, `high` |
| `events.*.offline` | boolean |
| `events.*.modus_codes` | Array, maks. 2 |

Tidak ada token, nilai identifier, URL, atau ID perangkat dalam payload. Server langsung menambah hitungan di `telemetry_daily` dan `telemetry_modus_daily` (*upsert*).

**202** — `{ "data": { "accepted": 1 } }`

---

## 15. Push Notification (FCM)

Server mengirim **data message** (bukan hanya notification message) agar aplikasi dapat mengatur navigasi saat notifikasi diketuk. Teks notifikasi ditampilkan melalui `flutter_local_notifications`.

| `type` | Penerima | Data tambahan | Navigasi saat diketuk |
|---|---|---|---|
| `guardian_alert` | Guardian | `alert_id`, `protected_name`, `level`, `scan_type` | `/guardian/alerts` |
| `guardian_link_request` | Protected | `link_id`, `guardian_name` | `/guardian` (konfirmasi) |
| `guardian_link_approved` | Guardian | `link_id`, `protected_name` | `/guardian` |
| `guardian_link_revoked` | Pihak lain | `link_id`, `by_name` | `/guardian` |

**Contoh payload**
```json
{
  "message": {
    "token": "fGx…:APA91b…",
    "android": { "priority": "high" },
    "data": {
      "type": "guardian_alert",
      "alert_id": "88",
      "protected_name": "Sri Wahyuni",
      "level": "danger",
      "scan_type": "apk",
      "title": "Peringatan dari CekDulu",
      "body": "Ibu Sri Wahyuni menemukan file APK berisiko BAHAYA. Segera hubungi beliau."
    }
  }
}
```

- Token yang ditolak FCM (tidak terdaftar) dihapus dari `device_tokens`.
- Kegagalan pengiriman dicatat di `guardian_alert_recipients.push_status`; pendamping tetap melihat peringatan melalui `GET /guardian/alerts` (polling).

---

## 16. Lampiran: Normalisasi Identifier

Normalisasi dilakukan **identik** di perangkat (Dart) dan server (PHP); diuji dengan kasus uji yang sama.

| Tipe | Input contoh | Hasil normalisasi | Aturan |
|---|---|---|---|
| `phone` | `0812-3456-7890`, `62 812 3456 7890`, `+6281234567890` | `+6281234567890` | Buang spasi/tanda baca; `0…` → `+62…`; `62…` → `+62…`; hasil 10–15 digit setelah `+` |
| `phone` (luar negeri) | `+1 415 555 0100` | `+14155550100` | Diterima; menghasilkan sinyal `PHONE_FOREIGN` |
| `bank_account` | `123-456-7890` (BCA) | `014:1234567890` | Hanya digit; panjang harus sesuai `account_length` lembaga |
| `ewallet` | `0812 3456 7890` (DANA) | `EW_DANA:+6281234567890` | Dinormalisasi seperti `phone`, diberi awalan kode lembaga |

**Blind index:** `HMAC-SHA256(IDENTIFIER_HMAC_KEY, "<type>:<hasil_normalisasi>")`.

**Penyamaran (`masked`):**

| Tipe | Aturan | Contoh |
|---|---|---|
| `phone` / `ewallet` | Tampilkan format lokal; 4 digit awal & 4 digit akhir | `0812****7890` |
| `bank_account` | 3 digit awal & 3 digit akhir | `123****890` |
