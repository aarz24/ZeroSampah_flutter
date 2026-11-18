# Menyiapkan backend ZeroSampah

1. Buat project Supabase dan aktifkan integrasi Clerk sesuai
   [panduan JWT bridge](../docs/CLERK_SUPABASE_BRIDGE.md).
   Selain klaim database `role: authenticated`, tambahkan klaim sesi Clerk
   `app_role` dari `user.public_metadata.role`, dengan default `warga`.
2. Jalankan seluruh file SQL di `migrations/` menurut urutan nama melalui SQL Editor sebagai
   pemilik database. Pada CLI v3, gunakan
   `supabase db push --remote=mpgbrhysvhywinddczet --dry-run --skip-vault`
   untuk meninjau, lalu hapus `--dry-run` untuk menerapkan. Versi migrasi dicatat
   otomatis; jangan menjalankan ulang migrasi lama yang sudah tercatat.
   Seed memakai identitas dan transaksi simulasi yang terpisah.
3. Migrasi `waste_photos_storage` membuat bucket publik `waste-photos`,
   membatasi JPEG hingga 307200 byte (300 KiB), serta memberikan INSERT dan
   SELECT metadata hanya pada folder Clerk ID pemilik. Tidak ada kebijakan
   UPDATE/DELETE client. Foto dapat dibaca melalui URL publik, tetapi metadata
   seluruh bucket tidak dibuka. Hapus informasi pribadi dari foto laporan.
4. Isi `SUPABASE_URL` dan key publik pada `SUPABASE_ANON_KEY` di `.env`,
   lalu gunakan `DEMO_MODE=false`. Secret service-role dan secret Clerk
   tidak boleh ditempatkan di Flutter.
5. Setelah operator masuk sekali, pemilik database menambahkan Clerk ID
   operator pada `drop_points.operator_ids`. Role operator saja tidak memberi
   akses ke seluruh drop-point. Data lokasi/jam/harga seed adalah simulasi;
   konfirmasi dengan pengelola sebelum dipakai untuk transaksi nyata.

Profil memakai `profiles.id` text untuk Clerk ID, dan kolom nullable `email`.
RLS dan trigger menolak pemalsuan identitas/role. Poin berasal dari ledger
server, dan pengurangan reward memakai harga katalog server. QR berlaku
24 jam serta hanya dapat diverifikasi sekali oleh operator tujuan.

RPC: `create_deposit_for_user` (pemeriksaan akun antrean), `lookup_deposit_qr`,
`verify_deposit_qr`, `redeem_user_reward`, `join_event`, `review_report`,
`weekly_challenge_progress`, dan `claim_weekly_challenge`.
Lihat parameter pada migrasi. `client_request_id` dan
`p_idempotency_key` harus dipertahankan ketika mengulang request yang sama.

Pengujian lokal tanpa akun cloud:

```powershell
npm install --prefix build/sql-check @electric-sql/pglite
node scripts/verify_supabase.mjs
flutter analyze
flutter test
```

PGlite memvalidasi PostgreSQL/RLS/transaksi dalam memori; pengujian ini tidak
menggantikan verifikasi dashboard, Storage, Realtime, maupun beban konkuren
di project Supabase sebenarnya. Deployment project ini dan pemeriksaan cloud
dicatat pada [status deployment](../docs/SUPABASE_DEPLOYMENT_STATUS.md).

Migrasi `harden_api_privileges` menangani grant bawaan Supabase, memindahkan
implementasi RPC berhak istimewa ke `app_private`, dan menjaga signature RPC
publik melalui wrapper invoker. View publik juga memakai security invoker;
agregat komunitas/peserta dan peringkat samaran memiliki proyeksi terbatas di
schema privat. Tabel identitas dan ledger tetap mengikuti kebijakan per akun.

Tantangan menggunakan pekan Senin WIB. `scan_records` hanya dapat ditulis oleh
Edge Function dengan service-role setelah hasil model divalidasi; client hanya
dapat membaca catatan sendiri. Klaim bonus memeriksa seluruh aktivitas server,
mengunci profil, dan menulis ledger sekali per user/tantangan/pekan.
Laporan selalu masuk sebagai pending; hanya pengelola berklaim `app_role=admin`
dapat menyetujui laporan lewat `review_report` (10 poin laporan, 30 pembersihan).
