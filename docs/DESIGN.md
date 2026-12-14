# DESIGN — CekDulu

> Panduan desain produk: arsitektur informasi, daftar layar, alur pengguna, wireframe, design system, aksesibilitas, dan penulisan teks antarmuka.

| Atribut | Nilai |
|---|---|
| Versi dokumen | 1.0 (Draft — akan direvisi saat implementasi) |
| Tanggal | 2 Desember 2026 |
| Acuan | `PRD.md`, `ARCHITECTURE.md`, `API.md` v1.0 |
| Platform | Android, Material 3 (Flutter) |

---

## Daftar Isi

1. [Prinsip Desain](#1-prinsip-desain)
2. [Arsitektur Informasi](#2-arsitektur-informasi)
3. [Daftar Layar](#3-daftar-layar)
4. [Alur Pengguna](#4-alur-pengguna)
5. [Wireframe Layar Utama](#5-wireframe-layar-utama)
6. [Design System](#6-design-system)
7. [Komponen](#7-komponen)
8. [Aksesibilitas](#8-aksesibilitas)
9. [Penulisan Teks Antarmuka (UX Writing)](#9-penulisan-teks-antarmuka-ux-writing)
10. [Notifikasi](#10-notifikasi)
11. [Tata Letak PDF Bukti](#11-tata-letak-pdf-bukti)
12. [Dashboard Admin](#12-dashboard-admin)
13. [Aset Visual](#13-aset-visual)
14. [Catatan untuk Revisi](#14-catatan-untuk-revisi)

---

## 1. Prinsip Desain

| # | Prinsip | Wujud di antarmuka |
|---|---|---|
| 1 | **Jawab dulu, jelaskan kemudian** | Layar hasil selalu dibuka dengan level + satu kalimat keputusan ("Jangan instal"); detail teknis disembunyikan di bawah |
| 2 | **Rancang untuk Bu Sri** | Teks besar, satu aksi utama per layar, tanpa istilah teknis tanpa penjelasan, tanpa gestur tersembunyi |
| 3 | **Tenang, bukan menakut-nakuti** | Warna bahaya dipakai seperlunya; nada kalimat tegas tetapi tidak panik; selalu ada langkah berikutnya |
| 4 | **Jujur tentang ketidakpastian** | Tingkat keyakinan selalu terlihat; tidak pernah menulis "100% aman" |
| 5 | **Privasi terlihat** | Aplikasi memberi tahu apa yang diproses di HP dan apa yang dikirim ("Diperiksa di HP Anda — file tidak dikirim") |
| 6 | **Tidak bergantung pada warna** | Level risiko = warna + ikon + teks |

---

## 2. Arsitektur Informasi

### 2.1 Navigasi Utama

**Bottom navigation, 4 tab** — label selalu tampil (tidak hanya ikon).

| Tab | Ikon (Material Symbols Rounded) | Isi |
|---|---|---|
| **Periksa** | `shield_search` / `search` | Beranda & semua cara memulai pemeriksaan |
| **Riwayat** | `history` | Pemeriksaan sebelumnya (lokal) |
| **Pendamping** | `family_restroom` | Mode Pendamping (butuh login) |
| **Lainnya** | `menu` | Akun, laporan saya, pustaka modus, pengaturan, bantuan |

Layar pemeriksaan & hasil dibuka **di atas** tab (tanpa bottom navigation) agar fokus pada satu tugas.

### 2.2 Peta Situs

```mermaid
flowchart TB
    ROOT[CekDulu] --> T1[Periksa]
    ROOT --> T2[Riwayat]
    ROOT --> T3[Pendamping]
    ROOT --> T4[Lainnya]

    T1 --> I1[Tempel teks / link]
    T1 --> I2[Ketik nomor]
    T1 --> I3[Pilih file APK]
    T1 --> I4[Pilih screenshot]
    T1 --> TIP[Cara pakai dari WhatsApp]
    I1 & I2 & I3 & I4 --> SC[Pemeriksaan]
    SHARE[Share / Buka dengan<br/>dari aplikasi lain] --> SC
    I4 --> OCR[Koreksi hasil baca gambar] --> SC
    SC --> RES[Hasil]
    RES --> FIND[Detail temuan]
    RES --> EMG[Saya sudah telanjur…]
    RES --> PDF[Buat bukti PDF]
    RES --> REP[Laporkan]
    RES --> MOD[Detail modus]

    T2 --> RES

    T3 --> G0[Belum login → ajakan login]
    T3 --> G1[Pendamping saya]
    T3 --> G2[Orang yang saya dampingi]
    G1 --> GI[Buat kode undangan]
    G2 --> GJ[Gabung dengan kode/QR]
    G2 --> GA[Peringatan]

    T4 --> AK[Akun]
    T4 --> LS[Laporan & sanggahan saya]
    T4 --> PM[Pustaka modus]
    T4 --> ST[Pengaturan]
    T4 --> HLP[Cara kerja & privasi]
    T4 --> CH[Kanal pelaporan resmi]
```

---

## 3. Daftar Layar

| ID | Layar | Rute | Login | PRD |
|---|---|---|---|---|
| **Pembuka** |||||
| S-01 | Splash | — | — | — |
| S-02 | Onboarding (3 halaman) | `/onboarding` | — | — |
| S-03 | Persetujuan privasi & statistik anonim | `/onboarding/privacy` | — | F-17 |
| **Pemeriksaan** |||||
| S-10 | Beranda Periksa | `/` | — | F-02 |
| S-11 | Tempel teks / link | `/input/text` | — | F-02 |
| S-12 | Ketik nomor | `/input/identifier` | — | F-02, F-05 |
| S-13 | Progres pemeriksaan | `/scan` | — | F-01, F-03–F-08 |
| S-14 | Koreksi hasil baca gambar (OCR) | `/scan/review` | — | F-06 |
| S-15 | Hasil — satu entitas | `/result/:id` | — | F-09 |
| S-16 | Hasil — multi-entitas | `/result/:id` | — | F-09 |
| S-17 | Detail temuan (bottom sheet) | — | — | F-09 |
| S-18 | Panduan "Saya sudah telanjur…" | `/result/:id/emergency` | — | F-09 |
| S-19 | Formulir & pratinjau bukti PDF | `/evidence/:id` | — | F-10 |
| **Riwayat & Edukasi** |||||
| S-20 | Riwayat | `/history` | — | F-11 |
| S-21 | Pustaka modus | `/modus` | — | F-15 |
| S-22 | Detail modus | `/modus/:code` | — | F-15 |
| S-23 | Kanal pelaporan resmi | `/channels` | — | F-10 |
| **Akun** |||||
| S-30 | Masuk | `/auth/login` | — | F-12 |
| S-31 | Daftar | `/auth/register` | — | F-12 |
| S-32 | Lupa kata sandi | `/auth/forgot` | — | F-12 |
| S-33 | Atur ulang kata sandi | `/auth/reset` | — | F-12 |
| S-34 | Profil akun | `/account` | ✓ | F-12 |
| S-35 | Hapus akun | `/account/delete` | ✓ | F-12 |
| S-36 | Lembar ajakan login (bottom sheet) | — | — | F-12 |
| **Laporan** |||||
| S-40 | Formulir laporan | `/report/new` | ✓ | F-13 |
| S-41 | Laporan saya | `/report/mine` | ✓ | F-13 |
| S-42 | Detail laporan | `/report/:uuid` | ✓ | F-13 |
| S-43 | Formulir sanggahan | `/dispute/new` | ✓ | F-13 |
| S-44 | Sanggahan saya & detail | `/dispute/mine`, `/dispute/:uuid` | ✓ | F-13 |
| **Pendamping** |||||
| S-50 | Beranda Pendamping | `/guardian` | ✓ | F-14 |
| S-51 | Buat kode undangan (kode + QR) | `/guardian/invite` | ✓ | F-14 |
| S-52 | Gabung sebagai pendamping (pindai/ketik) | `/guardian/join` | ✓ | F-14 |
| S-53 | Konfirmasi pendamping baru (dialog) | — | ✓ | F-14 |
| S-54 | Daftar peringatan | `/guardian/alerts` | ✓ | F-14 |
| S-55 | Pengaturan pendampingan | `/guardian/settings` | ✓ | F-14 |
| **Lainnya** |||||
| S-60 | Menu Lainnya | `/more` | — | — |
| S-61 | Pengaturan (ukuran teks, riwayat, offline, statistik) | `/settings` | — | F-17 |
| S-62 | Cara kerja & kebijakan privasi | `/settings/privacy` | — | F-17 |
| S-63 | Tentang & koneksi server | `/settings/about` | — | — |

**Total: 39 layar/komponen layar** + halaman dashboard admin (§12).

---

## 4. Alur Pengguna

### 4.1 Share APK dari WhatsApp (alur utama)

```mermaid
flowchart TB
    A[Chat WhatsApp berisi<br/>Undangan.apk] --> B[Tekan lama → Bagikan<br/>atau ketuk file → Buka dengan]
    B --> C[Pilih CekDulu]
    C --> D[S-13 Progres<br/>'Membaca file di HP Anda…']
    D --> E{Online?}
    E -->|Ya| F[+ cek reputasi file]
    E -->|Tidak| G[Lanjut dengan aturan di HP]
    F --> H[S-15 Hasil]
    G --> H
    H --> I{Level}
    I -->|Bahaya| J[Aksi utama: Hapus file & blokir pengirim<br/>Aksi lain: Bukti PDF · Laporkan · Saya sudah telanjur]
    I -->|Waspada| K[Aksi utama: Jangan instal dulu<br/>Tanyakan ke orang tepercaya]
    I -->|Aman| L[Aksi utama: Selesai<br/>Tetap pastikan pengirim dikenal]
```

**Jumlah ketukan dari WhatsApp sampai hasil: 2** (Bagikan → CekDulu).

### 4.2 Share Pesan Berisi Link & Nomor (multi-entitas)

```mermaid
flowchart LR
    A[Pesan: 'Selamat! Klaim hadiah di bit.ly/… <br/>transfer biaya admin ke BCA 123…'] --> B[Bagikan → CekDulu]
    B --> C[S-13: daftar langkah<br/>✓ Membaca pesan<br/>⟳ Memeriksa link<br/>⟳ Memeriksa rekening]
    C --> D[S-16 Hasil gabungan: BAHAYA]
    D --> E[Kartu per item:<br/>Pesan · Link · Rekening]
    E --> F[Ketuk kartu → rincian temuan]
```

### 4.3 Screenshot → OCR → Koreksi

```mermaid
flowchart LR
    A[Bagikan screenshot<br/>iklan pinjaman] --> B[S-13 'Membaca tulisan di gambar…']
    B --> C[S-14 Koreksi:<br/>☑ Nama pinjaman: 'DanaKilat'<br/>☑ Rekening BCA 123…<br/>☑ Nomor 0812…<br/>+ Tambah · ✎ Ubah]
    C --> D[Tombol: Periksa 3 item]
    D --> E[S-16 Hasil]
```

Jika OCR tidak menemukan apa pun: tampilkan teks hasil baca + tombol **"Ketik manual"**.

### 4.4 Laporan dengan Gerbang Login

```mermaid
flowchart TB
    A[S-15 Hasil → 'Laporkan nomor ini'] --> B{Sudah login?}
    B -->|Belum| C[S-36 Lembar ajakan:<br/>'Untuk melapor, Anda perlu akun<br/>agar laporan tidak disalahgunakan']
    C --> D[Masuk / Daftar]
    D --> E[Kembali otomatis ke formulir<br/>dengan data terisi]
    B -->|Sudah| E
    E --> F{Akun < 24 jam?}
    F -->|Ya| G[Info: 'Anda bisa melapor mulai pukul 14.20 besok'<br/>+ Simpan draf]
    F -->|Tidak| H[S-40 Formulir: modus, kronologi, bukti opsional]
    H --> I[Kirim → 'Laporan terkirim, sedang ditinjau']
```

### 4.5 Menghubungkan Pendamping

```mermaid
sequenceDiagram
    actor S as Bu Sri (HP 1)
    actor D as Dimas (HP 2)
    S->>S: Tab Pendamping → "Tambah pendamping"
    S->>S: S-51 menampilkan kode 483920 + QR (10 menit)
    S-->>D: Menunjukkan QR / menyebutkan kode lewat telepon
    D->>D: Tab Pendamping → "Dampingi seseorang"
    D->>D: S-52 pindai QR / ketik kode
    D->>D: "Menunggu persetujuan Sri Wahyuni…"
    S->>S: Notifikasi + S-53 "Dimas ingin menjadi pendamping Anda. Setujui?"
    S->>S: Setujui
    D->>D: "Anda sekarang pendamping Sri Wahyuni"
```

### 4.6 Peringatan Pendamping

```mermaid
flowchart LR
    A[HP Bu Sri: hasil BAHAYA] --> B[Banner kecil di hasil:<br/>'Pendamping Anda akan diberi tahu']
    B --> C[Notifikasi di HP Dimas]
    C --> D[S-54 Peringatan:<br/>jenis, level, modus, waktu]
    D --> E[Tombol Telepon · WhatsApp]
```

Bu Sri **selalu diberi tahu** ketika pendampingnya dikabari (transparansi).

### 4.7 "Saya Sudah Telanjur…"

```mermaid
flowchart TB
    A[S-18 Pilih yang terjadi] --> B[Sudah menginstal aplikasinya]
    A --> C[Sudah membuka link & mengisi data]
    A --> D[Sudah transfer uang]
    A --> E[Sudah memberikan kode OTP]
    B & C & D & E --> F[Daftar langkah bernomor,<br/>paling mendesak di atas,<br/>dengan tombol aksi langsung:<br/>Telepon bank · Buka kanal lapor · Buat bukti PDF]
```

Isi langkah dikelola sebagai konten (bagian `if_victim` di modus + panduan umum per kejadian) dan **diverifikasi** sebelum demo.

---

## 5. Wireframe Layar Utama

> Wireframe berbentuk teks; ukuran dan jarak mengikuti §6. Lebar acuan 360 dp.

### S-10 Beranda Periksa

> Revisi Des 2026 (Super-app): kepala hijau berisi kolom "Tempel pesan, link, atau nomor…" (membuka S-11), menu 4 layanan berikon vektor di kotak berwarna lembut (Pesan & link · Nomor & rekening · File APK · Screenshot; 2 kolom pada teks > 1,3×), kartu geser "Kenali modusnya" (membuka S-22), "Terakhir dicek" (3 terbaru), lalu tip WhatsApp. Wireframe di bawah adalah versi awal.

```
┌────────────────────────────────────┐
│ CekDulu                        (?) │
│                                    │
│ Ragu dengan pesan, file,           │
│ atau nomor? Cek dulu di sini.      │
│                                    │
│ ┌────────────────────────────────┐ │
│ │ 📋  Tempel pesan atau link     │ │  ← kartu aksi besar (min. 72 dp)
│ └────────────────────────────────┘ │
│ ┌────────────────────────────────┐ │
│ │ #   Cek nomor HP / rekening    │ │
│ └────────────────────────────────┘ │
│ ┌────────────────────────────────┐ │
│ │ 📦  Cek file aplikasi (APK)    │ │
│ └────────────────────────────────┘ │
│ ┌────────────────────────────────┐ │
│ │ 🖼  Cek screenshot             │ │
│ └────────────────────────────────┘ │
│                                    │
│ ┌ Tip ───────────────────────────┐ │
│ │ Dari WhatsApp: tekan lama      │ │
│ │ pesan → Bagikan → CekDulu.     │ │
│ │ [Lihat caranya]                │ │
│ └────────────────────────────────┘ │
│                                    │
│ Terakhir diperiksa                 │
│ ✕ Undangan.apk · Bahaya · 10.12    │
│ ✓ shopee.co.id · Aman · Kemarin    │
├────────────────────────────────────┤
│ [Periksa] [Riwayat] [Pendamping] [Lainnya] │
└────────────────────────────────────┘
```

### S-13 Progres Pemeriksaan

```
┌────────────────────────────────────┐
│ ←  Memeriksa…                      │
│                                    │
│        (animasi perisai)           │
│                                    │
│ ✓ Membaca file di HP Anda          │
│ ✓ Memeriksa izin aplikasi          │
│ ⟳ Mencocokkan dengan database      │
│   antivirus…                       │
│ ○ Menyusun hasil                   │
│                                    │
│ 🔒 File diperiksa di HP Anda dan    │
│    tidak dikirim ke mana pun.      │
│                                    │
│            [Batalkan]              │
└────────────────────────────────────┘
```

Langkah yang gagal tampil sebagai `⚠ Tidak dapat memeriksa ke server — hasil memakai pemeriksaan di HP` (bukan error).

### S-15 Hasil — Bahaya (satu entitas)

```
┌────────────────────────────────────┐
│ ←  Hasil Pemeriksaan          ⋮    │
├────────────────────────────────────┤
│ ┌────────────────────────────────┐ │
│ │ ✕  BAHAYA              92/100  │ │  ← RiskHeroCard (latar merah muda,
│ │                                │ │     teks merah tua)
│ │ Jangan instal. File ini bisa   │ │
│ │ mencuri kode OTP bank Anda.    │ │
│ │                                │ │
│ │ Undangan_Pernikahan.apk        │ │
│ │ Keyakinan: Tinggi ⓘ            │ │
│ └────────────────────────────────┘ │
│                                    │
│ Yang perlu Anda lakukan            │
│ 1. Jangan buka atau instal file    │
│ 2. Hapus pesan dan file ini        │
│ 3. Blokir dan laporkan pengirim    │
│                                    │
│ [ Saya sudah telanjur menginstal ] │  ← tombol outline merah
│                                    │
│ Kenapa berbahaya? (4 temuan)       │
│ ┌────────────────────────────────┐ │
│ │ ● Pola pencuri OTP          >  │ │
│ │   Bisa membaca SMS sekaligus   │ │
│ │   mengendalikan layar          │ │
│ ├────────────────────────────────┤ │
│ │ ● Bisa mengendalikan layar  >  │ │
│ ├────────────────────────────────┤ │
│ │ ● Bisa membaca SMS masuk    >  │ │
│ ├────────────────────────────────┤ │
│ │ ● Nama file meniru dokumen  >  │ │
│ └────────────────────────────────┘ │
│                                    │
│ Modus yang mirip                   │
│ ┌────────────────────────────────┐ │
│ │ ✉ APK undangan pernikahan   >  │ │
│ └────────────────────────────────┘ │
│                                    │
│ ⓘ Hasil ini adalah indikasi dari   │
│   pemeriksaan otomatis.            │
├────────────────────────────────────┤
│ [📄 Buat Bukti PDF] [🚩 Laporkan]  │  ← sticky bottom bar
└────────────────────────────────────┘
```

### S-15 Hasil — Aman dengan keyakinan rendah

```
┌────────────────────────────────────┐
│ ┌────────────────────────────────┐ │
│ │ ✓  BELUM DITEMUKAN TANDA BAHAYA│ │
│ │                                │ │
│ │ Nomor ini belum pernah         │ │
│ │ dilaporkan di CekDulu.         │ │
│ │ Tetap berhati-hati.            │ │
│ │                                │ │
│ │ 0812****7890                   │ │
│ │ Keyakinan: Rendah ⓘ            │ │
│ └────────────────────────────────┘ │
│                                    │
│ Cek juga di tempat lain            │
│ [AduanNomor.id ↗]                  │
│ Nomor sudah disalin, tinggal tempel│
│                                    │
│ Sebelum transfer, pastikan:        │
│ • Nama pemilik sesuai di m-banking │
│ • Gunakan rekening bersama bila bisa│
└────────────────────────────────────┘
```

### S-16 Hasil — Multi-entitas

```
┌────────────────────────────────────┐
│ ┌────────────────────────────────┐ │
│ │ ✕  BAHAYA              95/100  │ │
│ │ Pesan ini kemungkinan besar    │ │
│ │ penipuan hadiah palsu.         │ │
│ │ 3 hal diperiksa · Keyakinan:   │ │
│ │ Tinggi                         │ │
│ └────────────────────────────────┘ │
│                                    │
│ Rincian                            │
│ ┌────────────────────────────────┐ │
│ │ ✕ Link   bca-promo-hadiah.xyz │ │
│ │   Bahaya · Meniru situs BCA,  >│ │
│ │   dibuat 4 hari lalu           │ │
│ ├────────────────────────────────┤ │
│ │ ✕ Rekening  BCA 123****890     │ │
│ │   Bahaya · Dilaporkan 7 orang >│ │
│ ├────────────────────────────────┤ │
│ │ ! Isi pesan                    │ │
│ │   Waspada · Menjanjikan hadiah>│ │
│ └────────────────────────────────┘ │
│ ...                                │
└────────────────────────────────────┘
```

### S-14 Koreksi Hasil Baca Gambar

```
┌────────────────────────────────────┐
│ ←  Periksa hasil baca              │
│                                    │
│ ┌───────────┐ Kami menemukan 3 hal │
│ │ (thumbnail│ di gambar. Pastikan  │
│ │  gambar)  │ sudah benar.         │
│ └───────────┘                      │
│                                    │
│ ☑ 🏷 Nama pinjaman                  │
│     DanaKilat                 ✎    │
│ ☑ 🏦 Rekening                       │
│     BCA · 1234567890          ✎    │
│ ☑ 📱 Nomor HP                       │
│     0812 3456 7890            ✎    │
│                                    │
│ [+ Tambah yang terlewat]           │
│ Lihat semua teks yang terbaca >    │
├────────────────────────────────────┤
│ [      Periksa 3 item        ]     │
└────────────────────────────────────┘
```

### S-40 Formulir Laporan

```
┌────────────────────────────────────┐
│ ←  Laporkan                        │
│                                    │
│ Yang dilaporkan                    │
│ [Rekening BCA · 123****890]  ✎     │
│                                    │
│ Jenis penipuan *                   │
│ [Penipuan jual-beli online    ▾]   │
│                                    │
│ Ceritakan singkat kejadiannya *    │
│ ┌────────────────────────────────┐ │
│ │                                │ │
│ └────────────────────────────────┘ │
│ 0/2000 · minimal 20 karakter       │
│                                    │
│ Tanggal kejadian                   │
│ [29 Nov 2026                  📅]  │
│                                    │
│ Bukti (opsional, maks. 3)          │
│ [+ Tambah gambar]                  │
│ ☐ Saya setuju bukti ini disimpan   │
│   dan dilihat peninjau CekDulu,    │
│   lalu dihapus 90 hari setelah     │
│   ditinjau.                        │
│                                    │
│ ⓘ Laporan palsu dapat merugikan    │
│   orang lain. Laporkan hanya yang  │
│   benar-benar Anda alami.          │
├────────────────────────────────────┤
│ [        Kirim Laporan       ]     │
└────────────────────────────────────┘
```

### S-50 Beranda Pendamping

```
┌────────────────────────────────────┐
│ Pendamping                     ⚙   │
│                                    │
│ ┌ Peringatan baru ───────────────┐ │
│ │ ✕ Sri Wahyuni · APK berbahaya  │ │
│ │   10 menit lalu        [Lihat] │ │
│ └────────────────────────────────┘ │
│                                    │
│ Yang saya dampingi                 │
│ ┌────────────────────────────────┐ │
│ │ 👤 Sri Wahyuni   [📞] [💬]     │ │
│ └────────────────────────────────┘ │
│ [+ Dampingi seseorang]             │
│                                    │
│ Pendamping saya (1/3)              │
│ ┌────────────────────────────────┐ │
│ │ 👤 Dimas                    ⋮  │ │
│ └────────────────────────────────┘ │
│ [+ Tambah pendamping]              │
│                                    │
│ Kabari pendamping saat:            │
│ (•) Hanya BAHAYA  ( ) Waspada juga │
│ [Jeda sementara]                   │
│                                    │
│ 🔒 Pendamping hanya melihat jenis   │
│   dan tingkat risiko — bukan isi   │
│   pesan, nomor, atau gambar Anda.  │
└────────────────────────────────────┘
```

### S-51 Kode Undangan

```
┌────────────────────────────────────┐
│ ←  Tambah pendamping               │
│                                    │
│ Minta keluarga Anda membuka        │
│ CekDulu → Pendamping →             │
│ "Dampingi seseorang", lalu:        │
│                                    │
│          ┌──────────────┐          │
│          │   ▓▓ QR ▓▓   │          │
│          └──────────────┘          │
│                                    │
│      atau ketik kode ini:          │
│         4 8 3   9 2 0              │  ← 40sp, jarak antar-digit lebar
│                                    │
│   Berlaku 9:42 lagi                │
│                                    │
│ [Bagikan kode lewat WhatsApp]      │
│ [Batalkan]                         │
└────────────────────────────────────┘
```

---

## 6. Design System

Berbasis **Material 3** (`useMaterial3: true`) dengan token kustom. Gaya visual: **Super-app** (revisi Desember 2026; mockup di kanvas "CekDulu — 5 Rekomendasi Desain (Revisi)", halaman 4), dengan kartu hasil dari arah Bank Digital. Sumber kebenaran token: `frontend/lib/app/theme/app_theme.dart`.

### 6.1 Warna

> Nilai di bawah adalah titik awal. Seluruh pasangan teks/latar **wajib diverifikasi** dengan pemeriksa kontras (target ≥ 4,5:1 untuk teks normal, ≥ 3:1 untuk teks besar & ikon) sebelum dikunci.

**Merek & netral (tema terang)**

| Token | Hex | Pemakaian |
|---|---|---|
| `primary` | `#00874F` | Tombol utama, elemen aktif (hijau super-app; lebih gelap dari #00A86B di mockup agar teks putih ≥ 4,5:1) |
| `onPrimary` | `#FFFFFF` | Teks di atas primary |
| `primaryContainer` | `#D6F5E7` | Indikator tab aktif, chip terpilih |
| `onPrimaryContainer` | `#00492D` | |
| `background` / `surface` | `#FFFFFF` / `#FFFFFF` | `surfaceContainerLow` `#F2F5F3`: isian input, kartu tip |
| `onSurface` | `#111814` | Teks utama |
| `onSurfaceVariant` | `#4A554F` | Teks sekunder |
| `outline` | `#7C8A83` | Garis tombol outline & chip |
| `outlineVariant` | `#E8ECEA` | Garis kartu, pembatas |
| Gradasi kepala beranda | `#00874F` → `#007A4C` | Kepala hijau beranda; teks putih ≥ 4,5:1 di kedua ujung |

**Warna risiko** (tidak memakai `error` bawaan Material agar makna konsisten)

| Level | `accent` (ikon, garis, tombol) | `container` (latar kartu) | `onContainer` (teks di kartu) |
|---|---|---|---|
| Bahaya | `#B3261E` | `#FCE8E6` | `#5C1410` |
| Waspada | `#8F5300` | `#FFF1DC` | `#4A2B00` |
| Aman | `#1E6B34` | `#E3F3E7` | `#0E3A1B` |
| Tidak diketahui | `#5B6360` | `#ECEFEE` | `#2B302E` |

**Tema gelap** didukung dengan menurunkan token yang sama dari `ColorScheme.fromSeed(seedColor: #00874F, brightness: dark)` dan versi gelap warna risiko (container gelap, teks terang). Prioritas implementasi: tema terang.

### 6.2 Tipografi

**Font:** *Onest* (Google Fonts, lisensi OFL) — ramah, tinggi-x besar, mudah dibaca di ukuran kecil; bobot 400–800. Di-*bundle* sebagai aset (tidak diunduh saat runtime) agar berfungsi offline. PDF bukti tetap memakai *Plus Jakarta Sans*.

| Gaya | Ukuran (sp) | Ketebalan | Tinggi baris | Pemakaian |
|---|---|---|---|---|
| `displaySmall` | 32 | 700 | 1.2 | Kode undangan, skor besar |
| `headlineSmall` | 24 | 700 | 1.3 | Level risiko di kartu hasil |
| `titleLarge` | 22 | 600 | 1.3 | Judul layar |
| `titleMedium` | 18 | 600 | 1.4 | Judul kartu & bagian |
| `bodyLarge` | 18 | 400 | 1.5 | Kalimat keputusan di hasil |
| `bodyMedium` | **16** | 400 | 1.5 | Teks isi (ukuran minimum teks isi) |
| `labelLarge` | 16 | 600 | 1.25 | Tombol |
| `bodySmall` | 15 | 400 | 1.4 | Keterangan tambahan, subjudul baris (label menu layanan beranda 14) |

**Skala teks aplikasi** (S-61), dikalikan dengan skala sistem:

| Pilihan | Pengali |
|---|---|
| Normal | 1.0 |
| Besar | 1.15 |
| Sangat besar | 1.3 |

Tata letak wajib tetap utuh hingga skala gabungan **2.0×** (lihat §8).

### 6.3 Jarak, Bentuk, Elevasi

| Token | Nilai |
|---|---|
| Grid dasar | 4 dp |
| Margin layar | `kPagePadding`: 20 dp kiri-kanan, 12 atas, 32 bawah (semua layar) |
| Jarak antar-bagian | `SectionTitle`: 24 dp, garis pemisah, 20 dp, judul, 12 dp |
| Jarak antar-kolom form | `kFieldGap` 20 dp (kolom ↔ kolom, kolom ↔ tombol/teks berikutnya) |
| Tinggi baris daftar | min. 68 dp, ada subjudul atau tidak |
| Jarak dalam kartu | 16 dp |
| Radius kartu | 20 dp (kartu hasil 26 dp) |
| Radius tombol & input | Tombol: kapsul penuh · Input: 14 dp |
| Radius chip | Kapsul penuh |
| Elevasi | Kartu datar dengan garis `outlineVariant` 1 dp. Bayangan lembut hanya untuk kartu hasil, kolom tempel di beranda, dan bottom sheet |

### 6.4 Ikon

- **Material Symbols Rounded**, ukuran 24 dp (32 dp pada kartu aksi beranda, 40 dp pada kartu hasil).
- Ikon level: Bahaya `dangerous`, Waspada `warning`, Aman `check_circle`, Tidak diketahui `help`.
- Ikon tidak pernah berdiri sendiri tanpa label pada aksi penting.

### 6.5 Gerak & Haptik

| Momen | Perilaku |
|---|---|
| Progres pemeriksaan | Langkah berubah dengan transisi 150 ms; ikon perisai beranimasi halus (loop) |
| Hasil muncul | Kartu hasil *fade + slide up* 200 ms |
| Hasil Bahaya | Satu getaran `HapticFeedback.heavyImpact` |
| Hasil Aman | `HapticFeedback.lightImpact` |
| Pengaturan sistem "kurangi animasi" | Semua animasi dekoratif dimatikan (`MediaQuery.disableAnimations`) |

---

## 7. Komponen

Komponen kustom ditempatkan di `lib/app/theme/widgets/` (atau `lib/core/ui/`) dan dipakai ulang lintas fitur.

| Komponen | Deskripsi | Aturan |
|---|---|---|
| `ActionTile` | Kartu aksi besar di beranda | Tinggi min. 72 dp, ikon 32 dp, satu baris label, seluruh kartu dapat diketuk |
| `PrimaryButton` | Tombol aksi utama | Tinggi 56 dp, lebar penuh, maks. **satu** per layar |
| `SecondaryButton` | Tombol outline | Tinggi 48 dp |
| `RiskHeroCard` | Kartu teratas layar hasil | Ikon + LEVEL (huruf kapital) + skor + kalimat keputusan + subjek + keyakinan; warna dari token risiko |
| `RiskBadge` | Lencana kecil level | Ikon + teks; dipakai di riwayat & daftar entitas |
| `ConfidencePill` | Tingkat keyakinan | Ketuk ⓘ → penjelasan arti keyakinan |
| `FindingTile` | Satu temuan | Titik warna sesuai kontribusi, judul awam, satu baris ringkasan; ketuk → bottom sheet detail teknis (S-17) |
| `EntityResultCard` | Kartu per entitas pada multi-entitas | Jenis + nilai tersamar + RiskBadge + alasan utama |
| `ModusCard` | Kartu modus | Ikon, judul, ringkasan satu baris |
| `StepProgressList` | Daftar langkah pemeriksaan | Status: menunggu ○, berjalan ⟳, selesai ✓, dilewati ⚠ |
| `PrivacyNote` | Catatan privasi kecil | Ikon gembok + satu kalimat |
| `MaskedIdentifier` | Tampilan nomor tersamar | Label TalkBack membaca "nomor berakhiran 7890" |
| `LoginGateSheet` | Ajakan login | Menjelaskan *kenapa* perlu login + tombol Masuk / Daftar / Nanti saja |
| `EmptyState` | Tampilan kosong | Ilustrasi sederhana + kalimat + satu aksi |
| `OfflineBanner` | Banner mode offline | "Anda sedang offline. Pemeriksaan file & pesan tetap bisa dilakukan." |
| `ConfirmDialog` | Dialog konfirmasi tindakan berisiko | Tombol destruktif berwarna Bahaya, teks tombol berupa kata kerja ("Hapus akun"), bukan "Ya" |
| `NumberedSteps` | Langkah bernomor (hasil, "telanjur", modus) | Satu kartu, garis pemisah antar-langkah, angka putih di lingkaran hijau `primary`; `flat: true` di dalam kartu lain (tanpa bingkai ganda); `lib/core/ui/kit.dart` |
| `MenuGroup` + `IconTile` | Baris daftar dikelompokkan dalam satu kartu, ikon di kotak berwarna lembut | Menu Lainnya, Tentang, modus |
| `IllustrationCard` | Kartu berwarna lembut + ikon besar | Layar progres (jenis kiriman), koreksi hasil baca. Warna lewat `tintPair`: tema gelap memakai warna ikon yang diredam sebagai latar dan warna pastel sebagai ikon (juga ikon layanan beranda) |
| `RiskIcon` / `BrandMark` | Ikon level di lingkaran warna level · tanda aplikasi (perisai di hijau) | Daftar riwayat, peringatan · Masuk, Tentang |
| `BottomActions` | Tombol menempel di bawah | Hasil (Bukti PDF · Selesai), Tempel pesan; bertumpuk pada teks > 1,3× |
| `SectionTitle` | Judul bagian | Bagian kedua dst. diawali garis pemisah; tanpa titik dua |
| `HistoryTile` | Satu pemeriksaan di Beranda & Riwayat | Subjek satu baris, dipotong di tengah (`shortenMiddle`, ekstensi tetap terlihat); "Waspada · 4 Des, 10.12"; di Riwayat hapus dengan geser/tekan lama + snackbar "Urungkan" |
| `ErrorState` | Gagal memuat dari server | Ikon awan, pesan, 20 dp, tombol "Coba lagi"; dipakai di Pendamping, Tambah pendamping, Peringatan, Laporan saya, Riwayat |
| `showOptionSheet` | Pilihan di bottom sheet | Satu pilihan per baris dengan garis pemisah (Tema, Jenis) |
| `OptionField` | Kolom pilihan (pengganti dropdown) | Tampil seperti kolom isian dengan ikon ▾, membuka `showOptionSheet`; dipakai untuk jenis penipuan, bank/e-wallet, jenis entitas, tingkat risiko, lama simpan riwayat. Menu dropdown bawaan Material tidak dipakai |
| Kontrol bersegmen | Pilihan 3–4 opsi (Riwayat, Cek nomor, Ukuran teks) | Lebar penuh, tanpa ikon centang; Riwayat beralih ke `OptionField` "Tingkat risiko" pada teks > 1,2× |

### 7.1 Anatomi `RiskHeroCard`

```
┌──────────────────────────────────────┐
│ Hasil pemeriksaan          ╭──────╮  │  ← bodySmall
│ Bahaya                     │  92  │  │  ← 28 sp, w800 · meteran skor ½ lingkaran
│                            skor risiko│
│ Kalimat keputusan satu-dua baris.    │  ← bodyLarge w600
│ ┌──────────────────────────────────┐ │
│ │ Subjek            Keyakinan Tinggi│ │  ← strip transparan 12%
│ └──────────────────────────────────┘ │
└──────────────────────────────────────┘
Latar: gradasi per level (`heroColors` di risk_widgets.dart) — Bahaya #D93025→#A50E0E,
Waspada #FFC94D→#F29D00 (teks gelap #3D2900), Aman #0E8549→#0B6B36. Teks ≥ 4,5:1 di
kedua ujung gradasi (diuji di theme_contrast_test.dart). Pada skala teks > 1,3× meteran
pindah ke bawah judul.
```

---

## 8. Aksesibilitas

| # | Ketentuan | Cara memenuhi |
|---|---|---|
| A1 | Kontras teks ≥ 4,5:1 | Verifikasi semua token warna (§6.1) |
| A2 | Target sentuh ≥ 48 × 48 dp | `MaterialTapTargetSize.padded`; aksi utama 56 dp |
| A3 | Skala teks hingga 2.0× | Tidak ada tinggi tetap pada wadah teks; gunakan `Wrap`/`Flexible`; uji di skala 2.0 |
| A4 | Level tidak hanya warna | Ikon + teks pada setiap `RiskBadge`/`RiskHeroCard` |
| A5 | Label pembaca layar | `Semantics` pada semua ikon-tombol; kartu hasil dibaca sebagai satu kalimat: "Bahaya, skor 92 dari 100. Jangan instal…" |
| A6 | Urutan fokus logis | Urutan baca = urutan visual; kartu hasil difokuskan pertama |
| A7 | Tidak bergantung gestur | Tidak ada swipe-to-delete tanpa alternatif tombol |
| A8 | Batas waktu dapat diperpanjang | Kode undangan dapat dibuat ulang dengan satu ketukan |
| A9 | Nomor mudah dibaca | Nomor dikelompokkan (`0812 3456 7890`) dan memakai angka tabular |
| A10 | Bahasa sederhana | Ikuti §9 |

Daftar periksa pengujian: jalankan setiap layar utama dengan **TalkBack aktif**, **skala font maksimum**, dan **tema gelap** sebelum M8 selesai.

---

## 9. Penulisan Teks Antarmuka (UX Writing)

### 9.1 Suara & Nada

- **Sapaan:** "Anda" (sopan, cocok untuk semua umur).
- **Nada:** tenang, jelas, membantu — seperti kerabat yang paham teknologi.
- **Kalimat:** pendek (≤ 20 kata), kalimat aktif, satu gagasan per kalimat.
- **Hindari:** istilah teknis tanpa penjelasan, huruf kapital semua (kecuali label level), tanda seru berlebihan, kata yang menghakimi orang ("penipu").

### 9.2 Glosarium Istilah Antarmuka

| Gunakan | Jangan gunakan | Catatan |
|---|---|---|
| link | tautan, URL | "Link" paling dikenal pengguna umum |
| file aplikasi (APK) | APK saja, paket | Sebut "APK" dalam kurung pada penyebutan pertama |
| kode OTP | token, kode verifikasi | |
| nomor rekening | norek, account number | |
| dilaporkan N orang | penipu, scammer | Netral secara hukum |
| pemeriksaan | scan, analisis | "Scan" boleh di judul teknis internal saja |
| pendamping | guardian, wali | |
| keyakinan | confidence, akurasi | |
| Belum ditemukan tanda bahaya | Aman 100%, Terjamin aman | |

### 9.3 Kalimat Keputusan per Level

| Level | Pola | Contoh |
|---|---|---|
| Bahaya | **Perintah tegas** + **alasan utama** | "Jangan instal. File ini bisa mencuri kode OTP bank Anda." |
| Waspada | **Saran berhati-hati** + **alasan** | "Hati-hati. Link ini baru dibuat 2 bulan lalu dan memakai nama bank." |
| Aman (keyakinan tinggi) | **Hasil** + **pengingat** | "Belum ditemukan tanda bahaya. Tetap pastikan pengirimnya Anda kenal." |
| Aman (keyakinan rendah) | **Batas pengetahuan** + **saran** | "Nomor ini belum pernah dilaporkan di CekDulu. Tetap berhati-hati." |

Kalimat keputusan disusun dari `title`/`explanation` sinyal dengan kontribusi terbesar, memakai templat per level.

### 9.4 Pesan Error & Kondisi Khusus

| Situasi | Teks |
|---|---|
| Offline saat cek nomor | "Pemeriksaan nomor butuh internet. Sambungkan internet, atau cek langsung di AduanNomor.id." |
| Server tidak terjangkau | "Server CekDulu sedang tidak bisa dihubungi. Hasil di bawah memakai pemeriksaan di HP Anda saja." |
| APK tidak bisa dibaca | "File ini tidak bisa dibaca. File rusak atau sengaja disamarkan — jangan instal." |
| OCR tidak menemukan teks | "Kami tidak menemukan tulisan yang jelas di gambar ini. Coba gambar yang lebih tajam, atau ketik manual." |
| Jenis file tidak didukung | "CekDulu belum bisa memeriksa jenis file ini. Yang bisa diperiksa: pesan, link, nomor, file APK, dan screenshot." |
| Rate limit | "Terlalu banyak pemeriksaan dalam waktu singkat. Coba lagi dalam 1 menit." |
| Laporan duplikat | "Anda sudah pernah melaporkan nomor ini. Terima kasih sudah membantu." |
| Akun terlalu baru | "Untuk mencegah laporan palsu, akun baru bisa melapor 24 jam setelah dibuat — mulai pukul 14.20 besok." |

### 9.5 Keadaan Kosong (Empty State)

| Layar | Teks | Aksi |
|---|---|---|
| Riwayat | "Belum ada pemeriksaan. Hasil pemeriksaan Anda tersimpan di HP ini." | Mulai periksa |
| Laporan saya | "Anda belum pernah melapor." | — |
| Peringatan pendamping | "Belum ada peringatan. Kami akan mengabari Anda jika ada yang berbahaya." | — |
| Pendamping saya | "Belum ada pendamping. Ajak keluarga agar ikut menjaga Anda." | Tambah pendamping |

---

## 10. Notifikasi

| Jenis | Kanal Android | Prioritas | Judul | Isi |
|---|---|---|---|---|
| Peringatan pendamping (Bahaya) | `guardian_alerts` | Tinggi | "Peringatan dari CekDulu" | "Ibu Sri Wahyuni menemukan file APK berisiko BAHAYA. Segera hubungi beliau." |
| Peringatan pendamping (Waspada) | `guardian_alerts` | Default | "Info dari CekDulu" | "Sri Wahyuni memeriksa link yang mencurigakan." |
| Permintaan pendamping | `guardian_requests` | Tinggi | "Permintaan pendamping" | "Dimas ingin menjadi pendamping Anda. Ketuk untuk menyetujui." |
| Pendamping disetujui | `guardian_requests` | Default | "Pendampingan aktif" | "Anda sekarang pendamping Sri Wahyuni." |
| Pendampingan diputus | `guardian_requests` | Default | "Pendampingan berakhir" | "Sri Wahyuni mengakhiri pendampingan." |

- Izin `POST_NOTIFICATIONS` (Android 13+) diminta **saat pengguna pertama kali mengaktifkan Mode Pendamping**, bukan saat aplikasi pertama dibuka — disertai penjelasan.
- Isi notifikasi tidak pernah memuat nomor, link, atau isi pesan.

---

## 11. Tata Letak PDF Bukti

Ukuran A4, margin 20 mm, font Plus Jakarta Sans (di-*embed*).

```
┌──────────────────────────────────────────────┐
│ [logo] CekDulu — Ringkasan Pemeriksaan       │
│ ID: 7f3c…  ·  2 Desember 2026, 15.10 WIB     │
├──────────────────────────────────────────────┤
│ HASIL: BAHAYA (92/100) · Keyakinan: Tinggi   │
│ Modus terkait: APK berkedok undangan         │
├──────────────────────────────────────────────┤
│ 1. Yang Diperiksa                            │
│    Tabel: jenis · nilai (lengkap) · hasil    │
│    APK: nama file, nama paket, SHA-256       │
│ 2. Temuan                                    │
│    Tabel: temuan · penjelasan · bobot        │
│ 3. Kronologi (diisi pengguna)                │
│ 4. Data Pelapor (opsional)                   │
│ 5. Lampiran                                  │
│    Screenshot (dipilih pengguna) + SHA-256   │
│    tiap lampiran                             │
│ 6. Ke Mana Melapor                           │
│    Daftar kanal sesuai jenis entitas         │
├──────────────────────────────────────────────┤
│ Footer: "Dokumen ini adalah ringkasan        │
│ pemeriksaan otomatis oleh aplikasi CekDulu,  │
│ bukan hasil forensik resmi." · Hal. x/y      │
└──────────────────────────────────────────────┘
```

Formulir sebelum membuat PDF (S-19): kronologi (opsional), nama & kontak pelapor (opsional), pilih lampiran → **Pratinjau** → Simpan / Bagikan / Cetak.

---

## 12. Dashboard Admin

Dibangun dengan **Filament**; mengikuti tampilan bawaan Filament dengan warna primer `#0B5D57` dan logo CekDulu. Bahasa antarmuka: Indonesia.

| Menu | Halaman | Isi utama |
|---|---|---|
| **Dasbor** | Beranda | Widget: pemeriksaan per hari (grafik garis per level), distribusi jenis pemeriksaan, modus teratas 7 hari, antrean menunggu, rata-rata waktu peninjauan |
| **Peninjauan** | Antrean laporan | Tabel: identifier tersamar, jenis, jumlah pelapor, umur laporan, ada bukti?; filter status; aksi massal *Terima/Tolak* |
| | Detail laporan | Kronologi, galeri bukti, tombol **Tampilkan nomor lengkap** (tercatat di audit), riwayat laporan lain untuk identifier sama |
| | Identifier | Status, kunci manual, daftar laporan & sanggahan |
| | Sanggahan | Alasan, bukti, keputusan *Terima/Tolak* |
| **Aturan** | Sinyal risiko | Tabel kode, kategori, bobot (input slider 0–1), aktif; editor kondisi kombinasi |
| | Pola teks & daftar kata | Editor regex dengan **uji langsung** (masukkan contoh kalimat → cocok/tidak) |
| | Versi aturan | Daftar versi, ringkasan perubahan, unduh JSON |
| **Konten** | Modus | Editor Markdown, pratinjau |
| | Merek & domain resmi | |
| | Lembaga keuangan | |
| | Pinjol berizin | Tabel + tombol **Impor CSV** (pratinjau baris sebelum disimpan) |
| **Sistem** | Pengguna | Peran, aktif/nonaktif |
| | Log audit | Filter aktor, aksi, tanggal (hanya baca) |

Moderator hanya melihat menu **Dasbor** dan **Peninjauan** (lihat ARCHITECTURE §7.6).

---

## 13. Aset Visual

| Aset | Spesifikasi | Catatan |
|---|---|---|
| Ikon aplikasi | Adaptive icon (foreground 108 dp, area aman 66 dp), latar `#0B5D57` | Konsep: perisai membulat dengan tanda centang yang membentuk gelembung chat — melambangkan "cek pesan dulu". Desain orisinal |
| Ikon notifikasi | Monokrom putih, 24 dp | Siluet perisai |
| Splash | `flutter_native_splash`, latar `#F7F8F7`, logo di tengah | Tanpa animasi panjang |
| Ilustrasi onboarding (3) | Gaya garis sederhana, 2 warna (primary + netral) | 1) Bagikan dari WhatsApp, 2) Hasil jelas, 3) Keluarga ikut menjaga |
| Ilustrasi empty state | Satu set gaya yang sama | |
| Font | Plus Jakarta Sans (Regular, SemiBold, Bold) | Di-*bundle* |

Semua contoh pesan, nomor, nama, dan screenshot di aset/demo bersifat **fiktif**.

---

## 14. Catatan untuk Revisi

Dokumen ini adalah titik awal dan diharapkan berubah saat implementasi. Hal yang paling mungkin direvisi:

1. **Nilai warna** setelah diverifikasi kontrasnya dan dilihat di perangkat fisik.
2. **Jumlah & urutan kartu aksi beranda** setelah dicoba pengguna sungguhan (mis. anggota keluarga).
3. **Teks kalimat keputusan** setelah melihat hasil korpus uji — kalimat harus cocok dengan kombinasi sinyal yang paling sering muncul.
4. **Isi panduan "Saya sudah telanjur…"** — wajib dicek ulang ke sumber resmi (bank, OJK, Komdigi) sebelum demo.
5. **Layout layar hasil multi-entitas** bila jumlah entitas sering > 3.

Setiap perubahan yang memengaruhi alur atau scope harus dicerminkan juga di `PRD.md`.
