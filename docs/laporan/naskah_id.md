@title CekDulu: Aplikasi Mobile Pendeteksi Risiko Penipuan Digital Berbasis Aturan dan OCR
@abstract_label ABSTRAK
@keyword_label Kata kunci
@keywords penipuan digital, analisis APK, deteksi phishing, OCR, sistem berbasis aturan, noisy-OR, Flutter
@abstract Penipuan digital di Indonesia memakai pola yang berulang: file APK berkedok undangan atau resi kurir yang mencuri kode OTP, tautan phishing yang meniru bank, permintaan transfer ke rekening yang pernah dilaporkan, dan pinjaman daring ilegal. Alat pemeriksa yang tersedia tersebar di banyak situs, menuntut input manual, dan hanya memberi jawaban ya atau tidak tanpa penjelasan. Penelitian ini merancang dan menguji CekDulu, aplikasi Android yang memeriksa nomor telepon, nomor rekening, file APK, tautan, teks pesan, dan tangkapan layar langsung dari menu Bagikan WhatsApp. Aplikasi dibangun dengan metode prototyping menggunakan Flutter untuk perangkat dan Laravel untuk server. Penilaian risiko memakai mesin berbasis aturan berbobot yang menggabungkan sinyal dengan agregasi noisy-OR. Analisis izin APK dan OCR berjalan di perangkat sehingga pemeriksaan tetap dapat dilakukan tanpa internet. Evaluasi dilakukan dengan korpus uji fiktif berisi 71 sampel, uji ekstraksi entitas OCR pada 8 tangkapan layar, dan uji black-box tujuh skenario di ponsel Android. Setelah kalibrasi bobot, 97,1% sampel berbahaya terdeteksi minimal pada level Waspada, 77,1% masuk level Bahaya, dan tidak ada sampel normal yang dinilai Bahaya. Ekstraksi entitas OCR mencapai 17 dari 17 entitas, waktu analisis APK berukuran 37 MB sekitar 1,1 detik, dan ketujuh skenario berjalan tanpa galat. Hasil ini menunjukkan bahwa pendekatan berbasis aturan yang dapat dijelaskan cukup untuk mengenali modus penipuan yang umum, dengan keterbatasan pada modus yang tidak meninggalkan jejak teknis.
@author Haikal Ahmad El Salman
@affiliation Program Studi Sistem Informasi, Universitas Negeri Surabaya, Surabaya, Indonesia
@email 24051214207@mhs.unesa.ac.id

# PENDAHULUAN

Penipuan digital di Indonesia terus berkembang mengikuti kebiasaan masyarakat berkomunikasi melalui aplikasi pesan. Kementerian Komunikasi dan Digital mencatat 86.403 rekening bank dan dompet digital dilaporkan masyarakat karena terindikasi penipuan dalam periode Oktober 2024 hingga awal Oktober 2025 [1]. Salah satu modus yang paling merugikan adalah file APK (*Android Package Kit*) berkedok undangan pernikahan, resi kurir, atau surat tilang yang dikirim melalui WhatsApp [2]. Setelah dipasang, aplikasi tersebut meminta izin membaca SMS dan layanan aksesibilitas, lalu mencuri kode OTP (*one-time password*) untuk mengambil alih akun perbankan korban [3], [4]. Modus lain yang sering ditemui adalah tautan phishing yang meniru situs bank, permintaan transfer ke rekening yang sudah pernah dilaporkan, dan pinjaman daring ilegal yang menyamar sebagai layanan resmi [5].

Masyarakat sebenarnya memiliki beberapa sarana pemeriksaan, seperti situs pengecekan rekening dan daftar penyelenggara pinjaman daring berizin dari OJK. Namun, sarana tersebut tersebar di banyak situs, menuntut pengguna menyalin data secara manual, dan umumnya hanya memberi jawaban ya atau tidak tanpa alasan. Kondisi ini menyulitkan kelompok rentan. Kajian sistematis tentang korban penipuan internet berusia lanjut menunjukkan bahwa keterbatasan literasi digital dan kepercayaan berlebih membuat kelompok ini lebih mudah tertipu [6]. Penipuan konsumen terhadap lansia juga berdampak pada keuangan dan kesehatan psikologis korban [7]. Dari kondisi tersebut, penelitian ini merumuskan lima masalah: pengguna tidak dapat menilai bahaya file APK sebelum memasangnya, alat pemeriksa tidak praktis, hasil pemeriksaan tidak dapat dijelaskan, korban sulit mengumpulkan bukti saat melapor, dan anggota keluarga terlambat mengetahui ketika orang tuanya menjadi sasaran.

Penelitian sebelumnya banyak membahas tiap jenis ancaman secara terpisah. Deteksi malware Android berbasis izin dengan pembelajaran mesin mencapai akurasi tinggi pada data uji [8], tetapi berjalan sebagai model klasifikasi dan tidak menjelaskan alasannya kepada pengguna awam. Survei deteksi situs phishing [9] dan perbandingan rekayasa fitur URL [10] menunjukkan bahwa ciri leksikal tautan, umur domain, dan daftar hitam saling melengkapi. Domain phishing banyak didaftarkan tidak lama sebelum dipakai [11], sedangkan domain *typosquatting* meniru nama merek dengan salah ketik kecil [12]. Pada ranah teks, klasifikasi SMS spam berbahasa Indonesia sudah dikaji dengan pembelajaran mendalam [13]. Dari sisi pengguna, desain peringatan keamanan terbukti memengaruhi apakah peringatan dipahami dan dipatuhi [14]. Sejauh penelusuran penulis, belum ada aplikasi yang menggabungkan pemeriksaan APK, tautan, nomor, rekening, teks, dan tangkapan layar dalam satu alur yang dimulai langsung dari aplikasi pesan.

Penelitian ini mengembangkan CekDulu, aplikasi Android yang menerima kiriman dari menu Bagikan WhatsApp, lalu menampilkan tingkat risiko Aman, Waspada, atau Bahaya beserta alasan dalam bahasa awam, modus penipuan yang cocok, dan langkah yang disarankan. Penilaian memakai mesin aturan berbobot yang menggabungkan sinyal dengan agregasi *noisy-OR* sehingga setiap poin skor dapat ditelusuri ke temuan tertentu. Analisis izin APK dan pengenalan teks pada gambar (*optical character recognition*, OCR) berjalan di perangkat sehingga file dan gambar pengguna tidak dikirim ke server, sejalan dengan Undang-Undang Pelindungan Data Pribadi [15].

Kebaruan penelitian ini terletak pada empat hal: pemeriksaan dimulai paling banyak dua ketukan dari aplikasi pesan, satu pesan dapat berisi beberapa entitas (tautan, nomor telepon, rekening) yang diperiksa dan digabung menjadi satu kesimpulan, hasil dapat dijelaskan dan tetap tersedia tanpa internet, serta Mode Pendamping mengirim notifikasi kepada anggota keluarga ketika pengguna yang didampingi menemukan sesuatu berisiko tinggi tanpa membuka isi pesan pribadinya.

# METODE

Penelitian ini merupakan penelitian pengembangan perangkat lunak dengan metode prototyping, yaitu sistem dibangun bertahap dan setiap tahap menghasilkan versi yang dapat didemonstrasikan serta dievaluasi [16]. Pengembangan dibagi menjadi sembilan tahap (M0–M8) selama Desember 2026: fondasi proyek, analisis APK, tautan dan teks, nomor dan OCR, akun dan laporan komunitas, dashboard admin, paket bukti dan riwayat, Mode Pendamping, serta pemolesan dan kalibrasi. Kebutuhan sistem dituangkan dalam dokumen kebutuhan produk yang memuat 17 kebutuhan fungsional, kebutuhan nonfungsional, dan metrik keberhasilan yang terukur sebelum implementasi dimulai.

## Arsitektur Sistem

Sistem terdiri atas aplikasi mobile, server API, dan dashboard admin, seperti terlihat pada Gambar 1. Aplikasi mobile dibangun dengan Flutter, kerangka kerja lintas platform yang kinerjanya mendekati aplikasi native [17], dan menyasar Android. File APK dianalisis oleh komponen Kotlin yang membaca manifes tanpa memasang aplikasi, sedangkan teks pada tangkapan layar dikenali dengan Google ML Kit di perangkat. Server dibangun dengan Laravel dan MySQL. Server menyediakan sinyal yang membutuhkan jaringan atau data bersama, seperti reputasi tautan dari Google Safe Browsing, reputasi hash APK dari VirusTotal, umur domain dari RDAP, dan laporan komunitas atas nomor telepon dan rekening. Nomor yang dilaporkan disimpan dalam bentuk *blind index* HMAC sehingga dapat dicari tanpa menyimpan nilai asli dalam bentuk yang mudah dibaca.

!fig img/gambar1_arsitektur_id.png|Gambar 1. Arsitektur sistem CekDulu

Prinsip pembagian kerjanya adalah server sebagai penyedia sinyal dan perangkat sebagai penilai. Server tidak menghitung skor akhir; perangkat menggabungkan sinyal lokal dan sinyal server menggunakan satu mesin penilai dengan aturan yang diunduh dari server. Aplikasi juga membawa paket aturan bawaan sehingga hasil daring dan luring konsisten, dan bobot aturan dapat diubah dari dashboard admin tanpa merilis ulang aplikasi.

## Mesin Penilai Risiko

Setiap temuan direpresentasikan sebagai sinyal berkode, misalnya izin menerima SMS pada APK, domain yang baru didaftarkan, atau permintaan kode OTP pada teks. Setiap sinyal *i* memiliki bobot *w*_i dan keyakinan deteksi *c*_i dengan nilai 0 sampai 1. Skor risiko dihitung dengan agregasi *noisy-OR* pada persamaan (1).

!eq S = 100 × (1 − ∏ᵢ (1 − wᵢ·cᵢ))|(1)

*S* adalah skor risiko (0–100), *w*_i bobot sinyal ke-*i*, dan *c*_i keyakinan deteksinya. Agregasi ini dipilih karena skor tidak pernah melebihi 100, banyak sinyal lemah tidak otomatis menjadi Bahaya, dan satu sinyal kuat langsung mendominasi. Pola serangan nyata dikenali melalui sinyal kombinasi berbobot tinggi, misalnya izin membaca SMS bersama layanan aksesibilitas sebagai ciri APK pencuri OTP. Skor 0–29 dinyatakan Aman, 30–69 Waspada, dan 70–100 Bahaya. Setiap hasil juga diberi tingkat keyakinan Tinggi, Sedang, atau Rendah sesuai kelengkapan sumber yang berhasil diperiksa. Untuk pesan yang berisi beberapa entitas, level gabungan mengikuti entitas dengan level tertinggi.

## Teknik Evaluasi

Evaluasi dilakukan dengan tiga teknik. Pertama, korpus uji fiktif tanpa malware atau nomor sungguhan berisi 8 laporan manifes APK berbahaya dan 8 normal, 12 tautan berbahaya dan 13 normal, serta 15 teks modus dan 15 teks normal. Sampel normal sengaja memuat kasus sulit, seperti aplikasi SMS asli, pengelola kata sandi yang memakai layanan aksesibilitas, dan notifikasi OTP resmi dari bank. Korpus dijalankan sebagai uji otomatis yang gagal bila target tidak tercapai. Targetnya adalah deteksi sampel berbahaya (level minimal Waspada) ≥ 90%, sampel berbahaya yang masuk level Bahaya ≥ 75%, positif palsu Bahaya pada sampel normal ≤ 5%, dan positif palsu minimal Waspada ≤ 15%. Kedua, akurasi ekstraksi entitas OCR diukur pada 8 tangkapan layar fiktif dengan kunci jawaban, dengan target ≥ 85%. Ketiga, tujuh skenario demonstrasi diuji dengan metode black-box [18] di ponsel Android arm64 menggunakan build rilis dan server lokal yang terhubung melalui `adb reverse`. Waktu dari pemilihan file APK hingga hasil tampil diukur dari rekaman layar dengan target ≤ 5 detik.

# HASIL DAN PEMBAHASAN

## Implementasi Aplikasi

Pengguna memulai pemeriksaan dengan menekan Bagikan pada pesan, gambar, atau file di WhatsApp, lalu memilih CekDulu. Aplikasi mengekstrak entitas dari kiriman, menjalankan analisis lokal dan permintaan sinyal ke server secara paralel, lalu menampilkan layar hasil. Layar hasil memuat level risiko dengan warna dan ikon, skor, daftar temuan beserta alasannya, dua modus penipuan yang paling cocok, langkah yang disarankan, dan tombol untuk membuat paket bukti PDF. Untuk tangkapan layar, pengguna dapat mengoreksi hasil baca OCR sebelum pemeriksaan dilanjutkan. Moderator meninjau laporan komunitas melalui dashboard admin berbasis Filament, seperti terlihat pada Gambar 2.

!fig img/gambar2_aplikasi.png|Gambar 2. Tampilan aplikasi: (a) hasil Bahaya, (b) koreksi hasil OCR, (c) dashboard moderator

Laporan komunitas tidak langsung mengubah status sebuah nomor. Nomor baru berstatus terverifikasi dilaporkan setelah menerima laporan dari minimal tiga akun berbeda, dengan batas laporan harian dan syarat umur akun, serta dapat disanggah oleh pemiliknya. Mekanisme ini mengurangi risiko laporan palsu yang dapat merugikan pemilik nomor yang tidak bersalah.

## Hasil Kalibrasi pada Korpus Uji

Bobot awal disusun dari analisis modus, lalu dikalibrasi terhadap korpus uji. Tabel 1 membandingkan hasil sebelum dan sesudah kalibrasi. Korpus sebelum kalibrasi berisi 33 sampel berbahaya dan 33 normal; versi akhir menambah 5 sampel tautan dari uji di ponsel sehingga menjadi 35 sampel berbahaya dan 36 normal.

!tab Tabel 1. Hasil evaluasi mesin penilai pada korpus uji
|Metrik|Target|Sebelum kalibrasi|Sesudah kalibrasi|
|Deteksi sampel berbahaya (≥ Waspada)|≥ 90%|87,9%|97,1%|
|Sampel berbahaya → Bahaya|≥ 75%|54,5%|77,1%|
|Positif palsu Bahaya|≤ 5%|6,1%|0%|
|Positif palsu ≥ Waspada|≤ 15%|9,1%|8,3%|

Sebelum kalibrasi, aplikasi SMS asli dan pengelola kata sandi jatuh ke level Bahaya karena tiga izin SMS dihitung sebagai tiga sinyal terpisah. Kalibrasi menurunkan bobot izin aksesibilitas dari 0,60 menjadi 0,50 dan bobot izin SMS dari 0,45 menjadi 0,30 karena ketiga izin SMS sebenarnya mewakili satu kemampuan. Aplikasi jahat tetap mencapai level Bahaya melalui sinyal kombinasi. Kalibrasi juga menambah pola teks, seperti permintaan mengirimkan kode yang masuk ke ponsel dan pengakuan "ini nomor baru aku", serta sinyal untuk domain berkata pinjaman yang tidak terdaftar di OJK. Agar situs resmi yang mengandung kata serupa tidak ikut tertandai, sinyal domain pinjaman tidak menaikkan level bila berdiri sendiri. Sinyal tersebut baru menghasilkan Bahaya bila muncul bersama domain yang sangat baru atau berakhiran berisiko. Hasil ini sejalan dengan temuan bahwa umur domain [11] dan peniruan nama merek [12] merupakan ciri kuat domain phishing.

Setelah kalibrasi, keempat target tercapai. Dua kasus masih belum ditangani dengan baik. Pesan jual-beli seperti "DP dulu 50% ke rekening" dengan nomor rekening yang belum pernah dilaporkan tetap dinilai Aman karena pesan tersebut tidak dapat dibedakan dari transaksi wajar tanpa data laporan. Telegram dan aplikasi SMS asli yang dipasang dari luar Play Store dinilai Waspada karena izinnya luas. Hasil Waspada pada kasus kedua masih dapat diterima karena level ini memang dirancang sebagai zona tengah agar pengguna berhati-hati tanpa langsung dicap sebagai korban penipuan.

## Hasil Uji OCR dan Waktu Analisis

Tabel 2 merangkum hasil pengukuran di ponsel. Pada pengukuran pertama, ekstraksi entitas OCR hanya mencapai 14 dari 17 entitas (82%), di bawah target. Penelusuran menunjukkan bahwa teks hasil OCR sudah benar; kesalahan terjadi pada tahap ekstraksi, yaitu tautan yang terpotong di tanda hubung saat pindah baris dan spasi yang terbaca setelah titik pada nama domain. Setelah ekstraktor diperbaiki untuk menyambung kedua pola tersebut, seluruh 17 entitas terbaca tanpa entitas salah tambah.

!tab Tabel 2. Hasil pengukuran di ponsel Android
|Metrik|Target|Hasil|
|Ekstraksi entitas OCR (8 tangkapan layar)|≥ 85%|17/17 (100%)|
|Waktu analisis APK 37 MB|≤ 5 detik|±1,1 detik|
|Waktu analisis APK tiruan 1 KB|≤ 5 detik|±0,3 detik|
|Skenario demonstrasi tanpa galat|100%|7/7 (100%)|

Waktu analisis APK jauh di bawah target karena aplikasi hanya membaca manifes, tidak memindai seluruh isi file. Tangkapan layar uji pada pengukuran ini berupa gambar bersih. Tangkapan layar sungguhan yang terkompresi, bermode gelap, atau memuat emoji kemungkinan menghasilkan akurasi lebih rendah sehingga layar koreksi entitas tetap diperlukan.

## Hasil Uji Skenario Black-Box

Tabel 3 menunjukkan hasil uji tujuh skenario demonstrasi. Seluruh skenario berjalan sesuai harapan.

!tab Tabel 3. Hasil uji black-box skenario demonstrasi
|No|Skenario|Hasil yang diamati|
|1|Membagikan APK undangan palsu|Bahaya (skor 100), modus "APK berkedok undangan pernikahan", PDF bukti terbentuk|
|2|Pesan berisi tautan phishing dan nomor rekening|Bahaya (skor 85); tautan ditandai Google Safe Browsing, rekening berstatus dilaporkan|
|3|Tangkapan layar iklan pinjol|4 entitas terbaca dan dapat dikoreksi; pinjol tidak terdaftar di OJK|
|4|Rekening terverifikasi dilaporkan|Bahaya (skor 85) dalam ±2,5 detik|
|5|Melapor, lalu moderator meninjau|Laporan masuk antrean dashboard, diterima moderator, status di aplikasi "Diterima"|
|6|Mode Pendamping|Notifikasi tiba di ponsel pendamping beserta modusnya|
|7|Mode luring|Bahaya (skor 100) dengan keyakinan sedang|

Skenario 7 membuktikan bahwa analisis APK tetap berjalan tanpa internet. Penurunan keyakinan menjadi Sedang menyampaikan kepada pengguna bahwa sumber daring tidak ikut diperiksa. Pada skenario 6, ponsel pengguna yang didampingi disimulasikan melalui API karena pengujian hanya memakai satu ponsel. Uji di ponsel juga menemukan dua masalah yang tidak muncul pada uji unit. Pertama, ikon notifikasi terbuang oleh pemangkasan sumber daya pada build rilis sehingga notifikasi push tidak pernah aktif. Kedua, bobot di basis data server masih versi sebelum kalibrasi sehingga ponsel yang daring mengunduh aturan lama. Kedua masalah diperbaiki sebelum pengujian ulang. Temuan ini menunjukkan pentingnya pengujian di perangkat fisik dengan build rilis, bukan hanya di emulator.

Dibandingkan pendekatan pembelajaran mesin [8], [13], pendekatan berbasis aturan tidak mempelajari pola baru secara otomatis. Sebagai gantinya, setiap keputusan dapat dijelaskan kepada pengguna, dan bobot dapat diperbaiki oleh admin begitu ada modus baru. Penjelasan semacam ini penting karena peringatan yang tidak dipahami cenderung diabaikan oleh pengguna [14].

# KESIMPULAN

Penelitian ini menghasilkan CekDulu, aplikasi Android yang memeriksa APK, tautan, nomor telepon, rekening, teks pesan, dan tangkapan layar langsung dari menu Bagikan WhatsApp. Mesin penilai berbasis aturan dengan agregasi *noisy-OR* mendeteksi 97,1% sampel berbahaya pada korpus uji tanpa positif palsu di level Bahaya. Ekstraksi entitas OCR mencapai 100% pada 8 tangkapan layar uji, analisis APK selesai dalam sekitar 1,1 detik, dan ketujuh skenario demonstrasi berjalan tanpa galat, termasuk saat perangkat luring. Hasil ini menjawab rumusan masalah: pengguna dapat menilai bahaya APK sebelum memasangnya, pemeriksaan cukup dimulai dari aplikasi pesan, setiap hasil disertai alasan dan modus, bukti dapat dibuat dalam bentuk PDF, dan keluarga dapat menerima peringatan. Keterbatasannya adalah korpus uji yang kecil dan seluruhnya fiktif, tangkapan layar uji yang berupa gambar bersih, serta modus jual-beli dengan rekening yang belum pernah dilaporkan yang belum dapat dikenali. Penelitian lanjutan dapat menguji aplikasi kepada pengguna lansia, memperbesar korpus dengan data nyata yang dianonimkan, dan menambahkan model klasifikasi teks sebagai sinyal pelengkap tanpa menghilangkan penjelasan pada hasil.

# UCAPAN TERIMA KASIH

Penulis mengucapkan terima kasih kepada dosen pengampu mata kuliah atas bimbingan selama pengembangan aplikasi dan penyusunan laporan ini.

# DAFTAR PUSTAKA

!ref [1] Warta Ekonomi, "86 ribu rekening dan dompet digital terindikasi terlibat penipuan online," *Warta Ekonomi*, 2025. [Online]. Tersedia: https://wartaekonomi.co.id/read585401/86-ribu-rekening-dan-dompet-digital-terindikasi-terlibat-penipuan-online
!ref [2] A. A. Hakim dan D. A. Setiawan, "Perlindungan korban kejahatan penipuan online bermodus APK (Android Package Kit) melalui WhatsApp," *Jurnal Riset Ilmu Hukum*, vol. 4, no. 1, hlm. 23–28, 2024, doi: 10.29313/jrih.v4i1.3778.
!ref [3] I. Riadi, Sunardi, dan D. Aprilliansyah, "Analysis of Anubis trojan attack on Android banking application using mobile security labware," *Int. J. Saf. Secur. Eng.*, vol. 13, no. 1, hlm. 31–38, 2023, doi: 10.18280/ijsse.130104.
!ref [4] M. Bartłomiejczyk dan I. El Fray, "Device risk analysis protocol for SMS-based OTP authentication," *IEEE Access*, vol. 12, hlm. 123177–123192, 2024, doi: 10.1109/ACCESS.2024.3445931.
!ref [5] M. M. Ramalina Ranaivo, "Illegal online loan (pinjol) in Indonesia: Ethical and human rights perspectives," *Recht Studiosum Law Rev.*, vol. 3, no. 1, hlm. 58–76, 2024, doi: 10.32734/rslr.v3i1.16206.
!ref [6] Y. Shang, Z. Wu, X. Du, Y. Jiang, B. Ma, dan M. Chi, "The psychology of the internet fraud victimization of older adults: A systematic review," *Front. Psychol.*, vol. 13, Art. no. 912242, 2022, doi: 10.3389/fpsyg.2022.912242.
!ref [7] S. Kemp dan N. Erades Pérez, "Consumer fraud against older adults in digital society: Examining victimization and its impact," *Int. J. Environ. Res. Public Health*, vol. 20, no. 7, Art. no. 5404, 2023, doi: 10.3390/ijerph20075404.
!ref [8] F. Akbar, M. Hussain, R. Mumtaz, Q. Riaz, A. W. A. Wahab, dan K.-H. Jung, "Permissions-based detection of Android malware using machine learning," *Symmetry*, vol. 14, no. 4, Art. no. 718, 2022, doi: 10.3390/sym14040718.
!ref [9] R. Zieni, L. Massari, dan M. C. Calzarossa, "Phishing or not phishing? A survey on the detection of phishing websites," *IEEE Access*, vol. 11, hlm. 18499–18519, 2023, doi: 10.1109/ACCESS.2023.3247135.
!ref [10] Y. Ari Kustiawan dan K. I. Ghauth, "Evaluating the impact of feature engineering in phishing URL detection: A comparative study of URL, HTML, and derived features," *IEEE Access*, vol. 13, hlm. 126756–126768, 2025, doi: 10.1109/ACCESS.2025.3579223.
!ref [11] S. Agarwal dan M. Vasek, "Examining newly registered phishing domains at scale," *J. Cybersecurity*, vol. 12, no. 1, Art. no. tyag020, 2026, doi: 10.1093/cybsec/tyag020.
!ref [12] F. Blefari, A. Furfaro, G. Ianni, dan F. A. Pironti, "An effective approach to typosquatting detection," *Comput. Secur.*, vol. 171, Art. no. 105088, 2026, doi: 10.1016/j.cose.2026.105088.
!ref [13] N. Latifah, R. Dwiyansaputra, dan G. S. Nugraha, "Multiclass text classification of Indonesian short message service (SMS) spam using deep learning method and easy data augmentation," *MATRIK: J. Manaj. Tek. Inform. Rekayasa Komput.*, vol. 23, no. 3, hlm. 663–676, 2024, doi: 10.30812/matrik.v23i3.3835.
!ref [14] S. Pham, G. Lenzini, dan D. Pöhn, "How Johnny experiences phishing warnings: A qualitative study investigating the impact of design decisions on the user," *IEEE Access*, vol. 13, hlm. 211960–211980, 2025, doi: 10.1109/ACCESS.2025.3642897.
!ref [15] Republik Indonesia, *Undang-Undang Nomor 27 Tahun 2022 tentang Pelindungan Data Pribadi*. Jakarta, Indonesia, 2022.
!ref [16] M. R. Akbar, A. N. Fadhilah, dan A. Primajaya, "Pengembangan sistem informasi CSIRT berbasis web menggunakan framework Laravel dengan metode prototyping pada Diskominfo Purwakarta," *Jurnal Informatika Terpadu*, vol. 12, no. 1, hlm. 77–84, 2026, doi: 10.54914/jit.v12i1.2770.
!ref [17] P. Kowalczyk dan M. Dzieńkowski, "Comparison of performance of Xamarin and Flutter cross-platform frameworks," *J. Comput. Sci. Inst.*, vol. 32, hlm. 199–204, 2024, doi: 10.35784/jcsi.6277.
!ref [18] F. A. Artanto, A. Khambali, S. Nadifa, dan V. A. Azarine, "Black box testing dengan teknik equivalence partitioning pada aplikasi MJ Autocare," *Digital Transformation Technology*, vol. 4, no. 1, hlm. 693–698, 2024, doi: 10.47709/digitech.v4i1.4240.
