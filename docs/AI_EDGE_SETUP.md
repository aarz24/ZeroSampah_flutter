# Proxy AI dan penukaran hadiah

Kedua fungsi sudah dideploy ke project `mpgbrhysvhywinddczet` pada 16 November
2026. Secret issuer Clerk dan Gemini sudah disetel; request tanpa sesi ditolak.
Sesi Clerk nyata diterima oleh Supabase melalui alat uji pada 17 November 2026.
Origin `http://127.0.0.1:5173` sudah diizinkan pada kedua fungsi dan origin lain
tetap ditolak. Upload, unduh, dan retry satu objek foto sudah lulus dengan akun
nyata. Perbaikan model AI sudah dideploy pada 17 November; uji foto ulang lulus,
termasuk parsing hasil dan pencatatan kategori scan. Lihat
[status deployment](SUPABASE_DEPLOYMENT_STATUS.md). Flutter release hanya
memanggil `ai-waste-scan` lewat Supabase dengan token Clerk dari accessToken callback.
Kunci Gemini lokal hanya dipakai pada debug saat backend tidak dikonfigurasi.
Kegagalan AI menawarkan kategori manual; hasil deteksi tidak direkayasa.

Versi 4 `ai-waste-scan` memperkenalkan unggahan JPEG langsung pada 18 November.
Versi 5, aktif sejak 17:11 WIB, meminta satu instruksi pilah singkat per benda.
Pada respons scan yang berhasil, log `scan_sort_timing` mencatat
`item_count`, `before_gemini_ms`, `gemini_ms` dan `after_gemini_ms`.
Durasi Gemini mencakup persiapan permintaan, perjalanan jaringan, penerimaan
dan pembacaan respons penyedia. APK uji 4009 mengunggah JPEG langsung.
Verifikasi sesi Clerk, kuota,
klasifikasi dan pencatatan kategori memakai alur server yang sama untuk kedua
format unggahan.

## Konfigurasi server

1. Terapkan seluruh migrasi berurutan, termasuk `20261116000005_ai_rate_limit.sql`.
2. Hubungkan Clerk sebagai third-party auth di Supabase (lihat README setup).
   Token perlu `role: authenticated`; operator memakai claim `app_role` terpisah.
3. Isi secret Edge Functions melalui dashboard Supabase:
   - `CLERK_JWT_ISSUER`: origin Clerk Frontend API yang dipercaya, HTTPS.
   - `CLERK_AUTHORIZED_PARTIES`: daftar origin aplikasi Web untuk claim `azp`, pisahkan koma.
   - `AI_ALLOWED_ORIGINS`: origin Web yang boleh mengakses CORS, pisahkan koma.
   - `GEMINI_API_KEY`: hanya di server.
   - `GEMINI_MODEL`: model Gemini yang tersedia pada akun (default `gemini-3.5-flash-lite`).
   - `CLERK_JWT_AUDIENCE`: opsional jika audience diset pada token Clerk.
   `SUPABASE_URL`, `SUPABASE_ANON_KEY`, `SUPABASE_SERVICE_ROLE_KEY` disediakan runtime Supabase.
4. Deploy `ai-waste-scan` dan `redeem-reward`. `supabase/config.toml` mematikan
   pemeriksaan gateway JWT Supabase untuk kedua fungsi karena handler memverifikasi
   tanda tangan RS256, issuer, exp, nbf, sub, sid, role, status sesi dan azp Clerk sendiri.
   Jangan menghapus verifikasi dalam handler.
5. Set config client Supabase publik dan `DEMO_MODE=false`. Periksa signup/login,
   scan kamera, logout, token kedaluwarsa, serta QR dari dua akun pada perangkat fisik.

## Kontrak

Untuk Pilah AI, kirim `POST ai-waste-scan` dengan `Content-Type: image/jpeg`
dan isi berupa JPEG hasil kompresi, maksimal 307.200 byte (300 KiB). Server
mengenalinya sebagai `scan_sort` dan mengubahnya menjadi base64 saat meneruskan
foto ke Gemini. Ukuran pada header dan jumlah byte yang dibaca sama-sama dibatasi.

APK lama, EcoBot dan verifikasi cleanup dapat mengirim `application/json`
dengan bentuk `{mode,imageBase64?,afterImageBase64?,imageMimeType?,afterImageMimeType?,prompt?}`.
Mode yang didukung ialah `scan_sort`, `verify_cleanup`, dan `chat`. Untuk JSON,
server menerima JPEG/PNG/WebP dengan batas 2 MiB per request dan 750 KiB per foto.
Respons `{mode,result}`. Scan berisi `items` dengan `itemName`, `categoryId`,
`estimatedWeightKg`, `sortingInstruction`, lalu `confidence` dan `summaryTip`.
Nilai ekonomi selalu dihitung dari tabel aplikasi/server, bukan dari angka model.

Hasil scan yang valid menyimpan ID kategori pada `scan_records` melalui key server.
Foto dan teks bebas tidak disimpan pada tabel ini. Catatan tersebut menjadi sumber
progres tantangan; jika pencatatan gagal, fungsi mengembalikan error aman.

Kuota atomik Postgres: 10 request/menit dan 100/hari per Clerk user.
Hanya service_role dapat mengonsumsi kuota; kegagalan kuota tidak melewati pembatasan.
Status error 400/401/403/413/429/502/503 memakai pesan aman tanpa token atau secret.

Model default diperbarui ke Gemini 3.5 Flash-Lite setelah endpoint generasi
`gemini-2.5-flash` mengembalikan 404, meskipun endpoint metadata model masih 200.
Google membatasi akses model lama dan menunjuk 3.5 Flash-Lite sebagai pengganti
pada [jadwal deprecation](https://ai.google.dev/gemini-api/docs/deprecations).
Permintaan menghilangkan `temperature` dan `candidateCount` sesuai
[panduan migrasi](https://ai.google.dev/gemini-api/docs/whats-new-gemini-3.6#migrate-to-gemini-3-5-flash-lite).
Thinking memakai default minimal, output dibatasi 1800 token. Batas waktu provider
18 detik memberi ruang untuk JWT, kuota, dan penyimpanan dalam timeout client
30 detik. Tidak ada retry generasi otomatis.

POST `redeem-reward`: `{rewardId,idempotencyKey}`. Respons `{redemption}` dengan
`voucher_code`. Handler meneruskan JWT warga ke RPC atomik; harga dan userId dari
body tidak dipercaya. Flutter dapat memanggil RPC yang sama langsung karena RLS
serta pemeriksaan actor berada di database. Voucher MVP diberi prefix `ZS-SIM-`.

## Verifikasi lokal

- `node --experimental-strip-types scripts/verify_ai_edge.mjs` menguji JWT RSA nyata
  dengan network mock: valid/expired/forged/issuer/azp/role, CORS, ukuran, format foto,
  kuota dan respons AI rusak.
- `node scripts/verify_supabase.mjs` menguji migrasi di PostgreSQL WASM, termasuk
  batas kuota, hak service_role, transaksi setoran dan redemption.
- Tes lokal di atas tidak membuktikan akurasi model foto nyata atau beban cloud.
- `node scripts/verify_supabase_live.mjs --check-ai-provider` memeriksa Data API,
  penolakan request tanpa sesi, JWKS Clerk, dan ketersediaan model Gemini tanpa
  menjalankan generasi. Ringkasan tanpa secret ada di
  `build/cloud-setup/public-api-verification.json`.
- Lookup metadata tidak membuktikan model menerima generasi. Uji teks sintetis
  memakai pembangun request aplikasi dan model baru sudah mendapat HTTP 200/JSON
  valid. Uji foto nyata melalui sesi Clerk di alat Web lokal juga lulus pada
  17 November (HTTP 200, 13,24 detik); snapshot tanpa foto/token ada di
  `build/web-auth-check/server/photo-ai-verification.json`.

Referensi primer:
[Supabase Clerk](https://supabase.com/docs/guides/auth/third-party/clerk),
[Flutter invoke](https://supabase.com/docs/reference/dart/functions-invoke),
[Gemini generateContent](https://ai.google.dev/api/generate-content).
