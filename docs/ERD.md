# ERD — CekDulu

> Rancangan basis data server (MySQL) dan basis data lokal perangkat (Drift/SQLite).

| Atribut | Nilai |
|---|---|
| Versi dokumen | 1.0 (Draft) |
| Tanggal | 2 Desember 2026 |
| Acuan | `PRD.md` v1.0, `ARCHITECTURE.md` v1.0 |
| DBMS server | MySQL 8.x, InnoDB, `utf8mb4` / `utf8mb4_unicode_ci` |
| DB lokal | Drift (SQLite) di perangkat Android |

---

## Daftar Isi

1. [Konvensi](#1-konvensi)
2. [Diagram ERD Server](#2-diagram-erd-server)
3. [Kelompok Tabel](#3-kelompok-tabel)
4. [Spesifikasi Tabel Server](#4-spesifikasi-tabel-server)
5. [Enum (PHP Backed Enum)](#5-enum-php-backed-enum)
6. [Aturan Integritas & Siklus Hidup Data](#6-aturan-integritas--siklus-hidup-data)
7. [Basis Data Lokal (Drift)](#7-basis-data-lokal-drift)
8. [Urutan Migrasi & Seeder](#8-urutan-migrasi--seeder)

---

## 1. Konvensi

| Hal | Konvensi |
|---|---|
| Nama tabel | `snake_case`, jamak (`reports`, `licensed_lenders`) |
| Primary key | `id BIGINT UNSIGNED AUTO_INCREMENT` (`$table->id()`) |
| Foreign key | `<entitas>_id`, selalu dengan constraint & aksi `ON DELETE` eksplisit |
| Waktu | `created_at`, `updated_at` (`TIMESTAMP`, zona UTC; ditampilkan WIB di klien) |
| Kolom status | `VARCHAR` + **PHP backed enum** — **bukan** tipe `ENUM` MySQL, agar menambah nilai baru tidak memerlukan `ALTER TABLE` |
| Boolean | `TINYINT(1)` (`$table->boolean()`) |
| Bobot/desimal | `DECIMAL(4,3)` (rentang 0.000–1.000, presisi pasti) |
| Data fleksibel | `JSON` hanya untuk data yang tidak di-query per elemen (bukti teknis, rantai redirect) |
| Hash | `CHAR(64)` heksadesimal (SHA-256 / HMAC-SHA256) |
| Data sensitif | Kolom `*_encrypted` (`TEXT`, cast `encrypted`), tidak pernah diindeks |
| Penghapusan | **Hard delete** (sesuai hak hapus data pengguna); riwayat tindakan tersimpan di `audit_logs` |

Notasi tipe pada dokumen ini memakai tipe MySQL; padanan *Schema Builder* Laravel disebutkan bila tidak jelas.

---

## 2. Diagram ERD Server

### 2.1 Pengguna, Laporan & Sanggahan

```mermaid
erDiagram
    users ||--o{ personal_access_tokens : "memiliki"
    users ||--o{ device_tokens : "mendaftarkan"
    users ||--o{ reports : "membuat"
    users ||--o{ disputes : "mengajukan"
    users ||--o{ audit_logs : "melakukan"

    financial_institutions ||--o{ identifiers : "menerbitkan"
    identifiers ||--o{ reports : "dilaporkan dalam"
    identifiers ||--o{ disputes : "disanggah dalam"
    modus ||--o{ reports : "dikategorikan"

    reports ||--o{ evidences : "melampirkan"
    disputes ||--o{ evidences : "melampirkan"

    users {
        bigint id PK
        varchar name
        varchar email UK
        varchar role
        boolean is_active
        varchar guardian_alert_threshold
        timestamp guardian_paused_until
    }
    identifiers {
        bigint id PK
        varchar type
        bigint financial_institution_id FK
        char blind_index UK
        text value_encrypted
        varchar value_masked
        varchar status
        boolean status_locked
        int reporter_count
    }
    reports {
        bigint id PK
        bigint user_id FK
        bigint identifier_id FK
        bigint modus_id FK
        text chronology
        varchar status
    }
    disputes {
        bigint id PK
        bigint user_id FK
        bigint identifier_id FK
        text reason
        varchar status
    }
    evidences {
        bigint id PK
        varchar evidenceable_type
        bigint evidenceable_id
        varchar path
        char sha256
    }
    financial_institutions {
        bigint id PK
        varchar code UK
        varchar name
        varchar type
    }
    modus {
        bigint id PK
        varchar code UK
        varchar title
    }
```

### 2.2 Aturan Risiko & Data Referensi

```mermaid
erDiagram
    risk_signals ||--o{ text_patterns : "dideteksi oleh"
    risk_signals }o--o{ modus : "signal_modus"
    brands ||--o{ brand_domains : "memiliki"
    brands ||--o{ brand_packages : "memiliki"
    lender_imports ||--o{ licensed_lenders : "mengimpor"
    users ||--o{ rules_versions : "memicu"

    risk_signals {
        bigint id PK
        varchar code UK
        varchar category
        decimal weight
        boolean is_override
        boolean is_active
        json condition
    }
    text_patterns {
        bigint id PK
        bigint risk_signal_id FK
        varchar pattern
    }
    keyword_lists {
        bigint id PK
        varchar list_key
        varchar value
    }
    settings {
        varchar key PK
        json value
    }
    rules_versions {
        bigint id PK
        varchar version UK
        char checksum
        longtext pack_json
    }
    brands {
        bigint id PK
        varchar name
        varchar category
        json keywords
    }
    brand_domains {
        bigint id PK
        bigint brand_id FK
        varchar domain UK
    }
    brand_packages {
        bigint id PK
        bigint brand_id FK
        varchar package_name UK
    }
    licensed_lenders {
        bigint id PK
        varchar name
        varchar normalized_name
        bigint lender_import_id FK
    }
    lender_imports {
        bigint id PK
        date source_date
        int rows_imported
    }
```

### 2.3 Mode Pendamping, Cache, Telemetri & Audit

```mermaid
erDiagram
    users ||--o{ guardian_invites : "membuat"
    users ||--o{ guardian_links : "didampingi (protected)"
    users ||--o{ guardian_links : "mendampingi (guardian)"
    users ||--o{ guardian_alerts : "memicu"
    guardian_alerts ||--o{ guardian_alert_recipients : "dikirim ke"
    users ||--o{ guardian_alert_recipients : "menerima"

    guardian_invites {
        bigint id PK
        bigint inviter_id FK
        char code_hash
        uuid qr_token UK
        varchar status
        timestamp expires_at
    }
    guardian_links {
        bigint id PK
        bigint protected_user_id FK
        bigint guardian_user_id FK
        varchar status
    }
    guardian_alerts {
        bigint id PK
        bigint protected_user_id FK
        uuid client_event_id UK
        varchar scan_type
        varchar level
        json modus_codes
    }
    guardian_alert_recipients {
        bigint id PK
        bigint guardian_alert_id FK
        bigint guardian_user_id FK
        varchar push_status
        timestamp read_at
    }
    link_checks {
        bigint id PK
        char url_hash UK
        json signals
        timestamp expires_at
    }
    hash_checks {
        bigint id PK
        char sha256 UK
        json signals
        timestamp expires_at
    }
    telemetry_daily {
        bigint id PK
        date day
        varchar scan_type
        varchar level
        int count
    }
    telemetry_modus_daily {
        bigint id PK
        date day
        varchar modus_code
        int count
    }
    audit_logs {
        bigint id PK
        bigint actor_id FK
        varchar action
        varchar subject_type
        bigint subject_id
        json changes
    }
```

---

## 3. Kelompok Tabel

| Kelompok | Tabel | Fitur PRD |
|---|---|---|
| Akun | `users`, `personal_access_tokens`, `password_reset_tokens`, `sessions`, `device_tokens` | F-12, F-14, F-16 |
| Laporan komunitas | `identifiers`, `financial_institutions`, `reports`, `disputes`, `evidences` | F-05, F-13 |
| Aturan risiko | `risk_signals`, `signal_modus`, `text_patterns`, `keyword_lists`, `settings`, `rules_versions` | F-09, §7 |
| Referensi | `modus`, `brands`, `brand_domains`, `brand_packages`, `licensed_lenders`, `lender_imports` | F-04, F-07, F-15 |
| Cache sinyal | `link_checks`, `hash_checks` | F-03, F-04 |
| Mode Pendamping | `guardian_invites`, `guardian_links`, `guardian_alerts`, `guardian_alert_recipients` | F-14 |
| Statistik | `telemetry_daily`, `telemetry_modus_daily` | F-16, F-17 |
| Audit | `audit_logs` | F-16, NFR-S7 |
| Bawaan Laravel | `cache`, `cache_locks`, `jobs`, `job_batches`, `failed_jobs` | Infrastruktur |

Total: **28 tabel aplikasi** (tidak termasuk `personal_access_tokens`, `password_reset_tokens`, `sessions`) + tabel bawaan Laravel.

---

## 4. Spesifikasi Tabel Server

Keterangan kolom: **PK** primary key · **FK** foreign key · **UK** unique · **IX** index · **N** nullable.

### 4.1 Akun

#### `users`

| Kolom | Tipe | Atribut | Keterangan |
|---|---|---|---|
| id | BIGINT UNSIGNED | PK | |
| name | VARCHAR(100) | | Nama tampilan |
| email | VARCHAR(191) | UK | |
| email_verified_at | TIMESTAMP | N | |
| password | VARCHAR(255) | | Hash bcrypt/argon |
| role | VARCHAR(20) | IX, default `user` | `UserRole`: `user`, `moderator`, `admin` |
| is_active | BOOLEAN | default `true` | `false` = dinonaktifkan admin |
| contact_phone_encrypted | TEXT | N | Nomor HP opsional (E.164, cast `encrypted`); hanya ditampilkan ke pendamping aktif untuk tombol Telepon/WhatsApp |
| guardian_alert_threshold | VARCHAR(10) | default `danger` | `AlertThreshold`: `danger`, `caution` |
| guardian_paused_until | TIMESTAMP | N | Jeda Mode Pendamping |
| last_login_at | TIMESTAMP | N | |
| remember_token | VARCHAR(100) | N | Untuk session admin |
| created_at, updated_at | TIMESTAMP | | `created_at` dipakai untuk aturan umur akun ≥ 24 jam |

#### `personal_access_tokens` *(bawaan Sanctum)*
Kolom standar Sanctum. `name` diisi ID perangkat; `expires_at` = 30 hari.

#### `password_reset_tokens`, `sessions` *(bawaan Laravel)*
Kolom standar. `sessions` dipakai dashboard Filament.

#### `device_tokens`

| Kolom | Tipe | Atribut | Keterangan |
|---|---|---|---|
| id | BIGINT UNSIGNED | PK | |
| user_id | BIGINT UNSIGNED | FK → users, `CASCADE` | |
| device_id | VARCHAR(64) | | UUID perangkat yang dibuat aplikasi |
| fcm_token | VARCHAR(512) | UK | Token FCM (panjangnya bisa > 255) |
| last_seen_at | TIMESTAMP | | |
| created_at, updated_at | TIMESTAMP | | |

**Constraint:** `UNIQUE(user_id, device_id)` — satu baris per perangkat per pengguna; token diperbarui (*upsert*) saat berubah.

### 4.2 Laporan Komunitas

#### `financial_institutions`

Daftar bank & e-wallet untuk pemilihan di formulir, normalisasi, dan pola ekstraksi rekening.

| Kolom | Tipe | Atribut | Keterangan |
|---|---|---|---|
| id | BIGINT UNSIGNED | PK | |
| code | VARCHAR(10) | UK | Kode bank (mis. `014`) atau kode internal e-wallet (mis. `EW_DANA`) |
| name | VARCHAR(100) | | Nama resmi |
| short_name | VARCHAR(30) | | Nama singkat untuk tampilan (mis. `BCA`) |
| type | VARCHAR(10) | IX | `InstitutionType`: `bank`, `ewallet` |
| account_length_min | TINYINT UNSIGNED | N | Panjang digit minimal rekening |
| account_length_max | TINYINT UNSIGNED | N | Panjang digit maksimal rekening |
| ocr_keywords | JSON | N | Kata kunci pengenal di teks (mis. `["bca", "bank central asia"]`) |
| is_active | BOOLEAN | default `true` | |
| created_at, updated_at | TIMESTAMP | | |

> Nilai panjang rekening per bank diisi dan diverifikasi saat seeding; tidak dikodekan di aplikasi.

#### `identifiers`

Satu baris per nomor unik yang pernah dilaporkan atau disanggah. **Tidak** dibuat saat sekadar dicek.

| Kolom | Tipe | Atribut | Keterangan |
|---|---|---|---|
| id | BIGINT UNSIGNED | PK | |
| type | VARCHAR(20) | IX | `IdentifierType`: `phone`, `bank_account`, `ewallet` |
| financial_institution_id | BIGINT UNSIGNED | FK N → financial_institutions, `RESTRICT` | Wajib untuk `bank_account`/`ewallet` |
| blind_index | CHAR(64) | **UK** | `HMAC-SHA256(key, type:kode_lembaga:nilai_normal)` |
| value_encrypted | TEXT | | Nilai ternormalisasi terenkripsi (cast `encrypted`) |
| value_masked | VARCHAR(32) | | Mis. `0812****7890` |
| status | VARCHAR(20) | IX, default `none` | `IdentifierStatus`: `none`, `reported`, `verified`, `under_review`, `cleared` |
| status_source | VARCHAR(10) | default `auto` | `StatusSource`: `auto`, `moderator` |
| status_locked | BOOLEAN | default `false` | `true` = keputusan moderator, tidak ditimpa aturan otomatis |
| reporter_count | INT UNSIGNED | default 0 | Pelapor unik dengan laporan aktif dalam 90 hari (denormalisasi) |
| report_count_total | INT UNSIGNED | default 0 | Seluruh laporan sepanjang masa (statistik) |
| top_modus_id | BIGINT UNSIGNED | FK N → modus, `SET NULL` | Modus paling sering dilaporkan (denormalisasi) |
| last_reported_at | TIMESTAMP | N | |
| verified_at | TIMESTAMP | N | |
| created_at, updated_at | TIMESTAMP | | |

**Catatan desain:**
- Pencarian **selalu** lewat `blind_index`; nilai asli tidak pernah dipakai di klausa `WHERE`.
- `reporter_count`, `top_modus_id`, dan `status` dihitung ulang oleh `RecomputeIdentifierStatus` (lihat ARCHITECTURE §7.4); disimpan agar cek identifier cukup satu query terindeks.

#### `reports`

| Kolom | Tipe | Atribut | Keterangan |
|---|---|---|---|
| id | BIGINT UNSIGNED | PK | |
| uuid | CHAR(36) | UK | ID publik untuk API (tidak membocorkan urutan) |
| user_id | BIGINT UNSIGNED | FK → users, `CASCADE` | Pelapor |
| identifier_id | BIGINT UNSIGNED | FK → identifiers, `CASCADE` | |
| modus_id | BIGINT UNSIGNED | FK N → modus, `SET NULL` | Kategori modus pilihan pelapor |
| chronology | TEXT | | Kronologi singkat (maks. 2.000 karakter, divalidasi di aplikasi) |
| incident_date | DATE | N | Tanggal kejadian |
| evidence_consent | BOOLEAN | default `false` | Persetujuan eksplisit unggah bukti |
| status | VARCHAR(20) | IX, default `pending` | `ReportStatus`: `pending`, `accepted`, `rejected`, `archived` |
| reviewed_by | BIGINT UNSIGNED | FK N → users, `SET NULL` | Moderator |
| reviewed_at | TIMESTAMP | N | |
| review_note | VARCHAR(500) | N | Catatan internal moderator |
| evidence_purge_at | TIMESTAMP | N, IX | `reviewed_at + 90 hari`; diisi saat ditinjau |
| created_at, updated_at | TIMESTAMP | | |

**Constraint & index:**
- `UNIQUE(user_id, identifier_id)` — satu akun hanya satu laporan per identifier.
- `INDEX(identifier_id, status, created_at)` — menghitung pelapor unik dalam jendela 90 hari.
- `INDEX(user_id, created_at)` — batas 5 laporan/hari.

**Arti status:**

| Status | Arti | Dihitung untuk verifikasi otomatis? |
|---|---|---|
| `pending` | Belum ditinjau moderator | Ya |
| `accepted` | Diterima moderator | Ya |
| `rejected` | Ditolak (palsu/tidak relevan) | Tidak |
| `archived` | Diarsipkan karena sanggahan diterima | Tidak |

#### `disputes`

| Kolom | Tipe | Atribut | Keterangan |
|---|---|---|---|
| id | BIGINT UNSIGNED | PK | |
| uuid | CHAR(36) | UK | |
| user_id | BIGINT UNSIGNED | FK → users, `CASCADE` | Pengaju sanggahan |
| identifier_id | BIGINT UNSIGNED | FK → identifiers, `CASCADE` | |
| reason | TEXT | | Alasan sanggahan |
| contact_note | VARCHAR(255) | N | Info kontak tambahan untuk moderator |
| status | VARCHAR(20) | IX, default `pending` | `DisputeStatus`: `pending`, `accepted`, `rejected` |
| reviewed_by | BIGINT UNSIGNED | FK N → users, `SET NULL` | |
| reviewed_at | TIMESTAMP | N | |
| review_note | VARCHAR(500) | N | |
| evidence_purge_at | TIMESTAMP | N, IX | |
| created_at, updated_at | TIMESTAMP | | |

**Constraint:** hanya boleh ada **satu** sanggahan `pending` per identifier (ditegakkan di Action dalam transaksi dengan `lockForUpdate` pada baris identifier, karena MySQL tidak mendukung *partial unique index*).

#### `evidences` *(polimorfik)*

| Kolom | Tipe | Atribut | Keterangan |
|---|---|---|---|
| id | BIGINT UNSIGNED | PK | |
| evidenceable_type | VARCHAR(50) | IX (gabungan) | `report` / `dispute` (*morph map*) |
| evidenceable_id | BIGINT UNSIGNED | IX (gabungan) | |
| disk | VARCHAR(20) | default `local` | |
| path | VARCHAR(255) | | `evidence/{type}/{id}/{uuid}.{ext}` |
| mime | VARCHAR(50) | | `image/jpeg`, `image/png`, `image/webp` |
| size_bytes | INT UNSIGNED | | Maks. 5 MB |
| sha256 | CHAR(64) | | Integritas berkas |
| created_at | TIMESTAMP | | |

Saat induk dihapus, berkas fisik ikut dihapus melalui *model event* (`deleting`), karena FK polimorfik tidak memiliki constraint database.

### 4.3 Aturan Risiko

#### `risk_signals`

| Kolom | Tipe | Atribut | Keterangan |
|---|---|---|---|
| id | BIGINT UNSIGNED | PK | |
| code | VARCHAR(50) | UK | Mis. `APK_SMS_RECEIVE`, `COMBO_OTP_STEALER` |
| category | VARCHAR(20) | IX | `SignalCategory`: `apk`, `link`, `identifier`, `text`, `combo`, `info` |
| title | VARCHAR(120) | | Judul awam singkat |
| explanation | VARCHAR(500) | | Penjelasan awam |
| technical_note | VARCHAR(500) | N | Detail teknis (ditampilkan saat diperluas) |
| weight | DECIMAL(4,3) | | 0.000–1.000; diabaikan bila `is_override` |
| is_override | BOOLEAN | default `false` | Skor minimal 85 |
| is_active | BOOLEAN | default `true` | |
| condition | JSON | N | Khusus `combo`: `{"all_of": [["A","B"],["C"]]}` |
| sort_order | SMALLINT | default 0 | |
| created_at, updated_at | TIMESTAMP | | |

> Kode sinyal **lokal** (dideteksi di perangkat) dan **server** sama-sama terdaftar di sini, karena bobot dan teksnya selalu berasal dari paket aturan.

#### `signal_modus` *(pivot)*

| Kolom | Tipe | Atribut |
|---|---|---|
| risk_signal_id | BIGINT UNSIGNED | FK → risk_signals, `CASCADE` |
| modus_id | BIGINT UNSIGNED | FK → modus, `CASCADE` |

**PK gabungan:** `(risk_signal_id, modus_id)`.

#### `text_patterns`

| Kolom | Tipe | Atribut | Keterangan |
|---|---|---|---|
| id | BIGINT UNSIGNED | PK | |
| risk_signal_id | BIGINT UNSIGNED | FK → risk_signals, `CASCADE` | Hanya sinyal kategori `text` |
| pattern | VARCHAR(500) | | Regex (case-insensitive), divalidasi saat disimpan |
| description | VARCHAR(255) | N | Contoh kalimat yang cocok |
| is_active | BOOLEAN | default `true` | |
| created_at, updated_at | TIMESTAMP | | |

#### `keyword_lists`

Daftar kata generik yang dipakai aturan.

| Kolom | Tipe | Atribut | Keterangan |
|---|---|---|---|
| id | BIGINT UNSIGNED | PK | |
| list_key | VARCHAR(50) | IX | `lure_keywords`, `risky_tlds`, `url_shorteners`, `free_hosting_domains`, `credential_path_keywords`, `lending_context_keywords` |
| value | VARCHAR(191) | | Satu entri |
| created_at, updated_at | TIMESTAMP | | |

**Constraint:** `UNIQUE(list_key, value)`.

#### `settings`

| Kolom | Tipe | Atribut | Keterangan |
|---|---|---|---|
| key | VARCHAR(100) | PK | Mis. `risk.thresholds`, `report.channels` (daftar kanal pelaporan untuk PDF & paket aturan) |
| value | JSON | | Mis. `{"caution":30,"danger":70,"override_min":85}` |
| updated_at | TIMESTAMP | | |

#### `rules_versions`

Snapshot paket aturan yang pernah diterbitkan (ketertelusuran: setiap hasil di perangkat mencatat versi ini).

| Kolom | Tipe | Atribut | Keterangan |
|---|---|---|---|
| id | BIGINT UNSIGNED | PK | |
| version | VARCHAR(30) | UK | Format `YYYY.MM.DD-n` |
| checksum | CHAR(64) | | SHA-256 isi paket (dipakai sebagai ETag) |
| pack_json | LONGTEXT | | Isi paket lengkap |
| triggered_by | BIGINT UNSIGNED | FK N → users, `SET NULL` | Admin yang mengubah aturan |
| change_summary | VARCHAR(255) | N | Mis. "Bobot APK_OVERLAY 0.30 → 0.35" |
| created_at | TIMESTAMP | IX | Versi terbaru = `created_at` terbesar |

### 4.4 Data Referensi

#### `modus`

| Kolom | Tipe | Atribut | Keterangan |
|---|---|---|---|
| id | BIGINT UNSIGNED | PK | |
| code | VARCHAR(40) | UK | Mis. `MOD_APK_UNDANGAN` |
| title | VARCHAR(120) | | |
| summary | VARCHAR(300) | | Satu-dua kalimat |
| characteristics | TEXT | | Ciri-ciri (Markdown sederhana) |
| prevention | TEXT | | Cara menghindari |
| if_victim | TEXT | | Langkah jika telanjur |
| example_message | TEXT | N | Contoh pesan **fiktif** |
| icon | VARCHAR(40) | N | Nama ikon |
| sort_order | SMALLINT | default 0 | |
| is_published | BOOLEAN | default `true` | |
| created_at, updated_at | TIMESTAMP | | |

#### `brands`

| Kolom | Tipe | Atribut | Keterangan |
|---|---|---|---|
| id | BIGINT UNSIGNED | PK | |
| name | VARCHAR(100) | | Mis. `BCA` |
| category | VARCHAR(20) | IX | `BrandCategory`: `bank`, `ewallet`, `courier`, `marketplace`, `government`, `telco`, `other` |
| keywords | JSON | | Kata yang menandakan peniruan (mis. `["bca","klikbca"]`) |
| is_active | BOOLEAN | default `true` | |
| created_at, updated_at | TIMESTAMP | | |

#### `brand_domains`

| Kolom | Tipe | Atribut | Keterangan |
|---|---|---|---|
| id | BIGINT UNSIGNED | PK | |
| brand_id | BIGINT UNSIGNED | FK → brands, `CASCADE` | |
| domain | VARCHAR(191) | UK | *Registrable domain* resmi (mis. `bca.co.id`) |

#### `brand_packages`

| Kolom | Tipe | Atribut | Keterangan |
|---|---|---|---|
| id | BIGINT UNSIGNED | PK | |
| brand_id | BIGINT UNSIGNED | FK → brands, `CASCADE` | |
| package_name | VARCHAR(191) | UK | Nama paket aplikasi resmi (untuk `APK_BRAND_MISMATCH`) |

#### `lender_imports`

| Kolom | Tipe | Atribut | Keterangan |
|---|---|---|---|
| id | BIGINT UNSIGNED | PK | |
| original_filename | VARCHAR(191) | | |
| source_date | DATE | | Tanggal data dari publikasi OJK |
| rows_imported | INT UNSIGNED | | |
| imported_by | BIGINT UNSIGNED | FK N → users, `SET NULL` | |
| created_at | TIMESTAMP | | |

#### `licensed_lenders`

| Kolom | Tipe | Atribut | Keterangan |
|---|---|---|---|
| id | BIGINT UNSIGNED | PK | |
| lender_import_id | BIGINT UNSIGNED | FK N → lender_imports, `SET NULL` | Asal impor |
| name | VARCHAR(150) | | Nama platform/merek |
| normalized_name | VARCHAR(150) | IX | Huruf kecil, tanpa spasi/simbol, angka mirip dinormalisasi |
| company_name | VARCHAR(191) | N | Nama badan hukum |
| website | VARCHAR(191) | N | |
| license_status | VARCHAR(30) | | Status sesuai publikasi OJK |
| is_active | BOOLEAN | default `true` | `false` bila tidak ada di impor terbaru |
| created_at, updated_at | TIMESTAMP | | |

Impor baru: baris yang tidak ada di CSV terbaru di-set `is_active = false` (tidak dihapus) agar riwayat tetap terlacak.

### 4.5 Cache Sinyal

#### `link_checks`

| Kolom | Tipe | Atribut | Keterangan |
|---|---|---|---|
| id | BIGINT UNSIGNED | PK | |
| url_hash | CHAR(64) | UK | SHA-256 dari URL ternormalisasi |
| normalized_url | TEXT | | |
| final_url | TEXT | N | URL setelah redirect |
| final_domain | VARCHAR(191) | N, IX | *Registrable domain* akhir |
| redirect_chain | JSON | | Daftar `{url, status}` |
| signals | JSON | | Daftar sinyal `{code, confidence, evidence}` |
| sources | JSON | | Status tiap sumber: `{"safe_browsing":"ok","rdap":"failed",...}` |
| checked_at | TIMESTAMP | | |
| expires_at | TIMESTAMP | IX | `checked_at + 6 jam` |

#### `hash_checks`

| Kolom | Tipe | Atribut | Keterangan |
|---|---|---|---|
| id | BIGINT UNSIGNED | PK | |
| sha256 | CHAR(64) | UK | Hash APK |
| found | BOOLEAN | | Dikenal VirusTotal atau tidak |
| malicious_count | SMALLINT UNSIGNED | N | |
| suspicious_count | SMALLINT UNSIGNED | N | |
| signals | JSON | | |
| checked_at | TIMESTAMP | | |
| expires_at | TIMESTAMP | IX | `checked_at + 24 jam` |

> Tabel cache **tidak** terhubung ke pengguna — server tidak tahu siapa yang memeriksa tautan/hash tersebut.

### 4.6 Mode Pendamping

#### `guardian_invites`

| Kolom | Tipe | Atribut | Keterangan |
|---|---|---|---|
| id | BIGINT UNSIGNED | PK | |
| inviter_id | BIGINT UNSIGNED | FK → users, `CASCADE` | Pengguna yang **akan didampingi** |
| code_hash | CHAR(64) | IX | SHA-256 kode 6 digit (kode tidak disimpan mentah) |
| qr_token | CHAR(36) | UK | UUID yang dikodekan dalam QR |
| status | VARCHAR(20) | default `active` | `InviteStatus`: `active`, `redeemed`, `expired`, `cancelled` |
| redeemed_by | BIGINT UNSIGNED | FK N → users, `SET NULL` | Calon pendamping |
| redeemed_at | TIMESTAMP | N | |
| expires_at | TIMESTAMP | IX | `created_at + 10 menit` |
| created_at, updated_at | TIMESTAMP | | |

Pencarian kode dilakukan dengan `WHERE code_hash = ? AND status = 'active' AND expires_at > NOW()`. Ruang 6 digit kecil, sehingga endpoint penukaran kode dibatasi ketat (rate limit) dan kode berumur pendek.

#### `guardian_links`

| Kolom | Tipe | Atribut | Keterangan |
|---|---|---|---|
| id | BIGINT UNSIGNED | PK | |
| protected_user_id | BIGINT UNSIGNED | FK → users, `CASCADE` | Yang didampingi |
| guardian_user_id | BIGINT UNSIGNED | FK → users, `CASCADE` | Pendamping |
| guardian_invite_id | BIGINT UNSIGNED | FK N → guardian_invites, `SET NULL` | Asal undangan |
| status | VARCHAR(20) | IX | `GuardianLinkStatus`: `pending_approval`, `active`, `revoked` |
| approved_at | TIMESTAMP | N | |
| revoked_at | TIMESTAMP | N | |
| revoked_by | BIGINT UNSIGNED | FK N → users, `SET NULL` | Siapa yang memutus |
| created_at, updated_at | TIMESTAMP | | |

**Constraint:**
- `UNIQUE(protected_user_id, guardian_user_id)` — tautan lama yang dicabut diaktifkan ulang (bukan baris baru).
- `CHECK (protected_user_id <> guardian_user_id)` (MySQL 8.0.16+ menegakkan `CHECK`).
- Batas maks. 3 pendamping aktif / 5 orang didampingi ditegakkan di Action dalam transaksi.

Jeda pendampingan berlaku untuk semua pendamping dan disimpan di `users.guardian_paused_until`.

#### `guardian_alerts`

| Kolom | Tipe | Atribut | Keterangan |
|---|---|---|---|
| id | BIGINT UNSIGNED | PK | |
| protected_user_id | BIGINT UNSIGNED | FK → users, `CASCADE` | |
| client_event_id | CHAR(36) | UK | UUID dari perangkat → **idempoten** saat outbox mengirim ulang |
| scan_type | VARCHAR(20) | | `ScanType`: `apk`, `link`, `identifier`, `text`, `image` |
| level | VARCHAR(10) | | `RiskLevel`: `caution`, `danger` |
| modus_codes | JSON | | Maks. 2 kode |
| occurred_at | TIMESTAMP | | Waktu pemeriksaan di perangkat |
| created_at | TIMESTAMP | IX | Dipakai purge 30 hari |

> **Tidak ada** kolom isi pesan, nomor, tautan, atau gambar — sesuai PRD F-14 AC-5.

#### `guardian_alert_recipients`

| Kolom | Tipe | Atribut | Keterangan |
|---|---|---|---|
| id | BIGINT UNSIGNED | PK | |
| guardian_alert_id | BIGINT UNSIGNED | FK → guardian_alerts, `CASCADE` | |
| guardian_user_id | BIGINT UNSIGNED | FK → users, `CASCADE` | |
| push_status | VARCHAR(10) | default `pending` | `PushStatus`: `pending`, `sent`, `failed` |
| push_attempts | TINYINT UNSIGNED | default 0 | |
| sent_at | TIMESTAMP | N | |
| read_at | TIMESTAMP | N | Ditandai saat dibuka pendamping |

**Constraint:** `UNIQUE(guardian_alert_id, guardian_user_id)`; `INDEX(guardian_user_id, read_at)` untuk daftar & polling peringatan belum dibaca.

### 4.7 Statistik (Telemetri Anonim)

Data disimpan **langsung teragregasi per hari** — tidak ada baris per pemeriksaan sehingga tidak bisa ditelusuri ke individu.

#### `telemetry_daily`

| Kolom | Tipe | Atribut | Keterangan |
|---|---|---|---|
| id | BIGINT UNSIGNED | PK | |
| day | DATE | | |
| scan_type | VARCHAR(20) | | `ScanType` |
| level | VARCHAR(10) | | `RiskLevel`: `safe`, `caution`, `danger` |
| confidence | VARCHAR(10) | | `Confidence`: `low`, `medium`, `high` |
| offline | BOOLEAN | | Dianalisis tanpa server |
| count | INT UNSIGNED | default 0 | |

**Constraint:** `UNIQUE(day, scan_type, level, confidence, offline)`; ditulis dengan `INSERT … ON DUPLICATE KEY UPDATE count = count + 1` (`upsert` Laravel).

#### `telemetry_modus_daily`

| Kolom | Tipe | Atribut | Keterangan |
|---|---|---|---|
| id | BIGINT UNSIGNED | PK | |
| day | DATE | | |
| modus_code | VARCHAR(40) | | |
| count | INT UNSIGNED | default 0 | |

**Constraint:** `UNIQUE(day, modus_code)`.

### 4.8 Audit

#### `audit_logs`

| Kolom | Tipe | Atribut | Keterangan |
|---|---|---|---|
| id | BIGINT UNSIGNED | PK | |
| actor_id | BIGINT UNSIGNED | FK N → users, `SET NULL` | `NULL` = sistem (aturan otomatis/scheduler) |
| actor_role | VARCHAR(20) | N | Peran saat tindakan dilakukan |
| action | VARCHAR(60) | IX | Mis. `report.accepted`, `identifier.revealed`, `rule.updated`, `user.deactivated` |
| subject_type | VARCHAR(50) | IX (gabungan) | |
| subject_id | BIGINT UNSIGNED | IX (gabungan) | |
| changes | JSON | N | `{"before": {...}, "after": {...}}` tanpa data sensitif |
| ip_address | VARCHAR(45) | N | |
| user_agent | VARCHAR(255) | N | |
| created_at | TIMESTAMP | IX | |

Tabel *append-only*: model tidak menyediakan update/delete; panel admin hanya baca.

---

## 5. Enum (PHP Backed Enum)

| Enum | Nilai | Dipakai di |
|---|---|---|
| `UserRole` | `user`, `moderator`, `admin` | users.role |
| `AlertThreshold` | `danger`, `caution` | users.guardian_alert_threshold |
| `InstitutionType` | `bank`, `ewallet` | financial_institutions.type |
| `IdentifierType` | `phone`, `bank_account`, `ewallet` | identifiers.type |
| `IdentifierStatus` | `none`, `reported`, `verified`, `under_review`, `cleared` | identifiers.status |
| `StatusSource` | `auto`, `moderator` | identifiers.status_source |
| `ReportStatus` | `pending`, `accepted`, `rejected`, `archived` | reports.status |
| `DisputeStatus` | `pending`, `accepted`, `rejected` | disputes.status |
| `SignalCategory` | `apk`, `link`, `identifier`, `text`, `combo`, `info` | risk_signals.category |
| `BrandCategory` | `bank`, `ewallet`, `courier`, `marketplace`, `government`, `telco`, `other` | brands.category |
| `InviteStatus` | `active`, `redeemed`, `expired`, `cancelled` | guardian_invites.status |
| `GuardianLinkStatus` | `pending_approval`, `active`, `revoked` | guardian_links.status |
| `ScanType` | `apk`, `link`, `identifier`, `text`, `image` | guardian_alerts, telemetry_daily |
| `RiskLevel` | `safe`, `caution`, `danger` | guardian_alerts, telemetry_daily |
| `Confidence` | `low`, `medium`, `high` | telemetry_daily |
| `PushStatus` | `pending`, `sent`, `failed` | guardian_alert_recipients |

Enum yang sama didefinisikan di Dart (`domain/entities/`) dengan nilai string identik agar serialisasi JSON konsisten.

---

## 6. Aturan Integritas & Siklus Hidup Data

### 6.1 Aksi Penghapusan

| Peristiwa | Dampak |
|---|---|
| Pengguna menghapus akun | `CASCADE`: token, device_tokens, reports, disputes, guardian_invites, guardian_links, guardian_alerts (+ recipients). Berkas bukti dihapus via model event. Identifier yang terdampak **dihitung ulang** statusnya. `audit_logs.actor_id` → `NULL`. |
| Laporan dihapus | Berkas bukti dihapus; identifier dihitung ulang |
| Sanggahan diterima | Laporan identifier → `archived`; identifier → `cleared` |
| Modus dihapus | `reports.modus_id` & `identifiers.top_modus_id` → `NULL`; pivot terhapus |
| Brand dihapus | Domain & paket resmi ikut terhapus |

### 6.2 Retensi (dijalankan Scheduler)

| Data | Kondisi purge | Tugas |
|---|---|---|
| Berkas & baris `evidences` | `evidence_purge_at < NOW()` | `evidence:purge` |
| `guardian_alerts` | `created_at < NOW() - 30 hari` | `guardian:purge-alerts` |
| `guardian_invites` | `expires_at < NOW()` → `expired`; dihapus setelah 7 hari | `guardian:expire-invites` |
| `link_checks` | `expires_at < NOW()` | `link-cache:prune` |
| `hash_checks` | `expires_at < NOW()` | `link-cache:prune` |
| Token Sanctum | Kedaluwarsa | `sanctum:prune-expired` |

### 6.3 Konsistensi Status Identifier

- Seluruh perubahan `identifiers.status` dilakukan **hanya** oleh Action `RecomputeIdentifierStatus` atau oleh moderator (dengan `status_locked = true`), di dalam transaksi dengan `lockForUpdate()` pada baris identifier.
- Setiap perubahan status tercatat di `audit_logs` (`actor_id = NULL` bila otomatis).

### 6.4 Penerbitan Versi Aturan

Perubahan pada `risk_signals`, `signal_modus`, `text_patterns`, `keyword_lists`, `settings` (kunci `risk.*` dan `report.*`), `modus`, `brands*`, `financial_institutions`, atau `licensed_lenders` memicu `RulesPackBuilder` untuk membuat baris baru di `rules_versions` (melalui *observer* + *debounce* di job agar beberapa perubahan beruntun menghasilkan satu versi).

---

## 7. Basis Data Lokal (Drift)

Berkas: `cekdulu.sqlite` di direktori data privat aplikasi (terlindungi enkripsi berbasis berkas Android). Seluruh waktu disimpan sebagai `INTEGER` (epoch milidetik, UTC).

```mermaid
erDiagram
    scan_history ||--o{ pdf_exports : "menghasilkan"
    scan_history {
        text id PK
        text input_type
        text title
        text level
        int score
        text confidence
        text modus_codes
        text verdict_json
        text rules_version
        int created_at
    }
    pdf_exports {
        int id PK
        text scan_id FK
        text file_path
        int created_at
    }
    rules_cache {
        int id PK
        text version
        text etag
        text pack_json
        int fetched_at
    }
    outbox {
        int id PK
        text kind
        text client_event_id UK
        text payload_json
        int attempts
        int next_attempt_at
    }
    app_settings {
        text key PK
        text value
    }
```

### 7.1 `scan_history`

| Kolom | Tipe | Atribut | Keterangan |
|---|---|---|---|
| id | TEXT | PK | UUID v4 |
| input_type | TEXT | | `apk`, `text`, `image`, `manual` |
| scan_types | TEXT | | JSON array jenis entitas yang diperiksa (mis. `["link","identifier"]`) |
| title | TEXT | | Ringkasan untuk daftar (mis. "Undangan_Pernikahan.apk") — identifier ditampilkan tersamar |
| level | TEXT | IX | `safe`, `caution`, `danger` |
| score | INTEGER | | 0–100 |
| confidence | TEXT | | `low`, `medium`, `high` |
| modus_codes | TEXT | | JSON array |
| entity_count | INTEGER | | |
| verdict_json | TEXT | | `ScanVerdict` lengkap (untuk membuka ulang hasil & membuat PDF) |
| rules_version | TEXT | | Versi aturan yang dipakai |
| was_offline | INTEGER (bool) | | |
| created_at | INTEGER | IX | |

### 7.2 `pdf_exports`

| Kolom | Tipe | Atribut | Keterangan |
|---|---|---|---|
| id | INTEGER | PK autoincrement | |
| scan_id | TEXT | FK → scan_history, `CASCADE` | |
| file_path | TEXT | | Lokasi PDF di penyimpanan aplikasi |
| created_at | INTEGER | | |

### 7.3 `rules_cache`

Satu baris (`id = 1`) berisi paket aturan aktif. Bila kosong, aplikasi memuat `assets/rules/default_rules_pack.json`.

| Kolom | Tipe | Keterangan |
|---|---|---|
| id | INTEGER | PK, selalu 1 |
| version | TEXT | |
| etag | TEXT | Checksum dari server |
| pack_json | TEXT | |
| fetched_at | INTEGER | |

### 7.4 `outbox`

Antrean pengiriman tertunda (pola *transactional outbox* sederhana).

| Kolom | Tipe | Atribut | Keterangan |
|---|---|---|---|
| id | INTEGER | PK autoincrement | |
| kind | TEXT | IX | `guardian_alert`, `telemetry` |
| client_event_id | TEXT | UK | UUID — server memakai ini untuk idempotensi |
| payload_json | TEXT | | Payload siap kirim (tanpa data sensitif) |
| attempts | INTEGER | default 0 | |
| next_attempt_at | INTEGER | IX | Backoff eksponensial |
| last_error | TEXT | N | |
| created_at | INTEGER | | Dibuang setelah 24 jam bila tetap gagal |

### 7.5 `app_settings`

Pasangan kunci–nilai.

| Kunci | Contoh nilai | Keterangan |
|---|---|---|
| `text_scale` | `large` | `normal`, `large`, `xlarge` |
| `history_retention_days` | `90` | `0` = simpan selamanya |
| `telemetry_enabled` | `true` | |
| `offline_only` | `false` | |
| `onboarding_completed` | `true` | |
| `device_id` | UUID | Dibuat sekali saat instalasi |

> Token Sanctum **tidak** disimpan di Drift, tetapi di `flutter_secure_storage`.

---

## 8. Urutan Migrasi & Seeder

### 8.1 Urutan Migrasi

Urutan mengikuti dependensi foreign key:

1. Bawaan Laravel: `users`, `password_reset_tokens`, `sessions`, `cache`, `jobs`, `personal_access_tokens`
2. `add_cekdulu_columns_to_users` (role, is_active, guardian_*, last_login_at)
3. `device_tokens`
4. `financial_institutions`
5. `modus`
6. `identifiers`
7. `reports`
8. `disputes`
9. `evidences`
10. `risk_signals`, `signal_modus`, `text_patterns`, `keyword_lists`, `settings`
11. `rules_versions`
12. `brands`, `brand_domains`, `brand_packages`
13. `lender_imports`, `licensed_lenders`
14. `link_checks`, `hash_checks`
15. `guardian_invites`, `guardian_links`, `guardian_alerts`, `guardian_alert_recipients`
16. `telemetry_daily`, `telemetry_modus_daily`
17. `audit_logs`

### 8.2 Seeder

| Urutan | Seeder | Isi |
|---|---|---|
| 1 | `SettingsSeeder` | Ambang risiko, batas & retensi |
| 2 | `ModusSeeder` | 11 modus (PRD §7.5) |
| 3 | `RiskSignalSeeder` | Semua sinyal & kombinasi (PRD §7.3–7.4) + relasi modus |
| 4 | `TextPatternSeeder` | Pola regex sinyal teks |
| 5 | `KeywordListSeeder` | Kata umpan, TLD berisiko, pemendek tautan, hosting gratis |
| 6 | `FinancialInstitutionSeeder` | Bank & e-wallet utama di Indonesia |
| 7 | `BrandSeeder` | Merek + domain & paket resmi |
| 8 | `LicensedLenderSeeder` | Impor CSV pinjol berizin |
| 9 | `UserSeeder` | Admin, moderator, pengguna demo |
| 10 | `DemoReportSeeder` | Identifier fiktif: 1 `verified`, 1 `reported` (2 pelapor), 1 `under_review`, 1 `cleared` |
| 11 | `RulesVersionSeeder` | Membangun paket aturan pertama |

`php artisan migrate:fresh --seed` harus menghasilkan sistem yang **siap didemokan**.
