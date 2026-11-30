# ZeroSampah

**Pilah dari rumah, dampaknya terukur.** Aplikasi untuk SEVENT X, kategori Mobile,
subtema **SDG 12: Responsible Consumption & Production**, Telkom University Purwokerto.

ZeroSampah menghubungkan edukasi pemilahan, setoran QR, penimbangan operator, dan
dampak komunitas. Konsep ini melengkapi layanan persampahan seperti Salinmas Banyumas
melalui edukasi dan pencatatan partisipasi. Prototipe belum terintegrasi dengan Salinmas
dan tidak mengklaim kerja sama resmi.

| Target SDG | Implementasi | Batas pengukuran |
|---|---|---|
| 12.3: sampah makanan | Tantangan 2 kg sisa makanan dan panduan pengolahan organik | Berat terpilah bukan bukti berkurangnya pembelian atau makanan terbuang |
| 12.5: pencegahan, guna ulang, daur ulang | Pilah AI/manual, panduan reduce/reuse, drop-point, QR | Berat akhir berasal dari timbangan operator |
| 12.8: kesadaran masyarakat | Edukasi Indonesia, EcoBot, TTS, kegiatan, peringkat komunitas | Hasil AI perlu diperiksa pengguna |

## Alur utama

1. Warga memfoto sampah atau memilih kategori manual; aplikasi menampilkan panduan dan estimasi.
2. Warga memilih drop-point yang menerima kategori tersebut dan membuat tiket QR 24 jam.
3. Operator tujuan memindai QR, menimbang, lalu memverifikasi satu kali.
4. Database menghitung harga, poin, dan estimasi CO2e; dashboard warga/komunitas diperbarui.
5. Penukaran hadiah memotong ledger secara atomik. Voucher MVP merupakan **simulasi**, tanpa uang atau afiliasi mitra nyata.

Fitur tambahan: tombol **Bantuan** di bar atas dengan panduan cepat empat tahap serta tur fitur interaktif lintas tab (5 langkah Warga dan 3 langkah Operator), laporan/pembersihan sebelum-sesudah dengan pemeriksaan GPS dan waktu, papan agenda kegiatan komunitas, tantangan mingguan, antrean offline, serta reset demo juri.

## Arsitektur

```mermaid
flowchart LR
  UI[Flutter: warga dan operator] --> RP[Riverpod v3]
  UI --> Clerk[Clerk Auth]
  Clerk -->|JWT sesi| DB[Supabase Postgres + RLS + RPC]
  RP --> DB
  RP --> Storage[Supabase Storage: JPEG]
  RP --> Edge[Edge Functions: JWT + kuota]
  Edge --> Gemini[Gemini Vision]
  Edge --> DB
  RP --> Local[Data demo / antrean per akun]
```

- Flutter/Dart; Notifier, AsyncNotifier, dan FutureProvider Riverpod v3.
- Clerk Flutter `0.0.16-beta`; ID Clerk dan token sesi diperbarui saat request.
- Supabase Postgres, RLS, Realtime, Storage, dan Edge Functions TypeScript.
- Gemini melalui proxy server pada release; harga/poin tidak ditentukan model AI.
- flutter_map, Mapbox opsional/OpenStreetMap, mobile_scanner, dan qr_flutter.
- Foto dikompresi di isolate menjadi JPEG maksimal 1024 px dan **300 KiB**; EXIF dihapus.

Skema memakai Clerk ID bertipe text. Klaim database adalah `role=authenticated`;
operator memakai klaim bertanda tangan `app_role` serta penugasan drop-point.
Client tidak dapat menerbitkan poin, memvalidasi laporan, atau mengubah harga lokasi lain.

## Menjalankan aplikasi

Gunakan Flutter stable yang memenuhi versi Dart di pubspec.yaml, dan pertahankan
pubspec.lock agar lingkungan juri memakai dependensi yang sama.

```powershell
flutter pub get
Copy-Item .env.example .env
flutter run
```

Jalankan Copy-Item hanya jika .env belum ada agar konfigurasi lokal tidak tertimpa.
Untuk demo offline cukup `DEMO_MODE=true`, lalu pilih **Coba demo tanpa internet**.
Jalur ini dapat dibuka tanpa akun, token, atau permintaan jaringan Clerk.

| Variabel client | Kegunaan |
|---|---|
| CLERK_PUBLISHABLE_KEY | Masuk dengan Clerk |
| SUPABASE_URL, SUPABASE_ANON_KEY | Backend live; keduanya harus terisi |
| DEMO_MODE | true untuk simulasi; default aktif jika URL Supabase kosong |
| MAPBOX_ACCESS_TOKEN | Opsional; tanpa token peta memakai OSM |
| GEMINI_API_KEY | Khusus debug lokal; kosongkan untuk release |

Nilai nonkosong dari .env didahulukan, lalu --dart-define. Keduanya dapat dibaca dari
aplikasi terkompilasi: **jangan masukkan secret server**. .env tidak dilacak Git.
Kunci server yang pernah terbuka harus dirotasi melalui dashboard pemilik akun.

Untuk live, ikuti [panduan Supabase](supabase/README_SUPABASE_SETUP.md),
[JWT bridge Clerk](docs/CLERK_SUPABASE_BRIDGE.md), dan
[Edge Functions](docs/AI_EDGE_SETUP.md). Terapkan seluruh migrasi secara berurutan,
siapkan bucket, konfigurasi integrasi Clerk, lalu deploy kedua fungsi.
Project cloud `mpgbrhysvhywinddczet` sudah menerima 12 migrasi, bucket dan kedua
Edge Functions pada 16 November 2026. Login Clerk nyata dan akses baca Supabase
lulus melalui alat uji pada 17 November; origin Web lokal sudah dikonfigurasi.
Sinkronisasi profil, refresh token, logout lokal, upload/retry foto, scan AI nyata,
dan pencatatan kategori juga lulus. QR dua akun, penolakan replay, kredit poin
tunggal, serta Realtime warga sudah lulus melalui alat uji. Retry hosted dengan
simulasi respons hilang dan pemulihan antrean juga lulus dengan akun nyata, tanpa
tiket atau poin ganda. Pada 18–19 November, seluruh verifikasi perangkat dan cloud tambahan lulus:
draf setoran saat Wi-Fi/data seluler HP mati, pemulihan pasca cold start, dan
sinkronisasi otomatis lulus pada APK uji 4004; tile peta Purwokerto, alur Peta →
Form QR, akurasi GPS (`hAcc = 9,94 m`), dan cold start ke UI Flutter interaktif
(median **1,668–2,406 detik**, di bawah target 3 detik) lulus pada APK uji 4009;
serta konsistensi setoran PET 2,40 kg (`Rp7.200` / `48 poin`) sampai penukaran
hadiah bersamaan (tepat 1 voucher & 1 debit `-30 poin`, retry Edge Function
`redeem-reward` idempoten) lulus dengan akun uji warga nyata pada 19 November.
Pengambilan lokasi perangkat lulus; uji dengar manual TalkBack masih bersifat opsional. Lihat
[status deployment](docs/SUPABASE_DEPLOYMENT_STATUS.md) dan
[status implementasi](docs/IMPLEMENTATION_PROGRESS.md) untuk rincian dan batas pemeriksaan.

## Demo juri tiga menit

| Waktu | Langkah | Hasil yang dapat diperiksa |
|---|---|---|
| 0:00-0:25 | Demo offline > Profil > Reset ke Skenario Demo Juri | Rina: 185 poin, satu tiket PET 2,4 kg, komunitas peringkat 3 |
| 0:25-0:55 | Pilah AI > Coba contoh demo; tunjukkan koreksi dan suara | Panduan Indonesia, label estimasi, input manual |
| 0:55-1:45 | Buka tiket siap setor; simulasikan verifikasi atau ganti peran operator dan pilih tiket tertunda | PET 2,4 kg x Rp3.000 = Rp7.200; +48 poin; QR tidak bisa dipakai ulang |
| 1:45-2:15 | Kembali ke Beranda/Peringkat | 233 poin, Juara ZeroWaste, komunitas naik dari 3 ke 2 |
| 2:15-2:40 | Hadiah > tukar voucher simulasi 100 poin | Saldo 133 poin, kode unik, riwayat debit |
| 2:40-3:00 | Tunjukkan aksesibilitas, peta, dan banner demo | Kontras tinggi, ukuran teks, daftar lokasi saat peta gagal |

Sepuluh drop-point dan delapan komunitas berisi **data simulasi**. Lokasi, jam,
harga, dan kapasitas perlu dikonfirmasi dengan pengelola. QR demo antarperangkat
tidak memiliki perlindungan replay global; gunakan live untuk dua akun dengan
verifikasi server. Reset mempertahankan aksesibilitas dan antrean akun live.

## Aksesibilitas, platform, dan offline

- Tooltip/label aksi ikon, target sentuh 48 dp, layout mengalir, kontras tinggi,
  dan TTS id-ID. Widget test mencakup layar utama 320 dp pada teks 200%.
- Pilihan kontras, ukuran teks minimum, dan bantuan suara otomatis disimpan
  di perangkat. Pilihan 200% tersedia langsung di halaman Aksesibilitas.
  Pada demo Web di Chrome selebar 360 piksel, teks tetap 200% setelah muat ulang.
  Halaman masuk demo, Beranda dan Aksesibilitas dapat dibuka dari server lokal
  saat akses internet diblokir.
- UI aplikasi dan lokalisasi Clerk memakai Bahasa Indonesia. Dialog sistem mengikuti
  perangkat. QR latihan, hasil foto AI, suara Indonesia, dan pengambilan lokasi
  sudah diperiksa pada Android; TalkBack masih menunggu uji manual.
- Foto memakai bytes untuk Android/iOS/Web. Izin iOS disertakan; build/signing iOS
  memerlukan macOS/Xcode dan belum diverifikasi di lingkungan Windows.
- Kegagalan jaringan live menyimpan draf setoran/laporan beserta foto terkompresi
  per akun. Retry saat aplikasi dibuka kembali, setiap 30 detik ketika aktif,
  atau melalui tombol **Sinkronkan**.
- QR live tersedia setelah server menerima draf. Penolakan izin/validasi tidak
  dianggap sukses offline. Antrean yang ditolak tetap terlihat untuk diperiksa.
- Batas antrean 20 aksi/8 MiB. Menghapus data aplikasi menghapus antrean lokal;
  penyimpanan ini bukan cadangan cloud atau penyimpanan terenkripsi khusus.

## Verifikasi dan APK

```powershell
flutter analyze
flutter test
npm install --prefix build/sql-check @electric-sql/pglite
node scripts/verify_supabase.mjs
node --experimental-strip-types scripts/verify_ai_edge.mjs
```

SQL diuji memakai PostgreSQL WASM terisolasi; Edge memakai JWT RSA dan respons
jaringan tiruan. Keduanya tidak menghubungi produksi. Hasil serta batas pengujian
terbaru ada di [status implementasi](docs/IMPLEMENTATION_PROGRESS.md).

Untuk mengulang uji Web dengan Chrome, pasang paket Python `playwright` dan
`Pillow`. Gunakan `.env` berisi konfigurasi demo publik untuk build ini.

```powershell
flutter build web --release
python scripts/verify_web_demo.py build/web
```

```powershell
powershell -File scripts/build_optimized_apk.ps1
```

Skrip hanya membundel konfigurasi publik, lalu memulihkan .env lokal. APK dipisah
per ABI, kode diobfuscate, resource dipangkas, dan simbol ada di build/debug-info.
Pada 18 November 2026, ukuran APK demo terverifikasi sebesar **14,45 MB**
untuk ARMv7, **15,03 MB** untuk ARM64 dan **15,55 MB** untuk x86_64.
Seluruhnya memenuhi target 25 MB per ABI. Pada checkpoint final **30 November 2026**
(setelah penyempurnaan logo/ikon aplikasi adaptif, buku tabungan Beranda, meja
timbang & rekap Mode Operator, ilustrasi lokal, peta vektor Purwokerto offline,
papan agenda **Kegiatan**, navigasi bawah adaptif, serta tombol **Bantuan** dengan
tur fitur interaktif), seluruh **186 tes Flutter** lulus (`0` isu analyzer), build
rilis per-ABI ARM64 berukuran **21,7 MB** (tetap di bawah target 25 MB), dan build
rilis **Universal** (`arm64-v8a`, `armeabi-v7a`, `x86_64`) untuk distribusi juri
berukuran **41,74 MB** tanpa menyertakan `GEMINI_API_KEY` di aset APK.

Ketiga APK demo sudah memuat perbaikan kamera ML Kit: aturan R8 mempertahankan
konstruktor yang dipanggil melalui reflection, dan pemeriksa APK memastikan
ketiga konstruktor tersedia di DEX. Rebuild terbaru juga memuat perbaikan startup
offline serta mempertahankan `.env` asli setelah build. APK uji live terpisah sudah terpasang di HP,
dan pembacaan QR latihan, hasil foto AI, serta suara Indonesia telah dikonfirmasi.
Halaman pengaturan aksesibilitas juga diperiksa pada kontras tinggi/teks 160%.
Uji draf offline/restart/sinkronisasi serta pengambilan lokasi perangkat juga
sudah lulus pada APK uji 4004. Ketiga APK demo juga memuat perbaikan penyimpanan
preferensi aksesibilitas yang diuji pada APK 4005. Pada APK uji 4008, Pilah AI
dan Setor QR menampilkan tarif dan pembulatan yang sama untuk PET 0,335 kg.
APK uji 4009 mengirim JPEG langsung ke layanan Pilah AI. Pada 19 November,
satu foto di LTE menghasilkan satu item AI dalam **5,663 detik** setelah foto
diterima, memenuhi target F1 di bawah 6 detik pada percobaan dengan fungsi
versi 5 ini. Pada uji QR operator, struk PET 2,40 kg terlihat dalam
**10,584 detik** sejak buka kamera, memenuhi target 30 detik untuk berat yang
sesuai estimasi. Warga menerima pembaruan otomatis dan tepat satu kredit 48 poin.
Rincian dan status TalkBack ada di
[catatan pengujian Android](docs/ANDROID_DEVICE_VALIDATION.md).

Hasil berada di build/app/outputs/flutter-apk. MVP masih memakai signing debug;
gunakan keystore tim sebelum distribusi resmi. Jangan build langsung dengan
.env yang berisi kunci Gemini lokal.

Library native dikompresi dalam APK dan diekstrak Android saat instalasi. Ukuran
unduhan lebih kecil, dengan konsekuensi ruang instalasi lebih besar. Mekanismenya
memakai [opsi pengemasan resmi Android](https://developer.android.com/reference/tools/gradle-api/9.1/com/android/build/api/dsl/JniLibsPackaging#useLegacyPackaging()).
Jalankan `python scripts/inspect_apk.py` untuk memeriksa ABI, konfigurasi publik,
ukuran byte/MB/MiB, dan hash SHA-256 tanpa mencetak nilai konfigurasi.

Estimasi CO2e memakai faktor EPA WARM yang dijelaskan di taksonomi dan layar
metodologi. Ini model estimasi, bukan pengukuran lokal atau kredit karbon.
Aliran tanpa faktor yang dapat dipertanggungjawabkan mendapat nilai nol.

Referensi produk: [PRD](docs/PRD_ZeroSampah_SEVENT_X.md) dan
[playbook TASKS_ASTRA_MAX](docs/TASKS_ASTRA_MAX.md).
