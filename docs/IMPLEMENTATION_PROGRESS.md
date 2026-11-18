# Status implementasi ZeroSampah

Diperbarui 19 November 2026. Lingkungan: Flutter 3.44.5 stable / Dart 3.12.2, Windows. Referensi: PRD_ZeroSampah_SEVENT_X.md dan TASKS_ASTRA_MAX.md.
Implementasi T01-T36 tersedia di repo. Database, Storage, dan Edge Functions
sudah dideploy. Login Clerk nyata dan pembacaan Supabase terproteksi lulus melalui
alat uji terpisah. Sinkronisasi dan baca kembali profil juga lulus pada login baru;
refresh token dan akses Supabase dengan token baru juga lulus. Logout lokal dan
penolakan baca anonim sudah lulus. Kompresi, upload, unduh ulang, dan retry objek
foto sudah lulus dengan akun nyata. Scan AI dan pencatatan kategori juga lulus
setelah model server diperbarui ke Gemini 3.5 Flash-Lite; Edge versi 3 mengembalikan
HTTP 200 dalam 13,24 detik pada uji foto nyata. Alur QR dua akun, penolakan replay,
satu kredit ledger, serta Realtime setoran/poin juga lulus dengan sesi nyata.
Retry hosted dengan simulasi respons hilang dan pemulihan antrean juga lulus
dengan akun nyata. Uji draf dengan Wi-Fi/data seluler mati, cold start, serta
sinkronisasi setelah tersambung kembali lulus pada APK 4004 melalui UI perangkat.
Detail terbaru: [status deployment](SUPABASE_DEPLOYMENT_STATUS.md).
Kelanjutan setelah pergantian akun, pemeriksaan transport, dan persiapan operator:
[checkpoint sesi](SESSION_HANDOFF.md).

Pada **19 November 2026 (04:00–06:13 WIB)**, seluruh verifikasi P0 yang tersisa
(F4–F6, peta visual → QR, akurasi GPS, dan cold start interaktif) **lulus**:

- **Verifikasi F4–F6 & penukaran hadiah bersamaan (`/?mode=rewards`) dengan akun uji warga nyata:**
  Seluruh 16 pemeriksaan (`allRewardChecksPassed=true`) lulus. Setoran PET **2,40 kg**
  terverifikasi di Eco Kampus cocok di struk (`deposits`/`deposit_items`: `2,40 kg`,
  `Rp7.200`, `48 poin`), Beranda warga (`v_user_impact`), dan riwayat poin (`points_ledger`).
  Dua permintaan `redeem_user_reward` (`d_tanam_pohon`, 30 poin) yang dikirim bersamaan
  dengan `idempotency_key` sama menghasilkan **kode voucher yang sama**, tepat **satu** baris
  `reward_redemptions`, tepat **satu** debit `-30 poin` di `points_ledger`, dan penurunan saldo
  tepat 30 poin di `v_user_impact`. Retry ke Edge Function `redeem-reward` mengembalikan
  voucher yang sama tanpa pemotongan ulang; kunci sama untuk hadiah berbeda (`p_tas_lipat`)
  dan penukaran melebihi saldo ditolak server. Bukti:
  `build/web-auth-check/server/rewards-live-verification.json` (34/34 tes Flutter alat uji,
  20/20 tes server, dan 10/10 pemeriksaan browser lulus).
- **Peta dasar, alur Peta → Form QR, dan akurasi GPS pada Android 15 (APK 4009):**
  Screenshot `build/android-device-check/map-tiles-4009.png` mengonfirmasi tile peta
  Purwokerto (Mapbox/OSM) dan 10 marker drop-point tergambar bersih tanpa pesan error tile.
  Memilih `TPST Tanjung` (#1 terdekat) maupun `Drop-Point Eco Kampus Tel-U Purwokerto`
  (bukan #1) lalu mengetuk **Setor ke sini** membuka `Setor QR` dengan lokasi, alamat, dan
  kategori diterima yang cocok. `dumpsys location` mencatat akurasi `gps` `hAcc = 9,94 m` dan
  `fused`/`network` `hAcc = 12,85 m` (di bawah ambang 50 m; koordinat tidak disimpan). Bukti:
  `build/android-device-check/map-to-qr-4009-verification.json`.
- **Cold start sampai layar Flutter interaktif pada Android 15 (APK 4009, mode live):**
  Diukur 3× `am force-stop` → `am start -W` → verifikasi frame visual saat UI interaktif
  menggantikan spinner startup Clerk. Activity `TotalTime`: `783–851 ms`; layar interaktif
  tergambar pada **1,668–2,406 dtk** (Trial 1), mulai **2,485 dtk** (`3,231 dtk` termasuk
  transfer PNG USB, Trial 2), dan **1,559–2,387 dtk** (Trial 3) — **median 1,668–2,406 dtk**
  (memenuhi target PRD `< 3 detik`). Bukti:
  `build/android-device-check/cold-start-4009-verification.json`.

Demo Web utama lulus uji Chrome pada lebar 360 piksel dengan koneksi dibatasi
ke server lokal. Judul halaman Aksesibilitas tergambar, pilihan 200% bertahan
setelah muat ulang, dan browser mencatat nol permintaan eksternal serta nol
kesalahan JavaScript pada alur ini. Uji dapat diulang dengan
`python scripts/verify_web_demo.py build/web` terhadap build demo publik.
Uji Galeri di Chrome juga mengonfirmasi teks pemrosesan tergambar setelah
JPEG dipilih. Ketika pemrosesan offline selesai, status menghilang dan
formulir kategori manual dapat dibuka. Uji menjeda pembacaan foto untuk
memeriksa tampilan, sehingga durasi uji ini tidak digunakan untuk target F1.

Pada 18 November, log uji LTE APK 4008 mencatat eksekusi Edge 3,719 detik
untuk panggilan yang teramati 20,192 detik di aplikasi. Versi 4 fungsi
Pilah AI menerima unggahan JPEG langsung dan versi JSON sebelumnya.
Pada APK 4009, dua item AI tampil di LTE dalam 8,928 detik. Dari 8,610 detik
durasi panggilan di HP, fungsi server mencatat 8,226 detik. Penantian token
di HP tercatat 0 ms pada ketelitian milidetik. Seluruh 109 tes Flutter lulus,
termasuk unggahan JPEG
melalui SDK, koreksi berat yang mempertahankan nama benda dan pemulihan
pengaturan teks 200%. Seluruh 20 pemeriksaan hosted lulus, termasuk penolakan
unggahan JPEG tanpa sesi dan pembacaan metadata model.

Pada 18 November, Pilah AI dan Setor QR memakai tarif tujuan yang menerima
seluruh isi setoran. Formulir operator memakai perhitungan yang sama untuk berat
aktual. Pembacaan katalog publik Eco Kampus mengembalikan tarif simulasi PET
Rp3.000/kg dan 20 poin/kg. Berat dibulatkan per kategori ke 0,01 kg sebelum
rupiah dan poin dihitung. Dalam tes, 0,335 kg menghasilkan Rp1.020 dan 7 poin.
Ketiga kasus batas pembulatan juga diperiksa dengan PostgreSQL lokal.
Pada HP dengan APK 4008, Pilah AI dan Setor QR juga menunjukkan Rp1.020 dan
7 poin untuk isian PET yang sama di TPST Tanjung. Seluruh 108 tes Flutter
lulus dan analisis statis bersih.

Pada APK live uji **4006**, pemilik dan pemeriksaan layar HP mengonfirmasi
klasifikasi foto nyata, koreksi berat melalui **Simpan**, dan pengisian awal
formulir Setor QR. Logam dikoreksi dari **0,50 menjadi 0,64 kg**, residu
tetap **0,10 kg**, dan total pada formulir cocok dengan hasil pilah
(**Rp3.200 / 16 poin**). Uji berhenti sebelum pembuatan QR. **104 tes Flutter
lulus** dan analisis statis bersih. Latensi scan pada 4G masih belum diukur
pada percobaan ini.

Uji kamera QR operator pada APK **4006** juga selesai. Pada 18 November
pukul 06:48 WIB, struk setoran PET **2,40 kg** di Eco Kampus menampilkan
**Rp7.200 / 48 poin**. Tab uji warga di laptop menerima kedua event Realtime
dan membaca tepat satu kredit 48 poin. Pada pukul 16:54 WIB, percobaan
terukur dengan APK **4009** dan QR baru memenuhi target waktu TASK-18.
Dari ketukan buka kamera sampai struk terlihat paling lama **10,584 detik**.
Berat PET 2,40 kg sesuai estimasi, operator mengonfirmasi satu kali, dan
tab warga menerima kedua pembaruan serta membaca tepat satu kredit 48 poin.

Pada 18 November pagi, uji HP menemukan preferensi aksesibilitas kembali ke
nilai awal setelah APK 4004 dibuka ulang. Perbaikan pada APK **4005** menyimpan
kontras, ukuran teks, dan bantuan suara di perangkat. Ketiganya bertahan setelah
proses aplikasi dimulai ulang. Semua **102 tes Flutter lulus** dan analisis
statis selesai tanpa temuan. Ketiga APK demo telah dibangun ulang. Rincian
pemeriksaan fisik tersedia di [pengujian Android](ANDROID_DEVICE_VALIDATION.md).

Kelanjutan 18 November: ditemukan hasil uji fisik yang berhasil menyimpan draf
offline, tetapi cold start terhenti di startup Clerk. Perbaikan menunda polling
token pertama dan mempertahankan jenis kegagalan transport saat token diminta
dengan error listener Flutter aktif. Penolakan server tidak diubah menjadi
offline, termasuk pada permintaan bersamaan. **100 tes aplikasi lulus**, lima
di antaranya memeriksa startup/token. Tiket lama PET 0,37 kg terlihat pending
setelah HP kembali online, saldo/poin nol. Pemeriksaan perangkat pada sekitar
**00:41 WIB mengonfirmasi APK 4004 sudah terpasang** dan berjalan tanpa error
proses yang terdeteksi; status penolakan instalasi sebelumnya sudah terlampaui.
Pada **00:45–00:51 WIB**, satu draf PET 0,38 kg dibuat dengan kedua jaringan HP
mati; UI/sesi dan satu antrean berhasil pulih setelah cold start tanpa menghapus
data. Saat internet kembali aktif, antrean otomatis kosong dan riwayat setelah
refresh menampilkan tepat satu tiket 0,38 kg menunggu penimbangan, Rp0 / 0 poin.
Beranda tetap 0 poin; SQL independen tidak dijalankan untuk skenario ini.
Seluruh 63 berkas Dart salinan masih cocok dengan sumber utama dan `.env` utama
tetap sama. Tes/analisis yang sebelumnya lulus tidak diulang. Pengambilan lokasi
perangkat juga lulus pada 00:53 WIB: field laporan terisi koordinat valid yang
berbeda dari fallback kampus, tanpa mengirim laporan atau menyimpan koordinat
dalam bukti. Lima entri tujuan terdekat yang terlihat tersusun menurut jarak
menaik. TalkBack pada halaman Aksesibilitas masih menunggu konfirmasi pemilik.

Kelanjutan Android, 17 November sekitar 19:22 WIB: sesi operator dan cold start
sudah lulus pada HP Android 15. APK uji terbaru (versionCode 4002) terpasang
dengan sesi tetap terbaca. Perbaikan R8 mempertahankan tiga konstruktor ML Kit;
UI kamera kini terbuka tanpa error inisialisasi. Pemilik kemudian mengonfirmasi
hasil QR latihan yang diharapkan; pembacaan QR fisik lulus berdasarkan
konfirmasi tersebut. Screenshot uji foto dari pemilik dan UI Android kemudian
mengonfirmasi pratinjau dan hasil AI 85%, dengan PET, residu/sachet, serta
kertas/karton. Dialog koreksi bisa dibuka/dibatalkan. Pemilik mengonfirmasi suara
Bahasa Indonesia terdengar jelas pada 19:43 WIB. Bukti visual halaman Aksesibilitas
juga menunjukkan kontras tinggi/teks 160%, lalu pengaturan dikembalikan; TalkBack
belum diuji. Formulir uji offline PET 0,37 kg sudah siap dan menunggu pemutusan
Wi-Fi/data seluler HP. Ketiga APK demo utama juga
dibangun ulang dan lulus pemeriksaan DEX, konfigurasi publik, serta batas 25 MB.
`.env` asli pulih byte demi byte. Detail dan batas uji ada di
[pengujian Android](ANDROID_DEVICE_VALIDATION.md).

Alat uji antrean kini tersedia pada `http://127.0.0.1:5173/?mode=offline`.
30 tes Flutter alat uji, 19 tes server/relay, dan 9 tes antrean aplikasi lulus.
Pada 17 November sekitar 15:11 WIB, seluruh 9 pemeriksaan akun nyata lulus.
Gangguan sebelum kirim dan hilangnya respons sukses disimulasikan pada transport;
retry dan pembacaan memakai Supabase hosted. SQL independen mengonfirmasi tepat
dua tiket pending dan nol kredit ledger. Pemutusan Wi-Fi fisik dan restart
perangkat masih belum diverifikasi. Bukti: `offline-live-verification.json`
di `build/web-auth-check/server/`.

Kelanjutan uji QR: login operator nyata dan profil database sudah lulus. Alat uji
dua tab warga/operator siap, dengan 22 tes Flutter, 18 tes server/relay, build
Web release, serta 11 pemeriksaan browser lulus. Transaksi dua akun nyata kemudian
lulus pada 17 November, 10:49 WIB: PET 2,4 kg → Rp7.200 / 48 poin, QR ulang ditolak,
dua event Realtime diterima warga, dan SQL mengonfirmasi satu kredit ledger.
Variabel publishable key Clerk yang hilang dipulihkan dari instance Development
yang sama; seluruh variabel lain, termasuk `DEMO_MODE=true`, dipertahankan.

## Hasil pemeriksaan

- `flutter analyze`: **No issues found**.
- `flutter test --no-pub`: **100 tes lulus** pada checkpoint perbaikan startup,
  termasuk lima tes startup/token dan pemeriksaan transport HTTP terputus serta
  pemulihan antrean dari disk. Tidak dijalankan ulang pada uji perangkat ini.
- `node scripts/verify_supabase.mjs`: **12 migrasi, 11 kelompok pemeriksaan lulus**,
  termasuk grant bawaan hosted Supabase dan isolasi metadata foto.
- `node scripts/verify_supabase_live.mjs --check-ai-provider`: **19 pemeriksaan lulus**.
- SQL hosted dengan transaksi rollback: setoran, verifikasi operator, harga server,
  penukaran/idempotensi, ledger dan kuota lulus; tidak ada fixture tersisa.
- Dua akun Clerk nyata: QR, penolakan replay, satu kredit ledger, dan Realtime
  setoran/poin lulus. Bukti `build/web-auth-check/server/qr-live-verification.json`.
- `node --experimental-strip-types scripts/verify_ai_edge.mjs`: seluruh pemeriksaan lulus.
- Pengujian UI mencakup 12 layar inti pada 320 dp/teks 200%, navigasi warga/operator,
  kartu metadata pembersihan, serta masuk ke demo tanpa membangun Clerk.
- Build release per ABI: **lulus**. Ketiga APK lolos pemeriksaan tanda tangan dan konfigurasi publik.
- Label launcher ZeroSampah dan permission kamera dikonfirmasi dari manifest APK.

## Pemetaan tugas dan berkas utama

| Task | Hasil implementasi lokal | Berkas utama |
|---|---|---|
| T01 | EnvConfig, contoh publik, .env untracked, pembersihan secret server | .env.example, .gitignore, lib/core/config/env_config.dart, lib/main.dart |
| T02 | Supabase nullable, JWT Clerk diperbarui, sinkronisasi profil, log hanya debug | pubspec.yaml, lib/core/supabase/supabase_client_provider.dart, lib/core/api/api_client.dart |
| T03-T04 | Role tepercaya, switch demo, navigasi 5 tab warga/3 operator | lib/core/auth/user_role_provider.dart, lib/features/home/home_screen.dart |
| T05 | Sepuluh kategori, harga/poin/faktor estimasi dari taksonomi | lib/core/constants/waste_taxonomy.dart |
| T06-T09 | Skema, RLS, RPC setoran/reward, harga server, ledger atomik, wrapper Edge | supabase/migrations/, supabase/functions/redeem-reward/ |
| T10-T11 | Sepuluh drop-point, delapan komunitas, foto <=300 KiB/1024 px, Storage | lib/core/data/banyumas_seed_data.dart, lib/core/utils/image_optimizer.dart, lib/core/supabase/storage_service.dart |
| T12 | Proxy Gemini, JWT RS256/JWKS tepercaya, kuota atomik, validasi format | supabase/functions/ai-waste-scan/, scripts/verify_ai_edge.mjs |
| T13-T15 | Parser aman, scan/manual/demo, koreksi, TTS Indonesia, CTA setoran | lib/features/ai_scan/, lib/features/ai_chat/gemini_service.dart, lib/core/services/tts_service.dart |
| T16-T20 | Tiket 24 jam, QR, operator, timbangan, rekap/harga, selebrasi | lib/features/deposit/, lib/features/operator/ |
| T21-T22 | Dampak personal/komunitas/kota, grafik, ledger reaktif | lib/features/home/impact_dashboard.dart, lib/features/home/user_stats_service.dart, lib/features/impact/ |
| T23-T24 | Peta/filter/daftar terdekat, lokasi fallback, kategori/harga, CTA lokasi | lib/features/maps/ |
| T25-T26 | Debit hadiah sekali, saldo tidak negatif, kode unik dan riwayat | lib/core/services/points_ledger_service.dart, lib/features/rewards/ |
| T27-T28 | Target sentuh, tooltip, layout teks besar, kontras tinggi, pengaturan TTS | lib/core/theme/app_theme.dart, lib/core/accessibility/, lib/core/widgets/page_layout.dart |
| T29-T30 | Build split ABI/obfuscation/shrink, halaman aktif saja, pengujian domain/UI | scripts/build_optimized_apk.ps1, android/app/, test/ |
| T31 | Peringkat per 100 warga, ganti komunitas, individu dengan nama samaran | lib/features/leaderboard/, migrasi 8 |
| T32 | Bukti GPS <50m, akurasi/mock/freshness, waktu/camera/visual; review live | lib/features/cleanup_verification/, test/cleanup_evidence_test.dart |
| T33 | Tiga tantangan, pekan WIB, scan server, bonus sekali, agregat tanpa batas histori UI | lib/features/challenges/, migrasi 8, test/weekly_challenge_test.dart |
| T34 | Antrean foto/draf per akun, persist/retry, banner, tidak menerbitkan QR live palsu | lib/core/offline/, lib/features/reports/, migrasi 9, test/offline_queue_test.dart |
| T35 | Reset 185 poin/selisih 1,5 kg, masuk demo offline tanpa Clerk, reset UI | lib/core/data/demo_scenario_controller.dart, lib/main.dart, test/demo_scenario_test.dart |
| T36 | README lomba, panduan demo, UI Indonesia, lokalisasi Clerk dan Material | README.md, lib/core/auth/clerk_localizations_id.dart, lib/main.dart |

Kegiatan/laporan lama juga dipindahkan dari REST dummy ke Supabase. Pendaftaran
kegiatan memakai lock kapasitas; laporan selalu pending dan hanya pengelola dapat
menyetujui. Izin kamera/lokasi/foto iOS ditambahkan pada ios/Runner/Info.plist.

## Bukti skenario demo

- Saldo awal 185 poin; komunitas Karangpucung 54,5 kg untuk 100 penduduk, peringkat 3.
- Rival peringkat 2 memiliki 56 kg: selisih 1,5 kg.
- Setoran PET terverifikasi 2,4 kg memberi Rp7.200 dan 48 poin; saldo menjadi 233.
- Komunitas menjadi 56,9 kg dan naik ke peringkat 2.
- Voucher simulasi 100 poin menghasilkan saldo 133, satu debit, dan kode yang stabil saat retry.
- Reset mengembalikan satu tiket pending baru, harga awal, 185 poin, peringkat 3, serta
  menghapus transaksi demo, scan, chat, laporan, dan keikutsertaan kegiatan.
- Aksesibilitas tetap dipertahankan. Reset live ditolak.

## Yang masih memerlukan konfigurasi atau perangkat

1. URL dan publishable key tersedia lokal; 12 migrasi, bucket/policy, Realtime,
   dan kedua Edge Functions sudah dideploy. Integrasi Clerk, issuer, `role: authenticated`,
   dan pembacaan Supabase lulus pada akun nyata. Klaim `app_role` serta penugasan
   operator sudah lulus melalui login nyata dan sinkronisasi profil; alur QR
   dengan akun warga berbeda serta Realtime juga sudah lulus.
2. Secret server Gemini/issuer sudah disetel. CORS dan authorized parties memakai
   origin yang disetujui `http://127.0.0.1:5173`; preflight lulus dan origin lain
   tetap ditolak. Login Web aplikasi utama tanpa relay belum diverifikasi.
3. Rotasi kunci server lama melalui dashboard pemilik akun bila pernah terpapar.
4. Debit hadiah bersamaan dengan akun uji warga nyata **sudah lulus** pada 19 November
   (`build/web-auth-check/server/rewards-live-verification.json`): tepat satu voucher,
   satu debit `-30 poin`, retry Edge Function idempoten, serta penolakan kunci berbeda
   dan saldo kurang. Simulasi respons hilang, QR dua akun, Realtime, Storage, dan
   login/refresh/logout lokal juga sudah lulus. Pemulihan draf dengan Wi-Fi/data seluler
   mati, cold start Android, serta sinkronisasi saat tersambung kembali sudah lulus melalui UI perangkat.
5. Pada 19 November, satu foto di LTE menghasilkan satu item AI dalam
   **5,663 detik** pada APK 4009 dengan fungsi versi 5 (target F1 `< 6 detik` tercapai).
   Tampilan tile peta Purwokerto, alur Peta → Form QR, akurasi GPS (`hAcc = 9,94 m`), dan
   cold start ke UI interaktif (median `1,668–2,406 detik`, target `< 3 detik`) juga **lulus**
   pada APK 4009. Di Android, hanya uji dengar/geser manual **TalkBack** (yang membutuhkan
   interaksi suara manusia) yang masih opsional.
6. Build/signing iOS memerlukan macOS; distribusi resmi Android memerlukan keystore tim.

Deployment cloud terbaru dicatat pada tautan di atas. Data seed,
harga, voucher, dan dashboard demo tidak menyatakan kegiatan/transaksi lapangan nyata.
Estimasi CO2e merupakan model EPA WARM, bukan hasil pengukuran emisi lokal.

### Pemeriksaan koneksi awal Supabase — 16 November 2026

Catatan awal di bawah sudah dilanjutkan oleh deployment: MCP kini berfungsi,
tabel tersedia, dan endpoint katalog mengembalikan HTTP 200.

- `.env` lokal berisi URL project dan publishable key pada `SUPABASE_ANON_KEY`;
  file tetap diabaikan Git. Password database tidak disimpan ke konfigurasi Flutter.
- `DEMO_MODE=true` dipertahankan sampai backend dan autentikasi live terverifikasi.
- Permintaan GET ke `drop_points` dan `communities` mencapai Data API, tetapi
  mendapat HTTP 404 / `PGRST205`: tabel tidak ditemukan dalam schema cache.
  Kondisi ini belum membuktikan apakah migrasi belum diterapkan atau tabel belum diekspos.
- GET root `/rest/v1/` mendapat HTTP 401 dengan pesan `Secret API key required`;
  endpoint metadata tersebut bukan pemeriksaan validitas publishable key.
- MCP Supabase terdaftar untuk project ini; CLI mengonfirmasi enabled/OAuth.
  Tool Supabase belum tersedia dalam sesi agen yang sedang berjalan; perlu memuat
  ulang sesi sebelum inspeksi administratif melalui MCP.
- Skill `supabase` dan `supabase-postgres-best-practices` terpasang di `.agents/skills/`.
- APK yang tercantum di bawah dibangun sebelum pengisian konfigurasi project ini;
  APK tersebut tetap artefak demo, bukan hasil pengujian backend live.

## Catatan build Windows

Build pertama menemui error Kotlin `this and base files have different roots`
karena Pub cache berada di C: dan repo di D:. `android/gradle.properties` kini
menonaktifkan kompilasi inkremental Kotlin; Gradle tetap dapat melewati task yang
sudah up-to-date. Opsi ini didokumentasikan pada [panduan Kotlin](https://kotlinlang.org/docs/gradle-compilation-and-caches.html).
Beberapa plugin masih memakai KGP; Flutter memberi peringatan migrasi untuk versi mendatang.

## Artefak APK demo

Rebuild 18 November sore memuat font Roboto, unggahan JPEG, kartu nama benda dan
pengaturan teks 200%. Pemeriksaan ketiga APK mencakup font, konfigurasi publik,
mode demo, package, tanda tangan, hash dan tiga konstruktor pemindai. Hash
`.env` asli cocok setelah build.

| ABI | Ukuran MB (desimal) | Ukuran MiB | SHA-256 |
|---|---:|---:|---|
| arm64-v8a | 15.03 | 14.33 | 0c71cd82883d6c6ffc1e2ae4fb1b612aa74b70df9cf94235a3596d986b42cab8 |
| armeabi-v7a | 14.45 | 13.78 | 74089e1978fec249d04fa3d232fd04ebc3c41bb2108d7f5dd522c77b7bb61b2f |
| x86_64 | 15.55 | 14.83 | ba35223a0aa72618852ea03958fe245bc191971394d023bda5960445fa9f67d0 |

Semua ABI memenuhi target APK <25 MB. File berada di `build/app/outputs/flutter-apk/`.
ARM64 turun dari 29,76 MB menjadi 15,03 MB melalui kompresi library native,
tanpa menghapus model pemindai QR offline. Library diekstrak saat instalasi, sehingga
ukuran aplikasi terpasang lebih besar daripada APK. `libapp.so` pada APK tidak memiliki
section debug DWARF; simbol terpisah tersedia di `build/debug-info`.

Hasil inspeksi yang dapat diproses mesin: `build/apk-verification.json` dan
`build/android-device-check/demo-web-fonts-verification.json`.
APK masih bertanda tangan debug untuk MVP; cold start ke UI Flutter interaktif terukur median **1,668–2,406 detik** (< 3 detik) pada APK uji live 4009 di Android 15 (`build/android-device-check/cold-start-4009-verification.json`).
