# ARCHITECTURE — CekDulu

> Dokumen arsitektur sistem CekDulu: komponen, tanggung jawab, alur data, keamanan, dan keputusan teknis.

| Atribut | Nilai |
|---|---|
| Versi dokumen | 1.0 (Draft) |
| Tanggal | 2 Desember 2026 |
| Acuan | `PRD.md` v1.0 |
| Dokumen terkait | `ERD.md`, `API.md`, `DESIGN.md` |

---

## Daftar Isi

1. [Ringkasan Arsitektur](#1-ringkasan-arsitektur)
2. [Atribut Kualitas yang Diutamakan](#2-atribut-kualitas-yang-diutamakan)
3. [Konteks Sistem](#3-konteks-sistem)
4. [Kontainer & Teknologi](#4-kontainer--teknologi)
5. [Struktur Repositori](#5-struktur-repositori)
6. [Arsitektur Aplikasi Mobile](#6-arsitektur-aplikasi-mobile)
7. [Arsitektur Backend](#7-arsitektur-backend)
8. [Pipeline Pemeriksaan & RiskEngine](#8-pipeline-pemeriksaan--riskengine)
9. [Alur Utama (Sequence)](#9-alur-utama-sequence)
10. [Arsitektur Keamanan](#10-arsitektur-keamanan)
11. [Strategi Offline & Caching](#11-strategi-offline--caching)
12. [Penanganan Error](#12-penanganan-error)
13. [Konfigurasi & Lingkungan](#13-konfigurasi--lingkungan)
14. [Strategi Pengujian](#14-strategi-pengujian)
15. [Catatan Keputusan Arsitektur (ADR)](#15-catatan-keputusan-arsitektur-adr)

---

## 1. Ringkasan Arsitektur

CekDulu terdiri atas tiga bagian:

1. **Aplikasi mobile (Flutter, Android)** — menerima kiriman, melakukan analisis on-device (APK, OCR, teks), **menghitung skor risiko**, menampilkan hasil, membuat PDF, dan menyimpan riwayat lokal.
2. **Backend API (Laravel)** — menyediakan **sinyal** yang membutuhkan jaringan atau data bersama (tautan, reputasi hash, laporan identifier), mengelola akun, laporan, sanggahan, Mode Pendamping, dan mendistribusikan **paket aturan**.
3. **Dashboard admin (Filament, bagian dari backend)** — peninjauan laporan, pengelolaan aturan & konten, statistik, log audit.

Prinsip pembagian kerja:

> **Server adalah penyedia sinyal; perangkat adalah penilai.**
> Server tidak pernah menghitung skor akhir. Server mengembalikan *sinyal* (kode + keyakinan + bukti). Perangkat menggabungkan sinyal lokal dan sinyal server menggunakan **satu** implementasi RiskEngine dengan aturan yang diunduh dari server. Dengan begitu hasil online dan offline konsisten, dan aturan tetap dapat dikelola terpusat (lihat ADR-002).

---

## 2. Atribut Kualitas yang Diutamakan

| Prioritas | Atribut | Bagaimana arsitektur memenuhinya |
|---|---|---|
| 1 | **Privasi** | APK & gambar diproses on-device; server hanya menerima hash/metadata/entitas; blind index untuk identifier |
| 2 | **Keandalan/Offline** | RiskEngine di perangkat; paket aturan bawaan + cache; sumber eksternal yang gagal tidak menggagalkan pemeriksaan |
| 3 | **Keterjelasan (Explainability)** | Semua keputusan direpresentasikan sebagai sinyal berkode dengan penjelasan |
| 4 | **Keamanan** | Sanctum, rate limiting, proteksi SSRF, enkripsi, log audit, kunci API hanya di server |
| 5 | **Keterujian** | Lapisan domain murni (tanpa Flutter/Laravel) untuk RiskEngine & ekstraksi; adapter untuk layanan eksternal |
| 6 | **Keterubahan** | Aturan berbasis data (DB → paket aturan), adapter reputasi yang dapat ditambah |

---

## 3. Konteks Sistem

```mermaid
flowchart LR
    U[Pengguna] -->|Bagikan / Buka dengan| APP[Aplikasi CekDulu<br/>Flutter Android]
    WA[WhatsApp & aplikasi lain] -->|Share intent| APP
    G[Pendamping] -->|Menerima notifikasi| APP

    APP <-->|REST JSON / Sanctum| API[Backend Laravel]
    MOD[Admin & Moderator] -->|Browser| ADMIN[Dashboard Filament]
    ADMIN --- API

    API --> DB[(MySQL)]
    API -->|Lookup URL| SB[Google Safe Browsing v4]
    API -->|Lookup hash| VT[VirusTotal v3]
    API -->|Umur domain| RDAP[Layanan RDAP]
    API -->|Kirim push| FCM[Firebase Cloud Messaging]
    FCM -->|Push| APP

    APP -.->|Tautan pintas di browser| EXT[cekrekening.id / aduannomor.id / Kredibel]
```

Catatan: hubungan ke cekrekening.id/Kredibel hanyalah **tautan yang dibuka pengguna**, bukan integrasi sistem.

---

## 4. Kontainer & Teknologi

```mermaid
flowchart TB
    subgraph Device[Perangkat Android]
        FL[Flutter UI + Riverpod]
        DOM[Domain: RiskEngine, EntityExtractor,<br/>TextAnalyzer, LenderMatcher]
        KT[Kotlin Platform Channel:<br/>ApkInspector, FileImporter]
        MLK[ML Kit OCR]
        DRIFT[(Drift / SQLite)]
        SEC[(Secure Storage)]
        FL --> DOM
        FL --> KT
        FL --> MLK
        FL --> DRIFT
        FL --> SEC
    end

    subgraph Laptop[Laptop pengembang - lokal]
        API[Laravel API<br/>php artisan serve]
        FIL[Filament Admin]
        Q[Queue Worker<br/>queue:work]
        SCH[Scheduler<br/>schedule:work]
        ST[(storage/app/private)]
        DB[(MySQL)]
        API --- DB
        FIL --- DB
        Q --- DB
        SCH --- DB
        API --- ST
    end

    FL <-->|HTTP via adb reverse / Wi-Fi| API
```

### 4.1 Stack Mobile

| Kebutuhan | Pilihan | Catatan |
|---|---|---|
| Framework | Flutter stable 3.x | Android only |
| State management | `flutter_riverpod` | Provider ditulis manual (tanpa `riverpod_generator`) agar `build_runner` hanya untuk `freezed`, `json_serializable`, dan `drift` |
| Routing | `go_router` | Mendukung navigasi dari share intent |
| HTTP | `dio` | Interceptor auth, logging, retry |
| Model & serialisasi | `freezed` + `json_serializable` | Immutable model & union type |
| Database lokal | `drift` + `sqlite3_flutter_libs` | Riwayat, cache aturan, outbox |
| Penyimpanan aman | `flutter_secure_storage` | Token Sanctum |
| Share intake | Kotlin native di `MainActivity` (`SEND`, `SEND_MULTIPLE`, `VIEW`) | MethodChannel `cekdulu/intake`; tanpa plugin pihak ketiga |
| OCR | `google_mlkit_text_recognition` | On-device |
| PDF | `pdf` + `printing` | Dibuat di perangkat |
| Push | `firebase_core` + `firebase_messaging` + `flutter_local_notifications` | Hanya untuk Mode Pendamping |
| QR | `qr_flutter` (tampil) + `mobile_scanner` (pindai) | Pairing pendamping |
| Utilitas | `url_launcher`, `share_plus`, `file_picker`, `image_picker`, `connectivity_plus`, `path_provider`, `intl` | — |
| Pengujian | `flutter_test`, `mocktail` | — |

### 4.2 Stack Backend

| Kebutuhan | Pilihan | Catatan |
|---|---|---|
| Framework | Laravel versi stabil terbaru (≥ 12) | REST API |
| Database | MySQL 8.x | Via Laragon/XAMPP |
| Autentikasi mobile | Laravel Sanctum (personal access token) | — |
| Autentikasi admin | Guard `web` (session) Filament | Peran `admin`, `moderator` |
| Admin panel | Filament (versi stabil yang kompatibel) | — |
| Antrean | Queue driver `database` | Tanpa Redis |
| Penjadwal | Laravel Scheduler | Purge data kedaluwarsa |
| Parsing domain | Daftar sufiks dua tingkat di `DomainInspector` (`co.id`, `go.id`, `ac.id`, …) | Cukup untuk domain Indonesia; ganti ke `jeremykendall/php-domain-parser` bila domain non-ID perlu akurat |
| IDN/punycode | Ekstensi PHP `intl` (`idn_to_ascii`/`idn_to_utf8`) | Deteksi homograf |
| Push | `kreait/laravel-firebase` (FCM HTTP v1) | Di balik interface `PushNotifier` |
| Email (dev) | Mailpit / driver `log` | Reset kata sandi |
| Pengujian | Pest | Unit & feature test |
| Gaya kode | Laravel Pint | — |

> Versi pustaka dikunci saat setup M0 (`pubspec.lock`, `composer.lock`).

---

## 5. Struktur Repositori

```
cekdulu/
├── README.md
├── docs/
│   ├── PRD.md
│   ├── ARCHITECTURE.md
│   ├── ERD.md
│   ├── API.md
│   └── DESIGN.md
├── frontend/                       # Aplikasi Flutter
└── backend/                        # Laravel API + Filament
```

### 5.1 `frontend/`

```
frontend/
├── android/app/src/main/
│   ├── AndroidManifest.xml                 # intent-filter SEND / SEND_MULTIPLE / VIEW
│   ├── res/xml/network_security_config.xml # cleartext hanya host dev (debug)
│   └── kotlin/id/cekdulu/app/
│       ├── MainActivity.kt
│       ├── channel/ApkInspectorChannel.kt  # MethodChannel "cekdulu/apk"
│       ├── channel/FileImportChannel.kt    # salin content:// → cache
│       └── apk/ApkInspector.kt             # getPackageArchiveInfo + SHA-256 streaming
├── assets/
│   └── rules/default_rules_pack.json       # paket aturan bawaan (offline pertama kali)
├── lib/
│   ├── main.dart
│   ├── app/
│   │   ├── app.dart                         # MaterialApp.router
│   │   ├── router.dart                      # go_router
│   │   ├── theme/                           # token warna, tipografi, skala teks
│   │   └── bootstrap.dart                   # init Firebase, Drift, sinkron aturan
│   ├── core/
│   │   ├── network/                         # Dio client, interceptor, ApiException
│   │   ├── storage/                         # Drift database, secure storage
│   │   ├── result/                          # Result<T>, Failure (sealed)
│   │   ├── config/                          # Env (--dart-define)
│   │   └── utils/                           # normalizer nomor, masker, hash
│   ├── domain/                              # MURNI Dart, tanpa Flutter
│   │   ├── entities/                        # Entity, Signal, Verdict, RulesPack, Modus
│   │   ├── risk/
│   │   │   ├── risk_engine.dart             # noisy-OR, combo, override, level, confidence
│   │   │   └── combo_evaluator.dart
│   │   ├── extraction/
│   │   │   ├── entity_extractor.dart        # URL, HP, rekening dari teks
│   │   │   └── bank_account_patterns.dart
│   │   ├── analyzers/
│   │   │   ├── apk_signal_mapper.dart       # ApkReport → Signal[]
│   │   │   ├── link_local_analyzer.dart     # aturan struktur URL (offline)
│   │   │   ├── text_analyzer.dart           # pola modus pada teks
│   │   │   └── lender_matcher.dart          # fuzzy match pinjol
│   │   └── scan/
│   │       └── scan_orchestrator.dart       # pipeline multi-entitas
│   └── features/
│       ├── share_intake/
│       ├── home/
│       ├── scan/                            # layar progres pemeriksaan
│       ├── ocr_review/                      # koreksi entitas hasil OCR
│       ├── result/
│       ├── evidence_pdf/
│       ├── history/
│       ├── modus_library/
│       ├── auth/
│       ├── report/
│       ├── dispute/
│       ├── guardian/
│       └── settings/
│           └── (setiap fitur: data/ · application/ · presentation/)
└── test/
    ├── domain/                              # unit test RiskEngine, extractor, matcher
    └── fixtures/                            # korpus uji (JSON)
```

Struktur per fitur:

```
features/<fitur>/
├── data/            # repository impl, remote/local data source, DTO
├── application/     # provider/notifier Riverpod (state & use case)
└── presentation/    # screen & widget
```

### 5.2 `backend/`

```
backend/
├── app/
│   ├── Http/
│   │   ├── Controllers/Api/V1/      # tipis: validasi → action → resource
│   │   ├── Requests/Api/V1/         # Form Request
│   │   ├── Resources/V1/            # API Resource (bentuk JSON)
│   │   └── Middleware/              # ForceJson, dsb.
│   ├── Actions/                     # satu kelas = satu use case
│   │   ├── Reports/SubmitReport.php
│   │   ├── Reports/RecomputeIdentifierStatus.php
│   │   ├── Disputes/SubmitDispute.php
│   │   ├── Guardian/CreateInvite.php
│   │   ├── Guardian/AcceptInvite.php
│   │   └── Guardian/DispatchAlert.php
│   ├── Services/
│   │   ├── Signals/
│   │   │   ├── LinkSignalService.php        # orkestrasi pemeriksaan tautan
│   │   │   ├── IdentifierSignalService.php
│   │   │   └── HashSignalService.php
│   │   ├── Link/
│   │   │   ├── SafeUrlFetcher.php           # redirect manual + SSRF guard
│   │   │   ├── SsrfGuard.php
│   │   │   ├── DomainInspector.php          # eTLD+1, typosquat, homograf, TLD
│   │   │   └── BrandRegistry.php            # merek & domain resmi
│   │   ├── Identifier/
│   │   │   ├── IdentifierNormalizer.php
│   │   │   └── BlindIndexer.php             # HMAC-SHA256
│   │   ├── Rules/RulesPackBuilder.php       # susun paket aturan + versi
│   │   └── Reputation/
│   │       ├── ReputationSource.php         # interface
│   │       └── LocalReportSource.php        # implementasi DB lokal
│   ├── Clients/                             # adapter layanan eksternal
│   │   ├── SafeBrowsing/{SafeBrowsingClient, GoogleSafeBrowsingClient, FakeSafeBrowsingClient}.php
│   │   ├── VirusTotal/{VirusTotalClient, HttpVirusTotalClient, FakeVirusTotalClient}.php
│   │   ├── Rdap/{RdapClient, HttpRdapClient}.php
│   │   └── Push/{PushNotifier, FcmPushNotifier, LogPushNotifier}.php
│   ├── Data/                                # DTO: Signal, LinkCheckResult, dll.
│   ├── Enums/                               # SignalCode, IdentifierType, ReportStatus, Role, ...
│   ├── Jobs/
│   │   ├── SendGuardianAlertPush.php
│   │   └── RecomputeIdentifierStatusJob.php
│   ├── Models/
│   ├── Policies/
│   ├── Observers/                           # AuditObserver
│   ├── Filament/                            # Resources, Pages, Widgets admin
│   └── Providers/
├── config/cekdulu.php                       # ambang, batas, retensi, kunci eksternal
├── database/
│   ├── migrations/
│   ├── seeders/                             # rules, modus, brands, lenders, demo data
│   └── factories/
├── routes/
│   ├── api.php                              # prefix /api/v1
│   └── console.php                          # jadwal scheduler
├── storage/app/private/evidence/            # bukti laporan (privat)
└── tests/
    ├── Unit/                                # SsrfGuard, DomainInspector, BlindIndexer, ...
    └── Feature/                             # endpoint API
```

---

## 6. Arsitektur Aplikasi Mobile

### 6.1 Lapisan

```mermaid
flowchart TB
    P[Presentation<br/>Screen, Widget] --> A[Application<br/>Riverpod Notifier / Provider]
    A --> D[Domain<br/>RiskEngine, Analyzer, Extractor<br/>Dart murni]
    A --> R[Data<br/>Repository]
    R --> RM[Remote: Dio API]
    R --> LC[Local: Drift, Secure Storage]
    R --> PC[Platform: Kotlin Channel, ML Kit]
```

Aturan dependensi:
- **Domain** tidak mengimpor Flutter, Dio, Drift, maupun Riverpod → dapat diuji murni dan cepat.
- **Presentation** hanya berbicara dengan **Application** (provider), tidak memanggil repository langsung.
- **Data** mengubah DTO ↔ entity domain.

### 6.2 State Management (Riverpod)

- `AsyncNotifier` untuk alur asinkron (pemeriksaan, login, laporan).
- State pemeriksaan dimodelkan sebagai *sealed class* (freezed):

```dart
@freezed
sealed class ScanState with _$ScanState {
  const factory ScanState.preparing() = _Preparing;
  const factory ScanState.reviewEntities(List<Entity> entities) = _ReviewEntities; // khusus OCR
  const factory ScanState.running(List<StepProgress> steps) = _Running;
  const factory ScanState.done(ScanVerdict verdict) = _Done;
  const factory ScanState.failed(Failure failure) = _Failed;
}
```

- Provider global: `authStateProvider`, `rulesPackProvider`, `connectivityProvider`, `apiClientProvider`, `databaseProvider`.

### 6.3 Navigasi (go_router)

> Tabel ini merangkum rute inti. **Daftar rute lengkap dan acuan final ada di `DESIGN.md` §3** (termasuk onboarding, input manual, akun, dan menu Lainnya). Navigasi utama memakai `StatefulShellRoute` dengan 4 tab: Periksa, Riwayat, Pendamping, Lainnya.

| Rute | Layar | Catatan |
|---|---|---|
| `/` | Beranda | — |
| `/scan` | Progres pemeriksaan | Menerima `ScanInput` via `extra` |
| `/scan/review` | Koreksi entitas OCR | — |
| `/result/:id` | Hasil | Dari riwayat lokal |
| `/result/:id/emergency` | Panduan "Saya sudah telanjur" | — |
| `/evidence/:id` | Formulir & pratinjau PDF | — |
| `/history` | Riwayat | — |
| `/modus`, `/modus/:code` | Pustaka modus | — |
| `/auth/login`, `/auth/register`, `/auth/forgot` | Autentikasi | Parameter `from` untuk kembali ke konteks |
| `/report/new` | Formulir laporan | Butuh login (redirect guard) |
| `/report/mine` | Laporan saya | Butuh login |
| `/dispute/new` | Sanggahan | Butuh login |
| `/guardian` | Ringkasan pendamping | Butuh login |
| `/guardian/invite`, `/guardian/join`, `/guardian/alerts` | Pairing & peringatan | Butuh login |
| `/settings`, `/settings/privacy` | Pengaturan | — |

*Redirect guard* go_router membaca `authStateProvider`; rute bertanda "Butuh login" dialihkan ke `/auth/login?from=<rute>`.

### 6.4 Share Intake

```mermaid
flowchart LR
    I[Intent masuk] --> K{Jenis intent}
    K -->|SEND text/plain| T[ScanInput.text]
    K -->|SEND / SEND_MULTIPLE image/*| IMG[ScanInput.images]
    K -->|SEND / VIEW APK| AP[ScanInput.apk]
    AP --> CP[FileImportChannel:<br/>salin content:// ke cache]
    IMG --> CP
    T --> R[go_router → /scan]
    CP --> R
```

- `SEND`, `SEND_MULTIPLE`, dan `ACTION_VIEW` ditangani di `MainActivity.kt` (`intake/SharedIntake.kt`) lalu diteruskan ke Dart melalui MethodChannel `cekdulu/intake`: metode `initial` untuk cold start, event `shared` untuk warm start.
- URI `content://` **selalu disalin** ke `cacheDir/incoming/` melalui `ContentResolver` karena izin akses URI dari aplikasi pengirim bersifat sementara.
- Pembersih cache berjalan saat aplikasi dibuka: hapus berkas di `incoming/` berumur > 24 jam.

### 6.5 Platform Channel: `ApkInspector`

Kontrak (MethodChannel `cekdulu/apk`, metode `inspect`):

```
Input : { "path": String, "originalName": String }
Output: {
  "parseable": bool,
  "packageName": String?, "label": String?, "versionName": String?,
  "minSdk": int?, "targetSdk": int?,
  "permissions": [String],
  "services":  [{ "name": String, "permission": String? }],
  "receivers": [{ "name": String, "permission": String? }],
  "sizeBytes": int, "sha256": String, "originalName": String
}
```

Implementasi (Kotlin):
- `getPackageArchiveInfo(path, flags)` dengan `GET_PERMISSIONS | GET_SERVICES | GET_RECEIVERS` (memakai `PackageInfoFlags` pada API 33+).
- Label dibaca setelah mengisi `applicationInfo.sourceDir` dan `publicSourceDir` dengan path berkas.
- SHA-256 dihitung **streaming** (buffer 64 KB) di Kotlin, bukan di Dart, agar tidak memuat seluruh APK ke memori.
- Dijalankan di thread latar (coroutine `Dispatchers.IO`).
- Exception apa pun → `parseable: false` (tidak membuat aplikasi crash).

### 6.6 Penyimpanan Lokal (Drift)

| Tabel lokal | Isi |
|---|---|
| `scan_history` | id (UUID), jenis input, ringkasan, level, skor, keyakinan, kode modus, `verdict_json`, `rules_version`, dibuat_pada |
| `rules_cache` | versi & isi paket aturan (JSON) |
| `outbox` | antrean kiriman tertunda saat offline: peringatan pendamping, telemetri |

Detail skema lokal dijelaskan di `ERD.md` bagian "Basis Data Lokal".

Implementasi saat ini: `scan_history` dan `app_settings` di Drift. Paket aturan yang diunduh disimpan sebagai berkas `rules_pack.json` di direktori dukungan aplikasi (pengganti `rules_cache`), PDF langsung dibagikan/disimpan lewat lembar sistem (tanpa `pdf_exports`), dan antrean peringatan pendamping (`outbox`) disimpan sebagai JSON di `app_settings` (kunci `guardian_outbox`), dikirim ulang saat aplikasi dibuka; peringatan lebih dari 24 jam dibuang karena server menolaknya.

Mode Pendamping (M7): server mengirim push FCM bila `FCM_CREDENTIALS` diisi; tanpa itu (dan selama aplikasi belum memakai Firebase) pendamping menerima kabar lewat *polling* `GET /guardian/overview` setiap 5 menit, saat tab Pendamping dibuka, dan setiap 5 detik selama kode undangan tampil. Pendaftaran token (`PUT /devices/fcm-token`) menunggu proyek Firebase; `device_id` aplikasi saat ini bukan UUID, jadi perlu diganti saat itu.

---

## 7. Arsitektur Backend

### 7.1 Lapisan

```mermaid
flowchart LR
    RQ[Request] --> MW[Middleware<br/>auth:sanctum, throttle, ForceJson]
    MW --> FR[Form Request<br/>validasi]
    FR --> C[Controller<br/>tipis]
    C --> AC[Action / Service]
    AC --> M[Eloquent Model]
    AC --> CL[Client eksternal<br/>via interface]
    AC --> J[Job antrean]
    C --> RS[API Resource] --> RP[Response JSON]
```

Aturan:
- **Controller** tidak berisi logika bisnis; hanya memanggil Action/Service dan mengembalikan Resource.
- **Client eksternal** selalu di balik interface dan di-*bind* di `AppServiceProvider`; versi `Fake*` dipakai saat pengujian dan saat API key tidak tersedia.
- **Enum PHP** untuk kode sinyal, status, peran — tidak memakai string bebas.

### 7.2 Modul Backend

| Modul | Tanggung jawab | Komponen utama |
|---|---|---|
| Auth | Registrasi, login token, logout, reset kata sandi, hapus akun | Sanctum, `AuthController` |
| Rules | Menyusun & melayani paket aturan berversi | `RulesPackBuilder`, `RulesController` |
| Link Signals | Memeriksa tautan dan mengembalikan sinyal | `LinkSignalService`, `SafeUrlFetcher`, `SsrfGuard`, `DomainInspector`, Safe Browsing, RDAP |
| Hash Signals | Reputasi SHA-256 APK | `HashSignalService`, VirusTotal |
| Identifier Signals | Status laporan identifier | `IdentifierSignalService`, `BlindIndexer`, `ReputationSource` |
| Reports | Laporan, bukti, verifikasi otomatis | `SubmitReport`, `RecomputeIdentifierStatus` |
| Disputes | Sanggahan identifier | `SubmitDispute` |
| Guardian | Undangan, pairing, peringatan, push | `CreateInvite`, `AcceptInvite`, `DispatchAlert`, `PushNotifier` |
| Telemetry | Statistik anonim | `TelemetryController` |
| Admin | Peninjauan, aturan, konten, statistik, audit | Filament Resources, `AuditObserver` |

### 7.3 Pemeriksaan Tautan (LinkSignalService)

```mermaid
flowchart TB
    IN[URL masuk] --> N[Normalisasi & validasi skema]
    N --> C{Cache domain<br/>&lt; 6 jam?}
    C -->|Ya| OUT
    C -->|Tidak| F[SafeUrlFetcher:<br/>ikuti redirect maks. 5]
    F --> P[Http::pool paralel]
    P --> SB[Safe Browsing<br/>semua URL dalam rantai]
    P --> RD[RDAP<br/>umur domain akhir]
    P --> DI[DomainInspector<br/>typosquat, merek, homograf, TLD, IP]
    SB --> AGG[Gabungkan sinyal]
    RD --> AGG
    DI --> AGG
    AGG --> OUT[Response: sinyal + rantai redirect + domain akhir]
```

- **SafeUrlFetcher** memakai redirect manual (`allow_redirects: false`), timeout 3 dtk per lompatan & 8 dtk total, metode `GET` yang **dihentikan begitu header diterima** (opsi Guzzle `on_headers`), sehingga body tidak pernah diunduh; header `Content-Type`/`Content-Disposition` cukup untuk mendeteksi unduhan APK. Opsi `stream` tidak dipakai karena mengganti handler cURL dan membuat `CURLOPT_RESOLVE` (pin IP) diabaikan.
- **SsrfGuard** (lihat §10.3) dipanggil **pada setiap lompatan**.
- Kegagalan Safe Browsing/RDAP tidak menggagalkan respons; respons menandai sumber yang gagal di `sources`.

### 7.4 Verifikasi Otomatis Laporan

`RecomputeIdentifierStatus` dijalankan setiap ada laporan baru, laporan dibatalkan, atau sanggahan berubah status. Implementasi saat ini memanggilnya **langsung** setelah transaksi (satu query terindeks), sehingga demo lokal tidak butuh *queue worker*; pindahkan ke job bila bebannya bertambah:

```
jika ada sanggahan berstatus "ditinjau"          → status = under_review
jika ada sanggahan berstatus "diterima"          → status = cleared
lainnya:
  n = jumlah pelapor unik (laporan aktif, 90 hari terakhir)
  jika status dikunci moderator                   → tidak berubah
  jika n >= 3                                     → status = verified (sumber: auto)
  jika 1 <= n < 3                                 → status = reported
  jika n == 0                                     → status = none
```

Keputusan manual moderator **mengunci** status (`status_locked = true`) sehingga tidak ditimpa aturan otomatis, sampai moderator membukanya kembali.

### 7.5 Penjadwal (Scheduler)

| Tugas | Jadwal | Fungsi |
|---|---|---|
| `evidence:purge` | Harian 02:00 | Hapus bukti laporan > 90 hari setelah ditinjau |
| `guardian:purge-alerts` | Harian 02:15 | Hapus peringatan pendamping > 30 hari |
| `guardian:expire-invites` | Setiap 5 menit | Tandai undangan > 10 menit kedaluwarsa |
| `link-cache:prune` | Setiap jam | Hapus cache tautan > 6 jam |
| `reports:recompute-window` | Harian 03:00 | Hitung ulang status identifier karena jendela 90 hari bergeser |
| `sanctum:prune-expired` | Harian | Bersihkan token kedaluwarsa |

Untuk demo lokal dijalankan dengan `php artisan schedule:work` dan `php artisan queue:work`.

### 7.6 Dashboard Admin (Filament)

| Halaman/Resource | Admin | Moderator |
|---|---|---|
| Dasbor statistik (widget) | ✓ | ✓ |
| Antrean peninjauan laporan | ✓ | ✓ |
| Identifier (status, kunci manual) | ✓ | ✓ |
| Sanggahan | ✓ | ✓ |
| Aturan risiko (bobot, aktif, teks) | ✓ | — |
| Konten modus | ✓ | — |
| Merek & domain resmi | ✓ | — |
| Pinjol berizin (impor CSV) | ✓ | — |
| Pengguna & peran | ✓ | — |
| Log audit | ✓ | Hanya baca miliknya |

Otorisasi melalui **Policy** Laravel per model. Nilai identifier asli hanya didekripsi pada halaman detail, dan setiap tampilan dicatat ke `audit_logs`.

---

## 8. Pipeline Pemeriksaan & RiskEngine

### 8.1 ScanOrchestrator (mobile)

```mermaid
flowchart TB
    IN[ScanInput<br/>text / images / apk / manual] --> PRE{Jenis}
    PRE -->|apk| APK[ApkInspector<br/>Kotlin]
    PRE -->|images| OCR[ML Kit OCR] --> EXT
    PRE -->|text| EXT[EntityExtractor<br/>URL, HP, rekening, nama pinjol]
    OCR -.-> REV[Layar koreksi entitas] -.-> EXT
    PRE -->|manual| ENT[Entity tunggal]
    EXT --> ENTS[Daftar Entity]
    ENT --> ENTS

    APK --> LA1[ApkSignalMapper<br/>sinyal lokal]
    APK --> RA1[POST /signals/batch - apk_hashes<br/>sinyal VirusTotal]
    ENTS --> LA2[LinkLocalAnalyzer, TextAnalyzer,<br/>LenderMatcher - sinyal lokal]
    ENTS --> RA2[POST /signals/batch<br/>sinyal tautan & identifier]

    LA1 --> RE[RiskEngine]
    RA1 --> RE
    LA2 --> RE
    RA2 --> RE
    RE --> V[ScanVerdict<br/>per entitas + gabungan]
    V --> H[(scan_history)]
    V --> UI[Layar Hasil]
    V --> GA{Pendamping aktif &<br/>ambang terpenuhi?}
    GA -->|Ya| OB[POST /guardian/alerts<br/>atau outbox jika offline]
```

- Sinyal lokal dan permintaan ke server berjalan **paralel**; UI menampilkan progres per langkah.
- Semua sinyal server untuk satu pemeriksaan dikirim dalam **satu permintaan batch** (`/signals/batch`) agar hemat round-trip.
- Jika server tidak terjangkau dalam batas waktu, RiskEngine tetap berjalan dengan sinyal lokal dan keyakinan diturunkan.

### 8.2 Model Data Domain

```dart
enum EntityType { apk, url, phone, bankAccount, ewallet, lenderName, text }

class Signal {
  final String code;          // mis. "APK_SMS_RECEIVE"
  final double confidence;    // 0..1
  final Map<String, Object?> evidence; // detail teknis untuk ditampilkan
  final SignalSource source;  // local | server
}

class EntityVerdict {
  final Entity entity;
  final int score;            // 0..100
  final RiskLevel level;      // safe | caution | danger
  final Confidence confidence;
  final List<ScoredSignal> signals;  // terurut menurut kontribusi
  final List<String> modusCodes;     // maks. 2
  final List<String> failedSources;
}

class ScanVerdict {
  final String id;            // UUID
  final EntityVerdict overall;
  final List<EntityVerdict> entities;
  final String rulesVersion;
}
```

### 8.3 Algoritme RiskEngine

```
input : signals[], rulesPack
1. Untuk setiap sinyal, ambil aturan (bobot, override, modus, teks) dari rulesPack.
   Sinyal tanpa aturan aktif diabaikan.
2. Evaluasi aturan kombinasi terhadap kumpulan kode sinyal → tambahkan sinyal combo.
3. Jika ada sinyal override → skor = max(85, noisyOr(...)).
   Selain itu skor = round(100 × (1 − Π(1 − wᵢ·cᵢ))).
4. Level dari ambang di rulesPack (default 30 / 70).
5. Keyakinan dari kelengkapan sumber (lihat PRD §7.2).
6. Modus = 2 kode modus dengan akumulasi bobot tertinggi.
7. Urutkan sinyal menurut kontribusi marginal (wᵢ·cᵢ).
```

RiskEngine adalah fungsi **murni dan deterministik**: input yang sama selalu menghasilkan output yang sama. Ini memungkinkan pengujian berbasis korpus (golden test).

### 8.4 Paket Aturan (Rules Pack)

Dibangun backend dari tabel aturan dan disajikan sebagai satu dokumen JSON berversi:

```json
{
  "version": "2026.12.02-7",
  "thresholds": { "caution": 30, "danger": 70, "override_min": 85 },
  "signals": [
    { "code": "APK_SMS_RECEIVE", "weight": 0.45, "override": false,
      "modus": ["MOD_APK_UNDANGAN", "MOD_APK_KURIR"],
      "title": "Bisa membaca SMS masuk",
      "explanation": "Aplikasi ini bisa menangkap SMS masuk, termasuk kode OTP bank Anda." }
  ],
  "combos": [
    { "code": "COMBO_OTP_STEALER", "weight": 0.85,
      "all_of": [["APK_SMS_RECEIVE", "APK_SMS_READ"], ["APK_ACCESSIBILITY", "APK_NOTIF_LISTENER"]] }
  ],
  "text_patterns": [ { "signal": "TXT_OTP_REQUEST", "patterns": ["kirim(kan)?\\s+kode\\s+otp"] } ],
  "lure_keywords": ["undangan", "resi", "tilang", "tagihan"],
  "risky_tlds": ["xyz", "top", "icu", "click"],
  "brands": [ { "name": "BCA", "keywords": ["bca", "klikbca"], "official_domains": ["bca.co.id", "klikbca.com"], "official_packages": ["com.bca"] } ],
  "lenders": [ { "name": "…", "normalized": "…", "status": "berizin" } ],
  "modus": [ { "code": "MOD_APK_UNDANGAN", "title": "…", "summary": "…" } ]
}
```

Format `all_of`: setiap elemen adalah grup OR; semua grup harus terpenuhi (AND-of-OR).

`RulesPackBuilder` menyusun paket dari file dasar `backend/resources/rules/default_rules_pack.json` ditambah data yang dikelola admin: `risk_signals` (+ `signal_modus`), `modus`, dan `licensed_lenders`. Pola teks, daftar kata, ambang, merek, dan lembaga keuangan masih dari file dasar (belum bisa diubah dari dashboard). Versi baru hanya diterbitkan bila checksum berubah. Aset aplikasi `frontend/assets/rules/default_rules_pack.json` sama dengan file dasar (dijaga `RulesPackSyncTest`) dan menjadi cadangan sebelum aplikasi pertama kali tersinkron.

Versi dinaikkan otomatis setiap kali admin mengubah aturan, modus, merek, TLD, atau pinjol. Perangkat memeriksa versi lewat `GET /rules/version` dan mengunduh paket penuh hanya jika berbeda (ETag).

---

## 9. Alur Utama (Sequence)

### 9.1 Share APK dari WhatsApp

```mermaid
sequenceDiagram
    actor U as Pengguna
    participant WA as WhatsApp
    participant A as CekDulu (Flutter)
    participant K as Kotlin ApkInspector
    participant API as Laravel API
    participant VT as VirusTotal

    U->>WA: Bagikan "Undangan.apk"
    WA->>A: Intent SEND (content://)
    A->>K: importFile(uri) → path cache
    A->>K: inspect(path)
    K-->>A: ApkReport (izin, service, sha256)
    A->>A: ApkSignalMapper → sinyal lokal
    par Jika online
        A->>API: POST /signals/batch {apk_hashes:[sha256]}
        API->>VT: GET /files/{sha256}
        VT-->>API: statistik deteksi
        API-->>A: sinyal (APK_VT_*)
    end
    A->>A: RiskEngine → ScanVerdict
    A->>A: simpan ke scan_history, hapus file cache
    A-->>U: Layar Hasil (Bahaya + modus + langkah)
```

### 9.2 Share Pesan Multi-Entitas

```mermaid
sequenceDiagram
    actor U as Pengguna
    participant A as CekDulu
    participant API as Laravel API

    U->>A: Bagikan teks (tautan + nomor rekening)
    A->>A: EntityExtractor → [url, bankAccount]
    A->>A: TextAnalyzer, LinkLocalAnalyzer → sinyal lokal
    A->>API: POST /signals/batch {urls:[…], identifiers:[…]}
    API->>API: LinkSignalService (SSRF-safe, SB, RDAP)
    API->>API: IdentifierSignalService (blind index)
    API-->>A: sinyal per entitas
    A->>A: RiskEngine per entitas + kombinasi lintas entitas
    A-->>U: Hasil gabungan + rincian per entitas
```

### 9.3 Laporan & Verifikasi Otomatis

```mermaid
sequenceDiagram
    actor R as Pelapor
    participant A as CekDulu
    participant API as Laravel API
    participant Q as Queue Worker
    actor M as Moderator

    R->>A: Isi formulir laporan (+ bukti opsional)
    A->>API: POST /reports (multipart, Bearer token)
    API->>API: Cek batas: umur akun, 5/hari, duplikat
    API->>API: Simpan laporan, bukti ke storage privat
    API->>Q: RecomputeIdentifierStatusJob
    Q->>Q: n pelapor unik ≥ 3 → verified
    API-->>A: 201 Created (status laporan)
    M->>API: Buka antrean di Filament
    M->>API: Verifikasi / tolak (tercatat di audit_logs)
```

### 9.4 Mode Pendamping

```mermaid
sequenceDiagram
    actor S as Bu Sri (didampingi)
    actor D as Dimas (pendamping)
    participant AS as App Bu Sri
    participant AD as App Dimas
    participant API as Laravel API
    participant F as FCM

    S->>AS: Buat undangan
    AS->>API: POST /guardian/invites
    API-->>AS: kode 6 digit + QR (10 menit)
    D->>AD: Pindai QR / masukkan kode
    AD->>API: POST /guardian/invites/redeem
    API-->>AS: (polling/push) permintaan konfirmasi
    S->>AS: Setujui
    AS->>API: POST /guardian/links/{id}/approve
    Note over AS,AD: Tautan aktif

    S->>AS: Memeriksa APK → Bahaya
    AS->>API: POST /guardian/alerts {jenis, level, modus, waktu}
    API->>F: Kirim push ke token FCM Dimas
    F-->>AD: Notifikasi "Ibu Sri menemukan risiko BAHAYA"
    D->>AD: Ketuk → daftar peringatan → Telepon
```

---

## 10. Arsitektur Keamanan

### 10.1 Autentikasi & Otorisasi

| Klien | Mekanisme | Penyimpanan kredensial |
|---|---|---|
| Aplikasi mobile | Sanctum personal access token (`Authorization: Bearer`), nama token = ID perangkat, kedaluwarsa 30 hari | `flutter_secure_storage` (Android Keystore) |
| Dashboard admin | Session guard `web`, hanya pengguna dengan peran `admin`/`moderator` (`FilamentUser::canAccessPanel`) | Cookie session |

Satu tabel `users` dengan kolom `role` (`user`, `moderator`, `admin`). Endpoint publik pemeriksaan tidak memerlukan token.

### 10.2 Rate Limiting

Didefinisikan di `AppServiceProvider` (`RateLimiter::for`):

| Nama | Batas | Kunci |
|---|---|---|
| `signals` | 60/menit | IP (atau user ID bila login) |
| `auth` | 5/menit | IP + email |
| `reports` | 5/hari | user ID |
| `guardian-invite` | 5/jam | user ID |
| `telemetry` | 120/jam | IP |

### 10.3 Proteksi SSRF

`SsrfGuard::assertSafe(string $url)` dijalankan **sebelum setiap lompatan**:

1. Skema hanya `http`/`https`; port hanya 80/443.
2. Host dikonversi ke ASCII (punycode) lalu di-resolve DNS (A & AAAA).
3. **Semua** IP hasil resolve diperiksa; tolak jika termasuk: loopback (`127.0.0.0/8`, `::1`), privat (`10/8`, `172.16/12`, `192.168/16`, `fc00::/7`), link-local (`169.254/16`, `fe80::/10`, termasuk alamat metadata cloud), CGNAT (`100.64/10`), `0.0.0.0/8`, multicast, dan reserved.
4. Permintaan dilakukan ke **IP yang sudah divalidasi** (opsi cURL `CURLOPT_RESOLVE`) untuk mencegah *DNS rebinding*.
5. Batas: 5 redirect, 3 dtk/lompatan, 8 dtk total, 64 KB body.

### 10.4 Perlindungan Data Identifier

```
nilai_normal  = IdentifierNormalizer::normalize(type, value, bank?)
blind_index   = HMAC-SHA256(IDENTIFIER_HMAC_KEY, type + ":" + nilai_normal)   → kolom terindeks
nilai_enkripsi= Crypt::encryptString(nilai_normal)                              → cast "encrypted"
nilai_samar   = mask(nilai_normal)                                              → mis. "0812****7890"
```

- `IDENTIFIER_HMAC_KEY` **terpisah** dari `APP_KEY` sehingga rotasi `APP_KEY` tidak merusak indeks.
- Nilai identifier tidak pernah ditulis ke log (middleware penyaring log & `$hidden` di model).

### 10.5 Bukti Laporan

- Disimpan di disk `local` (`storage/app/private/evidence/{report_id}/`), **tidak** di disk `public`.
- Validasi: hanya `jpg/png/webp`, maks. 5 MB per berkas, maks. 3 berkas; nama berkas diganti UUID; metadata EXIF dibuang saat disimpan.
- Diakses moderator melalui rute bertanda tangan berumur 5 menit yang dilindungi Policy.

### 10.6 Keamanan Aplikasi Mobile

- Tidak ada API key pihak ketiga di aplikasi (kecuali konfigurasi `google-services.json` untuk FCM, yang memang bersifat publik).
- `network_security_config`: cleartext hanya untuk `127.0.0.1`, `10.0.2.2`, dan IP LAN dev pada **build debug**.
- Tidak meminta izin `REQUEST_INSTALL_PACKAGES`, `READ_SMS`, atau izin sensitif lain. Izin yang dipakai: `INTERNET`, `POST_NOTIFICATIONS` (Android 13+), `CAMERA` (hanya untuk pindai QR, diminta saat dibutuhkan).
- Berkas masuk disimpan di `cacheDir` privat aplikasi.

### 10.7 Log Audit

`AuditObserver` dan helper `Audit::log()` mencatat: aktor, aksi (`report.verified`, `identifier.revealed`, `rule.updated`, dst.), subjek, nilai sebelum/sesudah (tanpa data sensitif), IP, waktu. Tabel `audit_logs` bersifat *append-only* (tidak ada aksi update/delete di panel).

---

## 11. Strategi Offline & Caching

| Data | Sumber kebenaran | Cache perangkat | Kebijakan |
|---|---|---|---|
| Paket aturan | Server | `rules_cache` + aset bawaan | Cek versi saat aplikasi dibuka; unduh bila berbeda |
| Pinjol berizin, merek, modus | Server (bagian paket aturan) | Sama dengan paket aturan | Sama |
| Riwayat pemeriksaan | Perangkat | `scan_history` | Retensi default 90 hari |
| Hasil cek tautan | Server | — | Cache server 6 jam per URL final |
| Hasil hash VirusTotal | Server | — | Cache server 24 jam per hash |
| Peringatan pendamping & telemetri | Server | `outbox` | Dikirim ulang saat online (backoff eksponensial, maks. 24 jam) |
| Token auth | Server | Secure storage | Dihapus saat logout/401 |

Perilaku saat offline:

| Jenis pemeriksaan | Berjalan? | Keyakinan maksimal |
|---|---|---|
| APK | Ya (tanpa VirusTotal) | Sedang |
| Teks | Ya | Sedang |
| OCR | Ya (ekstraksi + analisis teks + pinjol) | Sedang |
| Tautan | Hanya aturan struktur URL | Rendah |
| Nomor/rekening | Tidak (tampil pesan + tautan pintas) | — |

---

## 12. Penanganan Error

### 12.1 Backend

Seluruh error API memakai satu format (detail di `API.md`):

```json
{
  "error": {
    "code": "RATE_LIMITED",
    "message": "Terlalu banyak permintaan. Coba lagi dalam 30 detik.",
    "details": { "retry_after": 30 }
  }
}
```

- Handler exception terpusat di `bootstrap/app.php` memetakan `ValidationException` → `VALIDATION_FAILED` (422), `AuthenticationException` → `UNAUTHENTICATED` (401), `AuthorizationException` → `FORBIDDEN` (403), `ModelNotFoundException` → `NOT_FOUND` (404), `ThrottleRequestsException` → `RATE_LIMITED` (429), lainnya → `INTERNAL_ERROR` (500) tanpa detail internal.
- Pesan error berbahasa Indonesia dan dapat langsung ditampilkan.

### 12.2 Mobile

```dart
sealed class Failure {
  const Failure(this.message);
  final String message;
}
class NetworkFailure extends Failure { … }      // tidak ada koneksi / timeout
class ServerFailure extends Failure { final String code; … }
class UnauthorizedFailure extends Failure { … } // → logout & arahkan ke login
class ValidationFailure extends Failure { final Map<String, List<String>> fields; … }
class PlatformFailure extends Failure { … }     // channel Kotlin / ML Kit
```

- Repository mengembalikan `Result<T>` (sukses/gagal), bukan melempar exception ke UI.
- Interceptor Dio: menambahkan token, mengubah respons error ke `ServerFailure`, menangani 401 global.
- Pada pipeline pemeriksaan, kegagalan sumber jaringan **tidak** menjadi error layar penuh; hanya dicatat di `failedSources` dan menurunkan keyakinan.

---

## 13. Konfigurasi & Lingkungan

### 13.1 Backend (`.env`)

```
APP_ENV=local
APP_URL=http://127.0.0.1:8000
DB_CONNECTION=mysql
DB_DATABASE=cekdulu
QUEUE_CONNECTION=database
MAIL_MAILER=log

IDENTIFIER_HMAC_KEY=base64:...         # php artisan cekdulu:generate-hmac-key
SAFE_BROWSING_API_KEY=...
VIRUSTOTAL_API_KEY=...
FIREBASE_CREDENTIALS=storage/app/private/firebase.json

CEKDULU_FAKE_EXTERNALS=false           # true → pakai Fake*Client (tanpa internet/kuota)
```

`config/cekdulu.php` memuat konstanta bisnis: ambang verifikasi (3 pelapor / 90 hari), batas laporan harian, umur minimal akun, retensi, batas redirect, dll.

### 13.2 Mobile (`--dart-define`)

```
flutter run --dart-define=API_BASE_URL=http://127.0.0.1:8000/api/v1
```

### 13.3 Topologi Demo Lokal

```
Terminal 1: php artisan serve --host=0.0.0.0 --port=8000
Terminal 2: php artisan queue:work
Terminal 3: php artisan schedule:work
Terminal 4: adb reverse tcp:8000 tcp:8000      # HP via USB
Browser   : http://127.0.0.1:8000/admin         # dashboard Filament
```

Untuk Mode Pendamping dengan dua perangkat: perangkat kedua (emulator) memakai `http://10.0.2.2:8000/api/v1`.

### 13.4 Data Seed

| Seeder | Isi |
|---|---|
| `RulesSeeder` | Seluruh sinyal & kombinasi dari PRD §7 |
| `ModusSeeder` | 11 modus awal |
| `BrandSeeder` | Bank, e-wallet, kurir, marketplace, instansi beserta domain & paket resmi |
| `LenderSeeder` | Impor CSV pinjol berizin |
| `AdminSeeder` | 1 admin, 1 moderator |
| `DemoSeeder` | Pengguna demo, identifier fiktif dengan beragam status laporan |

---

## 14. Strategi Pengujian

| Lapisan | Alat | Cakupan wajib |
|---|---|---|
| Domain mobile | `flutter_test` | RiskEngine (noisy-OR, combo, override, level, keyakinan), EntityExtractor, normalisasi nomor, LenderMatcher, TextAnalyzer |
| Korpus (golden test) | `flutter_test` + `test/fixtures/` | Setiap sampel korpus → level yang diharapkan; laporan metrik deteksi/positif palsu |
| Widget | `flutter_test` | Layar Hasil (level, temuan, aksesibilitas label) |
| Kotlin | Uji manual terstruktur + APK dummy | ApkInspector pada APK normal, berbahaya tiruan, dan rusak |
| Backend unit | Pest | `SsrfGuard`, `DomainInspector`, `BlindIndexer`, `IdentifierNormalizer`, `RecomputeIdentifierStatus`, `RulesPackBuilder` |
| Backend feature | Pest + `Http::fake()` | Semua endpoint `/api/v1`: sukses, validasi, otorisasi, rate limit |
| End-to-end | Manual (skenario PRD §10.3) | 7 skenario demo |

---

## 15. Catatan Keputusan Arsitektur (ADR)

### ADR-001 — Android-only, Flutter
**Konteks:** analisis APK tidak relevan di iOS; waktu pengerjaan solo. **Keputusan:** fokus Android. **Konsekuensi:** dapat memakai `PackageManager` & intent Android secara penuh.

### ADR-002 — Server menyediakan sinyal, perangkat menghitung skor
**Konteks:** APK, OCR, dan teks harus berfungsi offline; tautan & identifier butuh server. Dua implementasi skor (PHP & Dart) berisiko tidak konsisten.
**Keputusan:** satu RiskEngine di Dart (perangkat). Server hanya mengembalikan sinyal; bobot & aturan didistribusikan dari server lewat paket aturan.
**Konsekuensi:** hasil konsisten online/offline; aturan tetap terkelola terpusat; server tidak menyimpan hasil pemeriksaan per pengguna (privasi). Statistik admin diperoleh dari telemetri anonim yang dikirim perangkat.

### ADR-003 — Analisis APK di perangkat, hanya hash dikirim
**Keputusan:** `getPackageArchiveInfo` via Kotlin; hanya SHA-256 ke server. **Alasan:** privasi, ukuran berkas, tidak perlu menyimpan malware di server.

### ADR-004 — MySQL
**Keputusan:** MySQL 8 untuk kemudahan pengembangan. Pencocokan fuzzy nama pinjol dilakukan di Dart (perangkat) terhadap daftar dari paket aturan, sehingga tidak bergantung pada fitur database khusus.

### ADR-005 — Blind index + enkripsi untuk identifier
**Keputusan:** HMAC-SHA256 dengan kunci terpisah untuk pencarian, enkripsi untuk nilai asli. **Alasan:** hash biasa rentan dibobol dengan mencoba semua kemungkinan nomor; moderator tetap perlu membaca nilai asli.

### ADR-006 — Tidak mengintegrasikan cekrekening.id / Kredibel secara otomatis
**Keputusan:** hanya tautan pintas. **Alasan:** tidak ada API publik terdokumentasi; scraping rapuh dan tidak etis. Interface `ReputationSource` disiapkan untuk integrasi resmi di masa depan.

### ADR-007 — FCM hanya sebagai jalur pengiriman push
**Keputusan:** FCM dipakai untuk pengiriman notifikasi; seluruh data tetap di Laravel + MySQL; polling sebagai cadangan. **Alasan:** satu-satunya cara push yang andal di Android; tidak bertentangan dengan larangan BaaS karena FCM tidak menyimpan data aplikasi.

### ADR-008 — Filament untuk dashboard admin
**Keputusan:** Filament di dalam proyek Laravel. **Alasan:** produktif, aman (memakai Policy Laravel), dan tetap berada di folder `backend/` sehingga pemisahan frontend–backend terjaga.

### ADR-009 — Adapter + Fake untuk layanan eksternal
**Keputusan:** setiap layanan eksternal di balik interface dengan implementasi `Fake*`. **Alasan:** pengujian tanpa jaringan, demo tetap berjalan saat kuota habis (`CEKDULU_FAKE_EXTERNALS=true`).
