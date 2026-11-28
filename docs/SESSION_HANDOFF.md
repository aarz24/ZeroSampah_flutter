# Kelanjutan sesi (28 November 2026)

Checkpoint ini melanjutkan `SUPABASE_DEPLOYMENT_STATUS.md` setelah pergantian
akun percakapan. Perubahan lama di working tree dipertahankan.

## 28 November: Tombol Bantuan & Tur Fitur Interaktif

Menambahkan tombol **Bantuan** responsif (`HelpActionButton`) di bar atas layar
utama Warga (**Beranda**, **Pilah AI**, **Setor QR**, **Komunitas**) dan Mode
Operator (**Scan Setoran**, **Rekap & Harga**). Tombol tampil sebagai pil
berbingkai `? Bantuan` pada layar standar/lebar dan otomatis menyusut menjadi
ikon `48dp` pada lebar `< 380dp` atau skala teks `> 125%`, serta berubah ke
gaya aktif saat tur berjalan.

Mengetuk **Bantuan** membuka lembar panduan cepat (`AppHelpSheet`) berisi kartu
mulai tur interaktif, ringkasan 4 tahap alur ZeroSampah, daftar lompat langsung
ke fitur, serta 3 FAQ spesifik produk. Saat tur dijalankan, `AppTourDock`
menempel tepat di atas `HomeNavigationBar` tanpa memblokir layar, berpindah tab
secara langsung untuk **5 langkah Warga** dan **3 langkah Operator** (termasuk
tombol **Tur Operator** pada langkah terakhir Warga di Mode Simulasi), sinkron
dengan ketukan tab manual, serta mendukung tombol `Escape` dan kontras tinggi
teks `200%` di `320×640`.

Analisis `lib` dan `test` bersih (`0 issues`), seluruh **173 tes Flutter** lulus
(termasuk `test/app_tour_test.dart`), serta `verify_web_demo.py` dan uji klik
Chrome lintas ponsel, desktop, Mode Operator, dan `320×640` kontras tinggi
`200%` lulus dengan nol galat halaman dan nol permintaan eksternal.

[Beranda & Bantuan](../build/tour-review/01-beranda-bantuan-phone.png) ·
[Lembar panduan ponsel](../build/tour-review/02-help-sheet-phone.png) ·
[Lembar panduan desktop](../build/tour-review/03-help-sheet-desktop.png) ·
[Tur Warga langkah 1](../build/tour-review/04-tour-step1-beranda-phone.png) ·
[Tur Setor QR desktop](../build/tour-review/06-tour-step3-setor-desktop.png) ·
[Tur Komunitas & handoff Operator](../build/tour-review/07-tour-step5-komunitas-desktop.png) ·
[Tur Operator desktop](../build/tour-review/08-tour-operator-step1-desktop.png) ·
[Kontras tinggi 200% 320dp](../build/tour-review/10-tour-hc-200-320dp.png)

## 28 November: Navigasi utama & sub-navigasi Komunitas

`HomeNavigationBar` dipisah ke `lib/features/home/widgets/home_navigation_bar.dart`
dengan permukaan kertas hangat `#FAF7F0`, penanda aktif cap hijau tua `#14532D`
ber-radius `10px`, lencana jumlah tiket QR aktif pada **Setor QR** / **Scan
Setoran**, serta dok tengah proporsional (`<= 680dp`, dilengkapi penanda
**Operator** pada mode petugas) di layar tablet/desktop agar ikon tidak lagi
merentang penuh `1280px`. Header dan `TabBar` di `CommunityHubScreen` juga
disejajarkan ke lebar konten `1120px` dengan penanda aktif `#14532D` yang
seragam dan tombol **Lapor** berbingkai tegas.

Analisis `lib` dan `test` bersih, seluruh **169 tes Flutter** lulus, serta
`verify_web_demo.py` dan uji klik Chrome lintas mode Warga, Komunitas,
Operator, dan kontras tinggi teks `200%` (`320×640`) selesai dengan nol galat
halaman dan nol permintaan eksternal.

[Beranda ponsel](../build/navbar-review/01-citizen-beranda-phone.png) ·
[Beranda desktop](../build/navbar-review/02-citizen-beranda-desktop.png) ·
[Komunitas desktop](../build/navbar-review/04-komunitas-kegiatan-desktop.png) ·
[Operator desktop](../build/navbar-review/08-operator-desktop.png) ·
[Kontras tinggi 200%](../build/navbar-review/09-navbar-hc-200-320dp.png)

## 28 November: Kegiatan warga di Komunitas

Tab **Kegiatan** memakai tata letak papan agenda Banyumas yang selaras dengan
**Peringkat** dan **Hadiah** (hijau hutan tua `#163D32`, kertas hangat
`#FAF7F0`, tipografi `DM Serif Text` + `Plus Jakarta Sans`, serta ilustrasi
cetak cukil lokal `kegiatan-banyumas.webp`). Jadwal terdekat tampil menonjol
sekali di atas (atau di kolom kiri pada layar lebar), diikuti daftar kronologis
per bulan. Tab **Saya ikuti** mengumpulkan kegiatan terdaftar dengan penanda
samping hijau, dan menu **Status** menyaring jadwal tanpa memutus hit-test.
Halaman **Detail kegiatan** dan **Buat kegiatan** ikut memakai kartu pengumuman
dan panel jadwal berdurasi otomatis yang konsisten.

Analisis `lib` dan `test` selesai tanpa temuan, dan seluruh **166 tes Flutter**
lulus. Uji demo offline di Chrome memverifikasi agenda ponsel (`390×844` &
`360×800`), tablet (`768×950`), desktop (`1280×840`), pendaftaran/pembatalan
kepesertaan, tab **Saya ikuti**, filter status kosong, validasi **Buat
kegiatan**, serta mode kontras tinggi teks `200%` pada `320×640` dengan nol
galat konsol dan nol permintaan eksternal.

[Agenda ponsel](../build/kegiatan-review/01-phone-agenda.png) ·
[Agenda desktop](../build/kegiatan-review/04-desktop-agenda.png) ·
[Detail kegiatan](../build/kegiatan-review/05-desktop-detail.png) ·
[Buat kegiatan](../build/kegiatan-review/10-desktop-create.png) ·
[Teks 200% kontras tinggi](../build/kegiatan-review/13-high-contrast-200-agenda.png)

## 27 November — Peringkat di Komunitas

Peringkat komunitas membandingkan berat setoran per 100 warga. Tiga komunitas
teratas tampil bersama, dan penanda **Komunitas saya** menunjukkan posisi warga.
Ketuk nama komunitas untuk melihat total setoran, perkiraan penduduk, dan cara
menghitung skor. Warga bisa bergabung dari rincian tersebut. Tab **Warga individu**
mengurutkan nama samaran berdasarkan saldo poin.

Analisis `lib` dan `test` bersih. Seluruh 148 tes Flutter lulus, termasuk
perpindahan fokus dengan tombol panah, Home, End, Tab, dan Shift+Tab.
Di Chrome, warga dapat membuka rincian dengan keyboard, berpindah tab,
membatalkan permintaan bergabung, lalu mengonfirmasi dan melihat penanda
keanggotaan berpindah. Demo lokal mencatat nol galat halaman dan nol permintaan
jaringan eksternal.

[Peringkat di ponsel](../build/peringkat-review/komunitas-360.png) ·
[Peringkat di desktop](../build/peringkat-review/desktop.png) ·
[Teks 200% dan kontras tinggi](../build/peringkat-review/aksesibilitas.png) ·
[Hasil uji Chrome](../build/peringkat-review/result.json)

## 27 November — Beranda warga

Beranda merangkum berat terverifikasi, jumlah setoran, tabungan dan saldo poin
dalam satu tempat. **Buka tiket** membuka QR yang paling dekat masa
kedaluwarsanya. Jika tidak ada QR aktif, **Lihat struk** membuka setoran
terakhir yang sudah ditimbang. Pada desktop, ringkasan berdampingan dengan
tiket dan pintasan. Pada ponsel, keduanya berada di atas tren tujuh minggu.
Tantangan yang bonusnya sudah bisa diklaim muncul lebih dulu.

Dalam uji Chrome pada demo rilis, penimbangan 2,40 kg mengubah total dari
4,50 kg menjadi 6,90 kg dan mengganti pintasan QR dengan struk. Dalam skenario
terpisah, klaim 30 poin memperbarui saldo dari 185 menjadi 215 poin.
Pemeriksaan mencakup pintasan, tiga tampilan tren, rincian mingguan melalui
keyboard, panduan B3, serta kontras tinggi dan teks 200% pada lebar 320 px.
Kedua uji browser selesai tanpa galat halaman atau permintaan eksternal.
Analisis `lib` dan `test` bersih dan seluruh 143 tes Flutter lulus.

[Beranda ponsel](../build/beranda-review/final/beranda-phone.png) ·
[Beranda desktop](../build/beranda-review/final/beranda-desktop.png) ·
[Teks 200%](../build/beranda-review/final/beranda-320-high-contrast-200.png) ·
[Hasil uji Chrome](../build/beranda-review/final/result.json)

## 27 November — Peta setoran Banyumas

Pada peta offline Purwokerto, nomor penanda cocok dengan nomor di daftar
**Tujuan terdekat**. Di ponsel, daftar berada di bawah peta. Pada desktop
1280 × 840, peta dan daftar tampil berdampingan dan ketiga filter lokasi serta
laporan terlihat di atas navigasi bawah.

Dalam demo, memilih **Organik Kebun** menampilkan enam dari sepuluh lokasi.
Daftar menunjukkan harga per kilogram dan rincian lokasi menempatkan bahan
pilihan di urutan pertama. Uji Chrome juga mengonfirmasi bahwa **Setor ke sini**
membawa tujuan yang dipilih, Bank Sampah Sokanegara, ke formulir Setor QR.

Seluruh **142 tes Flutter lulus**. Tes penanda memeriksa bahwa kesepuluh lokasi
demo masing-masing memiliki area sentuh minimal 48 dp tanpa tumpang tindih
pada lebar 320, 390 dan 1280 dp. Analisis `lib` dan `test` selesai tanpa
temuan. Pemeriksaan Chrome pada build rilis demo mencakup kontras tinggi
dengan teks 200% pada lebar 320 px. Geometri peta dimuat dari aset lokal dan
tidak ada permintaan eksternal atau galat halaman selama pengujian.

[Peta ponsel](../build/peta-review/after/peta-phone.png) ·
[Peta desktop](../build/peta-review/after/peta-desktop.png) ·
[Filter Organik Kebun](../build/peta-review/after/peta-organik-phone.png) ·
[Hasil uji Chrome](../build/peta-review/after/result.json)

## 27 November — Ilustrasi loket dan katalog bahan Setor QR

Sampul buku setoran memperlihatkan warga menunjukkan ponsel kepada petugas di
meja timbang. Formulir menampilkan gambar, nama, dan tarif per kilogram untuk
bahan yang diterima di tujuan terpilih. Mengetuk gambar membuka kolom berat.
Setelah bahan pertama dipilih, tombol **Tambah jenis sampah** membuka daftar
bahan lain. Gambar yang sama mengikuti bahan ke rincian timbang dan struk.

Sepuluh ilustrasi bahan dan gambar loket tersedia sebagai aset WebP lokal.
Tampilan teks besar memakai satu kolom agar nama dan tarif tetap terbaca.

Seluruh 138 tes Flutter lulus. Uji demo offline di Chrome mencakup pemilihan
bahan pada teks 200%, pembacaan QR dari layar ponsel dan desktop, serta
pembukaan kembali struk setelah penimbangan. Uji berjalan tanpa permintaan
eksternal atau galat halaman.

[Formulir ponsel](../build/ui-overhaul/setor-illustrated/form-phone.png) ·
[Katalog bahan](../build/ui-overhaul/setor-illustrated/materials-phone.png) ·
[Desktop](../build/ui-overhaul/setor-illustrated/form-desktop.png) ·
[Hasil pengujian](../build/ui-overhaul/setor-illustrated/result.json)

## 27 November — Setor QR

Buku setoran menampilkan saldo, berat yang sudah ditimbang, dan pintasan ke QR
aktif. Dari **Setoran baru**, warga memilih tujuan, menambah jenis sampah yang
diterima, lalu mengisi berat untuk melihat estimasi. Berat yang dikoreksi tetap
tersimpan saat warga membuka **Riwayat** dan kembali ke formulir.

Tiket menempatkan QR di atas rincian pada ponsel dan di sampingnya pada layar
lebar. **Kode manual** membuka salinan lengkap untuk petugas. Ketika masa
berlaku habis, layar tiket dan riwayat langsung memperbarui status. Setelah
penimbangan, warga dapat membuka kembali struk berisi berat akhir, nilai
tabungan, dan poin.

Di Chrome, tiket demo untuk **0,75 kg PET** menghasilkan **Rp2.250 dan 15
poin** setelah simulasi penimbangan. Kode yang disalin sama persis dengan
hasil pembacaan QR dari tangkapan layar. Pada lebar layar 320 px, sisi QR
bertambah dari 170 menjadi **255 px**. Pada lebar 390 dan 1.280 px, sisinya
**340 px**. Dengan kontras tinggi dan teks 200% di lebar 320 px, pintasan
**Buka QR aktif** bisa dipilih sendiri dan QR terbaca segera setelah tiket
dibuka, tanpa menggulir.

Seluruh **137 tes Flutter** lulus dan analisis `lib` serta `test` selesai
tanpa temuan. Kedua uji Chrome pada build rilis web demo mencatat nol
permintaan eksternal dan nol galat halaman.

[Formulir dan estimasi](../build/ui-overhaul/setor-review/estimate-phone.png) ·
[Tiket 320 px](../build/ui-overhaul/setor-review/ticket-320.png) ·
[Tiket teks 200%](../build/ui-overhaul/setor-review/ticket-320-high-contrast-200.png) ·
[Struk](../build/ui-overhaul/setor-review/verified-phone.png) ·
[Hasil uji QR](../build/ui-overhaul/setor-review/result.json)

## 26–27 November — Pilah AI

Layar foto memakai ilustrasi botol utuh sebagai contoh cara membingkai sampah.
Warga bisa mengambil foto, memilih dari galeri, atau langsung mengisi kategori
dan berat. Jika foto gagal dikenali, pilihan manual muncul sebelum tombol
untuk mencoba lagi.

Hasil menampilkan petunjuk pemilahan, perkiraan berat dan nilai per barang.
Di layar lebar, ringkasan setoran berada di samping daftar barang. Warga dapat
mengoreksi berat sebelum membuat tiket, atau mengurungkan penghapusan barang.

Seluruh 135 tes Flutter lulus. Pada lebar 320 dp dan ukuran teks 200%, kontrol
koreksi dan hapus dapat berpindah baris. Uji formulir manual juga memeriksa
penyimpanan berat 0,75 kg ketika papan ketik terbuka dan kontras tinggi aktif.

Uji demo offline di Chrome memeriksa bahwa pesan pemindaian terlihat setelah
foto dipilih dari galeri. Ketika pengenalan gagal, warga berhasil memasukkan
0,65 kg secara manual. Kedua pemeriksaan browser selesai dengan nol permintaan
eksternal dan nol galat halaman.

[Pilah AI di ponsel](../build/ui-overhaul/pilah-review/scan-phone.png) ·
[Hasil di ponsel](../build/ui-overhaul/pilah-review/results-phone.png) ·
[Ringkasan di desktop](../build/ui-overhaul/pilah-review/results-desktop.png)

## 26 November malam — pemulihan kata sandi

Dari layar kata sandi, **Lupa kata sandi?** kini menampilkan alamat yang sudah
dimasukkan. Warga dapat meminta kode, membuat kata sandi baru, mengirim ulang
kode, atau kembali ke layar masuk. Setelah pengiriman ulang, fokus kembali ke
kolom kode yang kosong. Pintasan demo tersembunyi saat dialog terbuka.

Di web, kontrol aksesibilitas tersedia sejak aplikasi dibuka. Uji Chrome
memeriksa bahwa pilihan teks dan masukan kata sandi tetap tersimpan ketika
pengguna beralih dari mouse ke kontrol aksesibilitas.

Pengujian memakai respons Clerk simulasi. Chrome mencapai beranda setelah
permintaan pertama ditolak, kode salah dikoreksi, dan kata sandi baru diterima.
Pengujian widget memastikan ketukan berulang hanya mengirim satu permintaan.
Analisis Flutter untuk `lib` dan `test` selesai tanpa temuan. Seluruh 134 tes
Flutter lulus. Demo offline di Chrome mencatat nol permintaan eksternal dan
nol galat halaman.

[Pratinjau pemulihan](../build/login-design/login-review/pemulihan.png) ·
[Formulir kode dan kata sandi baru](../build/login-design/login-review/pemulihan-kode.png)

## 26 November — pembaruan visual buku setoran

Sampul kini memakai ilustrasi cetak cukil bank sampah di kaki Gunung Slamet.
Di desktop, sampul dan formulir tampil sebagai dua halaman buku. Di ponsel,
ilustrasi berada di samping judul sampul agar kolom email mudah dijangkau.
Langkah kata sandi dan kode menampilkan alamat email beserta tombol untuk
menggantinya. Teks pembuka demo diperpendek agar kedua pilihan masuk
terjangkau pada layar 360 × 640.

Analisis Flutter bersih dan semua 133 tes lulus. Pada ukuran teks standar,
Chrome mengukur jarak antara tombol Google dan bilah demo sebesar 20 px
di layar 320 × 640 dan 16 px di layar 360 × 640 sebelum halaman digulir.

Pratinjau Chrome tersedia untuk [ponsel](../build/login-design/login-review/masuk.png),
[desktop](../build/login-design/login-review/masuk-desktop.png), dan
[kata sandi](../build/login-design/login-review/kata-sandi.png).

<details>
<summary>Sumber ilustrasi sampul</summary>

[Ilustrasi WebP lokal](../assets/images/banyumas-passbook.webp) berukuran
1008 × 672 piksel. Gambar dibuat dengan ImageGen bawaan memakai prompt berikut.

> Use case: illustration-story. Create the finished art plate for a printed Indonesian savings passbook cover. Wide landscape composition 3:2, full bleed, flat vintage hand-pulled linocut in exactly four inks: deep forest green, muted fern, butter cream, small accents of ochre gold. A Central Javanese village waste bank at the foot of Mount Slamet. A striking large vintage metal mechanical scale with dial and bundled cardboard is the hero in the lower right foreground. On the middle left an open-sided sorting pavilion with a tiled roof and neatly stacked deposit sacks, behind it layered fields, banana leaves, distant volcano and a small sun. Hand-carved dry ink edges and broad, elegant confident shapes, limited fine hatching, strong silhouette readable as a thumbnail. Composition fills entire horizontal image naturally, like a collectible block print by an accomplished contemporary printmaker. Absolutely no lettering, numbers, typography, border, UI, or mockup. This is only the scenic illustration. Flat orthographic print, no photo of paper.

</details>

## 26 November — layar masuk dan koreksi kata sandi

Pekerjaan terakhir berfokus pada layar masuk dengan sampul buku setoran
Banyumas. Di HP, kolom kata sandi kini memakai lebar penuh. Tombol
**Tampilkan** dan **Sembunyikan** berada di samping label. Kesalahan isian
hilang ketika pengguna mulai mengoreksi teks. Chrome mempertahankan fokus
dan mengirim kata sandi yang baru diketik setelah percobaan yang ditolak.

Seluruh 133 tes Flutter lulus. Analisis `lib` dan `test` selesai tanpa temuan.
Uji Chrome memakai respons Clerk simulasi dan mencapai beranda lewat kata sandi
maupun kode email. Uji juga mencakup kontras tinggi dengan teks 200% pada lebar
320 px. Demo offline mencatat nol permintaan eksternal dan nol galat halaman.

Uji regresi ada di [login_panel_test.dart](../test/login_panel_test.dart).
Tangkapan layar lokal tersedia untuk [ponsel](../build/login-design/login-review/masuk.png),
[desktop](../build/login-design/login-review/masuk-desktop.png), dan
[langkah kata sandi](../build/login-design/login-review/kata-sandi.png).

## 19 November, 03:15 WIB — hasil Pilah AI versi 5 di LTE

Pada HP Android 15 dengan **ZeroSampah Uji 4009**, satu foto dari Galeri
menghasilkan satu item AI dalam **5,663 detik** sejak aplikasi menerima
foto sampai frame pertama hasil tampil. Sampel ini memenuhi target F1
di bawah 6 detik dengan selisih **0,337 detik**. Rute aktif saat pencatat
dimulai dan saat hasil dibaca adalah `CELLULAR` dengan radio `LTE`.
Waktu sejak mengetuk Galeri, termasuk memilih foto, adalah 26,579 detik.

Supabase mencatat HTTP 200 pada fungsi versi 5 dengan ukuran JPEG yang
sama, 51.366 byte. Eksekusi server memerlukan 5,192 detik, termasuk
4,337 detik untuk panggilan Gemini. Log invokasi dan log fase memiliki
ID permintaan yang sama. Rincian ada di
[pengujian Android](ANDROID_DEVICE_VALIDATION.md#pilah-ai-versi-5-di-lte).
Bukti perangkat dan server ada di
`build/android-device-check/photo-timing-1795032899286.json` dan
`build/edge-v5-check/lte-20261118T201459Z.json`.

## 18 November, 22:12 WIB — menunggu LTE untuk uji Pilah AI

Pencatat sempat aktif di LTE pada 21:18 WIB. Saat sesi dilanjutkan, proses
Android sudah berganti. Log proses lama tidak memuat hasil Pilah AI setelah
waktu mulai tersebut. Kueri Supabase juga tidak menemukan POST versi 5 pada
rentang 21:18–22:09 WIB. Sampel LTE terakhir yang selesai masih **8,928 detik**
pada versi 4.

APK **4009** terhubung lewat USB. Halaman **Pilah AI** dan tombol **Galeri**
sudah dibuka kembali dari tab operator. Pada 22:12 WIB, rute aktif masih
Wi-Fi dan proses baru mencatat nol sampel. Setelah pemilik mengaktifkan data
seluler dan mematikan Wi-Fi, cek `python build/android-device-check/photo_timing.py status`.
Saat rute `CELLULAR` menunjukkan LTE, jalankan `arm` pada skrip yang sama,
minta pemilik memilih satu foto, lalu jalankan `read` saat hasil tampil.
Kueri `build/edge-v5-check/scan-phases.sql` kini juga menampilkan status
HTTP gagal serta ID permintaan bila tersedia untuk mencocokkan log server.

Pada 22:15 WIB, demo offline di Chrome selebar 360 piksel berhasil membuka
satu JPEG uji lewat **Galeri**. Alat uji menjeda pembacaan JPEG dan memeriksa
bahwa teks **Mengenali foto dan menyiapkan panduan pilah...** tergambar.
Sesudah pembacaan dilanjutkan, status menghilang, pesan **Belum ada hasil
pemilahan** tampil, dan **Pilih manual** membuka formulir kategori.
Chrome mencatat nol kesalahan JavaScript dan nol permintaan eksternal.
Bukti ada di `build/web-ui-check/scan-loading-verification.json`.

## 18 November malam — Pilah AI versi 5 siap diuji di LTE

Supabase mencatat `ai-waste-scan` versi 5 aktif sejak **17:11 WIB**. Pada
pemeriksaan malam, SHA-256 `handler.ts` dan `index.ts` yang diunduh dari
project ZeroSampah cocok dengan kedua berkas lokal. Tes Edge lokal,
**20 pemeriksaan layanan** dan **109 tes Flutter** lulus. Analisis statis
Flutter selesai tanpa temuan. Bukti ada di
`build/edge-v5-check/verification.json`.

Versi 5 meminta satu instruksi pilah singkat per benda dan satu tips untuk
seluruh foto. Pada dua foto uji publik yang sama, durasi panggilan langsung ke
Gemini berubah dari 3,106 menjadi 2,473 detik dan dari 3,107 menjadi 2,744
detik. Hasil kategori cocok pada tiap pasangan. Semua respons memuat
instruksi pilah dan tips.
Setiap pasangan memakai satu percobaan per variasi. Waktu ini hanya mencakup
panggilan dari laptop ke Gemini. Rinciannya ada di
`build/android-device-check/scan-provider-comparison.json`.

Log `scan_sort_timing` versi 5 mencatat jumlah item dan durasi sebelum,
selama, serta sesudah panggilan Gemini. Di HP Android 15, APK **4009** sudah
menampilkan halaman Pilah AI dan tombol **Galeri**. Pemeriksaan pukul
**21:15 WIB** masih mendeteksi Wi-Fi. Sampel LTE terakhir tetap **8,928
detik** dengan fungsi versi 4. Untuk mengukur versi 5, aktifkan data seluler,
matikan Wi-Fi dan biarkan USB terpasang. Sesudah rute LTE terkonfirmasi,
jalankan `python build/android-device-check/photo_timing.py arm`, pilih satu
foto sampah di Galeri, lalu jalankan perintah yang sama dengan `read`.
Kueri durasi server tersimpan di `build/edge-v5-check/scan-phases.sql`.

## 18 November, 16:54 WIB — target waktu verifikasi QR tercapai

Pemilik menampilkan QR warga baru di laptop dan menyetujui satu setoran uji.
Di HP Android 15 dengan APK 4009, hanya dua ketukan diperlukan. Sejak ketukan
**Buka kamera pemindai**, formulir timbangan teramati pada **7,558 detik**.
Berat PET yang sudah terisi **2,40 kg** cocok dengan skenario Eco Kampus.
Setelah satu ketukan **Konfirmasi & kirim saldo/poin**, struk **Terverifikasi**
teramati pada **10,584 detik** sejak kamera dibuka. Angka ini batas atas karena
alat membaca tampilan Android secara berkala. Target F2 sebesar ≤30 detik
tercapai pada percobaan dengan berat sesuai estimasi dan tanpa foto timbangan.

Struk mencantumkan **Rp7.200 simulasi dan 48 poin**. Tab warga menerima
pembaruan setoran dan poin melalui Realtime, membaca kembali hasil, dan
menemukan **tepat satu kredit 48 poin** untuk tiket tersebut. Bukti waktu
dan pemeriksaan warga tersimpan di
`build/android-device-check/operator-qr-timing-20261118T095441Z.json`.

## 18 November sore — uji Pilah AI dan demo Web

Pada 16:33 WIB, **ZeroSampah Uji 4009** di HP Android 15 menampilkan dua item
hasil AI. Pemilik mengonfirmasi hasil muncul. Rute awal dan akhir `CELLULAR`
dengan radio LTE. Dari aplikasi menerima foto sampai frame pertama hasil,
durasi **8,928 detik**, melebihi target F1 di bawah 6 detik sebesar 2,928 detik.
Persiapan JPEG 77.901 byte memerlukan 0,290 detik, panggilan layanan 8,610
detik, dan sisanya 0,028 detik. Penantian token di HP tercatat 0 ms pada
ketelitian milidetik. Dari ketukan Galeri, termasuk pemilihan foto, totalnya
15,681 detik. Bukti ada di `build/android-device-check/photo-timing-1794994418664.json`.

Log Supabase pukul 09:33–09:34 UTC memuat satu POST `ai-waste-scan`, dengan
ukuran 77.901 byte yang cocok dengan JPEG perangkat. Fungsi versi 4 mencatat
HTTP 200 dan eksekusi **8,226 detik**. Selisih terhadap durasi panggilan di HP
sebesar 0,384 detik. Log gateway untuk kuota (HTTP 200) dan pencatatan
kategori (HTTP 201) berjarak **7,852 detik**. Kode memanggil Gemini dan
memvalidasi hasil di antara kedua operasi itu. Pengaitan dua log gateway
berdasarkan rentang waktu dan urutan operasi. Durasi Gemini sendiri belum
diukur secara terpisah. Bukti ada di `build/android-device-check/photo-4009-server-timing.json`.

Sampel APK 4008 sebelumnya memerlukan 20,340 detik untuk JPEG 51.366 byte
dengan satu item. Perbedaan hasil dan ukuran foto membatasi perbandingan.

Uji Chrome dari sesi lama berhenti sebelum tombol demo tampil saat akses
eksternal diblokir. Aplikasi Web kini memuat helper passkeys dan CanvasKit dari
server aplikasi, serta memakai Roboto bawaan untuk teks. Di Chrome dengan profil
baru pada lebar 360 piksel, tombol demo membuka Beranda, judul Aksesibilitas
tergambar dan pilihan 200% bertahan setelah muat ulang. Browser mencatat nol
kesalahan JavaScript dan nol permintaan eksternal pada alur itu. Alur yang sama
juga lulus dengan konfigurasi `.env.example` dan key publik kosong. Bukti
untuk konfigurasi demo utama ada di
`build/web-ui-check/browser-verification.json`. Uji dapat diulang dengan
`python scripts/verify_web_demo.py build/web-ui-check/build/web`.
Build Web yang diuji memakai JavaScript. Pemeriksaan awal WebAssembly masih
menemukan ketidakcocokan di `ua_client_hints` dan `flutter_tts`.

Seluruh 109 tes Flutter lulus dan analisis statis bersih. APK demo bertanda
tangan debug berukuran 14,45 MB untuk ARMv7, 15,03 MB untuk ARM64 dan 15,55 MB
untuk x86_64. Isi font dan hash setiap APK cocok dengan bukti build. Hash
konfigurasi lokal cocok dengan nilai sebelum build. Bukti artefak ada di
`build/android-device-check/demo-web-fonts-verification.json`.

## 18 November — unggahan JPEG dan pengukuran jaringan

Pada rentang waktu uji LTE APK 4008 (04:09:30–04:11:15 UTC), log invokasi
Supabase memuat satu panggilan Pilah AI. Statusnya HTTP 200, region
`ap-southeast-1`, dan waktu eksekusinya 3.719 ms. Panggilan layanan dari app
memakan 20.192 ms. Selisih 16.473 ms mencakup pekerjaan di luar waktu eksekusi
Edge yang tercatat. Bukti lama belum memisahkan waktu autentikasi, unggah,
dan perjalanan respons.

Versi 4 `ai-waste-scan` sudah aktif di backend ZeroSampah. Pilah AI mengirim
JPEG langsung dan memulai pengambilan tarif ketika pemilih foto dibuka.
Untuk foto 51.366 byte sebelumnya, representasi base64 sendiri memerlukan
68.488 byte. Build pengukuran kini mencatat awal dan akhir penantian token
Clerk untuk pemindaian itu. Model, pemeriksaan sesi, kuota dan pencatatan
kategori tetap melalui handler yang sama.

Kartu dan TTS menyebut nama benda bersama kategorinya. Koreksi berat
mempertahankan nama dan instruksi pilah item. Ukuran teks 200% tersedia
langsung di halaman Aksesibilitas.

APK 4009 (ARM64, 14.753.008 byte) telah dipasang sebagai pembaruan pada HP
Android 15. Sesi operator kembali ke halaman Scan Setoran. Pencatat waktu
diaktifkan pada 11:53 WIB dalam halaman Pilah AI, dengan jaringan LTE.
Pada 11:57 WIB sampel masih kosong. Pemilik diminta memilih satu foto sampah
lewat Galeri dan membiarkan layar hasil terbuka. Baca hasil dengan
`python build/android-device-check/photo_timing.py read`. Pengukuran F2
memerlukan tiket warga baru, karena tiket kamera sebelumnya sudah terverifikasi.

Seluruh 109 tes Flutter, analisis statis dan 20 pemeriksaan hosted lulus.
Tiga APK demo memiliki tanda tangan debug dan ukuran 14,17–15,27 MB. Hash
konfigurasi lokal cocok sesudah build. Bukti artefak ada di
`build/android-device-check/demo-scan-jpeg-verification.json`. Build uji HP
mendahului satu penambahan kurung kurawal untuk lint pada pemanggilan refresh tarif.

## 18 November — tarif setoran dan pengukuran Pilah AI

Sesi terakhir beralih dari QR yang sudah terverifikasi ke dua pengukuran PRD.
F1 menargetkan respons foto di bawah 6 detik pada 4G. F2 menargetkan verifikasi
operator dalam 30 detik. Bukti struk dan satu kredit 48 poin pada APK 4006
tetap berlaku untuk pengujian fungsi QR.

Pilah AI menyiapkan JPEG tanpa menunggu GPS. Kartu pemilahan dan formulir
setoran memakai tujuan dan tarif yang sama. Pada mode live, nilai estimasi
menunggu tarif dari katalog server. Untuk Eco Kampus, pembacaan publik pada
18 November mengonfirmasi tarif simulasi PET Rp3.000/kg dan 20 poin/kg.

Tes regresi mereproduksi selisih saat perkiraan berat memiliki tiga desimal.
Kartu warga, formulir operator dan struk demo sekarang memakai pembulatan
berat per kategori ke 0,01 kg sebelum menghitung nilai. Pada tarif Eco Kampus,
0,335 kg menghasilkan 0,34 kg, Rp1.020 dan 7 poin. Tes juga mencakup 1,005 kg
dan nilai tepat setengah rupiah. Hasilnya cocok dengan perhitungan PostgreSQL
lokal. Seluruh 108 tes Flutter lulus dan analisis statis bersih.

APK pengukuran 4007 sudah dipasang sebagai pembaruan dan halaman Pilah AI
dibuka dari sesi operator. Saat pencatat waktu diaktifkan, HP masih memakai
Wi-Fi dan belum merekam sampel. Pengukuran memakai
`build/android-device-check/photo_timing.py`. Perintah `arm` menandai awal
percobaan dan `read` membaca hasil dari proses yang sama. Durasi setelah pemilih
foto mengembalikan gambar dan durasi sejak tombol kamera/galeri diketuk
dicatat terpisah, beserta jenis jaringan dan status hasil pemilahan.

APK uji ARM64 **4008** kemudian dipasang. Di HP, kategori PET dengan isian
manual **0,335 kg** menghasilkan kartu **0,34 kg, Rp1.020 dan 7 poin**. Halaman
Setor QR mempertahankan pilihan **TPST Tanjung**, isian asal dan estimasi
**Rp1.020, 7 poin, 0,40 kg CO₂e**. Pemeriksaan berhenti di formulir. Bukti
angka layar tersimpan di
`build/android-device-check/tariff-rounding-4008-verification.json`.

Pada **11:10 WIB** pemilik mengonfirmasi pemilahan foto berhasil. APK 4008
menampilkan satu item dengan keyakinan AI 90%. Rute Android pada awal dan
akhir pengukuran adalah `CELLULAR` dengan radio `LTE`. Dari foto diterima
aplikasi sampai frame hasil pertama diperlukan **20,340 detik**, termasuk
**0,130 detik** untuk persiapan JPEG (51.366 byte) dan **20,192 detik** untuk
panggilan layanan. Durasi dari ketukan awal, termasuk waktu memilih atau
mengambil foto, adalah 29,448 detik. Sampel ini melampaui target F1 di bawah
6 detik. Pembaca log kini menerima spasi sebelum cap waktu Android. Bukti
tersimpan di `build/android-device-check/photo-timing-1794975034665.json`.
Uji waktu F2 memerlukan QR warga baru dan satu verifikasi terukur.

Tiga APK demo terbaru berukuran 14,17 MB (ARMv7), 14,75 MB (ARM64), dan
15,28 MB (x86_64). Tanda tangan, konfigurasi publik, mode demo, konstruktor
pemindai, dan hash artefak terverifikasi. Hash `.env` utama cocok setelah
build. Bukti ada di `build/android-device-check/demo-tariff-rounding-verification.json`.

## 18 November pagi — koreksi foto nyata sampai ke formulir Setor QR

Pada APK 4005, dua percobaan foto berakhir di pilihan manual meskipun HP
memiliki jaringan aktif. APK uji **4006** sudah tersedia dari sesi sebelumnya.
Versi ini memasok klien Supabase ke pemindai melalui provider pada root aplikasi.
Pembaruan terpasang di atas 4005 dan sesi operator pulih. Pemilik kemudian
mengonfirmasi foto berhasil diklasifikasikan. Status HTTP dan durasi kedua
percobaan lama tidak terekam.

Pada HP, **Hasil pemilahan** menampilkan keyakinan AI **85%**. Kartu awal
memuat **Logam dan Kaleng 0,50 kg (Rp2.500, 13 poin)** serta **Residu / Sachet
0,10 kg (Rp0, 0 poin)**. Koreksi berat logam ke **0,64 kg** lewat **Simpan**
mengubah total menjadi **Rp3.200, 16 poin, 1,31 kg CO₂e**. Setelah mengetuk
**Lanjut buat tiket setoran**, kedua kategori terpilih dengan berat **0,64 kg**
dan **0,10 kg** di formulir Setor QR. Nilai estimasinya cocok. Pengujian berhenti
pada formulir sebelum pembuatan tiket. Foto, token dan identitas tidak disalin.

Di sumber utama, tes startup memeriksa klien yang diterima pemindai sebelum
Clerk membuka penyimpanan native. Seluruh **104 tes Flutter lulus** dan
`flutter analyze --no-pub` selesai tanpa temuan. Uji foto di HP memakai APK
4006 yang dibangun sebelum pemisahan inisialisasi dan `runApp` untuk tes ini.
APK demo terbaru berukuran **14,17 MB** (ARMv7), **14,75 MB** (ARM64),
dan **15,27 MB** (x86_64). Ketiganya lulus pemeriksaan tanda tangan, mode
demo, konfigurasi publik dan konstruktor pemindai. Hash `.env` utama cocok
dengan nilai sebelum build.
Target respons di bawah 6 detik pada 4G masih memerlukan pengukuran tersendiri.

Pada uji kamera QR berikutnya, pemilik memindai QR tiket uji dari layar laptop
dan melaporkan formulir penimbangan terbuka. Pemeriksaan HP pada **06:45 WIB**
menemukan **Verifikasi timbangan** di Eco Kampus Tel-U Purwokerto, dengan
**2,40 kg, Rp7.200, 48 poin** dan estimasi **2,80 kg CO₂e**. Halaman warga
melaporkan pembuatan tiket, pengulangan dengan tiket yang sama, dan koneksi
Realtime lulus. Pada **06:48 WIB**, setelah pemilik menyetujui kredit uji,
operator menekan **Konfirmasi & kirim saldo/poin** sekali tanpa foto opsional.
Struk APK 4006 menampilkan **Terverifikasi**, Botol Plastik PET **2,40 kg**,
**Rp7.200**, **48 poin**, dan estimasi **2,80 kg CO₂e**. Tab warga di laptop
menerima kedua event Realtime untuk tiket tersebut, membaca hasil verifikasi
dan menemukan **tepat satu kredit 48 poin** untuk referensi setoran itu.
Skenario kamera hingga struk selesai. Jeda persetujuan memisahkan pemindaian
dan konfirmasi, sehingga target waktu TASK-18 masih perlu diukur. Bukti
tersimpan di `build/android-device-check/camera-qr-credit-verification.json`.

## 18 November pagi — pengaturan aksesibilitas setelah aplikasi dibuka kembali

Pemilik telah melihat kontrol Aksesibilitas dan meminta pemeriksaan lain
dilanjutkan. Label yang diucapkan TalkBack, urutan fokus, dan aktivasi Kembali
dengan ketuk dua kali masih belum teruji. Hasil melihat kontrol berasal dari
`build/android-device-check/talkback-device-verification.json`, yang diperbarui
setelah ringkasan sesi sebelumnya.

Pada HP Android 15, APK uji **4004** mula-mula menampilkan kontras standar,
teks 100%, dan bantuan suara otomatis mati. Kontras tinggi dan 160% berhasil
dipilih. Setelah proses aplikasi dihentikan dan diluncurkan kembali, sesi
operator pulih tetapi kedua pilihan kembali ke kontras standar dan 100%.
Preferensi aksesibilitas sebelumnya hanya tersimpan di memori.

APK uji **4005** sudah terpasang sebagai pembaruan. Kontras tinggi, teks 160%,
dan bantuan suara otomatis bertahan setelah proses dihentikan dan dibuka lagi.
Halaman Aksesibilitas dan halaman awal Pilah AI dapat dibaca pada 160%.
Setelan awal HP kemudian dipulihkan dan diperiksa setelah restart kedua
(kontras standar, 100%, bantuan suara otomatis mati). Sesi operator tetap
aktif. Uji ini tidak membuat atau memverifikasi tiket. Bukti perangkat ada di
`build/android-device-check/accessibility-restart-verification.json`.

Seluruh **102 tes Flutter lulus**, termasuk uji preferensi melalui peluncur
demo. Uji koreksi dengan contoh demo mengubah PET dari 0,40 ke 0,65 kg melalui
**Simpan**. Estimasi item berubah menjadi Rp1.950 / 13 poin dan formulir
setoran menerima 0,65 kg. Analisis Flutter selesai tanpa temuan. Ketiga APK demo sudah dibangun
ulang dan masing-masing berukuran kurang dari 25 MB. Rincian artefak tersimpan
di `build/android-device-check/demo-accessibility-verification.json`.

Saat checkpoint 4005, **bantuan manual** diperlukan untuk uji tombol **Simpan** pada
koreksi hasil foto. Halaman **Pilah AI** sudah dibuka dengan pengaturan semula.
Pemilik diminta mengambil atau memilih satu foto sampah di HP dan membiarkan
**Hasil pemilahan** terbuka. Setelah itu, periksa perubahan satu item dan
estimasi di layar. Uji kamera dengan QR warga yang valid masih tersisa.
Pertahankan tiket PET 0,37 kg dan 0,38 kg untuk riwayat uji offline.

## Riwayat 18 November dini hari — offline dan lokasi lulus

Pada **18 November 2026, sekitar 00:41 WIB**, pemeriksaan langsung perangkat
mengonfirmasi **versionCode 4004** sudah terpasang dan berjalan di depan.
Tidak ada fatal exception, unhandled exception, overflow Flutter, atau error
inisialisasi pemindai pada cuplikan log. Ini menggantikan status instalasi gagal
di bawah; pemasangan yang akhirnya berhasil tidak diamati pada kelanjutan ini.
Tidak perlu memasang ulang atau login ulang.

Pada **00:45–00:51 WIB**, pemilik mematikan Wi-Fi/data seluler, dan pemeriksaan
perangkat mengonfirmasi keduanya mati serta tidak ada default network. Formulir
lama sudah tertutup; Beranda tidak memiliki antrean dan riwayat hanya berisi
tiket 0,37 kg. PET **0,38 kg** menuju Eco Kampus disiapkan kembali, lalu tombol
Buat QR ditekan **satu kali**. Beranda menampilkan satu aksi menunggu sinkronisasi
dan 0 poin; snackbar sukses sesaat tidak tertangkap.

Cold start tanpa penghapusan data **lulus**: UI dan sesi operator pulih, navigasi
ke Beranda berfungsi, dan **satu antrean tetap tersimpan** saat HP masih offline.
Retry menampilkan **Koneksi belum tersedia. Antrean tetap tersimpan.**, bukan
penolakan sesi/izin. Activity Android TotalTime 960 ms / WaitTime 972 ms tidak
dianggap pengukuran waktu siap pakai Flutter.

Setelah pemilik mengaktifkan internet lagi, antrean otomatis kosong. Daftar
operator setelah refresh menampilkan berat 0,38 / 0,37 / 2,4 / 2,4 kg, tepat satu
tiket regresi. Riwayat pribadi setelah refresh berisi 0,38 dan 0,37 kg; keduanya
menunggu penimbangan, **Rp0 / 0 poin**. Beranda tetap Rp0, 0 poin, dan 0,00 kg
terverifikasi. Ini bukti UI; SQL independen tidak dijalankan. Tidak ada verifikasi
operator, penghapusan data, atau tiket tambahan. Jangan buat ulang kedua tiket.

Seluruh **63 berkas Dart** salinan masih cocok dengan sumber utama dan hash
`.env` utama tetap sama. Tes yang telah lulus tidak dijalankan ulang. Cuplikan
log proses akhir tidak menunjukkan crash/overflow/error pemindai. Pesan umum
layanan tidak tersedia sempat tampil selama pemulihan jaringan.

Bukti: `build/android-device-check/offline-regression-verification.json`.
Internet HP kini aktif. Pada **00:53 WIB**, tombol **Gunakan lokasi saat ini**
mengisi field laporan yang sebelumnya kosong dengan koordinat valid dan berbeda
dari fallback kampus. Tidak ada foto/laporan yang dikirim; koordinat tidak
disimpan dalam bukti. Setelah peta/lokasi diperbarui, lima entri tujuan yang
terlihat tersusun menurut jarak menaik. Akurasi lokasi/satelit dan tampilan tile
peta tidak diukur. Bukti: `build/android-device-check/location-device-verification.json`.

**Bantuan manual yang sedang diminta: uji TalkBack pada halaman Aksesibilitas.**
Halaman sudah dibuka; pemilik diminta memeriksa judul, Kontras tinggi, pilihan
100%/130%/160%, urutan fokus, dan aktivasi tombol Kembali, lalu mengembalikan
TalkBack ke keadaan semula. Jangan menyatakan lulus sebelum mendapat hasil.
Status permintaan tersimpan pada `build/android-device-check/talkback-device-verification.json`.

Pada **01:05 WIB**, pembangunan ulang APK demo utama untuk perbaikan startup
selesai. Build awal di sandbox tertahan pada lock cache Flutter; proses Flutter
yang tertahan dihentikan agar skrip memulihkan `.env`, lalu build dijalankan
di luar sandbox dengan izin pemilik. Ketiga ABI lulus pemeriksaan konfigurasi
publik, mode demo, package, tanda tangan, hash, dan tiga konstruktor pemindai:
ARMv7 **14.165.406 byte**, ARM64 **14.751.660 byte**, x86_64 **15.268.451 byte**.
Semua di bawah 25 MB. `.env` asli pulih utuh dan 63 berkas sumber masih cocok
dengan salinan uji fisik. Pemeriksaan `llvm-readelf` memastikan `libapp.so` yang
terkemas tidak memiliki section DWARF; peringatan intermediate build tidak
berarti simbol tersebut ikut APK. Ini artefak demo dengan signing debug, bukan
distribusi live final. APK baru tidak dipasang ke HP pada kelanjutan ini.
Bukti: `build/android-device-check/demo-startup-fix-verification.json` dan
`build/apk-verification.json`.

**Titik lanjut:** tanggapi hasil TalkBack pemilik; jangan mengubah data HP saat
pemilik menjalankan pemeriksaan manual. Uji gabungan kamera QR tiket valid,
penyimpanan koreksi foto, dan pemeriksaan aksesibilitas layar lain tetap terpisah.
Jangan mengulang uji offline/lokasi yang sudah lulus atau meminta Instal USB lagi.

## Kelanjutan terbaru: APK offline siap, HP menolak izin pemasangan USB

Pada **18 November 2026**, bukti yang lebih baru daripada checkpoint di bawah
ditemukan di `offline-startup-failure-verification.json`. Uji fisik 17 November
21:52 WIB sebenarnya sudah dilakukan: Wi-Fi/data seluler mati, satu draf
**PET 0,37 kg** tersimpan, antrean berjumlah satu, dan poin tetap nol. Cold start
tanpa menghapus data kemudian berhenti pada loading; pemulihan UI **gagal**.

Saat sesi dilanjutkan, HP sudah online. UI operator menampilkan satu tiket
pending **0,37 kg** menuju Eco Kampus. Beranda tidak menampilkan antrean,
saldo/poin tetap nol. Ini bukti UI bahwa draf lama sudah diterima sebagai tiket;
SQL independen belum dilakukan pada kelanjutan ini. Jangan membuat ulang tiket
0,37 kg untuk menggantikan draf yang dianggap hilang.

Perbaikan yang sempat dibuat pada sesi lama (`sessionTokenPolling: false`)
sudah diperiksa terhadap sumber SDK Clerk 0.0.16-beta. Startup memakai sesi
tersimpan; kredensial server tetap diperoleh melalui `sessionToken()`.
Tes tambahan dengan **ClerkAuthState dan error listener sebenarnya** menemukan
bahwa SDK mengubah kegagalan transport menjadi `noSessionTokenRetrieved`,
sehingga antrean berpotensi menandai draf sebagai ditolak. `clerk_transport.dart`
kini mempertahankan penyebab transport per permintaan tanpa menyamakan
penolakan HTTP dengan offline. Tes permintaan bersamaan mencakup isolasi error.
`ClerkErrorListener` juga dipindahkan ke bawah MaterialApp agar memiliki
ScaffoldMessenger untuk menampilkan pesan.

**100 tes Flutter lulus**, termasuk lima tes startup/token; `flutter analyze
--no-pub` tanpa masalah. APK ARM64 baru **14.751.600 byte**, versionCode **4004**,
sudah lulus pemeriksaan package, konfigurasi publik, serta tiga konstruktor
pemindai. Seluruh **63 berkas Dart** salinan cocok dengan sumber utama. `.env`
utama tetap sama dan memakai demo. APK uji memakai backend yang sama dan
`DEMO_MODE=false`; artefak demo utama belum dibangun ulang untuk perubahan ini.

Pada **00:29 WIB**, pemasangan update `adb install -r` **di luar sandbox**
ditolak HP dengan **INSTALL_FAILED_USER_RESTRICTED**. Pemeriksaan berikutnya
memastikan aplikasi lama **4002** masih terpasang/berjalan tanpa fatal exception,
unhandled exception, atau overflow pada cuplikan log. Tidak ada uninstall atau
penghapusan data. APK 4004 siap di
`build/android-device-check/app/build/app/outputs/flutter-apk/app-arm64-v8a-release.apk`.

**Bantuan manual yang sedang diminta:** buka kunci HP, periksa **Opsi pengembang
→ Instal melalui USB**, lalu konfirmasi siap untuk mencoba pemasangan ulang dan
pilih Instal/Izinkan pada dialog HP. Pertanyaan ini menggantikan permintaan
mematikan jaringan sebelumnya: **biarkan internet HP aktif sampai update
berhasil**. Tidak perlu login ulang, rebuild, atau menjalankan semua tes lagi.
Uji offline fisik pada perbaikan **belum dijalankan**.

**Titik lanjut:** setelah izin HP siap, gunakan `python
build/android-device-check/device.py install`, lalu buka aplikasi dan periksa
versi **4004**/sesi. Setelah memeriksa antrean/riwayat, siapkan satu draf regresi
baru **PET 0,38 kg** menuju Eco Kampus. Draf baru **belum dibuat**; tiket lama
0,37 kg sudah terlihat pending. Minta pemilik mematikan kedua jaringan HP,
konfirmasi `network-check`, lalu tekan Buat QR satu kali. Periksa antrean sebelum
dan setelah cold start tanpa menghapus data. Setelah itu minta internet HP
dinyalakan kembali dan periksa satu tiket pending tanpa poin. GPS dan TalkBack
tetap terpisah.

Bukti lokal: `build/android-device-check/offline-startup-fix-verification.json`
dan `offline-startup-installation-verification.json` pada direktori yang sama.
APK sebelumnya disimpan sebagai `before-offline-startup-fix.apk`; data aplikasi
tidak dihapus. Riwayat di bawah dipertahankan sebagai catatan sesi sebelumnya.

## Kelanjutan terbaru: HP tersambung, menunggu internet HP dimatikan

Pada **17 November 2026, sekitar 21:49 WIB**, pemilik sudah menyambungkan kembali
HP. Helper ADB dapat membaca perangkat dan membuka **ZeroSampah Uji**; sesi
operator masih aktif. Aplikasi kembali ke Scan Setoran, sehingga formulir lama
tidak lagi terbuka. Beranda tidak menampilkan antrean pending dan riwayat pribadi
di Setor QR kosong, dengan saldo Rp0 serta total disetor 0,00 kg.

Formulir disiapkan kembali untuk **Botol Plastik PET 0,37 kg**, tujuan
**Drop-Point Eco Kampus Tel-U Purwokerto**, estimasi **Rp1.110 / 7 poin**.
Tombol **Buat QR setoran belum ditekan**. Pemilik diminta mematikan Wi-Fi dan
data seluler hanya di HP, mempertahankan USB/internet laptop, lalu kembali ke
aplikasi. Pemeriksaan terakhir pukul 21:49 WIB masih menunjukkan kedua koneksi
aktif dan default network tersedia; tahap offline belum dijalankan.

**Titik lanjut:** setelah HP terkonfirmasi offline, periksa formulir yang sama,
tekan Buat QR satu kali, amati pesan dan antrean di Beranda, lalu cold start
tanpa menghapus data. Catat hasil sebelum meminta internet HP dinyalakan lagi.
Tidak perlu mengisi ulang formulir atau mengulang pengujian yang sudah lulus.
Bukti persiapan terbaru: `build/android-device-check/offline-device-verification.json`.

## Kelanjutan terbaru: menunggu HP tersambung kembali

Pada **17 November 2026, sekitar 21:41 WIB**, konteks sesi berhasil dipulihkan
dari catatan dan bukti lokal. Pemeriksaan ADB **di luar sandbox** menunjukkan
daftar perangkat kosong; helper juga melaporkan perangkat terputus/offline.
Ini masalah koneksi USB saat pemeriksaan, bukan bukti jaringan internet HP mati.
Layar/formulir terakhir belum bisa diperiksa ulang.

Pemilik diminta menyambungkan HP melalui USB, membuka kunci, menyetujui debugging
jika diminta, lalu membuka **ZeroSampah Uji** dengan formulir lama dipertahankan
dan tanpa menekan **Buat QR**. Jangan membuat tiket pengganti sebelum memeriksa
keadaan aplikasi setelah tersambung. Seluruh 61 berkas Dart salinan uji masih
cocok dengan sumber utama; hash `.env` utama cocok dengan checkpoint staging.
Tidak ada perubahan kode aplikasi, konfigurasi, tiket, atau data perangkat.

**Titik lanjut:** periksa koneksi, UI, dan `network-check` setelah HP kembali
tersambung. Jika formulir PET 0,37 kg masih tersedia, lanjutkan skenario offline
di checkpoint berikut setelah pemilik memastikan Wi-Fi dan data seluler HP mati.
Jika sudah ada draf/tiket, periksa yang ada sebelum melakukan aksi tambahan.
Uji QR, foto AI, dan suara yang telah lulus tidak perlu diulang.

Bukti kelanjutan: `build/android-device-check/resume-connection-verification.json`.

## Kelanjutan terbaru: suara sudah lulus, formulir uji offline siap

Pada **17 November 2026, sekitar 19:54 WIB**, pemeriksaan bukti menemukan
pembaruan yang lebih baru daripada ringkasan sebelumnya:

- `photo-ai-device-verification.json` sudah mencatat konfirmasi pemilik pada
  **19:43 WIB**: suara Bahasa Indonesia terdengar dan dapat dipahami. Suara
  sintetis terasa buatan tetapi dapat diterima. **Jangan meminta uji suara ulang.**
- Tangkapan layar pukul 19:45–19:46 memperlihatkan kontras tinggi dan teks
  **160%** pada halaman Aksesibilitas, lalu kembali ke kontras standar/100%.
  Inspeksi gambar pada kelanjutan ini tidak menemukan teks bertumpuk atau
  terpotong pada halaman tersebut. Ini bukti visual halaman pengaturan saja;
  **TalkBack serta layar lain dengan pengaturan besar belum dinyatakan lulus**.
- HP terhubung melalui helper ADB, dengan formulir **Setor QR** terbuka:
  PET **0,37 kg**, tujuan **Drop-Point Eco Kampus Tel-U Purwokerto**,
  estimasi **Rp1.110 / 7 poin**, saldo Rp0, total disetor 0,00 kg,
  serta riwayat pribadi kosong. Tombol Buat QR setoran belum ditekan pada
  kelanjutan ini. Jangan mengubah isian atau membuat tiket uji tambahan.
- Pemeriksaan awal perangkat menunjukkan Wi-Fi dan data seluler aktif serta
  default network tersedia. Pemilik diminta mematikan **keduanya hanya di HP**,
  kembali ke aplikasi uji, dan memberi konfirmasi. Internet laptop tetap aktif.

**Langkah berikutnya:** setelah konfirmasi pemilik, periksa `network-check`
untuk memastikan HP offline, tekan Buat QR setoran satu kali, periksa draf
di Beranda, lalu cold start aplikasi uji tanpa menghapus data. Catat hasil
offline sebelum meminta internet HP dinyalakan kembali. Setelah sinkronisasi,
periksa satu tiket pending dengan isi sama dan tanpa poin. GPS dan TalkBack
tetap pemeriksaan terpisah yang belum terkonfirmasi. Formulir yang sudah siap
dipertahankan agar skenario offline dapat dilanjutkan terlebih dahulu.

Bukti pemulihan konteks: `build/android-device-check/accessibility-device-verification.json`
dan `build/android-device-check/offline-device-verification.json`.
Pertanyaan suara pada awal kelanjutan sudah dibatalkan melalui pesan kepada
pemilik setelah bukti konfirmasi ditemukan. Status menunggu suara di bagian
riwayat di bawah sudah digantikan oleh checkpoint ini.

## Kelanjutan terbaru: QR dan hasil foto AI lulus, lanjut suara/GPS

Pada **17 November 2026, sekitar 19:19 WIB**, ditemukan bukti yang lebih baru
daripada checkpoint instalasi di bawah. Pemilik ternyata sudah login sebagai
**operator**, dan cold start sesi operator lulus pada sesi sebelumnya
(`operator-session-verification.json`). Jangan meminta login ulang hanya karena
bagian riwayat masih menyebut menunggu login warga.

Pemindai pada APK lama gagal karena R8 menghapus konstruktor tanpa argumen
komponen ML Kit. Perbaikan `android/app/proguard-rules.pro` dan pemeriksaan DEX
di `scripts/verify_android_scanner.py` sudah dibuat sebelum sesi terputus.
APK hasil rebuild juga sudah tersedia. Pada kelanjutan ini:

- Pemeriksa DEX menolak `before-camera-fix.apk`: tiga konstruktor hilang.
- APK perbaikan lulus: ketiga konstruktor tersedia, konfigurasi publik saja,
  ARM64, **14.750.268 byte (14,75 MB)**, versionCode **4002**.
- APK perbaikan dipasang dengan update, lalu dibuka. Sesi operator tetap
  terbaca dan dua tiket pending tampil; tidak ada login ulang atau penghapusan data.
- Tombol **Buka kamera pemindai** berhasil membuka UI kamera tanpa pesan
  `Kamera tidak tersedia`. Izin kamera sudah diberikan. Log proses tidak
  menunjukkan fatal exception, unhandled exception, overflow Flutter, atau
  error inisialisasi ML Kit.
- Setelah diarahkan ke QR latihan, pemilik mengonfirmasi **Kode tiket tidak
  valid.** Pembacaan QR fisik **lulus berdasarkan konfirmasi pemilik**.
  Kualitas gambar preview tidak dinilai terpisah. Pesan hasil tidak tertangkap
  pada pembacaan UI agen berikutnya; sumber bukti hasil adalah konfirmasi pemilik.
- Seluruh 61 berkas sumber Dart salinan cocok dengan aplikasi utama. Hash
  `.env` utama sebelum rebuild demo cocok dengan checkpoint staging.

Bukti kelanjutan: `build/android-device-check/camera-recovery-verification.json`.

QR latihan `build/android-device-check/camera-check.html` sengaja berformat
tidak valid dan ditolak lokal sebelum RPC; tidak membuat tiket atau poin.
Jangan meminta mengulang QR latihan yang sudah dikonfirmasi lulus. Ini belum
menggabungkan kamera dan verifikasi tiket hosted dalam satu skenario perangkat.

Pada sekitar **19:38 WIB**, pemilik memberikan screenshot hasil uji foto.
Pemeriksaan gambar dan UI Android mengonfirmasi pratinjau foto serta **Hasil
pemilahan**, keyakinan AI **85%**. Tiga hasil tampil: PET 0,05 kg, residu/sachet
0,02 kg, dan kertas/karton 0,01 kg. Estimasi total Rp165 / 1 poin. Tahap foto
dan tampilan hasil AI lulus berdasarkan respons pemilik dan hasil yang terlihat;
animasi loading serta sumber kamera/galeri tidak diamati langsung oleh agen.
Dialog **Koreksi Botol Plastik PET** berhasil dibuka dengan kategori/berat yang
sesuai, lalu dibatalkan tanpa perubahan. Penyimpanan koreksi belum diuji.

Bukti tanpa salinan foto: `build/android-device-check/photo-ai-device-verification.json`.
Foto pengguna tetap di lokasi asal. Hasil AI tidak membuktikan berat aktual,
kredit poin, atau pencatatan histori server; ketiganya adalah pemeriksaan terpisah.

**Bantuan manual yang sedang diminta:** agen sudah menekan **Bacakan hasil
pilah** dan UI berubah menjadi **Hentikan suara**. Pemilik diminta memastikan
suara terdengar dalam Bahasa Indonesia yang dapat dipahami. Status suara tetap
menunggu konfirmasi pemilik. Biarkan layar hasil terbuka agar tombol bisa
ditekan lagi. Setelah itu lanjut GPS, aksesibilitas, dan draf offline/restart.
Tidak perlu login ulang untuk fitur foto/suara/GPS melalui Beranda Warga operator.

Sumber aturan konstruktor:
[perubahan R8 pada AGP 9](https://developer.android.com/build/releases/agp-9-0-0-release-notes).
Setelah konfirmasi suara, lanjutkan GPS, TalkBack, serta draf offline
dan restart. Alur QR hosted dua akun dan antrean transport sudah lulus dan tidak
perlu diulang.

Rebuild APK demo utama selesai pada **19:22 WIB**. Ketiga ABI lulus pemeriksaan
konstruktor pemindai dan konfigurasi publik: ARMv7 **14.162.374 byte**, ARM64
**14.750.164 byte**, x86_64 **15.265.591 byte**; semuanya di bawah 25 MB.
Ketiganya memakai `DEMO_MODE=true`, dan hash `.env` asli setelah build tetap
cocok dengan checkpoint staging. Bukti ada di
`build/android-device-check/demo-rebuild-verification.json` dan
`build/apk-verification.json`. Ini APK demo, bukan distribusi live final.

## Kelanjutan terbaru: APK uji terpasang di Android

Pada **17 November 2026, sekitar 17:03 WIB**, sesi yang terputus dilanjutkan.
APK **ZeroSampah Uji** berhasil dipasang dan dibuka pada HP `23021RAA2Y`,
Android 15 / API 35, ARM64. Formulir login Bahasa Indonesia terlihat melalui
pemeriksaan UI perangkat. Pemilik sudah diminta masuk dengan **akun warga**
langsung di HP; login dan layar beranda belum dikonfirmasi pada checkpoint ini.

- Application ID: `com.example.zerosampah_flutter.devicecheck`, versionCode 2001.
- APK ARM64: **14.750.260 byte (14,75 MB)**; hash sama dengan artefak sesi lama.
- Konfigurasi APK publik saja, `DEMO_MODE=false` hanya pada salinan uji.
- Seluruh **61 berkas sumber** salinan tetap identik dengan aplikasi utama;
  hash `.env` utama tetap cocok dengan checkpoint staging (`DEMO_MODE=true`).
- Tidak ada fatal exception, unhandled exception, atau overflow Flutter yang
  terdeteksi pada cuplikan log proses setelah peluncuran.
- `am start -W`: TotalTime 2.965 ms, WaitTime 2.986 ms. Ini waktu activity
  Android, bukan pengukuran waktu hingga UI Flutter siap digunakan.

`flutter devices` di sandbox tidak menampilkan HP. ADB di luar sandbox
mengonfirmasi perangkat tersambung dan diotorisasi; jangan meminta pengguna
menyambungkan ulang hanya berdasarkan hasil Flutter di sandbox. Helper
`build/android-device-check/device.py` kini memakai `dumpsys window`, karena
subbagian `dumpsys window windows` tidak memuat `mCurrentFocus` pada HP ini.
Pembatasan input/tangkapan layar ke aplikasi uji tetap berlaku.

Bukti instalasi: `build/android-device-check/installation-verification.json`.
Langkah berikutnya: konfirmasi login warga, lalu ikuti
[pengujian Android](ANDROID_DEVICE_VALIDATION.md). Kamera, GPS, TTS/TalkBack,
cold start sesi, dan pemulihan draf setelah jaringan perangkat diputus tetap
**belum diuji**. Jangan mengulang QR/antrean hosted yang sudah lulus atau
menganggap APK ini build distribusi final.

## Hasil terbaru: uji antrean hosted dengan akun nyata lulus

Pada **17 November 2026, sekitar 15:11 WIB**, pemilik menjalankan uji memakai
akun warga nyata. Seluruh **9 pemeriksaan antrean lulus**: kegagalan sebelum
pengiriman, kehilangan respons sukses, draf persisten, pemulihan container baru,
retry bersamaan dengan ID/payload sama, tiket tunggal, nol poin, dan isolasi
antrean aplikasi utama.

Pembacaan SQL independen mengonfirmasi **2 tiket dari 1 run dan 1 pemilik**,
tepat satu tiket per skenario. Keduanya pending, untuk PET 2,4 kg pada lokasi
Eco Kampus yang benar, tanpa verifikasi operator, item timbangan, atau kredit
ledger. Tidak ada duplikasi. Bukti tanpa token/identitas/QR:
`build/web-auth-check/server/offline-status-verification.json` dan
`offline-live-verification.json`.

Ini membuktikan retry ke Supabase hosted dengan sesi nyata dan gangguan transport
yang disimulasikan. Pemutusan Wi-Fi fisik, restart browser/HP, dan UI aplikasi
utama tetap merupakan pemeriksaan terpisah. `.env` tetap `DEMO_MODE=true`.

**Berikutnya:** uji Android (kamera QR/foto, GPS, TalkBack/TTS, cold start, Wi-Fi
terputus, serta draf setelah aplikasi dibuka ulang). `flutter devices` masih hanya
menemukan Windows, Chrome, dan Edge. Pemilik diminta menyambungkan HP Android
lewat USB dengan USB debugging aktif, atau memilih melanjutkan browser.
APK yang ada masih build demo 16 November; jangan menyebutnya APK live/final.
Jangan meminta mengulang QR dua akun atau uji antrean otomatis yang sudah lulus.

## Persiapan dan cara kerja alat antrean

Halaman **http://127.0.0.1:5173/?mode=offline** menambahkan uji antrean dengan
akun warga. Login memakai sesi Clerk sementara seperti alat sebelumnya; klik
**Jalankan uji antrean** setelah masuk. Jalur status baru adalah `/status/offline`.
Hasil akun nyata sudah lulus seperti bagian terbaru di atas. Bagian ini menyimpan
cara kerja dan bukti persiapan; pengulangan hanya diperlukan bila ada perubahan.

Alat memakai `OfflineQueueService`, `SupabaseOfflineActionSender`, dan
`PreferencesOfflineQueueStore` aplikasi utama. Dua gangguan disisipkan pada
transport HTTP: sebelum pengiriman RPC, dan setelah seluruh respons 2xx hosted
diterima tetapi sebelum respons dikembalikan ke aplikasi. Pembacaan server
memastikan kondisi awal nol/satu tiket, lalu kedua retry menghasilkan tepat satu
tiket per ID permintaan. Penolakan izin atau jaringan pada pembacaan verifikasi
tidak dianggap bukti lulus.

Setiap skenario menyimpan draf, membuang container Riverpod, membuat container
baru dari penyimpanan lokal, dan menjalankan dua retry bersamaan. Pemeriksaan
meliputi isi/ID draf yang sama, antrean kosong setelah sukses, tiket tetap pending,
dan tidak ada kredit ledger. Ini **simulasi kegagalan transport dengan backend
hosted**, bukan bukti pemutusan Wi-Fi fisik atau restart browser/Android.

Draf uji memakai namespace penyimpanan terpisah dari antrean aplikasi. Token,
QR, dan identitas tidak masuk laporan. Jika ada kegagalan, **Pulihkan draf uji**
menyinkronkan hanya draf diagnostik yang sesuai; setelah itu jalankan uji baru.
Dua tiket PET 2,4 kg dibuat sebagai data pengujian, tanpa verifikasi operator atau
poin. Jangan mengulang QR dua akun yang sudah lulus.

Validasi lokal: **30 tes Flutter alat uji** (13 QR, 9 foto, 8 antrean), **19 tes
server/relay**, serta **9 tes antrean/transport aplikasi utama** lulus. Analisis
Flutter alat uji tanpa masalah; build Web release dan **11 pemeriksaan browser
lulus**, termasuk teks tergambar dan aset startup lokal. Bukti persiapan disimpan
di `build/web-auth-check/server/offline-preparation-verification.json` dan
`offline-browser-verification.json`. SQL hanya-baca sebelum login menemukan nol
tiket berawalan `offline-check-` dan nol kredit untuk tiket diagnostik tersebut.

Pemeriksaan gambar menemukan font startup yang masih diambil dari CDN, sehingga
DOM/form dapat terdeteksi meskipun teks tidak tergambar. Alat kini membundel Roboto,
ikon Cupertino, serta fallback Noto Sans Symbols. Font/lisensi tersimpan di
`build/web-auth-check/fonts/`; fallback Web disajikan dari loopback melalui
`fontFallbackBaseUrl`. Sumber konfigurasi diperiksa pada SDK Flutter terpasang;
font dibundel mengikuti [panduan Flutter](https://docs.flutter.dev/cookbook/design/fonts).
Pemeriksaan browser sekarang juga memastikan ada teks yang benar-benar tergambar
dan tidak ada permintaan font eksternal saat startup.

Server menyimpan snapshot semua jalur status sebelum restart. Jangan menjalankan
`offline_browser_check.py` saat pemilik memakai tab offline, karena skrip mereset
jalur hasil offline. Uji ini tidak mereset jalur warga/operator.

Koneksi MCP tetap mengarah ke `mpgbrhysvhywinddczet`. `.env`, mode demo, schema,
role, dan konfigurasi cloud tidak diubah pada kelanjutan ini. HP Android belum
terdeteksi; hanya Windows, Chrome, dan Edge. Pertanyaan ketersediaan HP sudah
dikirim; sambil menunggu, pemeriksaan browser dilanjutkan.

## Hasil terbaru: QR dua akun nyata lulus

Pada **17 November 2026, 10:49 WIB**, warga dan operator berhasil menjalankan
alur dengan dua sesi Clerk nyata. Seluruh pemeriksaan QR yang relevan lulus:

- Pembuatan tiket warga dan retry memakai tiket yang sama; warga ditolak ketika
  mencoba memverifikasi sendiri.
- Akun operator berbeda dari pembuat tiket, dengan klaim/profil serta penugasan
  yang benar; lookup dan verifikasi diterima server.
- PET **2,4 kg → Rp7.200 / 48 poin**, dan pemakaian QR kedua ditolak server.
- Tab warga menerima **kedua event Realtime**, untuk setoran dan ledger, lalu
  membaca hasil terverifikasi dan tepat satu kredit 48 poin.

Pembacaan SQL independen mengonfirmasi **1 tiket terverifikasi**, **1 item**,
operator yang memang ditugaskan, serta **1 kredit ledger 48 poin**. Tidak ada
duplikasi kredit. Bukti tanpa token/identitas/QR ada di
`build/web-auth-check/server/qr-live-verification.json`,
`qr-warga-verification.json`, dan `qr-operator-verification.json`.

Uji memakai alat browser terpisah dan RPC/parser aplikasi. Ini bukan bukti scan
kamera QR pada HP atau pengujian UI aplikasi utama. Katalog dan transaksi tetap
data uji, bukan setoran lapangan. `DEMO_MODE=true` dipertahankan.

**Berikutnya setelah QR:** uji antrean akun nyata juga sudah lulus; lanjut kamera,
GPS, TalkBack, dan cold start di Android. `flutter devices` hanya mendeteksi
Windows, Chrome, dan Edge; pemilik diminta menghubungkan HP Android atau memilih
melanjutkan uji browser. Jangan meminta mengulang alur QR yang sudah lulus.

## Persiapan alat uji QR dua akun

Login operator ternyata sudah diselesaikan setelah checkpoint sebelumnya.
`build/operator-setup/live-session-verification.json` memuat sesi/profil dan tiga
pemeriksaan operator yang **LULUS**. Pemeriksaan database pada kelanjutan ini
mengonfirmasi **1 profil operator** dan **1 lokasi dengan penugasan operator**.
`clerk-verification.json` kini mencatat `liveSessionCheck=pass`.

Saat restart alat uji, ditemukan variabel `CLERK_PUBLISHABLE_KEY` **hilang** dari
`.env` yang ada saat sesi dimulai. Key publik dipulihkan dari instance Clerk
Development yang sama melalui CLI terautentikasi, dengan ID app/instance yang
eksplisit. Perbandingan hasil parse membuktikan seluruh variabel lain identik,
termasuk `DEMO_MODE=true`. Tidak ada secret atau konfigurasi hosted yang diubah.
Bukti status: `build/operator-setup/public-config-repair-verification.json`.
Folder belum ditautkan secara default ke Clerk; pemanggilan tetap memakai target
yang sudah diverifikasi, bukan melakukan link atau membuat app baru.

Alat lokal ditambah dua halaman dengan sesi sementara yang independen:

- **Warga:** `http://127.0.0.1:5173/?mode=warga`.
- **Operator:** `http://127.0.0.1:5173/?mode=operator`.

Skenario memakai PET **2,4 kg** di Eco Kampus Tel-U Purwokerto. Pembacaan harga
hosted mengonfirmasi Rp3.000/kg dan 20 poin/kg, sehingga hasil yang diharapkan
**Rp7.200 dan 48 poin**. Ini data uji pada katalog simulasi, bukan setoran lapangan.
Pembuatan tiket menggunakan `create_deposit_for_user` dengan ID permintaan stabil;
lookup/verifikasi memakai RPC yang sama dan parser `DepositTicket` aplikasi.

Alat memeriksa retry tiket, penolakan verifikasi oleh warga, akun operator berbeda,
penugasan lokasi, hasil server, penolakan QR kedua, satu kredit ledger, serta
event Realtime setoran dan ledger warga. Kegagalan jaringan/izin pada replay
tidak dianggap bukti QR sudah terpakai. Baca manual tidak menghasilkan status
Realtime lulus. Operator hanya dapat memproses tiket yang dibuat alat uji ini.

Hasil lokal: **22 tes Flutter** (13 alur QR + 9 foto), **18 tes server/relay**,
analisis Flutter tanpa masalah, build Web release lulus, dan **11 pemeriksaan
browser lulus**, termasuk form login kedua tab dan pemisahan hasil saat reload.
Tes alur lokal memakai backend tiruan; hasil akun nyata kemudian lulus seperti
bagian terbaru di atas.
Bukti: `build/web-auth-check/server/qr-preparation-verification.json` dan
`qr-browser-verification.json`. Server aktif; bukti sesi nyata sudah disimpan.

Status dipisahkan di `/status/warga`, `/status/operator`, dan `/status` lama.
Reload/logout satu halaman hanya mereset hasil pada jalurnya. Laporan hanya
memuat status; QR dan identitas tidak dikirim ke laporan. Jangan menjalankan
`qr_browser_check.py` ketika pengguna sedang memakai tab uji karena pemeriksaan
browser mereset dua jalur status tersebut.

### Riwayat percobaan interaktif pertama (sudah terselesaikan)

Pemilik sudah menjalankan langkah awal. Status warga membuktikan sesi/profil,
role warga, koneksi Realtime, pembuatan tiket, retry tanpa tiket baru, dan
penolakan verifikasi oleh warga **lulus**. Namun akun yang sedang masuk di tab
operator gagal pada klaim, profil operator, serta penugasan, sehingga alat
berhenti sebelum memverifikasi tiket.

Pembacaan hosted menemukan **1 tiket uji pending**, tanpa item timbangan dan
**0 kredit ledger**. Akun operator yang dipilih sebelumnya (akhiran `D6wt`) tetap
memiliki metadata Clerk `operator`, profil database `operator`, dan satu lokasi
tugas. Tidak ada perubahan hak akses pada percobaan ini.

Pemilik kemudian **memuat ulang hanya tab operator**, masuk dengan akun operator
yang sebelumnya dipilih, lalu memakai QR yang sama dari tab warga. Alur akhirnya
lulus seperti ringkasan terbaru di atas. Bukti percobaan awal tersimpan dalam
`qr-warga-first-attempt-verification.json`,
`qr-operator-first-attempt-verification.json`, dan
`qr-first-attempt-summary.json` di `build/web-auth-check/server/`.

## Posisi saat ini

- Project Supabase `mpgbrhysvhywinddczet` dapat diakses dari sesi baru.
- Dua belas migrasi tetap sesuai lokal; `ai-waste-scan` versi 3 dan
  `redeem-reward` versi 2 tetap ACTIVE.
- Pemeriksaan HTTP hosted diulang: **18 pemeriksaan lulus**.
- Bukti login, profil, refresh, logout lokal, foto, dan AI dari sesi sebelumnya
  tetap tersedia di `build/web-auth-check/server/*-verification.json`.
- Pada awal kelanjutan ditemukan **0 profil operator/admin** dan
  **0 drop-point dengan penugasan operator**. Setelah pemilik memilih akun,
  penugasan satu lokasi dan konfigurasi Clerk sudah diselesaikan seperti di bawah.
- `.env` hanya dipulihkan pada variabel publishable key Clerk yang hilang;
  `DEMO_MODE=true` tetap berlaku untuk aplikasi utama.

## Pemeriksaan tambahan

- `flutter analyze --no-pub`: **No issues found** untuk aplikasi utama dan alat uji.
- `flutter test --no-pub --reporter expanded`: **95 tes lulus** pada aplikasi utama.
- Alat uji: **9 tes foto lulus**, **17 tes server/relay lulus**.
- Build Web release alat uji lulus. Pemeriksaan browser menemukan startup
  bergantung pada unduhan eksternal; helper passkeys versi 2.4.0 kini disimpan
  lokal dan bootstrap CanvasKit diarahkan ke aset bawaan di loopback.
- Setelah perbaikan, **8 pemeriksaan browser lulus**: dokumen, konfigurasi publik,
  bootstrap Clerk, form login, tanpa error halaman, aset startup lokal,
  tanpa penyimpanan sesi browser, dan reset hasil saat reload.

`test/offline_queue_transport_test.dart` memakai SDK Supabase yang terpasang,
server HTTP loopback, socket yang benar-benar diputus, dan berkas antrean lokal.
Tiga kasus lulus:

1. Putus koneksi sebelum permintaan diterima: draf tersimpan, dimuat ulang oleh
   container baru, dan terkirim setelah koneksi kembali.
2. Putus koneksi setelah penerimaan tetapi sebelum respons: retry mengirim
   payload dan ID permintaan yang sama; retry bersamaan tidak menambah kiriman.
3. HTTP 403 tetap menjadi penolakan izin dan tidak dianggap sukses offline.

Server pengujian meniru idempotensi. Ini melengkapi pengujian SQL sebelumnya;
bukan bukti pemulihan koneksi ke Supabase hosted pada perangkat fisik.

## Mengulang uji QR bila diperlukan

Alat uji lokal: **http://127.0.0.1:5173**.

1. Buka halaman **warga** di atas, masuk dengan akun warga yang berbeda dari
   operator, lalu klik **Buat tiket uji**. Pemeriksaan sesi/profil berjalan otomatis.
2. Klik **Salin kode QR**. Biarkan tab warga terbuka.
3. Buka halaman **operator** di tab kedua, masuk dengan akun operator yang sudah
   dipilih pemilik (ID berakhiran `D6wt`), lalu tempel kode dari tab warga.
4. Klik **Verifikasi 2,4 kg dan uji QR ulang**. Tab warga seharusnya menerima
   pembaruan otomatis. **Periksa hasil warga** mengulang pembacaan tanpa
   mengubah bukti Realtime menjadi lulus.
5. Agen membaca kedua endpoint status dan memeriksa ledger database. Simpan
   snapshot sebelum reload/logout. Jangan menyebut transaksi nyata lulus hanya
   berdasarkan hasil tes tiruan atau pemeriksaan SQL administratif.

Konfigurasi Clerk **Development** yang sudah diterapkan (referensi pemulihan):

- Memperbarui Public metadata pada akun yang dipilih dengan `"role": "operator"`,
  sambil mempertahankan metadata lain.
- Di **Sessions → Customize session token**, menambahkan
  `"app_role": "{{user.public_metadata.role}}"` sambil mempertahankan klaim lain.
  Klaim database `role` harus tetap `authenticated`.
- Login ulang di alat uji, pilih **Periksa sesi**, **Uji sinkronisasi profil**,
  lalu **Periksa akun operator**.

Petunjuk mengikuti dokumentasi resmi
[custom session claims](https://clerk.com/docs/guides/sessions/customize-session-tokens)
dan [public metadata](https://clerk.com/docs/guides/users/extending).

Akun yang dipilih sudah ditugaskan hanya ke **Drop-Point Eco Kampus Tel-U
Purwokerto**, ID `20000000-0000-4000-8000-000000000005`, pada katalog simulasi aktif.
UPDATE mempertahankan anggota lain dan tidak menambahkan ID duplikat. Pembacaan
ulang menemukan tepat satu lokasi untuk akun ini.
Pemeriksaan SQL dengan transaksi rollback juga lulus: klaim warga tidak mendapat
hak operator, klaim operator dapat mengelola lokasi tugasnya, dan lokasi lain
tetap ditolak. Klaim pada pemeriksaan SQL ini disimulasikan; login nyata tetap
merupakan pemeriksaan terpisah yang kini sudah lulus seperti bukti di atas.

Clerk CLI 4.1.0 berhasil diautentikasi oleh pemilik. Pemeriksaan key publik
menemukan instance yang digunakan aplikasi berada pada app Clerk **vcd**, domain
**live-drake-63.clerk.accounts.dev**, bukan app lain yang bernama mirip ZeroSampah.
Semua perubahan memakai ID app dan instance Development tersebut secara eksplisit.
Konfigurasi operator tidak mengubah instance production. Perbaikan `.env` lokal
pada kelanjutan terbaru terbatas pada key publik yang hilang, seperti di atas.

Preview kedua perubahan lulus sebelum diterapkan. Pembacaan ulang membuktikan:

- Public metadata akun: `role=operator` dan ID/nama lokasi yang cocok.
- Session claims: `role=authenticated` dan
  `app_role={{user.public_metadata.role}}`.
- Role profil Supabase sebelumnya `warga`; setelah login dan sinkronisasi dengan
  JWT baru, pembacaan pada kelanjutan ini mengonfirmasi profil `operator`.

Helper dan bukti lokal berada di `build/operator-setup/`:
`clerk-operator.mjs`, `operator-public-metadata.json`, `session-claims.json`,
`before.json`, dan `clerk-verification.json`. Bukti login operator tersimpan di
`live-session-verification.json`; laporan sekarang menyatakan `liveSessionCheck=pass`.

Metadata operator juga sudah memuat `managed_drop_point_id` dan
`managed_drop_point_name` yang cocok dengan penugasan tersebut.
UI operator saat ini membaca pilihan lokasi dari metadata;
otorisasi server tetap memeriksa `drop_points.operator_ids`. Pemeriksaan lokal
baru memeriksa klaim, profil, dan penugasan server, belum konfigurasi lokasi UI.

## Batas dan pekerjaan tersisa

- Alur QR dua akun, penolakan replay, ledger tunggal, dan Realtime sudah lulus
  dengan sesi nyata pada alat lokal. Kamera QR perangkat belum diuji.
- Retry hosted dengan simulasi respons hilang sudah lulus dengan akun nyata.
  Lanjutkan kamera/GPS/TalkBack, putus Wi-Fi fisik, dan restart pada Android.
- Login Web utama tanpa relay belum diverifikasi. Relay tetap khusus diagnostik.
- Konfirmasi visual loading pada scan sebelumnya belum tersedia.
- APK lama masih artefak demo. Gerbang QR dua akun sudah lulus; mode live dan
  rebuild final masih mengikuti uji jaringan dan perangkat yang tersisa.

## Menjalankan kembali alat lokal

Sumber diagnostik berada di `build/web-auth-check/` dan diabaikan Git. Direktori
ini jangan dihapus sebelum pengujian selesai. Dari root repo:

```powershell
node build/web-auth-check/server/server.mjs
```

Server memakai konfigurasi publik saja. `/status` hanya berisi status pemeriksaan,
tanpa ID akun, token, foto, atau profil. Muat ulang halaman mereset hasil.
PID server latar belakang dicatat pada `build/web-auth-check/server/server.pid`.

Jika mengubah sumber alat uji, bangun dari `build/web-auth-check/` dengan
`flutter build web --release --no-pub`. File `web/passkeys-2.4.0.js` berasal dari
[rilis helper yang sebelumnya dipakai halaman](https://github.com/corbado/flutter-passkeys/releases/download/2.4.0/bundle.js).
Bootstrap lokal mengikuti [panduan Flutter](https://docs.flutter.dev/platform-integration/web/initialization).
