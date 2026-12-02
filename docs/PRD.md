# PRD — CekDulu

> **Product Requirements Document**
> Aplikasi pemeriksa risiko penipuan digital berbasis Flutter (Android)

| Atribut | Nilai |
|---|---|
| Versi dokumen | 1.0 (Draft) |
| Tanggal | 2 Desember 2026 |
| Status | Menunggu tinjauan |
| Konteks | Tugas Akhir Mata Kuliah Pemrograman Aplikasi Mobile |
| Platform | Android (Flutter) + Backend Laravel + MySQL |
| Dokumen terkait | `ARCHITECTURE.md`, `ERD.md`, `API.md`, `DESIGN.md` |

---

## Daftar Isi

1. [Ringkasan Produk](#1-ringkasan-produk)
2. [Latar Belakang & Masalah](#2-latar-belakang--masalah)
3. [Tujuan & Non-Tujuan](#3-tujuan--non-tujuan)
4. [Persona Pengguna](#4-persona-pengguna)
5. [Ruang Lingkup](#5-ruang-lingkup)
6. [Kebutuhan Fungsional](#6-kebutuhan-fungsional)
7. [Spesifikasi Mesin Risiko (RiskEngine)](#7-spesifikasi-mesin-risiko-riskengine)
8. [Kebutuhan Non-Fungsional](#8-kebutuhan-non-fungsional)
9. [Kebijakan Data & Privasi](#9-kebijakan-data--privasi)
10. [Metrik Keberhasilan](#10-metrik-keberhasilan)
11. [Tahapan Pengerjaan (Milestone)](#11-tahapan-pengerjaan-milestone)
12. [Risiko & Mitigasi](#12-risiko--mitigasi)
13. [Asumsi & Dependensi](#13-asumsi--dependensi)
14. [Glosarium](#14-glosarium)
15. [Referensi](#15-referensi)

---

## 1. Ringkasan Produk

**CekDulu** membantu masyarakat memeriksa **nomor telepon, nomor rekening, file APK, tautan, dan isi pesan** sebelum mereka bertindak (menginstal, mengklik, mentransfer, atau membalas).

Cara kerja inti: pengguna menekan **"Bagikan"** di WhatsApp (atau aplikasi lain) → memilih **CekDulu** → aplikasi menganalisis kiriman tersebut → menampilkan **tingkat risiko (Aman / Waspada / Bahaya)** beserta **alasan dalam bahasa awam**, **modus penipuan yang cocok**, dan **langkah yang disarankan**.

Fitur pembeda:

- **Analisis APK tanpa instalasi** — membaca izin dan komponen berbahaya langsung dari file, di perangkat.
- **Analisis multi-entitas** — satu pesan yang dibagikan bisa berisi tautan, nomor HP, dan nomor rekening sekaligus; semuanya diperiksa dan digabung menjadi satu kesimpulan.
- **OCR screenshot** — mengekstrak nomor rekening, nomor HP, dan nama pinjol dari gambar secara on-device.
- **Hasil yang dapat dijelaskan (explainable)** — setiap skor disertai daftar temuan dan alasannya.
- **Paket bukti PDF** — ringkasan siap pakai untuk melapor ke bank, OJK, atau kanal resmi pemerintah.
- **Mode Pendamping** — anggota keluarga mendapat notifikasi ketika orang yang didampingi menemukan sesuatu berisiko tinggi.
- **Privasi sejak rancangan** — screenshot dan APK tidak pernah dikirim ke server secara otomatis.

---

## 2. Latar Belakang & Masalah

Penipuan digital di Indonesia terus berkembang dengan modus yang berulang dan dapat dikenali polanya:

- **APK berkedok dokumen** ("undangan pernikahan", "resi kurir", "surat tilang", "tagihan") yang dikirim lewat WhatsApp, kemudian mencuri SMS/OTP dan mengambil alih akun perbankan.
- **Tautan phishing** yang meniru bank, e-commerce, atau instansi pemerintah.
- **Permintaan transfer** ke rekening yang sudah pernah dilaporkan.
- **Pinjaman online ilegal** yang menyamar sebagai layanan resmi.
- **Lowongan kerja/tugas palsu**, **hadiah palsu**, dan **permintaan kode OTP**.

Komdigi mencatat **86.403 rekening dan dompet digital** dilaporkan masyarakat karena terindikasi penipuan dalam periode Oktober 2024 – awal Oktober 2025 melalui kanal cekrekening.id dan aduannomor.id [1].

**Masalah utama yang dipecahkan:**

| # | Masalah | Dampak |
|---|---|---|
| P1 | Pengguna tidak bisa menilai apakah file APK berbahaya sebelum menginstalnya | Akun bank diambil alih melalui OTP yang dicuri |
| P2 | Alat pemeriksa yang ada tersebar di banyak situs dan menuntut input manual | Pengguna malas memeriksa, terutama lansia |
| P3 | Hasil pemeriksaan yang ada berupa "ya/tidak" tanpa penjelasan | Pengguna tidak belajar mengenali modus |
| P4 | Korban kesulitan mengumpulkan bukti yang rapi saat melapor | Laporan tidak lengkap, sulit ditindaklanjuti |
| P5 | Anggota keluarga tidak tahu saat orang tuanya menjadi target | Bantuan datang terlambat |

---

## 3. Tujuan & Non-Tujuan

### 3.1 Tujuan

| Kode | Tujuan |
|---|---|
| G1 | Pemeriksaan dapat dimulai dalam **≤ 2 ketukan** dari WhatsApp melalui menu Bagikan |
| G2 | Setiap hasil menampilkan **level risiko, alasan, modus, dan langkah yang disarankan** |
| G3 | Analisis APK dan OCR berjalan **di perangkat** dan tetap berfungsi **tanpa internet** (dengan keyakinan lebih rendah) |
| G4 | Pengguna dapat menghasilkan **paket bukti PDF** dalam ≤ 3 ketukan dari layar hasil |
| G5 | Keluarga dapat **mendampingi** pengguna rentan tanpa membaca isi pesan pribadinya |
| G6 | Laporan komunitas **terlindungi dari penyalahgunaan** melalui aturan otomatis + peninjauan admin |

### 3.2 Non-Tujuan

- Bukan antivirus dan **tidak memindai aplikasi yang sudah terpasang** di perangkat.
- **Tidak membaca pesan WhatsApp/SMS secara otomatis** di latar belakang (alasan privasi & kebijakan Play Store).
- Tidak memblokir panggilan atau SMS.
- Tidak mengklaim kepastian 100%; hasil bersifat **indikasi berbasis bukti**, bukan vonis.
- Tidak mengambil data dari situs pihak ketiga (cekrekening.id, Kredibel) secara otomatis/scraping; hanya menyediakan **tautan pintas** ke situs tersebut.

---

## 4. Persona Pengguna

Prinsip desain: **rancang untuk pengguna yang paling kesulitan (lansia), maka semua pengguna akan nyaman.**

### P-01 — Bu Sri (62 tahun, pensiunan guru)
- Memakai WhatsApp setiap hari, jarang memakai aplikasi lain.
- Sering menerima "undangan pernikahan" dan "info paket" dari nomor tidak dikenal.
- **Kebutuhan:** satu cara sederhana untuk bertanya "ini aman tidak?", teks besar, bahasa sederhana, tanpa harus membuat akun.
- **Kekhawatiran:** takut salah tekan dan uangnya hilang.

### P-02 — Raka (34 tahun, karyawan swasta)
- Sering berbelanja dan berjual-beli di media sosial/marketplace.
- **Kebutuhan:** cek cepat rekening penjual sebelum transfer, cek tautan promo.
- **Perilaku:** ingin hasil cepat dan detail teknis bila perlu.

### P-03 — Nadia (20 tahun, mahasiswi)
- Mendapat tawaran "kerja part-time like & subscribe" dan iklan pinjaman cepat cair.
- **Kebutuhan:** cek apakah pinjol terdaftar OJK dari screenshot iklan, cek lowongan kerja.
- **Perilaku:** nyaman dengan teknologi, mau melapor jika menemukan penipuan.

### P-04 — Dimas (38 tahun, anak Bu Sri, tinggal di kota lain)
- Khawatir orang tuanya menjadi korban.
- **Kebutuhan:** diberi tahu jika ibunya menemukan sesuatu berbahaya, tanpa melanggar privasi ibunya.
- **Peran:** **Pendamping** dalam Mode Pendamping.

### Peran Internal

- **Admin** — mengelola aturan risiko, konten modus, data pinjol berizin, akun moderator, serta melihat statistik.
- **Moderator** — meninjau laporan komunitas, bukti, dan sanggahan.

---

## 5. Ruang Lingkup

### 5.1 Dalam Lingkup (wajib selesai)

| Kode | Fitur | Butuh login? | Butuh internet? |
|---|---|---|---|
| F-01 | Penerimaan kiriman (Share Intake & "Buka dengan") | Tidak | Tidak |
| F-02 | Input manual (tempel teks, ketik nomor, pilih file/gambar) | Tidak | Tidak |
| F-03 | Analisis APK tanpa instalasi | Tidak | Opsional* |
| F-04 | Pemeriksaan tautan | Tidak | Ya** |
| F-05 | Cek nomor telepon & rekening | Tidak | Ya |
| F-06 | OCR screenshot & ekstraksi entitas | Tidak | Tidak |
| F-07 | Cek legalitas pinjol | Tidak | Opsional* |
| F-08 | Analisis teks pesan (pola modus) | Tidak | Tidak |
| F-09 | Hasil risiko, penjelasan & modus | Tidak | — |
| F-10 | Paket bukti PDF | Tidak | Tidak |
| F-11 | Riwayat pemeriksaan (lokal) | Tidak | Tidak |
| F-12 | Akun & autentikasi | — | Ya |
| F-13 | Laporan komunitas & sanggahan | **Ya** | Ya |
| F-14 | Mode Pendamping | **Ya** | Ya |
| F-15 | Pustaka modus & edukasi | Tidak | Opsional* |
| F-16 | Dashboard admin (web) | Admin/Moderator | Ya |
| F-17 | Pengaturan & privasi | Sebagian | Sebagian |

\* Berjalan offline memakai data/aturan yang di-cache; hasil online lebih lengkap.
\** Tanpa internet hanya aturan lokal (struktur URL) yang dijalankan, dengan label keyakinan rendah.

### 5.2 Di Luar Lingkup

- Versi iOS.
- Membaca notifikasi/pesan secara otomatis, layanan aksesibilitas, atau pemantauan latar belakang.
- Pemblokiran panggilan/SMS.
- Integrasi API resmi cekrekening.id / Kredibel (tidak tersedia API publik; disiapkan sebagai *adapter* untuk masa depan).
- Model machine learning.
- Deployment ke cloud/produksi dan publikasi ke Play Store (proyek dijalankan secara lokal untuk demo).
- Dukungan multi-bahasa (hanya Bahasa Indonesia).

---

## 6. Kebutuhan Fungsional

Format: **User story → Kriteria penerimaan (AC)**. Prioritas: **P0** = inti, wajib; **P1** = penting, wajib untuk TA; **P2** = penyempurnaan.

### F-01 — Penerimaan Kiriman (Share Intake) · P0

> Sebagai **Bu Sri**, saya ingin menekan "Bagikan" pada pesan/file di WhatsApp lalu memilih CekDulu, agar saya tidak perlu menyalin apa pun.

**AC:**
1. CekDulu muncul di share sheet Android untuk tipe: teks (`text/plain`), gambar (`image/*`, termasuk beberapa gambar sekaligus), dan APK (`application/vnd.android.package-archive`).
2. CekDulu muncul di menu **"Buka dengan"** saat pengguna mengetuk file APK di WhatsApp/pengelola file.
3. Saat kiriman diterima, aplikasi langsung membuka **layar Pemeriksaan** dan memulai analisis tanpa langkah tambahan.
4. Kiriman diterima baik saat aplikasi tertutup (cold start) maupun terbuka (warm start).
5. File yang diterima disalin ke direktori cache privat aplikasi dan **dihapus otomatis** setelah pemeriksaan selesai atau paling lambat 24 jam.
6. Tipe yang tidak didukung (mis. video) menampilkan pesan yang jelas beserta alternatifnya.
7. CekDulu **tidak pernah meminta izin `REQUEST_INSTALL_PACKAGES`** dan tidak memiliki kemampuan menginstal APK.

### F-02 — Input Manual · P0

> Sebagai **Raka**, saya ingin mengetik nomor rekening atau menempelkan tautan langsung di aplikasi.

**AC:**
1. Beranda menyediakan aksi: **Tempel teks/tautan**, **Ketik nomor**, **Pilih APK**, **Pilih screenshot**.
2. Tombol tempel membaca clipboard **hanya saat diketuk** (tidak membaca clipboard otomatis).
3. Input nomor menyediakan pilihan jenis: Nomor HP, Rekening bank, E-wallet; untuk rekening tersedia pilihan bank.
4. Validasi format dilakukan sebelum dikirim (mis. nomor HP diawali `08`/`+62`/`62`, 10–14 digit).

### F-03 — Analisis APK Tanpa Instalasi · P0

> Sebagai **Bu Sri**, saya ingin tahu apakah "Undangan_Pernikahan.apk" berbahaya sebelum saya membukanya.

**AC:**
1. Analisis dilakukan **di perangkat** melalui platform channel (Kotlin) menggunakan `PackageManager.getPackageArchiveInfo` tanpa menginstal.
2. Data yang diekstrak: nama paket, nama aplikasi (label), versi, `minSdk`/`targetSdk`, daftar izin yang diminta, daftar *service* beserta izin pengikatnya (untuk mendeteksi Accessibility Service, Notification Listener, Device Admin), *receiver*, ukuran file, nama file asli, dan **SHA-256**.
3. Aturan APK (lihat §7) dievaluasi; aturan di-cache di perangkat sehingga **berfungsi offline**.
4. Bila online, aplikasi mengirim **hanya hash dan metadata** ke backend untuk pencocokan reputasi hash (VirusTotal) — **file APK tidak pernah diunggah**.
5. File APK rusak/bukan APK valid ditandai **"Tidak dapat dianalisis — jangan instal"** dengan level minimal Waspada.
6. Waktu analisis on-device ≤ 3 detik untuk APK ≤ 100 MB pada perangkat kelas menengah.
7. Layar hasil menerjemahkan izin teknis ke bahasa awam, contoh: `RECEIVE_SMS` → *"Bisa membaca SMS masuk, termasuk kode OTP bank Anda."*

### F-04 — Pemeriksaan Tautan · P0

> Sebagai **Raka**, saya ingin tahu apakah tautan promo yang saya terima adalah phishing.

**AC:**
1. Tautan **tidak pernah dibuka** di perangkat pengguna; seluruh pemeriksaan jaringan dilakukan backend.
2. Backend mengikuti rantai redirect (maks. 5 lompatan, timeout total 8 detik) **dengan proteksi SSRF**: menolak host yang mengarah ke IP privat/loopback/link-local dan skema selain `http`/`https`.
3. Pemeriksaan meliputi: Google Safe Browsing, umur domain (RDAP), peniruan merek/typosquatting, homograf/punycode, TLD berisiko, host berupa IP, layanan pemendek, dan apakah tujuan akhir mengunduh APK.
4. Hasil menampilkan **domain akhir** setelah redirect dan rantai redirect secara ringkas.
5. Jika offline atau backend tidak terjangkau, aturan lokal (struktur URL) tetap dijalankan dengan label **keyakinan rendah**.
6. Hasil pemeriksaan per domain di-cache di backend selama 6 jam untuk efisiensi.

### F-05 — Cek Nomor Telepon & Rekening · P0

> Sebagai **Raka**, saya ingin tahu apakah rekening penjual pernah dilaporkan sebelum saya transfer.

**AC:**
1. Nomor dinormalisasi sebelum diperiksa (HP: format E.164 `+62…`; rekening: hanya digit + kode bank).
2. Pencarian dilakukan terhadap basis data laporan CekDulu melalui **blind index** (HMAC) — nomor mentah tidak dikirim ke log.
3. Hasil menampilkan: status (*Belum ada laporan* / *Dilaporkan* / *Terverifikasi dilaporkan* / *Disanggah & dibersihkan*), jumlah pelapor unik, kategori modus terbanyak, dan waktu laporan terakhir.
4. Hasil "Belum ada laporan" **tidak** ditampilkan sebagai "Aman", melainkan *"Belum ada laporan di CekDulu — tetap waspada"* dengan keyakinan rendah.
5. Tersedia tombol **"Cek juga di cekrekening.id"** dan **"Cek juga di Kredibel"** yang membuka situs di browser dan menyalin nomor ke clipboard.
6. Nomor selalu ditampilkan tersamar di area publik (contoh: `0812****7890`).

### F-06 — OCR Screenshot & Ekstraksi Entitas · P0

> Sebagai **Nadia**, saya ingin membagikan screenshot iklan pinjaman lalu aplikasi otomatis mengecek nama pinjol dan nomor rekeningnya.

**AC:**
1. OCR berjalan **on-device** dengan Google ML Kit Text Recognition (Latin).
2. Dari teks hasil OCR, aplikasi mengekstrak: tautan, nomor HP, nomor rekening (berdasarkan kata kunci konteks seperti "rek", "a.n.", nama bank, dan pola panjang digit per bank), dan kandidat nama pinjol/merek.
3. Sebelum pemeriksaan, pengguna melihat **daftar entitas terdeteksi** dan dapat **mengoreksi, menghapus, atau menambah** entitas (OCR dapat salah baca).
4. Mendukung hingga 5 gambar dalam satu kiriman.
5. Screenshot **tidak dikirim ke server**; hanya entitas hasil ekstraksi yang diperiksa.

### F-07 — Cek Legalitas Pinjol · P1

> Sebagai **Nadia**, saya ingin tahu apakah aplikasi pinjaman di iklan terdaftar di OJK.

**AC:**
1. Basis data `licensed_lenders` diisi dari daftar penyelenggara fintech lending berizin yang dipublikasikan OJK (diimpor admin melalui CSV).
2. Pencocokan nama bersifat **fuzzy** (normalisasi huruf/angka mirip, penghapusan spasi/simbol, skor kemiripan ≥ 75%).
3. Hasil: *Terdaftar di OJK* (beserta nama resmi & tanggal data), *Mirip dengan pinjol terdaftar* (peringatan peniruan), atau *Tidak ditemukan di daftar OJK*.
4. Tanggal pembaruan data ditampilkan agar pengguna tahu kebaruan informasinya.
5. Salinan daftar di-cache di perangkat untuk penggunaan offline.

### F-08 — Analisis Teks Pesan · P1

> Sebagai **Bu Sri**, saya ingin tahu apakah pesan "Selamat Anda memenangkan hadiah…" itu penipuan.

**AC:**
1. Teks dianalisis terhadap kamus pola modus (lihat §7.4): permintaan OTP, hadiah, urgensi/ancaman, perubahan tarif bank, lowongan tugas, pinjaman cepat cair, dsb.
2. Semua entitas di dalam teks (tautan, nomor, rekening) diekstrak dan diperiksa melalui F-04/F-05 secara paralel → **analisis multi-entitas**.
3. Hasil menyorot kalimat pemicu di dalam teks asli.

### F-09 — Hasil Risiko, Penjelasan & Modus · P0

> Sebagai pengguna, saya ingin memahami **kenapa** sesuatu dinilai berbahaya dan **apa yang harus saya lakukan**.

**AC:**
1. Layar hasil menampilkan: **level** (Aman/Waspada/Bahaya) dengan warna **dan** ikon **dan** teks (tidak hanya warna), **skor 0–100**, dan **tingkat keyakinan** (Rendah/Sedang/Tinggi).
2. Kalimat ringkasan satu baris dalam bahasa awam (contoh: *"Jangan instal. File ini bisa mencuri kode OTP bank Anda."*).
3. Daftar **temuan** terurut dari bobot tertinggi, masing-masing dengan penjelasan awam dan detail teknis yang bisa dibuka.
4. **Modus yang cocok** (maks. 2) dengan deskripsi singkat dan tautan ke artikel pustaka modus.
5. **Langkah yang disarankan** sesuai level (contoh Bahaya: hapus file, jangan klik, blokir nomor, hubungi bank bila sudah telanjur).
6. Untuk analisis multi-entitas: ringkasan gabungan di atas + rincian per entitas di bawah; level gabungan = level entitas tertinggi.
7. Aksi: **Buat Bukti PDF**, **Laporkan**, **Bagikan Hasil** (teks ringkas tanpa data sensitif), **Selesai**.
8. Untuk level Bahaya, tersedia tombol **"Saya sudah telanjur…"** yang membuka panduan darurat (sudah instal APK / sudah klik tautan / sudah transfer / sudah memberi OTP).

### F-10 — Paket Bukti PDF · P1

> Sebagai korban/calon korban, saya ingin dokumen ringkas yang bisa saya serahkan saat melapor.

**AC:**
1. PDF dibuat **di perangkat** (paket `pdf`), tidak melalui server.
2. Isi: ID pemeriksaan, tanggal & waktu (WIB), ringkasan risiko, daftar temuan, entitas yang diperiksa (nomor ditampilkan **lengkap** di PDF karena dibutuhkan pelapor), modus, lampiran screenshot (opsional, dipilih pengguna), **SHA-256 setiap lampiran/APK** untuk integritas, kolom kronologi yang dapat diisi pengguna, dan daftar kanal pelaporan yang relevan.
3. Pengguna dapat mengisi **kronologi singkat** dan data pelapor (opsional) sebelum PDF dibuat.
4. PDF dapat disimpan, dibagikan, atau dicetak.
5. Footer memuat penafian bahwa dokumen adalah ringkasan analisis otomatis, bukan bukti forensik resmi.

### F-11 — Riwayat Pemeriksaan · P1

**AC:**
1. Riwayat disimpan **hanya di perangkat** (Drift/SQLite), tidak disinkronkan ke server.
2. Daftar dapat difilter berdasarkan level dan jenis, serta dicari.
3. Detail riwayat membuka kembali layar hasil (tanpa memeriksa ulang) dengan opsi **Periksa ulang**.
4. Pengguna dapat menghapus satu item atau seluruh riwayat; retensi default 90 hari (dapat diubah).

### F-12 — Akun & Autentikasi · P1

**AC:**
1. Pendaftaran dengan nama, email, dan kata sandi (min. 8 karakter); login mengembalikan token Sanctum yang disimpan di `flutter_secure_storage`.
2. Fitur yang **memerlukan login**: melapor, mengajukan sanggahan, Mode Pendamping. Fitur pemeriksaan **tidak** memerlukan login.
3. Saat pengguna tamu mengetuk fitur yang memerlukan login, aplikasi menjelaskan alasannya lalu menawarkan login/daftar, dan **kembali ke konteks semula** setelah berhasil.
4. Tersedia lupa kata sandi (token reset; untuk demo lokal, email dikirim ke log/Mailpit).
5. Pengguna dapat **menghapus akun** beserta seluruh data terkait di server.

### F-13 — Laporan Komunitas & Sanggahan · P1

> Sebagai **Nadia**, saya ingin melaporkan rekening penipu agar orang lain terlindungi.
> Sebagai pemilik nomor yang dilaporkan keliru, saya ingin mengajukan sanggahan.

**AC Laporan:**
1. Formulir: jenis identifier, nilai, bank (jika rekening), kategori modus, kronologi singkat, dan **lampiran bukti opsional** (maks. 3 gambar) dengan **persetujuan eksplisit** (checkbox).
2. Satu akun hanya dapat melapor satu identifier yang sama **satu kali**; maks. **5 laporan per akun per hari**; akun berumur < 24 jam tidak dapat melapor.
3. **Verifikasi otomatis:** identifier menjadi **Terverifikasi** jika dilaporkan oleh **≥ 3 akun berbeda** dalam **90 hari**, dan tidak ada sanggahan yang sedang ditinjau.
4. Moderator dapat memverifikasi, menolak, atau membatalkan status secara manual; setiap tindakan tercatat di **log audit**.
5. Pelapor dapat melihat status laporannya (Menunggu / Terverifikasi / Ditolak).

**AC Sanggahan:**
1. Pengguna login dapat mengajukan sanggahan atas identifier dengan alasan dan bukti kepemilikan opsional.
2. Selama sanggahan ditinjau, identifier berstatus **"Dalam peninjauan"** dan tidak dapat menjadi Terverifikasi secara otomatis.
3. Jika sanggahan diterima, status menjadi **Dibersihkan** dan laporan sebelumnya diarsipkan.

### F-14 — Mode Pendamping · P1

> Sebagai **Dimas**, saya ingin diberi tahu jika ibu saya menemukan sesuatu yang berbahaya.
> Sebagai **Bu Sri**, saya ingin anak saya membantu tanpa membaca pesan pribadi saya.

**AC:**
1. Kedua pihak harus memiliki akun dan login.
2. **Pihak yang didampingi** membuat kode undangan (6 digit + QR) yang berlaku **10 menit**; **pendamping** memasukkan/memindai kode; pihak yang didampingi **mengonfirmasi** sebelum tautan aktif (persetujuan dua arah).
3. Maksimum **3 pendamping** per pengguna; maksimum 5 orang yang didampingi per pendamping.
4. Pihak yang didampingi mengatur ambang notifikasi: **hanya Bahaya** (default) atau **Waspada & Bahaya**, dan dapat **menjeda** atau **memutus** pendampingan kapan saja.
5. Saat ambang terpenuhi, perangkat mengirim **ringkasan minimal** ke backend: jenis pemeriksaan, level, kode modus, dan waktu — **tanpa isi pesan, nomor, tautan, atau gambar**.
6. Backend mengirim **push notification** (FCM) ke semua pendamping aktif, contoh: *"Ibu Sri baru saja memeriksa file APK dengan risiko BAHAYA (modus: APK undangan palsu). Hubungi beliau."*
7. Layar pendamping menampilkan daftar peringatan dan tombol **Telepon** / **WhatsApp** ke pihak yang didampingi.
8. Jika push gagal, aplikasi pendamping mengambil peringatan secara berkala (polling saat aplikasi dibuka).
9. Data peringatan di server dihapus otomatis setelah **30 hari**.

### F-15 — Pustaka Modus & Edukasi · P2

**AC:**
1. Daftar modus penipuan dengan judul, ciri-ciri, contoh pesan (fiktif), cara menghindari, dan langkah jika telanjur menjadi korban.
2. Konten dikelola admin dan di-cache untuk akses offline.
3. Setiap hasil pemeriksaan menautkan ke modus yang cocok.

### F-16 — Dashboard Admin (Web, Filament) · P1

**AC:**
1. Login terpisah untuk peran **Admin** dan **Moderator**.
2. **Antrean peninjauan**: laporan baru, laporan dengan bukti, identifier mendekati ambang verifikasi, dan sanggahan.
3. Moderator dapat melihat nomor asli (didekripsi) dan bukti; setiap akses ke data sensitif **tercatat di log audit**.
4. **Manajemen aturan risiko**: aktif/nonaktif, ubah bobot, ubah teks penjelasan; perubahan menaikkan **versi aturan** sehingga aplikasi mengunduh ulang cache aturan.
5. **Manajemen konten modus** dan **impor CSV pinjol berizin**.
6. **Statistik**: jumlah pemeriksaan per jenis/level (agregat anonim), laporan per kategori, waktu rata-rata peninjauan.
7. **Manajemen pengguna**: menonaktifkan akun yang menyalahgunakan fitur laporan.

### F-17 — Pengaturan & Privasi · P2

**AC:**
1. Ukuran teks dalam aplikasi (Normal / Besar / Sangat Besar), selain mengikuti pengaturan sistem.
2. Kontrol retensi riwayat, hapus riwayat, hapus cache.
3. Halaman **Kebijakan Privasi** dan **Cara Kerja CekDulu** dalam bahasa sederhana.
4. Pengaturan Mode Pendamping (bagi pengguna login).
5. Opsi menonaktifkan pemeriksaan online (mode offline penuh).
6. Opsi menonaktifkan pengiriman **statistik anonim** (jenis pemeriksaan, level, kode modus, versi aturan — tanpa isi atau identifier) yang dipakai untuk dasbor admin. Aktif secara default dan dijelaskan saat pertama kali membuka aplikasi.

---

## 7. Spesifikasi Mesin Risiko (RiskEngine)

### 7.1 Prinsip

1. **Dapat dijelaskan** — setiap poin skor berasal dari sinyal yang punya penjelasan awam.
2. **Berbasis aturan berbobot**, bukan ML — transparan dan dapat dibela.
3. **Kombinasi lebih penting daripada sinyal tunggal** — pola serangan nyata dikenali sebagai kombinasi.
4. **Jujur tentang ketidakpastian** — tidak ada data ≠ aman.
5. **Dikelola dari server** — aturan dapat diubah tanpa merilis ulang aplikasi; disalin ke perangkat untuk offline.

### 7.2 Model Skor

Setiap **sinyal** `i` memiliki bobot `wᵢ ∈ [0, 1]` dan keyakinan deteksi `cᵢ ∈ [0, 1]`. Skor dihitung dengan agregasi *noisy-OR*:

```
skor = 100 × (1 − Π (1 − wᵢ × cᵢ))
```

Alasan pemilihan *noisy-OR*:
- Skor tidak pernah melebihi 100.
- Banyak sinyal lemah tidak otomatis menjadi "Bahaya" (efek berkurang), tetapi sinyal kuat langsung mendominasi.
- Mudah dijelaskan: setiap sinyal "menambah peluang" bahwa item berbahaya.

**Sinyal kombinasi** (§7.4) diperlakukan sebagai sinyal tambahan dengan bobot tinggi.

**Override:** sinyal bertanda `override` menetapkan skor minimal **85** (Bahaya) tanpa memperhatikan sinyal lain.

**Level:**

| Skor | Level | Teks utama | Warna + ikon |
|---|---|---|---|
| 0–29 | **Aman** | "Tidak ditemukan tanda bahaya" | Hijau + ✓ |
| 30–69 | **Waspada** | "Ada tanda mencurigakan" | Kuning/oranye + ! |
| 70–100 | **Bahaya** | "Sangat mungkin penipuan" | Merah + ✕ |

**Keyakinan:**

| Keyakinan | Kondisi |
|---|---|
| **Tinggi** | Semua sumber yang relevan berhasil diperiksa (lokal + online) |
| **Sedang** | Hanya aturan lokal, atau sebagian sumber online gagal |
| **Rendah** | Data sangat minim (mis. nomor tanpa laporan, tautan saat offline) |

Bila **level Aman tetapi keyakinan Rendah**, teks utama menjadi *"Belum ditemukan tanda bahaya — tetap berhati-hati"*.

**Gabungan multi-entitas:** level gabungan = level entitas tertinggi; skor gabungan = skor entitas tertinggi; keyakinan gabungan = keyakinan terendah di antara entitas berlevel tertinggi.

### 7.3 Katalog Sinyal Awal

> Bobot di bawah adalah **nilai awal** dan dikalibrasi menggunakan korpus uji (§10). Semua bobot dapat diubah dari dashboard admin.

#### A. Sinyal APK

| Kode | Deteksi | Bobot | Penjelasan awam |
|---|---|---|---|
| `APK_SMS_RECEIVE` | Izin `RECEIVE_SMS` | 0.45 | Bisa menangkap SMS masuk, termasuk kode OTP |
| `APK_SMS_READ` | Izin `READ_SMS` | 0.45 | Bisa membaca semua SMS Anda |
| `APK_SMS_SEND` | Izin `SEND_SMS` | 0.35 | Bisa mengirim SMS tanpa sepengetahuan Anda |
| `APK_ACCESSIBILITY` | Service dengan `BIND_ACCESSIBILITY_SERVICE` | 0.60 | Bisa melihat dan mengendalikan layar Anda |
| `APK_NOTIF_LISTENER` | Service dengan `BIND_NOTIFICATION_LISTENER_SERVICE` | 0.45 | Bisa membaca semua notifikasi, termasuk OTP |
| `APK_DEVICE_ADMIN` | Receiver dengan `BIND_DEVICE_ADMIN` | 0.50 | Bisa mengunci perangkat dan sulit dihapus |
| `APK_OVERLAY` | Izin `SYSTEM_ALERT_WINDOW` | 0.30 | Bisa menampilkan layar palsu di atas aplikasi lain |
| `APK_INSTALL_OTHERS` | Izin `REQUEST_INSTALL_PACKAGES` | 0.30 | Bisa memasang aplikasi lain |
| `APK_CONTACTS` | Izin `READ_CONTACTS` | 0.15 | Bisa membaca daftar kontak Anda |
| `APK_PHONE_STATE` | `READ_PHONE_STATE` / `READ_CALL_LOG` | 0.15 | Bisa membaca info telepon & riwayat panggilan |
| `APK_BOOT` | Izin `RECEIVE_BOOT_COMPLETED` | 0.10 | Berjalan otomatis saat HP dinyalakan |
| `APK_DECEPTIVE_NAME` | Nama file mengandung kata umpan (undangan, resi, paket, tilang, surat, tagihan, foto, dokumen, BPJS, pajak) atau ekstensi ganda (`.pdf.apk`) | 0.40 | Nama file meniru dokumen agar Anda mau membukanya |
| `APK_RANDOM_PACKAGE` | Nama paket acak/entropi tinggi (mis. `com.xkqz.vbn`) | 0.20 | Identitas aplikasi tidak jelas |
| `APK_LOW_TARGET_SDK` | `targetSdk` < 23 | 0.20 | Dibuat untuk Android lama agar izin diberikan otomatis |
| `APK_BRAND_MISMATCH` | Label meniru merek resmi (bank, kurir, instansi) tetapi nama paket tidak cocok dengan daftar paket resmi | 0.55 | Mengaku sebagai aplikasi resmi, tetapi bukan |
| `APK_UNPARSEABLE` | File tidak dapat diurai | 0.50 | File rusak atau sengaja disamarkan |
| `APK_VT_FLAGGED` | VirusTotal: 1–2 mesin mendeteksi | 0.50 | Beberapa antivirus menandai file ini |
| `APK_VT_MALICIOUS` | VirusTotal: ≥ 3 mesin mendeteksi | **override** | Banyak antivirus mendeteksi file ini sebagai berbahaya |

#### B. Sinyal Tautan

| Kode | Deteksi | Bobot | Penjelasan awam |
|---|---|---|---|
| `LINK_SAFEBROWSING` | Terdaftar di Google Safe Browsing | **override** | Google menandai situs ini berbahaya |
| `LINK_TYPOSQUAT` | Domain mirip domain resmi (jarak edit ≤ 2) | 0.65 | Alamat situs meniru situs resmi |
| `LINK_BRAND_IMPERSONATION` | Nama merek resmi ada di domain yang bukan milik merek | 0.60 | Memakai nama bank/instansi, tetapi bukan situs resminya |
| `LINK_APK_DOWNLOAD` | Tujuan akhir mengunduh file `.apk` | 0.55 | Tautan ini mengunduh aplikasi |
| `LINK_HOMOGRAPH` | Domain punycode/karakter mirip | 0.50 | Huruf di alamat situs disamarkan |
| `LINK_DOMAIN_VERY_NEW` | Umur domain < 30 hari | 0.45 | Situs baru dibuat beberapa hari lalu |
| `LINK_DOMAIN_NEW` | Umur domain 30–180 hari | 0.20 | Situs relatif baru |
| `LINK_IP_HOST` | Host berupa alamat IP | 0.40 | Situs tidak memakai nama domain |
| `LINK_FREE_HOSTING_BRAND` | Hosting gratis + kata merek | 0.35 | Halaman gratisan yang memakai nama merek |
| `LINK_RISKY_TLD` | TLD berisiko (dikelola admin, mis. `.xyz`, `.top`, `.icu`, `.click`) | 0.20 | Akhiran domain sering dipakai penipu |
| `LINK_SHORTENER` | Layanan pemendek tautan | 0.15 | Tujuan asli tautan disembunyikan |
| `LINK_LONG_REDIRECT` | > 3 redirect | 0.15 | Tautan berpindah-pindah sebelum sampai tujuan |
| `LINK_NO_HTTPS` | Tujuan akhir tanpa HTTPS | 0.15 | Koneksi ke situs tidak aman |
| `LINK_CREDENTIAL_PATH` | Path berisi kata `login`, `verifikasi`, `update-data`, `klaim` | 0.15 | Halaman tampaknya meminta data login |
| `LINK_UNREACHABLE` | Tidak dapat dijangkau | 0.10 | Situs tidak dapat diperiksa |

#### C. Sinyal Identifier (Nomor HP & Rekening)

| Kode | Deteksi | Bobot | Penjelasan awam |
|---|---|---|---|
| `ID_VERIFIED_REPORTED` | Status Terverifikasi | **override** | Sudah dilaporkan banyak orang dan terverifikasi |
| `ID_REPORTED_2` | 2 pelapor unik (belum terverifikasi) | 0.40 | Pernah dilaporkan oleh 2 orang |
| `ID_REPORTED_1` | 1 pelapor | 0.25 | Pernah dilaporkan oleh 1 orang |
| `ID_UNDER_REVIEW` | Ada sanggahan aktif | 0.10 | Laporan sedang ditinjau ulang |
| `PHONE_FOREIGN` | Kode negara selain +62 | 0.20 | Nomor dari luar negeri |

Status **Dibersihkan** (sanggahan diterima) tidak menghasilkan sinyal risiko.

#### D. Sinyal Teks / OCR

| Kode | Deteksi (contoh pola) | Bobot | Penjelasan awam |
|---|---|---|---|
| `TXT_OTP_REQUEST` | "kirim kode OTP", "sebutkan kode verifikasi" | 0.60 | Meminta kode OTP — bank tidak pernah memintanya |
| `TXT_UNLICENSED_LENDER` | Konteks pinjaman + nama tidak terdaftar OJK | 0.55 | Pinjaman dari pihak yang tidak terdaftar OJK |
| `TXT_LENDER_LOOKALIKE` | Nama mirip pinjol berizin, tetapi tidak sama | 0.50 | Meniru nama pinjol resmi |
| `TXT_BANK_FEE_CHANGE` | "tarif transfer berubah", "pilih tarif lama/baru" | 0.45 | Modus perubahan tarif bank |
| `TXT_JOB_TASK` | "like dan subscribe dibayar", "tugas harian", "komisi per tugas" | 0.40 | Modus lowongan kerja/tugas palsu |
| `TXT_PRIZE` | "selamat anda terpilih", "pemenang undian", "hadiah" | 0.30 | Menjanjikan hadiah yang tidak Anda ikuti |
| `TXT_FILE_LURE` | "buka undangan", "cek resi", "lihat foto" + lampiran | 0.25 | Membujuk Anda membuka file |
| `TXT_URGENCY` | "segera", "1x24 jam", "akan diblokir" | 0.15 | Membuat Anda terburu-buru |
| `TXT_IMPERSONATION` | Mengaku dari bank/kurir/instansi | 0.15 | Mengaku sebagai pihak resmi |
| `TXT_TRANSFER_REQUEST` | "transfer ke rekening", "DP dulu" | 0.15 | Meminta transfer uang |

**Sinyal informatif positif** (ditampilkan, **tidak mengurangi skor**): `INFO_LICENSED_LENDER` (pinjol terdaftar OJK), `INFO_OFFICIAL_DOMAIN` (domain resmi terverifikasi). Tidak mengurangi skor agar tidak memberi rasa aman palsu (mis. domain resmi yang disalahgunakan).

### 7.4 Sinyal Kombinasi

| Kode | Kondisi | Bobot | Modus |
|---|---|---|---|
| `COMBO_OTP_STEALER` | (`APK_SMS_RECEIVE` ∨ `APK_SMS_READ`) ∧ (`APK_ACCESSIBILITY` ∨ `APK_NOTIF_LISTENER`) | 0.85 | APK pencuri OTP |
| `COMBO_LURE_APK` | `APK_DECEPTIVE_NAME` ∧ salah satu sinyal SMS | 0.80 | APK undangan/kurir/tilang palsu |
| `COMBO_FAKE_BRAND_APP` | `APK_BRAND_MISMATCH` ∧ (`APK_ACCESSIBILITY` ∨ `APK_OVERLAY`) | 0.80 | Aplikasi bank palsu |
| `COMBO_FRESH_PHISH` | (`LINK_BRAND_IMPERSONATION` ∨ `LINK_TYPOSQUAT`) ∧ (`LINK_DOMAIN_VERY_NEW` ∨ `LINK_DOMAIN_NEW`) | 0.85 | Phishing merek |
| `COMBO_LINK_TO_APK` | `LINK_APK_DOWNLOAD` ∧ (`TXT_FILE_LURE` ∨ `TXT_IMPERSONATION`) | 0.80 | Penyebaran APK lewat tautan |
| `COMBO_OTP_SOCIAL` | `TXT_OTP_REQUEST` ∧ (`TXT_URGENCY` ∨ `TXT_IMPERSONATION`) | 0.80 | Rekayasa sosial minta OTP |
| `COMBO_PAY_REPORTED` | `TXT_TRANSFER_REQUEST` ∧ (`ID_REPORTED_1` ∨ `ID_REPORTED_2`) | 0.70 | Penipuan jual-beli/transfer |

Kombinasi lintas entitas (teks + tautan + nomor) dievaluasi pada **tingkat gabungan** dalam analisis multi-entitas.

### 7.5 Pustaka Modus Awal

| Kode | Nama modus |
|---|---|
| `MOD_APK_UNDANGAN` | APK berkedok undangan pernikahan |
| `MOD_APK_KURIR` | APK berkedok resi/paket kurir |
| `MOD_APK_TAGIHAN` | APK berkedok surat tilang, tagihan, pajak, BPJS |
| `MOD_APK_BANK_PALSU` | Aplikasi bank/instansi palsu |
| `MOD_PHISHING_BANK` | Situs login bank/e-wallet palsu |
| `MOD_TARIF_BANK` | Perubahan tarif transfer bank |
| `MOD_HADIAH` | Undian/hadiah palsu |
| `MOD_OTP` | Permintaan kode OTP |
| `MOD_PINJOL_ILEGAL` | Pinjaman online ilegal |
| `MOD_KERJA_TUGAS` | Lowongan kerja/tugas palsu |
| `MOD_JUAL_BELI` | Penipuan jual-beli online |

Setiap sinyal memetakan ke satu atau lebih modus; modus yang ditampilkan = 2 modus dengan akumulasi bobot sinyal tertinggi.

### 7.6 Versi Aturan & Offline

- Seluruh aturan, kamus kata kunci, daftar merek & domain resmi, daftar TLD berisiko, dan daftar pinjol memiliki **`rules_version`**.
- Aplikasi memeriksa versi saat dibuka (bila online) dan mengunduh paket aturan jika berubah.
- Aplikasi membawa **paket aturan bawaan** (asset) agar berfungsi offline sejak pertama kali diinstal.
- Setiap hasil mencatat `rules_version` yang dipakai (untuk ketertelusuran).

---

## 8. Kebutuhan Non-Fungsional

### 8.1 Kinerja

| Kode | Kebutuhan |
|---|---|
| NFR-P1 | Analisis APK on-device ≤ 3 dtk (APK ≤ 100 MB) |
| NFR-P2 | OCR ≤ 3 dtk per gambar |
| NFR-P3 | Pemeriksaan tautan ≤ 8 dtk (p95), dengan indikator progres per tahap |
| NFR-P4 | Cek identifier ≤ 1 dtk (p95) di jaringan lokal |
| NFR-P5 | Cold start hingga layar pemeriksaan (dari share) ≤ 2,5 dtk |

### 8.2 Keandalan

- NFR-R1: Pemeriksaan APK, OCR, teks, dan aturan struktur URL **berfungsi offline**.
- NFR-R2: Kegagalan satu sumber (mis. VirusTotal) **tidak menggagalkan** pemeriksaan; hasil tetap tampil dengan keyakinan diturunkan dan keterangan sumber yang gagal.
- NFR-R3: Semua panggilan jaringan memiliki timeout dan retry terbatas (maks. 2 kali, backoff eksponensial).

### 8.3 Keamanan

- NFR-S1: Autentikasi API dengan **Laravel Sanctum** (token); token disimpan di `flutter_secure_storage`.
- NFR-S2: **Rate limiting** per IP dan per akun (pemeriksaan: 60/menit; laporan: 5/hari; login: 5 percobaan/menit).
- NFR-S3: **Proteksi SSRF** pada ekspansi tautan (validasi DNS → tolak IP privat/loopback/link-local/metadata, batas redirect, batas ukuran respons, hanya `http`/`https`).
- NFR-S4: Identifier disimpan dengan **blind index HMAC-SHA256** (kunci rahasia server) + **enkripsi** nilai asli (AES-256 via encrypted cast Laravel).
- NFR-S5: Validasi input ketat (Form Request) dan respons error yang tidak membocorkan detail internal.
- NFR-S6: Bukti laporan disimpan di **storage privat**, diakses melalui URL bertanda tangan berumur pendek, hanya untuk moderator.
- NFR-S7: Log audit untuk setiap tindakan admin/moderator dan akses data sensitif.
- NFR-S8: Kunci API pihak ketiga (Safe Browsing, VirusTotal, FCM) **hanya di backend**, tidak pernah di aplikasi.
- NFR-S9: HTTP cleartext hanya diizinkan untuk host pengembangan lokal melalui `network_security_config` (build debug).

### 8.4 Privasi

Lihat §9.

### 8.5 Aksesibilitas & Usabilitas

- NFR-A1: Mendukung skala teks sistem hingga **200%** tanpa teks terpotong.
- NFR-A2: Kontras teks minimal **4,5:1** (WCAG AA).
- NFR-A3: Target sentuh minimal **48 × 48 dp**.
- NFR-A4: Level risiko **tidak hanya dibedakan dengan warna** (selalu ada ikon + teks).
- NFR-A5: Semua elemen interaktif memiliki label **TalkBack**.
- NFR-A6: Bahasa Indonesia sederhana; istilah teknis selalu disertai penjelasan awam.
- NFR-A7: Alur utama (share → hasil) tidak memerlukan pengetikan.

### 8.6 Kompatibilitas

- NFR-C1: Android **7.0 (API 24)** ke atas; target SDK terbaru yang didukung Flutter stabil.
- NFR-C2: Diuji pada minimal 1 perangkat fisik dan 1 emulator.
- NFR-C3: Diuji dengan WhatsApp dan WhatsApp Business sebagai sumber kiriman.

### 8.7 Kualitas Kode & Pengujian

- NFR-Q1: Arsitektur berlapis (presentation / domain / data) dengan pemisahan per fitur.
- NFR-Q2: **Unit test** untuk RiskEngine, ekstraksi entitas, normalisasi nomor, dan pencocokan pinjol (backend: Pest; mobile: `flutter_test`).
- NFR-Q3: **Feature test** untuk endpoint API utama.
- NFR-Q4: Analisis statis tanpa peringatan (`flutter analyze`, Laravel Pint).

---

## 9. Kebijakan Data & Privasi

### 9.1 Prinsip

1. **Proses di perangkat lebih dulu.** APK dan gambar diproses lokal.
2. **Kirim seminimal mungkin.** Server hanya menerima hash, metadata, tautan, dan identifier yang perlu diperiksa.
3. **Simpan seminimal mungkin.** Server tidak menyimpan riwayat pemeriksaan per pengguna.
4. **Persetujuan eksplisit** untuk setiap data sensitif yang diunggah (bukti laporan).
5. **Bahasa yang tidak menghakimi.** Hasil selalu "dilaporkan N kali", bukan "penipu".
6. Sejalan dengan semangat **UU No. 27 Tahun 2022 tentang Pelindungan Data Pribadi**.

### 9.2 Peta Data

| Data | Lokasi | Dikirim ke server? | Retensi |
|---|---|---|---|
| File APK | Cache aplikasi | **Tidak** (hanya SHA-256 & metadata) | Dihapus setelah selesai / ≤ 24 jam |
| Screenshot | Cache aplikasi | **Tidak** (hanya entitas hasil OCR) | Dihapus setelah selesai / ≤ 24 jam |
| Tautan | — | Ya, untuk diperiksa | Cache hasil per domain 6 jam |
| Nomor HP/rekening (saat cek) | — | Ya, untuk dicocokkan | Tidak disimpan |
| Riwayat pemeriksaan | Perangkat (Drift) | **Tidak** | Default 90 hari, dapat diubah |
| Laporan komunitas | Server | Ya (login) | Selama akun aktif; diarsipkan saat sanggahan diterima |
| Bukti laporan | Server (storage privat) | Ya, **opt-in** | Dihapus 90 hari setelah laporan selesai ditinjau |
| Peringatan pendamping | Server | Ya, ringkasan minimal | 30 hari |
| Statistik pemeriksaan | Server | Agregat anonim (jenis, level, tanggal) | Tanpa batas (tidak berisi data pribadi) |
| Akun | Server | Ya | Hingga pengguna menghapus akun |

### 9.3 Perlindungan Identifier

- **Blind index:** `HMAC-SHA256(kunci_server, nilai_ternormalisasi)` dipakai untuk pencarian. Hash biasa tidak dipakai karena ruang nomor HP relatif kecil sehingga rentan dibobol dengan mencoba semua kemungkinan.
- **Nilai asli** dienkripsi dan hanya dapat didekripsi moderator saat meninjau (tercatat di log audit).
- **Tampilan publik** selalu tersamar.

### 9.4 Hak Pengguna

- Melihat dan menghapus riwayat lokal.
- Menghapus akun beserta laporan, tautan pendamping, dan peringatan.
- Memutus Mode Pendamping kapan saja.
- Mengajukan sanggahan atas identifier yang dilaporkan.

---

## 10. Metrik Keberhasilan

Karena proyek tidak dirilis publik, keberhasilan diukur melalui **korpus uji** dan **skenario demo**.

### 10.1 Korpus Uji (dibuat sendiri, tanpa malware sungguhan)

| Kategori | Jumlah sampel minimal | Contoh |
|---|---|---|
| APK berbahaya tiruan | 8 | APK dummy dengan kombinasi izin SMS + Accessibility, nama umpan |
| APK normal | 8 | Aplikasi sederhana tanpa izin sensitif |
| Tautan berbahaya | 10 | Halaman uji Safe Browsing, domain tiruan buatan |
| Tautan normal | 10 | Situs resmi bank, marketplace, pemerintah |
| Teks modus | 15 | Pesan tarif bank, hadiah, OTP, lowongan tugas (fiktif) |
| Teks normal | 15 | Pesan percakapan biasa |
| Screenshot | 8 | Iklan pinjol fiktif, bukti transfer fiktif |

### 10.2 Target

| Metrik | Target |
|---|---|
| Tingkat deteksi sampel berbahaya (level ≥ Waspada) | ≥ 90% |
| Sampel berbahaya yang masuk level Bahaya | ≥ 75% |
| Positif palsu pada sampel normal (level Bahaya) | ≤ 5% |
| Positif palsu pada sampel normal (level ≥ Waspada) | ≤ 15% |
| Akurasi ekstraksi entitas OCR (setelah normalisasi) | ≥ 85% |
| Share → hasil tampil (APK, offline) | ≤ 5 dtk |
| Seluruh skenario demo berjalan tanpa error | 100% |

### 10.3 Skenario Demo Wajib

1. Bagikan **APK undangan palsu** dari WhatsApp → Bahaya + modus + PDF.
2. Bagikan **pesan berisi tautan phishing dan nomor rekening** → analisis multi-entitas.
3. Bagikan **screenshot iklan pinjol** → OCR → koreksi entitas → hasil pinjol tidak terdaftar.
4. Cek **nomor rekening terverifikasi dilaporkan**.
5. **Melapor** sebagai pengguna login → moderator meninjau di dashboard admin.
6. **Mode Pendamping**: HP A menemukan Bahaya → HP B menerima notifikasi.
7. **Mode offline**: matikan internet → analisis APK tetap berjalan dengan keyakinan sedang.

---

## 11. Tahapan Pengerjaan (Milestone)

Setiap milestone menghasilkan versi yang **dapat didemokan**.

| Milestone | Isi | Hasil yang bisa didemokan |
|---|---|---|
| **M0 — Fondasi** | Setup repo `frontend/` & `backend/`, Laravel + MySQL + Sanctum, Flutter + Riverpod + go_router + Dio, koneksi HP ↔ laptop | Aplikasi memanggil endpoint `/health` |
| **M1 — Inti APK** | Share intake, platform channel APK, RiskEngine lokal, layar hasil | Share APK → hasil Bahaya (offline) |
| **M2 — Tautan & Teks** | LinkAnalyzer backend (SSRF-safe), Safe Browsing, RDAP, analisis teks, multi-entitas | Share pesan berisi tautan → hasil gabungan |
| **M3 — Identifier & OCR** | Cek nomor/rekening, OCR, ekstraksi & koreksi entitas, cek pinjol | Share screenshot → entitas → hasil |
| **M4 — Akun & Laporan** | Auth, laporan, verifikasi otomatis, sanggahan | Lapor → status terverifikasi otomatis |
| **M5 — Admin** | Filament: antrean, aturan, modus, impor pinjol, statistik, log audit | Moderator meninjau laporan |
| **M6 — Bukti & Riwayat** | PDF, riwayat lokal, pustaka modus, pengaturan | Hasil → PDF bukti |
| **M7 — Pendamping** | Pairing, FCM, layar pendamping, polling cadangan | Notifikasi muncul di HP kedua |
| **M8 — Pemolesan** | Korpus uji & kalibrasi bobot, aksesibilitas, pengujian, data seed demo, rekaman video | Seluruh skenario demo §10.3 lulus |

### 11.1 Jadwal (tenggat 27 Desember 2026)

| Milestone | Tanggal | Hari |
|---|---|---|
| M0 — Fondasi | 2–3 Des | 2 |
| M1 — Inti APK | 4–7 Des | 4 |
| M2 — Tautan & Teks | 8–10 Des | 3 |
| M3 — Identifier & OCR | 11–13 Des | 3 |
| M4 — Akun & Laporan | 14–16 Des | 3 |
| M5 — Admin | 17–18 Des | 2 |
| M6 — Bukti & Riwayat | 19–20 Des | 2 |
| M7 — Pendamping | 21–22 Des | 2 |
| M8 — Pemolesan | 23–26 Des | 4 |
| Cadangan & pengumpulan | 27 Des | 1 |

**Urutan penyederhanaan bila jadwal tertinggal** (scope tetap sesuai PRD yang disetujui; ini hanya rencana cadangan dan dikonsultasikan ke dosen bila dipakai):

1. F-17 Pengaturan & F-15 Pustaka Modus (P2) dibuat versi minimal: konten statis bawaan aplikasi, tanpa manajemen dari admin.
2. Statistik dashboard admin (F-16 AC 6) dibatasi ke tabel hitungan sederhana tanpa grafik.
3. Sanggahan (F-13) hanya diproses dari dashboard admin, tanpa formulir di aplikasi.
4. Mode Pendamping (F-14) memakai polling saja bila FCM bermasalah (skenario demo 6 tetap jalan saat aplikasi pendamping dibuka).

---

## 12. Risiko & Mitigasi

| # | Risiko | Kemungkinan | Dampak | Mitigasi |
|---|---|---|---|---|
| R1 | Perilaku share intent berbeda antar-versi WhatsApp/Android | Sedang | Tinggi | Uji sejak M1 di perangkat fisik; dukung `ACTION_SEND`, `ACTION_SEND_MULTIPLE`, `ACTION_VIEW`; input manual sebagai cadangan |
| R2 | `getPackageArchiveInfo` gagal pada APK tertentu | Rendah | Sedang | Tandai `APK_UNPARSEABLE` (minimal Waspada) |
| R3 | Akurasi OCR rendah pada screenshot buram | Sedang | Sedang | Layar koreksi entitas; pra-pemrosesan gambar sederhana |
| R4 | Kuota API eksternal (VirusTotal/Safe Browsing) habis | Sedang | Rendah | Cache hasil, fallback aturan lokal, keyakinan diturunkan |
| R5 | Laporan palsu/fitnah | Sedang | Tinggi | Ambang ≥ 3 akun unik, batas harian, umur akun, sanggahan, moderator, bahasa netral |
| R6 | Positif palsu membuat pengguna tidak percaya | Sedang | Tinggi | Kalibrasi dengan korpus uji; tampilkan alasan; level Waspada sebagai zona tengah |
| R7 | Rasa aman palsu ("Aman" padahal berbahaya) | Sedang | Tinggi | Indikator keyakinan; teks "belum ditemukan" alih-alih "pasti aman" |
| R8 | Koneksi HP ↔ backend lokal bermasalah saat demo | Sedang | Tinggi | `adb reverse` via USB; konfigurasi base URL via `--dart-define`; mode offline |
| R9 | Push FCM tidak sampai saat demo | Rendah | Sedang | Polling cadangan saat aplikasi pendamping dibuka |
| R10 | Scope terlalu besar untuk dikerjakan sendiri | Sedang | Tinggi | Milestone bertahap yang selalu menghasilkan versi demo |

---

## 13. Asumsi & Dependensi

### Asumsi
- Backend dijalankan di laptop pengembang (lokal); HP terhubung via USB (`adb reverse`) atau Wi-Fi yang sama.
- Laptop memiliki koneksi internet saat demo untuk layanan eksternal.
- Penggunaan layanan eksternal bersifat non-komersial (tugas akademik).
- Daftar pinjol berizin diambil manual dari publikasi resmi OJK lalu diimpor sebagai CSV.

### Dependensi Eksternal

| Layanan | Kegunaan | Catatan |
|---|---|---|
| Google Safe Browsing API v4 | Reputasi tautan | Memerlukan API key; penggunaan non-komersial |
| VirusTotal API v3 | Reputasi hash APK | Hanya lookup hash; kuota akun publik terbatas |
| RDAP (registri domain) | Umur domain | Tidak semua TLD menyediakan data |
| Firebase Cloud Messaging | Pengiriman push notification Mode Pendamping | Hanya jalur pengiriman; seluruh data tetap di Laravel + MySQL |
| Google ML Kit Text Recognition | OCR on-device | Gratis, offline |
| Publikasi daftar fintech lending OJK | Data pinjol berizin | Diperbarui manual |
| cekrekening.id, aduannomor.id, Kredibel | Tautan pintas pemeriksaan tambahan | **Tidak** diintegrasikan via API (tidak tersedia API publik) |

---

## 14. Glosarium

| Istilah | Arti |
|---|---|
| **APK** | Berkas paket aplikasi Android |
| **Share intent** | Mekanisme Android untuk mengirim konten antar-aplikasi melalui menu "Bagikan" |
| **OCR** | Pengenalan teks dari gambar |
| **OTP** | Kode sekali pakai untuk verifikasi transaksi/login |
| **Identifier** | Nomor HP, nomor rekening, atau nomor e-wallet |
| **Blind index** | Nilai HMAC yang memungkinkan pencarian tanpa menyimpan nilai asli dalam bentuk yang mudah dibaca |
| **SSRF** | *Server-Side Request Forgery* — serangan yang memaksa server mengakses alamat internal |
| **Typosquatting** | Domain yang meniru domain resmi dengan salah ketik kecil |
| **Homograf** | Domain dengan karakter yang tampak mirip huruf Latin |
| **Noisy-OR** | Metode menggabungkan beberapa peluang independen menjadi satu skor |
| **Pendamping** | Anggota keluarga yang menerima peringatan dalam Mode Pendamping |
| **Moderator** | Peninjau laporan komunitas di dashboard admin |

---

## 15. Referensi

1. Warta Ekonomi — *86 ribu rekening dan dompet digital terindikasi terlibat penipuan online* (data Komdigi, Oktober 2024 – Oktober 2025). https://wartaekonomi.co.id/read585401/86-ribu-rekening-dan-dompet-digital-terindikasi-terlibat-penipuan-online
2. Komdigi — Layanan CekRekening.id. https://cekrekening.id
3. Undang-Undang Nomor 27 Tahun 2022 tentang Pelindungan Data Pribadi.
4. Android Developers — `PackageManager.getPackageArchiveInfo`.
5. Google — Safe Browsing API v4.
6. Web Content Accessibility Guidelines (WCAG) 2.1 — kriteria kontras & target sentuh.

---

*Dokumen ini adalah acuan utama bagi `ARCHITECTURE.md`, `ERD.md`, `API.md`, dan `DESIGN.md`. Perubahan scope harus diperbarui di sini terlebih dahulu.*
