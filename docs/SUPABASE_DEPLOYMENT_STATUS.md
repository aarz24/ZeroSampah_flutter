# Status deployment Supabase

Diperbarui 18 November 2026 pada project **ZeroSampahFlutter**
(`mpgbrhysvhywinddczet`). Password database yang dibagikan tidak digunakan atau
disimpan ke repository/konfigurasi Flutter. Deployment menggunakan autentikasi
CLI yang sudah tersedia dan koneksi MCP yang terikat ke project ini.

Kelanjutan terbaru setelah pergantian akun: [checkpoint sesi](SESSION_HANDOFF.md).
Pemeriksaan hosted diulang dan lulus. Pemilik sudah memilih akun operator;
penugasan satu drop-point dan metadata/klaim Clerk sudah diterapkan dan dibaca
ulang. Login operator, klaim, profil, dan penugasannya kini **lulus**; pembacaan
database juga mengonfirmasi profil operator. **Uji QR dua akun nyata sudah lulus**:
PET 2,4 kg → Rp7.200 / 48 poin, pemakaian QR kedua ditolak, dan tab warga menerima
event Realtime setoran serta poin. SQL independen mengonfirmasi satu tiket,
satu item, dan tepat satu kredit ledger 48 poin. Bukti ada di
`build/web-auth-check/server/qr-live-verification.json`. Uji retry hosted dengan
gangguan transport yang disimulasikan kemudian lulus seperti catatan berikut.
Variabel publishable key Clerk yang hilang dari `.env` lokal juga sudah dipulihkan
dari instance Development terverifikasi. Variabel lain, termasuk demo mode, identik;
tidak ada perubahan schema, role, atau konfigurasi cloud pada kelanjutan ini.

Pada 17 November sekitar 15:11 WIB, **9 pemeriksaan antrean dengan akun nyata
lulus** melalui `/?mode=offline`. Gangguan sebelum kirim dan kehilangan respons
sukses disimulasikan pada transport; retry memakai Supabase hosted. SQL independen
menemukan tepat **2 tiket pending**, satu per skenario, serta **0 kredit ledger**.
Pemulihan memakai container baru dari penyimpanan lokal. Bukti ada di
`build/web-auth-check/server/offline-live-verification.json`.
Sebanyak 30 tes Flutter alat uji, 19 tes server, 9 tes antrean aplikasi, dan 11
pemeriksaan browser juga lulus. Uji perangkat 18 November mengonfirmasi draf
dengan Wi-Fi/data seluler mati, pemulihan setelah cold start, serta sinkronisasi
otomatis ke satu tiket pending tanpa poin melalui UI APK 4004. QR latihan,
hasil foto AI, suara Indonesia, dan pengambilan lokasi perangkat juga sudah
lulus. TalkBack masih menunggu uji manual. Lihat
[checkpoint sesi](SESSION_HANDOFF.md).

## Sudah selesai

- **12 migrasi** diterapkan dengan versi yang sama seperti berkas lokal.
  Pemeriksaan `db push --dry-run` terakhir: remote sudah mutakhir.
- **14 tabel public**, semuanya dengan RLS; 10 drop-point, 8 komunitas,
  15 hadiah dan 5 kegiatan simulasi tersedia.
- Bucket publik **waste-photos**, JPEG maksimal **307200 byte / 300 KiB**.
  INSERT dan SELECT metadata hanya untuk folder Clerk ID pemilik; client tidak
  dapat mengganti atau menghapus bukti. URL foto tetap publik sesuai alur laporan.
- Realtime diaktifkan untuk **deposits** dan **points_ledger**.
- **ai-waste-scan** versi 5 dan **redeem-reward** versi 2 berstatus ACTIVE.
  Versi 5 menerima JPEG langsung dan JSON, meminta instruksi pilah ringkas
  serta mencatat durasi panggilan Gemini. Kedua berkas fungsi yang diunduh
  cocok dengan sumber lokal. Pada 18 November malam, 20 pemeriksaan hosted
  lulus, termasuk JPEG tanpa sesi (HTTP 401).
  Gateway JWT nonaktif karena handler memverifikasi tanda tangan Clerk sendiri.
- Secret server **CLERK_JWT_ISSUER** dan **GEMINI_API_KEY** disetel. Berkas secret
  sementara sudah dihapus. Lookup `gemini-2.5-flash` berhasil tanpa generasi AI.
- Grant default Supabase ditangani secara eksplisit. Implementasi RPC berhak
  istimewa berada di `app_private`; endpoint publik memakai wrapper invoker.
  View publik juga invoker, dengan proyeksi agregat/samaran terpisah dari data mentah.
- Indeks foreign key yang kurang sudah ditambahkan.

## Bukti pemeriksaan

| Pemeriksaan | Hasil |
|---|---|
| `node scripts/verify_supabase.mjs` | 12 migrasi, 11 kelompok lulus; meniru grant default hosted |
| `node --experimental-strip-types scripts/verify_ai_edge.mjs` | JWT RSA, kuota, format, CORS dan kontrak hadiah lulus dengan mock jaringan |
| `node scripts/verify_supabase_live.mjs --check-ai-provider` | 20 pemeriksaan HTTP lulus |
| `scripts/verify_supabase_hosted.sql` via MCP SQL | Setoran 2,4 kg PET → Rp7.200 / 48 poin; hadiah 30 poin → saldo 18; retry tanpa duplikasi |
| Pemeriksaan setelah rollback | Tidak ada profil atau baris kuota pengujian tersisa |
| Security advisor | 0 WARN/ERROR; satu INFO untuk tabel kuota privat yang sengaja tanpa policy client |
| Performance advisor | Tidak ada foreign key tanpa indeks; INFO indeks belum digunakan pada database baru |

Ringkasan HTTP tanpa nilai key/token berada di
`build/cloud-setup/public-api-verification.json`. SQL hosted memakai `BEGIN` /
`ROLLBACK`; hanya menjalankannya sebagai pemilik database. Pemeriksaan SQL
meniru role dan klaim untuk menguji aturan database, bukan login Clerk nyata.

Catatan advisor:
[RLS tanpa policy](https://supabase.com/docs/guides/database/database-linter?lint=0008_rls_enabled_no_policy)
pada tabel kuota memang menolak semua akses client; fungsi server yang terbatas
menangani perubahan. [Indeks belum digunakan](https://supabase.com/docs/guides/database/database-linter?lint=0005_unused_index)
tidak dihapus hanya karena database baru belum memiliki trafik.

## Status sebelum mode live

1. Di [Clerk Connect with Supabase](https://dashboard.clerk.com/setup/supabase),
   pastikan integrasi aktif untuk **live-drake-63.clerk.accounts.dev**.
   Login nyata melalui alat uji pada 17 November membuktikan issuer tersebut dan
   `role: authenticated`; token diterima pada pembacaan tabel `profiles` terproteksi.
   Tambahkan `app_role` dari
   metadata publik Clerk untuk operator/admin; akun tanpa klaim itu menjadi warga.
2. Di [Supabase Third-Party Auth](https://supabase.com/dashboard/project/mpgbrhysvhywinddczet/auth/third-party),
   pastikan provider Clerk memakai domain tersebut. Konfigurasi lokal ada pada
   `supabase/config.toml`; hasil CLI config diff/pull tidak membuktikan bahwa
   integrasi hosted ini telah aktif. Pada sesi 16 November, pemilik sudah
   mengonfirmasi integrasi Supabase aktif di Clerk (instance Development) dan
   provider Clerk ada/enabled di Supabase, dengan domain yang sama persis.
   Klaim token dan akses Supabase sudah lulus melalui login nyata pada 17 November.
3. Sinkronisasi dan baca kembali profil akun nyata sudah lulus pada 17 November,
   setelah pemilik menutup halaman lalu login kembali. Upload JPEG, unduh ulang,
   dan retry objek yang sama juga sudah lulus. Scan AI serta catatan kategori lulus
   setelah perbaikan model. QR dari akun kedua dan retry hosted dengan simulasi
   respons hilang juga sudah lulus. Draf saat Wi-Fi/data seluler HP mati,
   cold start, serta sinkronisasi setelah tersambung kembali lulus melalui UI
   perangkat; pembacaan SQL independen belum dilakukan untuk tiket 0,38 kg ini.
   Refresh token dan
   logout lokal sudah lulus; pencabutan sesi di server belum diperiksa terpisah.
   Operator harus ditugaskan melalui `drop_points.operator_ids`.
4. **AI_ALLOWED_ORIGINS** dan **CLERK_AUTHORIZED_PARTIES** sudah disetel ke
   **http://127.0.0.1:5173** pada 17 November. Kedua pengaturan sebelumnya belum ada.
   Preflight kedua fungsi mendapat HTTP 204 untuk origin tersebut, dan HTTP 403
   untuk origin lain. Tidak ada wildcard atau origin deployment publik yang dibuka.
5. Setelah pengujian perangkat dan jaringan fisik selesai, ubah `DEMO_MODE=false` di `.env` dan
   bangun ulang APK menggunakan skrip build publik. APK lama masih artefak demo.

`DEMO_MODE=true` tetap dipertahankan. Login Clerk nyata dan pembacaan Supabase
terproteksi, sinkronisasi, dan baca kembali profil sudah lulus melalui alat uji.
Refresh token juga lulus: token baru diterima Supabase setelah token awal kedaluwarsa.
Logout lokal dan penolakan baca anonim sudah lulus. Upload, unduh ulang, dan retry
foto dengan akun nyata juga lulus, termasuk scan AI dan catatan kategorinya setelah
perbaikan model. Dua client pada alur QR dan Realtime sudah lulus. Simulasi respons
hilang dengan backend hosted dan pemulihan antrean juga lulus. Pencabutan sesi
di server dan debit hadiah bersamaan belum terverifikasi. Uji perangkat untuk
draf offline, cold start, dan sinkronisasi sudah lulus pada APK 4004; hasil serta
batas uji kamera, lokasi, suara, dan TalkBack ada di
[pengujian Android](ANDROID_DEVICE_VALIDATION.md).

Panduan resmi: [Clerk third-party auth](https://supabase.com/docs/guides/auth/third-party/clerk).

## Kelanjutan pemeriksaan Web — 17 November 2026

- Origin yang disetujui pemilik: **http://127.0.0.1:5173**. Alat uji terpisah
  berada di `build/web-auth-check/`; tidak membundel `.env` aplikasi utama.
- Server lama masih melayani kode sebelum relay login ditambahkan. Server itu
  sudah diganti dengan kode saat ini; server perlu akses jaringan ke Clerk.
  Mulai ulang dari root repo dengan `node build/web-auth-check/server/server.mjs`
  jika halaman tidak dapat diakses. PID ada di `build/web-auth-check/server/server.pid`.
- `flutter analyze --no-pub` untuk alat uji: lulus. **15 tes server** lulus,
  termasuk enam pemeriksaan relay dengan respons tiruan. Pemeriksaan browser
  lulus untuk halaman, konfigurasi publik, bootstrap Clerk, form login, tidak ada
  error halaman, tidak ada browser storage, dan reset hasil saat halaman dimuat ulang.
- Pemeriksaan browser kini menunggu input login terlihat dan mengembalikan exit
  code gagal bila ada status gagal; sebelumnya form kosong bisa lolos skrip.
- Login memakai relay loopback khusus diagnostik untuk transport native SDK
  Flutter yang terpasang. Supabase tetap diakses langsung dari browser. Hasil
  alat ini tidak membuktikan login Web aplikasi utama tanpa relay sudah berfungsi.
- `.env` tetap identik menurut SHA-256 dan **DEMO_MODE=true** dipertahankan.
  Tidak ada migrasi atau deployment ulang. Pemulihan server lokal tidak mengubah
  konfigurasi hosted; pengaturan origin kemudian ditambahkan setelah login lulus.

**Titik lanjut:** login, **Periksa sesi**, **Uji sinkronisasi profil**, **Uji refresh**,
dan **Logout dan periksa** sudah lulus. Snapshot gabungan ada di
`build/web-auth-check/server/auth-suite-verification.json`; bukti logout ada di
`logout-verification.json`. Logout memeriksa sesi lokal kosong dan penolakan baca
Supabase tanpa autentikasi; pencabutan sesi server belum diperiksa terpisah.
Endpoint `/status` hanya memuat status pemeriksaan, tanpa token, kredensial, atau
data profil. Muat ulang dan logout mereset hasil, sehingga gunakan snapshot untuk
riwayat pemeriksaan. Upload foto, AI, dan catatan scan sudah lulus setelah perbaikan
model. QR dua akun kemudian lulus dengan akun nyata pada 10:49 WIB, seperti
ringkasan terbaru di atas. Retry hosted dengan simulasi respons hilang kemudian
lulus pada sekitar 15:11 WIB. Pengujian jaringan fisik dan perangkat masih
menunggu; demo mode tetap dipertahankan.

### Hasil akun nyata dan origin Web

- Origin, issuer, role, masa berlaku, dan kecocokan user/sesi: **lulus**.
- Pembacaan Supabase terproteksi memakai token Clerk: **lulus**.
- Sinkronisasi dan baca kembali profil sendiri pada login baru: **lulus**.
  Snapshot status saja ada di `build/web-auth-check/server/profile-verification.json`.
- Refresh setelah token awal kedaluwarsa dan penerimaan token baru oleh Supabase:
  **lulus**. Snapshot: `build/web-auth-check/server/refresh-verification.json`.
- Logout lokal dan penolakan akses Supabase anonim: **lulus**. Snapshot:
  `build/web-auth-check/server/logout-verification.json`.
- `azp` tidak ada pada token jalur native yang dipakai relay diagnostik. Hasil ini
  tidak membuktikan penerbitan token Web langsung atau login aplikasi utama tanpa relay.
- Snapshot tanpa data pribadi: `build/web-auth-check/server/auth-verification.json`.
- Empat pemeriksaan CORS: **lulus**, hasil di
  `build/web-auth-check/server/origin-verification.json`.
- `node scripts/verify_supabase_live.mjs`: **18 pemeriksaan lulus** setelah perubahan
  origin; tanpa lookup Gemini atau generasi AI pada pemeriksaan kali ini.

### Persiapan uji foto dan AI — 17 November 2026

Kelanjutan sesi menemukan implementasi uji foto yang belum selesai divalidasi di
`build/web-auth-check/`. Alat ini menggunakan layanan kompresi, Storage, dan Gemini
dari aplikasi utama. Tombol **Pilih foto uji** hanya memilih berkas lokal; tombol
**Jalankan uji foto dan AI** memeriksa sesi/profil, mengompres JPEG, mengunggah ke
folder akun sendiri, membandingkan unduhan, mengulang upload dengan ID objek yang
sama, memanggil AI sekali, lalu memeriksa catatan kategori scan.

- **16 tes server/relay lulus**; laporan hanya menerima nama/status pemeriksaan.
- **9 tes alur foto lulus dengan backend tiruan**, termasuk kegagalan izin Storage,
  unduhan berbeda, AI gagal/fallback, kategori tidak valid, catatan tidak tersimpan,
  pergantian sesi, konfigurasi demo, dan foto tanpa deteksi sampah.
- Respons HTTP tiruan kini menyertakan request asal sesuai kontrak PostgREST SDK;
  kegagalan tes sebelumnya tidak membuktikan kegagalan backend hosted.
- Analisis Flutter alat uji: **No issues found**.
- Build Web release: **lulus**. Aset `.env` tidak disertakan. Tujuh pemeriksaan
  browser lulus: dokumen, konfigurasi publik, bootstrap Clerk, form login terlihat,
  tanpa error halaman, tanpa browser storage, dan reset hasil saat reload.
- Server lokal kembali aktif di **http://127.0.0.1:5173**. PID proses saat ini
  dicatat di `build/web-auth-check/server/server.pid`. Hash `.env` tetap identik
  dengan awal kelanjutan dan `DEMO_MODE=true`.
- Bukti tersebut belum membuktikan upload atau generasi AI dengan akun nyata.
  Tahap berikutnya memerlukan login interaktif dan foto sampah uji di halaman lokal.
  Foto yang dijalankan akan disimpan pada bucket publik dan dikirim ke penyedia AI.

Antrean offline/retry jaringan terputus dan QR antar dua akun tetap merupakan
pemeriksaan terpisah; retry satu objek pada alat ini tidak membuktikan keduanya.

### Uji foto nyata dan perbaikan AI — 17 November 2026

- **Lulus dengan akun nyata:** sesi/profil, kompresi JPEG, upload ke folder sendiri,
  unduh dengan byte identik, serta retry upload memakai objek yang sama.
- Scan awal mendapat **HTTP 502**. Log Edge mencatat POST pada
  `2026-11-16T22:15:00.782Z`; preflight sebelumnya 204. Snapshot tanpa data pribadi:
  `build/web-auth-check/server/photo-verification.json`.
- Probe teks sintetis menemukan metadata `gemini-2.5-flash` masih 200, tetapi
  `generateContent` mendapat **404 NOT_FOUND**. Detail status tersimpan pada
  `build/web-auth-check/server/provider-verification.json`; foto pengguna tidak
  dipakai pada probe ini.
- Pengganti **gemini-3.5-flash-lite** mendapat **200**, `STOP`, dan JSON valid,
  termasuk saat memakai pembangun request aplikasi yang telah diperbaiki.
  Snapshot: `build/web-auth-check/server/provider-gemini-3.5-flash-lite-verification.json`.
- Default model server diperbarui, parameter sampling/candidate lama dihapus,
  dan timeout provider dinaikkan dari 8 menjadi 18 detik. Kontrak hasil, kuota,
  JWT Clerk, CORS, dan aturan penyimpanan tetap berlaku.
- `ai-waste-scan` **versi 3 ACTIVE**; kode hosted cocok dengan kode lokal teruji.
  Tidak ada override `GEMINI_MODEL` pada secret server. Tes Edge lokal dan
  **18 pemeriksaan HTTP hosted lulus** setelah deployment.
- Security/performance advisor tidak memiliki WARN/ERROR; health advisor kosong.
  INFO RLS privat dan indeks belum digunakan sesuai catatan sebelumnya.
- Pemilik menjalankan ulang **Jalankan uji foto dan AI** pada tab yang sama.
  **Semua tahap lulus**, termasuk `aiTransport`, `aiScan`, dan `scanRecord`.
  Edge versi 3 mencatat **HTTP 200 / 13240 ms** pada
  `2026-11-16T22:28:46.098Z` (05:28:46 WIB); preflight 204.
- Bukti hasil lengkap tanpa foto, token, atau data profil disimpan terpisah di
  `build/web-auth-check/server/photo-ai-verification.json`; snapshot kegagalan awal
  tetap dipertahankan. Status deployment diperbarui pada `ai-deployment-verification.json`.
- Pemilik sempat melaporkan loading; saat pemeriksaan agen semua hasil sudah lulus.
  Konfirmasi tampilan selesai masih ditunggu, sehingga status server belum dianggap
  bukti bahwa indikator loading di layar telah berhenti.

`DEMO_MODE=true` dan isi `.env` tetap sama. Hasil ini membuktikan alur teknis foto
melalui alat uji, bukan akurasi klasifikasi yang ditinjau independen atau kelulusan
QR dua akun, pemulihan jaringan terputus, dan perangkat fisik.
