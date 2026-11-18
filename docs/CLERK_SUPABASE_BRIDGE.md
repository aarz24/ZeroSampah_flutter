# Clerk → Supabase (TASK-02)

Clerk tetap menangani login. Supabase menggunakan JWT sesi Clerk melalui
callback `accessToken`, bukan sesi login Supabase yang terpisah. Key server
Clerk maupun Supabase tidak diperlukan dalam aplikasi Flutter.

## Konfigurasi backend

1. Aktifkan integrasi Supabase untuk aplikasi Clerk yang sudah digunakan melalui
   [Connect with Supabase](https://dashboard.clerk.com/setup/supabase).
2. Di dashboard Supabase, tambahkan Clerk pada **Authentication → Third-Party
   Auth**, menggunakan domain aplikasi Clerk tersebut.
3. Pastikan JWT sesi Clerk memiliki klaim database `role: authenticated`. Ini
   berbeda dari peran aplikasi `warga`, `operator`, atau `admin`.
   Migrasi juga menggunakan klaim `app_role` yang berasal dari metadata publik
   Clerk, dengan default `warga`, agar client tidak dapat menaikkan hak akses.
4. Isi `SUPABASE_URL` dan `SUPABASE_ANON_KEY` (key publik) di `.env`, lalu set
   `DEMO_MODE=false`. Tanpa konfigurasi lengkap, provider client mengembalikan
   `null` sehingga service dapat menggunakan data lokal. `DEMO_MODE=true`
   menonaktifkan client meskipun key tersedia.

Panduan resmi: [Clerk third-party auth](https://supabase.com/docs/guides/auth/third-party/clerk).
Integrasi ini memakai token sesi biasa; tidak membutuhkan template JWT Supabase
lama atau pemanggilan `supabase.auth.setSession()`.

## Kontrak profil untuk TASK-06

Identitas `user_id` yang disebut di TASK-02 dipetakan ke `profiles.id` (text,
Clerk user ID), mengikuti primary key dan foreign key yang direncanakan TASK-06.
Payload sinkronisasi memakai `id`, `full_name`, `email`, `avatar_url`, dan `role`.
TASK-06 perlu menyertakan kolom nullable `email` selain kolom profil yang sudah
tercantum dalam playbook.

Role aplikasi berasal dari metadata publik Clerk, dengan default `warga`.
Database tetap harus memvalidasi role: payload dari aplikasi bukan pemberian
hak akses. Saat membuat migrasi, aktifkan RLS, cocokkan `profiles.id` dengan
`auth.jwt()->>'sub'`, dan batasi perubahan role berdasarkan klaim JWT yang
diverifikasi server. Jangan memakai `auth.uid()` untuk Clerk ID berbentuk text.

Tabel dan kebijakan database disiapkan di TASK-06 dan seterusnya. Sinkronisasi profil
bisa berhasil setelah migrasi diterapkan dan integrasi dashboard tersedia; kegagalan
sinkronisasi tidak menghalangi aplikasi dibuka. Verifikasi lokal menggunakan
data uji, tanpa mengakses akun Clerk atau Supabase produksi.
