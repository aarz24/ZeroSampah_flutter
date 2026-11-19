# Pengujian Android fisik

Kelanjutan checkpoint 17 November 2026. Uji QR dua akun dan retry antrean ke
Supabase sudah lulus melalui alat browser; keduanya tidak perlu diulang hanya
karena pergantian akun Codex.

## Aplikasi yang diuji

- HP yang terdeteksi: model `23021RAA2Y`, Android 15 / API 35, ARM64.
- Salinan sumber: `build/android-device-check/app/`.
- Nama launcher: **ZeroSampah Uji**.
- Application ID: `com.example.zerosampah_flutter.devicecheck`.
- Backend: project pengujian `mpgbrhysvhywinddczet`, Clerk Development yang sama
  dengan pemeriksaan sebelumnya. Katalog dan transaksi tetap data pengujian.
- Hanya salinan ini memakai `DEMO_MODE=false`. `.env` proyek utama tetap
  `DEMO_MODE=true`; aplikasi uji mempunyai penyimpanan dan sesi Android sendiri.
- Konfigurasi APK harus diperiksa sebelum instalasi. Jangan menggunakan APK demo
  16 November sebagai bukti alur live.

Persiapan dari sesi sebelumnya ditemukan kembali pada kelanjutan ini: 61 berkas
Dart pada salinan cocok byte demi byte dengan sumber utama, dan hash `.env`
utama cocok dengan bukti staging. Build, instalasi, dan hasil perangkat dicatat
terpisah; persiapan saja tidak membuktikan pengujian perangkat lulus.

## Hasil instalasi — 17 November 2026

APK ARM64 **14.750.260 byte (14,75 MB)** dengan versionCode **2001** sudah
terpasang dan berhasil dibuka pada HP di atas. Hash APK cocok dengan artefak
sesi sebelumnya; package, label, ABI, dan konfigurasi publik diverifikasi.
Formulir login Bahasa Indonesia terlihat melalui pemeriksaan UI Android.
Pemilik diminta login dengan akun warga langsung di HP. Login, pemulihan sesi,
dan pemeriksaan fitur perangkat belum dinyatakan lulus.

Activity Android tercatat TotalTime **2.965 ms** dan WaitTime **2.986 ms**;
angka ini tidak mengukur waktu siap pakai UI Flutter. Cuplikan log proses
tidak menunjukkan fatal exception, unhandled exception, atau overflow Flutter.
Bukti tanpa kredensial ada di
`build/android-device-check/installation-verification.json`.

ADB memerlukan akses di luar sandbox untuk membaca konfigurasi perangkat lokal.
Helper pemeriksaan foreground sudah disesuaikan dengan Android 15 pada HP ini:
gunakan `dumpsys window`, karena subbagian `window windows` tidak menyertakan
`mCurrentFocus`. Input dan tangkapan layar tetap hanya diizinkan saat aplikasi
uji terkonfirmasi berada di depan.

## Urutan pemeriksaan

### Peta dasar, alur Peta → Setor QR, akurasi GPS, dan Cold Start pada APK 4009 — 19 November 2026

1. **Tile peta & alur Peta → Form QR (`04:03–04:08 WIB`):**
   - Screenshot `build/android-device-check/map-tiles-4009.png` mengonfirmasi peta jalan
     Purwokerto (Mapbox/OSM) dan seluruh **10 marker drop-point** tergambar tanpa pesan error tile.
   - Memilih `TPST Tanjung` (#1 terdekat) → **Setor ke sini** membuka `Setor QR` dengan tujuan
     `TPST Tanjung` (`Tanjung, Purwokerto Selatan`, 9 kategori diterima) terisi otomatis.
   - Memilih `Drop-Point Eco Kampus Tel-U Purwokerto` (bukan #1 terdekat) → **Setor ke sini**
     membuka `Setor QR` dengan tujuan `Drop-Point Eco Kampus Tel-U Purwokerto` (`D.I. Panjaitan,
     Purwokerto`, 6 kategori diterima) terisi otomatis.
   - `dumpsys location` mencatat sampel akurasi horizontal `gps` `hAcc = 9,94 m` dan
     `fused`/`network` `hAcc = 12,85 m` (koordinat dan nilai jarak tidak disimpan).
   - Bukti: `build/android-device-check/map-to-qr-4009-verification.json`.

2. **Cold start sampai layar Flutter interaktif (`04:07 WIB`):**
   - Diukur 3× `am force-stop` → `am start -W` → polling `screencap` visual sampai tampilan
     interaktif (`Scan setoran` + `Buka kamera pemindai`) menggantikan spinner startup Clerk.
   - Trial 1: Activity `851 ms`, layar interaktif terkonfirmasi pada **`1,668–2,406 dtk`**.
   - Trial 2: Activity `826 ms`, capture frame interaktif mulai **`2,485 dtk`** (`3,231 dtk` selesai transfer PNG USB).
   - Trial 3: Activity `783 ms`, layar interaktif terkonfirmasi pada **`1,559–2,387 dtk`**.
   - **Median: `1,668–2,406 dtk`**, memenuhi target PRD `< 3 detik`.
   - Bukti: `build/android-device-check/cold-start-4009-verification.json` dan
     `cold-start-ready-trial1.png`–`trial3.png`.

3. **Uji E2E APK Demo Release (`app-arm64-v8a-release.apk`, 15,03 MB, `07:02 WIB`):**
   - Diinstal terpisah sebagai `com.example.zerosampah_flutter` (**ZeroSampah**) berdampingan
     dengan aplikasi uji live.
   - **Cold start 3× APK demo:** Trial 1 `1,334–1,898 dtk` (Activity `1.228 ms`), Trial 2
     `1,317–1,979 dtk` (Activity `1.217 ms`), Trial 3 `0,795–1,447 dtk` (Activity `658 ms`) —
     **median `1,317–1,898 dtk`** (seluruh percobaan di bawah 2 detik).
   - **Skenario Demo Juri 3 Menit (6/6 lulus):** masuk demo offline → Rina `185 poin` / `4.50 kg` /
     `RT 05 RW 02 Karangpucung` **Peringkat #3** (`54.5 kg`) → Pilah AI contoh demo → verifikasi
     tiket PET `2,40 kg` (`+48 poin`, `+Rp7.200`, `2.80 kg CO2e`) → Beranda berubah menjadi
     **`233 poin`**, **`6.90 kg`**, **`Juara ZeroWaste`**, komunitas naik ke **Peringkat #2**
     (`56.9 kg`) → tukar voucher simulasi `100 poin` menghasilkan kode `ZS-SIM-...` dan saldo
     **`133 poin aktif`** → **Reset ke Skenario Demo Juri** mengembalikan saldo ke `185 poin`.
   - Pemeriksaan logcat: nol `FATAL EXCEPTION`, nol `Unhandled Exception`, nol `RenderFlex overflowed`.
   - Bukti: `build/android-device-check/demo-apk-e2e-verification.json` dan tangkapan layar
     `demo-apk-01-entry.png`–`demo-apk-09-rewards-133.png`.

### Pilah AI versi 5 di LTE

Pada **19 November sekitar 03:15 WIB**, APK 4009 di Android 15 menampilkan
satu item AI dari foto Galeri. Waktu dari aplikasi menerima foto sampai frame
hasil pertama adalah **5,663 detik**, memenuhi target di bawah 6 detik untuk
satu percobaan. Rute awal dan akhir menunjukkan jaringan seluler LTE.

| Tahap pada HP | Durasi |
|---|---:|
| Dari ketukan Galeri sampai aplikasi menerima foto | 20,916 detik |
| Persiapan JPEG 51.366 byte | 0,099 detik |
| Panggilan layanan Pilah AI | 5,516 detik |
| Dari layanan selesai sampai frame hasil pertama | 0,048 detik |

Dari ketukan Galeri hingga hasil tampil, totalnya **26,579 detik**.
Di Supabase, satu POST versi 5 pada detik yang sama cocok dengan ukuran JPEG
perangkat. Server mencatat HTTP 200 dan eksekusi **5,192 detik**. Log fase
dengan ID permintaan yang sama mencatat **0,616 detik** sebelum Gemini,
**4,337 detik** untuk panggilan Gemini, dan **0,140 detik** setelahnya.
Bukti ada di `build/edge-v5-check/lte-20261118T201459Z.json`.

### Verifikasi QR pada APK 4009

Pada **18 November, 16:54 WIB**, operator memindai QR warga di laptop dengan
HP Android 15. Timer dimulai saat tombol buka kamera diketuk. Formulir
Eco Kampus terlihat pada 7,558 detik dengan berat PET 2,40 kg sudah terisi.
Satu ketukan konfirmasi menghasilkan struk **Terverifikasi** senilai Rp7.200
simulasi dan 48 poin. Struk terlihat dalam **10,584 detik** sejak awal,
termasuk waktu alat memeriksa tampilan. Skenario dua ketukan ini memenuhi
target F2 sebesar ≤30 detik. Tab warga menerima kedua pembaruan Realtime
dan membaca tepat satu kredit 48 poin untuk tiket itu. Bukti ada di
`build/android-device-check/operator-qr-timing-20261118T095441Z.json`.

### Pengukuran JPEG pada APK 4009

Pada **16:33 WIB**, APK ARM64 4009 menampilkan dua item hasil AI di HP Android
15. LTE terdeteksi sebelum dan sesudah percobaan. Hasil tampil **8,928 detik**
setelah foto diterima atau 15,681 detik sejak ketukan Galeri. JPEG 77.901 byte
siap dalam 0,290 detik. Panggilan layanan memerlukan 8,610 detik, termasuk
penantian token yang tercatat 0 ms pada ketelitian milidetik. Fungsi server
mencatat eksekusi 8,226 detik. Sampel ini masih di atas target F1 sebesar
2,928 detik. Rincian korelasi dan berkas bukti ada di [serah terima](SESSION_HANDOFF.md).

### Tarif dan pembulatan pada APK 4008

Di Pilah AI, isian manual PET 0,335 kg di TPST Tanjung ditampilkan sebagai
0,34 kg. Dengan tarif simulasi Rp3.000/kg, kartu menunjukkan Rp1.020 dan
7 poin. Tombol **Lanjut buat tiket setoran** membuka tujuan yang sama dengan
isian 0,335 kg dan total Rp1.020, 7 poin, 0,40 kg CO₂e. Pengujian berhenti
pada formulir. Bukti ada di
`build/android-device-check/tariff-rounding-4008-verification.json`.

APK ini juga mencatat durasi persiapan JPEG, layanan AI, dan waktu hingga
frame hasil pertama. Pada **18 November, 11:10 WIB**, satu foto di LTE
menghasilkan satu item dengan keyakinan AI 90%. JPEG berukuran 51.366 byte.
Hasil tampil **20,340 detik** setelah aplikasi menerima foto. Persiapan JPEG
memerlukan 0,130 detik dan panggilan layanan 20,192 detik. Durasi sejak
ketukan awal adalah 29,448 detik. Target respons F1 di bawah 6 detik belum
tercapai pada percobaan ini.

### Pemilahan foto dan koreksi berat lulus pada APK 4006

HP menerima hasil foto untuk logam/kaleng dan residu/sachet. Pemilik
mengonfirmasi klasifikasi. Setelah koreksi berat logam menjadi 0,64 kg,
formulir Setor QR menampilkan estimasi Rp3.200 dan 16 poin. Langkah terakhir
uji ini adalah memeriksa isian formulir. Rincian nilai sebelum dan sesudah
ada di [catatan sesi](SESSION_HANDOFF.md).

Pada uji QR berikutnya, pemilik memindai QR warga di layar laptop dengan
kamera APK 4006. Formulir operator menampilkan Eco Kampus, 2,40 kg,
Rp7.200 dan 48 poin. Setelah satu konfirmasi, struk HP menampilkan status
**Terverifikasi** dan nilai yang sama. Tab warga di laptop menerima perubahan
setoran dan poin melalui Realtime serta menemukan satu kredit 48 poin untuk
tiket tersebut. Pengukuran waktu dilakukan pada percobaan APK 4009 di atas.

### Preferensi aksesibilitas pada APK 4004 dan 4005 — 18 November pagi

Pada APK **4004**, kontras tinggi dan ukuran 160% kembali ke kontras standar
dan 100% setelah proses aplikasi dihentikan dan dibuka lagi. Pada APK **4005**
yang dipasang sebagai pembaruan, pengujian mengaktifkan kontras tinggi,
teks 160%, dan bantuan suara otomatis. Setelah proses dihentikan lagi, sesi
operator terbuka dan halaman Aksesibilitas menampilkan ketiga pilihan yang sama.
Status kedua sakelar dan pilihan ukuran diperiksa melalui UI Android.

Pada ukuran 160%, judul, teks, dan kontrol yang terlihat di halaman
Aksesibilitas serta halaman awal Pilah AI dapat dibaca tanpa tumpang tindih
atau terpotong. Tangkapan layar hanya memuat kedua halaman tersebut.
Pembacaan label, urutan fokus, dan aktivasi melalui TalkBack masih memerlukan
uji pengguna. Pemilik sebelumnya mengonfirmasi melihat kontrol dan meminta
pemeriksaan lain dilanjutkan.

Bukti perangkat ada di `build/android-device-check/accessibility-restart-verification.json`.
Ketiga APK demo juga dibangun ulang. Pemeriksaan ukuran, tanda tangan, ABI,
mode demo, konfigurasi publik, dan konstruktor pemindai tersimpan di
`build/android-device-check/demo-accessibility-verification.json`.

### Regresi offline/restart/sinkronisasi lulus — 18 November, 00:45–00:51 WIB

Pemeriksaan perangkat terbaru mengonfirmasi **versionCode 4004** terpasang,
aplikasi berjalan di depan, dan tidak ada error proses yang terdeteksi.
Wi-Fi/data seluler dimatikan pemilik dan tidak ada default network. Formulir
lama sudah tertutup; setelah memeriksa antrean kosong dan tiket lama 0,37 kg,
agen menyiapkan PET **0,38 kg** menuju Eco Kampus lalu menekan Buat QR sekali.
Satu antrean dan 0 poin terlihat sebelum restart. Setelah cold start tanpa
menghapus data, UI/sesi operator serta **satu antrean pulih saat masih offline**.
Retry menyatakan koneksi belum tersedia dan antrean tetap tersimpan.

Pemilik mengaktifkan internet kembali; antrean otomatis kosong. Setelah refresh,
UI operator dan riwayat pribadi menunjukkan **tepat satu tiket 0,38 kg**, tetap
menunggu penimbangan, **Rp0 / 0 poin**. Tiket lama 0,37 kg tetap ada. Beranda
menampilkan 0 poin, Rp0, dan 0,00 kg terverifikasi. Pembacaan SQL independen tidak
dilakukan. Tidak ada verifikasi operator atau penghapusan data. Activity Android
960/972 ms bukan pengukuran waktu hingga UI Flutter siap digunakan.

Seluruh 63 berkas Dart salinan dan hash `.env` utama masih cocok dengan checkpoint.
Izin kamera serta lokasi presisi/kasar sudah diberikan. Status instalasi gagal dan uji offline
tertunda di bawah adalah riwayat lama.
Bukti: `build/android-device-check/offline-regression-verification.json`.

### Lokasi perangkat — 18 November, sekitar 00:53 WIB

Pada formulir Lapor sampah, field lokasi mula-mula kosong. Menekan **Gunakan
lokasi saat ini** menghasilkan koordinat valid yang berbeda dari fallback kampus.
Tidak ada laporan atau foto yang dikirim. Koordinat tidak disimpan dalam bukti.
Peta/lokasi kemudian diperbarui; lima entri tujuan yang terlihat memiliki jarak
berurutan menaik. Ini memverifikasi pengambilan lokasi perangkat dan daftar
yang terlihat, bukan akurasi GPS, kualitas satellite fix, atau rendering tile peta.
Bukti: `build/android-device-check/location-device-verification.json`.

Halaman Aksesibilitas sudah disiapkan untuk uji TalkBack manual pada judul,
Kontras tinggi, pilihan ukuran teks, urutan fokus, serta tombol Kembali.
Hasil TalkBack masih menunggu konfirmasi pemilik; suara TTS sebelumnya sudah lulus.
Status: `build/android-device-check/talkback-device-verification.json`.

Pada **01:05 WIB**, APK demo utama juga selesai dibangun ulang dengan perbaikan
startup offline. Ketiga ABI di bawah 25 MB, konfigurasi publik, constructor
pemindai lengkap, serta tanda tangan dan hash valid. `.env` asli pulih utuh.
APK ini tidak mengganti aplikasi uji 4004 di HP. Bukti:
`build/android-device-check/demo-startup-fix-verification.json`.

### Perbaikan cold start offline — 18 November

Bukti lanjutan menunjukkan uji fisik 17 November 21:52 WIB berhasil menyimpan
satu draf PET 0,37 kg saat kedua jaringan HP mati. Cold start kemudian berhenti
pada loading, tanpa crash atau penghapusan data. Pada kelanjutan 18 November,
HP sudah online dan tiket 0,37 kg tampak pending di UI operator, dengan antrean
Beranda kosong serta saldo/poin nol. Jangan membuat ulang draf lama tersebut.

Startup Clerk kini menunda polling token pertama agar sesi lokal bisa ditampilkan.
Kegagalan transport saat meminta token juga dipertahankan untuk antrean offline;
penolakan server tetap tidak dianggap tersimpan offline. Lima tes regresi
startup/token serta seluruh 100 tes aplikasi lulus. Pemeriksaan ulang **perangkat
offline masih diperlukan** setelah APK perbaikan terpasang. Gunakan satu draf
regresi PET 0,38 kg untuk membedakannya dari tiket sebelumnya, lalu periksa
persistensi saat restart serta sinkronisasi tunggal tanpa kredit poin.

APK **4004 / 14.751.600 byte** siap dan sudah diverifikasi, tetapi update pada
00:29 WIB ditolak HP dengan `INSTALL_FAILED_USER_RESTRICTED`, termasuk ketika
ADB dijalankan di luar sandbox. Versi terpasang masih **4002**. Pemilik diminta
memeriksa izin **Instal melalui USB** dan menerima dialog pemasangan di HP;
internet HP tetap aktif sampai update selesai. Tidak ada penghapusan data atau
pembuatan draf tambahan. Bukti: `offline-startup-installation-verification.json`.

Catatan terbaru dan status pemasangan ada di [SESSION_HANDOFF.md](SESSION_HANDOFF.md).

### Checkpoint perbaikan kamera — 17 November, sekitar 19:19 WIB

Login operator dan pemulihan sesi setelah cold start sudah dibuktikan pada sesi
sebelumnya (`operator-session-verification.json`). Pemindai APK awal kemudian
gagal: R8 membuang konstruktor komponen ML Kit. Aturan keep yang eksplisit kini
mempertahankan konstruktor tersebut. Pemeriksaan DEX menolak APK sebelum
perbaikan dan menerima APK baru untuk ketiga registrar.

APK perbaikan ARM64 berukuran **14.750.268 byte**, versionCode **4002**,
sudah dipasang sebagai update;
sesi operator tetap terbaca. UI kamera dapat dibuka, tanpa pesan kamera tidak
tersedia atau error inisialisasi pada log proses. Pemilik kemudian mengonfirmasi
pesan **Kode tiket tidak valid.** setelah memindai QR latihan: pembacaan QR
fisik lulus berdasarkan konfirmasi pemilik. Kualitas gambar preview tidak
dinilai terpisah, dan hasil pemindaian tidak tertangkap UI agen.
Bukti: `build/android-device-check/camera-recovery-verification.json`.

Fixture yang dipakai adalah `build/android-device-check/camera-check.html`
di laptop. **Kode tiket tidak valid.** adalah hasil yang diharapkan: payload
latihan ditolak lokal sebelum RPC. Uji ini memeriksa pembacaan optik tanpa
memverifikasi setoran atau menambah poin. Jangan mengulang hanya karena sesi
berganti. Uji kamera QR tiket valid, foto, GPS, suara, dan jaringan fisik tetap
dicatat terpisah.

Pada sekitar 19:38 WIB, screenshot hasil uji foto dari pemilik dan pemeriksaan
UI Android menampilkan pratinjau foto serta **Hasil pemilahan**, keyakinan 85%.
Kategori yang tampil: PET 0,05 kg, residu/sachet 0,02 kg, dan kertas/karton
0,01 kg. Estimasi total Rp165 / 1 poin. Tahap foto dan tampilan hasil AI lulus;
agen tidak mengamati langsung layar kamera/galeri maupun animasi loading.
Dialog koreksi PET dapat dibuka dengan nilai awal yang sesuai dan dibatalkan;
penyimpanan koreksi belum diuji. Tidak ada tiket/verifikasi setoran dari uji ini.

Tombol **Bacakan hasil pilah** sudah ditekan dan UI berubah menjadi
**Hentikan suara**. Pada 19:43 WIB, pemilik mengonfirmasi suara Bahasa Indonesia
terdengar dan dapat dipahami; suara sintetis terasa buatan tetapi dapat diterima.
Uji suara **lulus** berdasarkan konfirmasi tersebut, yang ditemukan kembali
pada kelanjutan 19:54 WIB. Bukti: `build/android-device-check/photo-ai-device-verification.json`.

Tangkapan layar 19:45–19:46 juga menunjukkan halaman Aksesibilitas pada kontras
tinggi/teks 160%, lalu kembali ke kontras standar/100%. Inspeksi gambar pada
kelanjutan ini tidak menemukan teks bertumpuk atau terpotong pada halaman itu.
Ini belum membuktikan TalkBack, persistensi pengaturan setelah restart, atau
semua layar dengan teks besar. Bukti: `build/android-device-check/accessibility-device-verification.json`.

Pada kelanjutan 19:54 WIB, HP terbuka pada formulir PET 0,37 kg menuju Eco Kampus,
estimasi Rp1.110 / 7 poin, dengan riwayat pribadi kosong. Wi-Fi dan data seluler
masih aktif. Pemilik diminta mematikan keduanya dan kembali ke aplikasi untuk
melanjutkan uji offline; tombol Buat QR setoran belum ditekan pada kelanjutan ini.
GPS, TalkBack, dan pemulihan draf setelah cold start offline belum terkonfirmasi.
Status persiapan: `build/android-device-check/offline-device-verification.json`.

Rebuild ketiga ABI aplikasi utama juga lulus pada 19:22 WIB; semuanya
mempertahankan konstruktor pemindai, memakai konfigurasi publik dan mode demo,
serta berukuran di bawah 25 MB. `.env` utama dipulihkan byte demi byte setelah
build. Bukti: `build/android-device-check/demo-rebuild-verification.json`.

### Skenario perangkat

1. **Instalasi dan login.** Pasang APK ARM64 aplikasi uji, buka hingga formulir
   login tampil, lalu pemilik masuk memakai akun warga. Kata sandi dan OTP diisi
   langsung di HP. Jangan menyimpan token atau kredensial dalam catatan uji.
2. **Cold start.** Hentikan hanya proses aplikasi uji, buka kembali, pastikan
   sesi dipulihkan dan layar dapat digunakan. Waktu `am start -W` adalah waktu
   activity Android; catat terpisah dari waktu sampai UI Flutter siap digunakan.
3. **Kamera foto dan Pilah AI.** Dari Pilah AI pilih kamera, izinkan kamera,
   ambil foto satu benda sampah, dan pastikan pratinjau, status memproses, hasil,
   koreksi, serta fallback manual dapat digunakan. Keberhasilan kamera berbeda
   dari keberhasilan respons AI. Pemilik memastikan tampilan preview kamera.
4. **GPS.** Dari formulir Lapor gunakan tombol lokasi saat ini dan izinkan
   lokasi. Pastikan hasil lokasi nyata dapat diperoleh; lokasi fallback kampus
   tidak dihitung sebagai bukti GPS. Jangan mencatat koordinat pribadi dalam
   laporan bersama. Periksa juga daftar tujuan terdekat pada peta.
5. **Suara dan aksesibilitas.** Dengarkan petunjuk hasil Pilah AI dan pastikan
   suara Bahasa Indonesia dapat dipahami. Periksa kontras tinggi dan teks besar.
   Pemilik mengaktifkan TalkBack untuk memeriksa label, urutan fokus, tombol,
   dan formulir, lalu mengembalikan pengaturan sesuai kebutuhannya. Keberhasilan
   pemanggilan TTS tidak membuktikan suara terdengar.
6. **Jaringan benar-benar terputus.** Setelah login dan katalog terbuka, pemilik
   mematikan Wi-Fi serta data seluler HP. Buat satu draf setoran pengujian;
   pastikan status tersimpan lokal dan belum ada QR server. Jangan menukar
   hadiah atau memverifikasi tiket ini.
7. **Draf setelah restart.** Hentikan hanya aplikasi uji dan buka kembali saat
   masih offline. Catat apakah UI serta draf dapat dipulihkan. Sambungkan
   kembali internet, lakukan sinkronisasi, lalu periksa tepat satu tiket
   pending dengan isi yang sama dan tanpa kredit poin.
8. **Kamera QR.** Gunakan sesi operator pada aplikasi uji serta satu tiket
   pengujian warga yang masih pending. Kamera harus membaca QR yang ditampilkan
   di layar lain. Jangan menganggap penempelan teks QR sebagai bukti kamera
   berhasil, dan jangan mengulang tiket yang telah diverifikasi pada sesi lama.

## Bukti dan batas

Simpan hasil tanpa identitas, token, QR mentah, foto pribadi, atau koordinat di
`build/android-device-check/`. Hasil yang menunggu tindakan pemilik tetap
**belum diuji**, bukan lulus. Jangan menghapus data aplikasi untuk menguji
restart: tindakan itu juga menghapus antrean dan tidak mewakili cold start.

Helper `device.py` membatasi input dan tangkapan layar pada aplikasi uji saat
berada di depan. Login, izin sistem, pengambilan foto, pembacaan suara, dan
perubahan jaringan dapat membutuhkan tindakan langsung pemilik pada HP.

APK ini hanya untuk validasi lokal dan masih memakai signing debug. Keputusan
mengenai build distribusi akhir mengikuti hasil perangkat, bukan keberhasilan
build saja. Ringkasan kelanjutan ada di [SESSION_HANDOFF.md](SESSION_HANDOFF.md).
