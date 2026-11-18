# Master Task Playbook — ZeroSampah v2 (SEVENT X · Mobile)

Dokumen ini berisi **36 task berurutan** (T01–T30 **P0 Wajib**, T31–T36 **P1 Penguat Skor Juri**) yang dirancang khusus untuk **coding agent yang bisa baca/edit repo langsung**.

> [!TIP]
> **Cara pakai paling cepat dengan 2 akun GPT lo:**
> 1. File ini sudah tersimpan juga di dalam repo: `docs/TASKS_ASTRA_MAX.md` (bersama `docs/PRD_ZeroSampah_SEVENT_X.md`).
> 2. Setiap mulai sesi baru di coding agent, **copas blok "MASTER CONTEXT"** di bawah ini sekali saja di pesan pertama.
> 3. Setelah itu, **copas blok `TASK-XX`** satu per satu (atau bagi **Track A: Backend/Data** di Akun 1 dan **Track B: UI/Fitur** di Akun 2 sesuai label `[TRACK]`).
> 4. Jangan lanjut ke task berikutnya sebelum perintah **`Verifikasi`** di task tersebut lulus.

---

## 0. MASTER CONTEXT (Copas di awal sesi baru)

```text
Kamu adalah Senior Flutter & Supabase Engineer yang mengerjakan repo ZeroSampahFlutter untuk lomba SEVENT X (Kategori Mobile, Sub-tema SDG 12: Responsible Consumption & Production).

Baca referensi utama di repo sebelum menulis kode:
- docs/PRD_ZeroSampah_SEVENT_X.md

Aturan Teknis Wajib di Repo Ini:
1. State Management: Gunakan flutter_riverpod v3 (`Notifier`, `AsyncNotifier`, `NotifierProvider`, `FutureProvider`). JANGAN gunakan `StateNotifier` atau `StateProvider` lama.
2. Auth: Aplikasi memakai `clerk_flutter: ^0.0.16-beta`. User ID diambil dari `ClerkAuth.of(context).user?.id`, dan JWT dari `await ClerkAuth.of(context).sessionToken()`.
3. Backend: Kita bermigrasi dari endpoint REST dummy ke **Supabase** (`supabase_flutter` + Postgres + Storage + Edge Functions) dengan fallback data sampel lokal (`kDemoMode`) agar aplikasi tidak pernah crash/blank saat demo offline.
4. Tema & UI: Gunakan `AppColors` dan `AppTheme` di `lib/core/theme/app_theme.dart`. Semua teks UI dalam Bahasa Indonesia.
5. Aksesibilitas & Responsivitas (Poin Juri Mobile):
   - Semua tombol ikon wajib punya `tooltip` atau `Semantics(label: ...)`.
   - Ukuran touch target minimal 48x48 dp.
   - Jangan gunakan tinggi kartu (`height`) yang kaku jika di dalamnya ada teks multi-baris agar tidak overflow pada `textScaleFactor` 200%.
6. Setiap selesai mengerjakan 1 task:
   - Jalankan `flutter analyze` dan pastikan 0 error / 0 warning baru.
   - Jalankan `flutter test` dan pastikan semua test hijau.
   - Ringkas file apa saja yang dibuat/diubah.
```

---

## Peta Paralelisasi (2 Akun GPT)

| Fase | Akun 1 (Track A — Backend, Data, Core) | Akun 2 (Track B — UI, AI, A11y, Polish) |
|---|---|---|
| **Fase 1 — Fondasi & Keamanan** | T01, T02, T03 | T04, T05 |
| **Fase 2 — Skema Supabase & Edge Functions** | T06, T07, T08, T09 | T10 (Seed Data Purwokerto), T11 (Kompresi Foto) |
| **Fase 3 — AI Scan & Pilah (F1)** | T12 (Edge Function Gemini Proxy) | T13, T14, T15 |
| **Fase 4 — Setor Sampah via QR & Mode Operator (F2 & F3)** | T16, T18 | T17, T19, T20 |
| **Fase 5 — Dashboard Dampak, Peta Drop-Point, Ledger Rewards (F4, F5, F6)** | T21, T23, T25 | T22, T24, T26 |
| **Fase 6 — Aksesibilitas, Optimasi APK & Testing (Poin Juri Mobile)** | T29, T30 | T27, T28 |
| **Fase 7 — P1 Penguat Menang (Opsional jika P0 beres)** | T31, T33, T35 | T32, T34, T36 |

---

## FASE 1 — Fondasi, Keamanan & Arsitektur Navigasi

### TASK-01 · `[TRACK A]` Sanitasi `.env`, Hapus Secret dari APK, dan Buat `EnvConfig`
```text
Kerjakan TASK-01 dari docs/TASKS_ASTRA_MAX.md:

KONTEKS:
Saat ini `.env` masuk ke git dan dibundel di `pubspec.yaml` (`assets: - .env`), serta berisi `CLERK_SECRET_KEY` dan `GEMINI_API_KEY`. Ini celah keamanan fatal karena siapa pun yang decompile APK bisa mencuri secret key.

TUGAS:
1. Buat file `.env.example` di root repo yang hanya berisi kunci publik client:
   - `CLERK_PUBLISHABLE_KEY=`
   - `SUPABASE_URL=`
   - `SUPABASE_ANON_KEY=`
   - `MAPBOX_ACCESS_TOKEN=`
   - `DEMO_MODE=true`
   - `GEMINI_API_KEY=` (beri komentar: hanya untuk dev lokal jika Edge Function belum aktif; kosongkan saat build release).
2. Bersihkan `.env` lokal agar `CLERK_SECRET_KEY` dihapus sepenuhnya dari file `.env`.
3. Pastikan `.env` ada di `.gitignore` dan jalankan `git rm --cached .env` (jangan hapus file lokalnya).
4. Buat `lib/core/config/env_config.dart` yang membungkus pembacaan `dotenv.env` + fallback `String.fromEnvironment(...)` (`--dart-define`) untuk:
   - `clerkPublishableKey`
   - `supabaseUrl`
   - `supabaseAnonKey`
   - `mapboxAccessToken`
   - `geminiApiKey`
   - `isDemoMode` (default `true` jika `SUPABASE_URL` kosong)
5. Update `lib/main.dart` agar memakai `EnvConfig` dan memperbarui layar `_SetupNeededApp` dengan petunjuk variabel baru.

FILE TARGET:
- `.env.example` (baru)
- `.gitignore` (ubah)
- `lib/core/config/env_config.dart` (baru)
- `lib/main.dart` (ubah)

ACCEPTANCE CRITERIA:
- `CLERK_SECRET_KEY` tidak ada lagi di file mana pun di repo.
- `git status` menunjukkan `.env` tidak lagi tracked oleh git.
- `flutter analyze` 0 error.
```
- **Verifikasi manual lo:** Buka dashboard Clerk & Gemini, rotate/regenerate key lama setelah task ini beres.

---

### TASK-02 · `[TRACK A]` Integrasi `supabase_flutter` & Clerk JWT Bridge
```text
Kerjakan TASK-02 dari docs/TASKS_ASTRA_MAX.md:

KONTEKS:
Kita menggunakan Clerk untuk autentikasi UI (`clerk_flutter`) dan Supabase sebagai backend (Postgres, Storage, Edge Functions). Kita perlu menginisialisasi Supabase dan menyuntikkan JWT Clerk atau header user ke client Supabase/HTTP, serta menyediakan mode fallback lokal (`EnvConfig.isDemoMode`) jika Supabase belum dikonfigurasi.

TUGAS:
1. Tambahkan `supabase_flutter` ke `pubspec.yaml` (dan hapus dependency `google_maps_flutter` yang tidak terpakai di `lib/` untuk menghemat ukuran APK). Jalankan `flutter pub get`.
2. Buat `lib/core/supabase/supabase_client_provider.dart`:
   - Inisialisasi `Supabase.initialize(...)` di `main.dart` hanya jika `EnvConfig.supabaseUrl` dan `EnvConfig.supabaseAnonKey` tidak kosong.
   - Buat provider `supabaseClientProvider` (`SupabaseClient?`) yang mengembalikan `null` bila `EnvConfig.isDemoMode` aktif.
   - Buat helper `ClerkSupabaseAuthHelper` yang mengambil `ClerkAuthState.sessionToken()` dan sinkronisasi profil user Clerk (`user_id`, `full_name`, `email`, `avatar_url`, `role`) ke tabel `profiles` di Supabase.
3. Matikan `LogInterceptor(requestBody: true, responseBody: true)` di `lib/core/api/api_client.dart` saat `kReleaseMode` (`!kDebugMode`) agar tidak membocorkan token/base64 foto ke log produksi.

FILE TARGET:
- `pubspec.yaml`
- `lib/main.dart`
- `lib/core/supabase/supabase_client_provider.dart` (baru)
- `lib/core/api/api_client.dart`

ACCEPTANCE CRITERIA:
- Aplikasi tetap bisa jalan meskipun `SUPABASE_URL` kosong (otomatis masuk Demo Mode tanpa crash).
- `google_maps_flutter` sudah dihapus dari `pubspec.yaml`.
- `flutter analyze` lulus tanpa error.
```

---

### TASK-03 · `[TRACK A]` Role Management (`warga` vs `operator`) & Profil User
```text
Kerjakan TASK-03 dari docs/TASKS_ASTRA_MAX.md:

KONTEKS:
ZeroSampah v2 memiliki 2 peran utama di dalam 1 aplikasi mobile:
1. `warga` (default): scan sampah, buat tiket setor QR, lihat dampak, tukar poin.
2. `operator` (pengelola Bank Sampah / KSM): scan QR warga, input timbangan (kg), kelola harga drop-point.
Untuk kemudahan demo lomba, user juga harus bisa switch ke "Mode Operator (Demo)" langsung dari menu Profil dengan 1 tap.

TUGAS:
1. Buat model dan state di `lib/core/auth/user_role_provider.dart`:
   - Enum `AppUserRole { warga, operatorDropPoint }`
   - Model `UserProfile` (`id`, `name`, `email`, `role`, `communityId`, `communityName`, `managedDropPointId`, `managedDropPointName`)
   - `userRoleProvider` (`NotifierProvider<UserRoleNotifier, AppUserRole>`) yang membaca `publicMetadata['role']` dari Clerk user jika ada, dan memiliki method `toggleDemoOperatorMode()` agar saat presentasi ke juri bisa pindah Warga <-> Operator dalam 1 klik.
2. Buat widget badge/banner kecil `DemoRoleSwitcherCard` di `lib/features/home/widgets/demo_role_switcher_card.dart` dan pasang di `_ProfileMenu` pada `lib/features/home/home_screen.dart` zodat user bisa berganti mode Warga / Operator Bank Sampah kapan saja.

FILE TARGET:
- `lib/core/auth/user_role_provider.dart` (baru)
- `lib/features/home/widgets/demo_role_switcher_card.dart` (baru)
- `lib/features/home/home_screen.dart` (ubah)

ACCEPTANCE CRITERIA:
- Dari menu Profil di pojok kanan atas Beranda, user bisa switch antara "Mode Warga" dan "Mode Operator Bank Sampah".
- State role reaktif di seluruh aplikasi.
- `flutter analyze` 0 error.
```

---

### TASK-04 · `[TRACK B]` Restrukturisasi Bottom Navigation (7 Tab → 5 Tab Ergonomis & Aksesibel)
```text
Kerjakan TASK-04 dari docs/TASKS_ASTRA_MAX.md:

KONTEKS:
Di `lib/features/home/home_screen.dart`, `NavigationBar` saat ini punya 7 tab (`Beranda`, `AI Chat`, `Lapor`, `Event`, `Peta`, `Peringkat`, `Hadiah`). Di layar HP 360dp dan pada `textScaleFactor` 200%, 7 tab melanggar pedoman Material 3 (maksimal 5 tab) dan membuat label terpotong. Selain itu, alur utama SDG 12 kita adalah **Pilah -> Setor QR -> Dampak**.

TUGAS:
1. Ubah `NavigationBar` di `HomeScreen` menjadi tepat **5 tab** untuk Mode Warga:
   - Tab 0: **Beranda** (`Icons.home_outlined` / `Icons.home`) — Dashboard Dampak, akses cepat ke Lapor Sampah Liar & Event Komunitas.
   - Tab 1: **Pilah AI** (`Icons.document_scanner_outlined` / `Icons.document_scanner`) — AI Scan & Pilah + EcoBot.
   - Tab 2: **Setor QR** (`Icons.qr_code_2_outlined` / `Icons.qr_code_2`) — Buat tiket setor & riwayat setoran (buat placeholder screen `DepositHubScreen` dulu di `lib/features/deposit/deposit_hub_screen.dart`).
   - Tab 3: **Peta** (`Icons.map_outlined` / `Icons.map`) — Peta Drop-Point Bank Sampah/KSM & Titik Sampah Liar.
   - Tab 4: **Komunitas** (`Icons.emoji_events_outlined` / `Icons.emoji_events`) — Gabungan Segmented/TabBar di atas untuk: `Peringkat`, `Hadiah`, dan `Event & Lapor`.
2. Jika `userRoleProvider` bernilai `AppUserRole.operatorDropPoint`, tampilkan `NavigationBar` khusus Operator (3 tab):
   - Tab 0: **Scan Setoran** (placeholder `OperatorScanScreen`)
   - Tab 1: **Rekap & Harga** (placeholder `OperatorDashboardScreen`)
   - Tab 2: **Beranda Warga** (untuk kembali/cek tampilan warga)
3. Ekspos `tabIndexProvider` secara publik (hapus underscore `_tabIndexProvider`) agar screen lain (mis. selesai Scan AI -> klik "Setor Sekarang") bisa pindah ke Tab 2 (`Setor QR`).

FILE TARGET:
- `lib/features/home/home_screen.dart` (ubah)
- `lib/features/deposit/deposit_hub_screen.dart` (baru - kerangka awal)
- `lib/features/operator/operator_scan_screen.dart` (baru - kerangka awal)
- `lib/features/operator/operator_dashboard_screen.dart` (baru - kerangka awal)
- `lib/features/community/community_hub_screen.dart` (baru - membungkus Leaderboard, Rewards, Events, Report dengan TabBar)

ACCEPTANCE CRITERIA:
- Bottom navigation hanya memiliki 5 item (Mode Warga) atau 3 item (Mode Operator).
- Semua fitur lama (`ReportScreen`, `EventsScreen`, `LeaderboardScreen`, `RewardsScreen`) tetap bisa diakses dengan mudah lewat `CommunityHubScreen` dan tombol pintasan di Beranda.
- Tidak ada teks label bottom nav yang terpotong pada lebar layar 360dp.
```

---

### TASK-05 · `[TRACK B]` Sistem Kategori Sampah Standar SDG 12 & Tabel Faktor Emisi
```text
Kerjakan TASK-05 dari docs/TASKS_ASTRA_MAX.md:

KONTEKS:
Agar klaim "dampak terukur" di depan juri SEVENT X kuat dan ilmiah, kita membutuhkan definisi tunggal untuk kategori sampah, estimasi harga dasar per kg, poin per kg, dan faktor emisi CO₂e yang dicegah per kg (beserta sitasi sumbernya: US EPA WARM / IPCC).

TUGAS:
Buat `lib/core/constants/waste_taxonomy.dart` yang mendefinisikan:
1. Enum `WasteStreamCategory`:
   - `organikSisaMakanan` (Target SDG 12.3 — diolah jadi pakan maggot BSF / kompos)
   - `organikKebun` (ranting/daun -> kompos)
   - `plastikPet` (botol PET bening -> daur ulang bernilai tinggi)
   - `plastikKeras` (HDPE/PP, tutup botol, ember)
   - `kertasKarton` (kardus, HVS, koran)
   - `logamKaleng` (aluminium, besi)
   - `kacaBotol` (botol kaca utuh/pecah)
   - `minyakJelantah` (UCO -> biodiesel)
   - `b3Elektronik` (baterai, lampu, e-waste -> penanganan khusus B3)
   - `residuSachet` (multilayer/sachet/styrofoam -> edukasi *reduce* / RDF TPST)
2. Untuk setiap item di `WasteStreamCategory`, sediakan properti:
   - `id` (string snake_case untuk database)
   - `label` (Bahasa Indonesia)
   - `sdgTarget` (mis. `'SDG 12.3'`, `'SDG 12.5'`)
   - `defaultPricePerKg` (int, dalam Rupiah; `0` untuk residu/B3)
   - `defaultPointsPerKg` (int)
   - `co2eSavedPerKg` (double, kg CO₂e yang dicegah per kg sampah yang dialihkan dari open dumping/TPA)
   - `handlingInstruction` (cara pilah singkat di rumah)
   - `color` & `icon`
3. Tambahkan konstanta `kEmissionMethodologyNote` yang menjelaskan sumber perhitungan CO₂e (IPCC Waste Model & US EPA WARM Model) untuk ditampilkan di modal info Dashboard Dampak.

FILE TARGET:
- `lib/core/constants/waste_taxonomy.dart` (baru)

ACCEPTANCE CRITERIA:
- Semua 10 kategori memiliki data lengkap, helper konversi `fromId(String)`, dan kalkulator `calculateImpact(WasteStreamCategory, double weightKg)`.
- `flutter analyze` 0 error.
```

---

## FASE 2 — Skema Database Supabase, RLS, Seed Data Purwokerto & Utilitas

### TASK-06 · `[TRACK A]` Migrasi SQL Supabase: Tabel Inti (`profiles`, `communities`, `drop_points`, `price_list`)
```text
Kerjakan TASK-06 dari docs/TASKS_ASTRA_MAX.md:

KONTEKS:
Kita menyiapkan skema database PostgreSQL di Supabase yang rapi dan siap dieksekusi di SQL Editor Supabase maupun CLI.

TUGAS:
Buat file migrasi `supabase/migrations/20261115000001_core_tables.sql` yang berisi:
1. Tabel `communities`:
   - `id` uuid PK default `gen_random_uuid()`
   - `name` text not null (contoh: "RT 05 RW 02 Sumampir", "Kampus Tel-U Purwokerto")
   - `type` text not null check (`type in ('rt_rw', 'kelurahan', 'kampus', 'sekolah')`)
   - `kecamatan` text not null default 'Purwokerto'
   - `population_estimate` int not null default 100
   - `created_at` timestamptz default now()
2. Tabel `profiles`:
   - `id` text PK (Clerk user ID, mis. `user_2abc...`)
   - `full_name` text not null
   - `avatar_url` text
   - `role` text not null default 'warga' check (`role in ('warga', 'operator', 'admin')`)
   - `community_id` uuid references `communities(id)`
   - `created_at` timestamptz default now()
3. Tabel `drop_points`:
   - `id` uuid PK default `gen_random_uuid()`
   - `name` text not null
   - `type` text not null check (`type in ('bank_sampah', 'ksm', 'tpst', 'pdu')`)
   - `address` text not null
   - `latitude` double precision not null
   - `longitude` double precision not null
   - `opening_hours` text not null default '08:00 - 16:00'
   - `accepted_categories` text[] not null
   - `phone` text
   - `operator_ids` text[] default '{}'
   - `is_active` boolean default true
4. Tabel `price_list`:
   - `id` uuid PK default `gen_random_uuid()`
   - `drop_point_id` uuid references `drop_points(id)` on delete cascade
   - `category_id` text not null
   - `rp_per_kg` int not null check (`rp_per_kg >= 0`)
   - `points_per_kg` int not null check (`points_per_kg >= 0`)
   - `updated_at` timestamptz default now()
   - unique (`drop_point_id`, `category_id`)
5. Index geospasial sederhana pada `drop_points(latitude, longitude)` dan RLS policy baca publik untuk `communities`, `drop_points`, `price_list`.

FILE TARGET:
- `supabase/migrations/20261115000001_core_tables.sql` (baru)

ACCEPTANCE CRITERIA:
- Sintaks SQL PostgreSQL valid, idempoten (`create table if not exists`), lengkap dengan constraint dan RLS.
```

---

### TASK-07 · `[TRACK A]` Migrasi SQL Supabase: Transaksi Setoran QR, Ledger Poin, & View Dampak
```text
Kerjakan TASK-07 dari docs/TASKS_ASTRA_MAX.md:

KONTEKS:
Inti anti-fraud ZeroSampah v2 adalah: poin dan metrik dampak (kg, CO₂e, Rp) TIDAK boleh di-set sembarangan dari client, melainkan dihitung dari tabel transaksi `deposits`, `deposit_items`, dan `points_ledger`.

TUGAS:
Buat file `supabase/migrations/20261115000002_deposits_and_ledger.sql` yang berisi:
1. Tabel `deposits`:
   - `id` uuid PK default `gen_random_uuid()`
   - `user_id` text not null references `profiles(id)`
   - `drop_point_id` uuid not null references `drop_points(id)`
   - `qr_token` text unique not null
   - `status` text not null default 'pending' check (`status in ('pending', 'verified', 'expired', 'cancelled')`)
   - `estimated_items` jsonb default '[]'::jsonb
   - `total_weight_kg` numeric(10,2) default 0
   - `total_rp` int default 0
   - `total_points` int default 0
   - `total_co2e_kg` numeric(10,3) default 0
   - `scale_photo_url` text
   - `verified_by` text references `profiles(id)`
   - `verified_at` timestamptz
   - `expires_at` timestamptz not null default (now() + interval '24 hours')
   - `created_at` timestamptz default now()
2. Tabel `deposit_items`:
   - `id` uuid PK default `gen_random_uuid()`
   - `deposit_id` uuid not null references `deposits(id)` on delete cascade
   - `category_id` text not null
   - `weight_kg` numeric(10,2) not null check (`weight_kg > 0`)
   - `rp_earned` int not null
   - `points_earned` int not null
   - `co2e_saved_kg` numeric(10,3) not null
3. Tabel `points_ledger`:
   - `id` uuid PK default `gen_random_uuid()`
   - `user_id` text not null references `profiles(id)`
   - `delta` int not null (positif untuk earn, negatif untuk redeem)
   - `source` text not null check (`source in ('deposit', 'cleanup_verify', 'waste_report', 'reward_redeem', 'weekly_challenge', 'welcome_bonus')`)
   - `reference_id` text
   - `description` text not null
   - `created_at` timestamptz default now()
4. Tabel `reports` & `events` (supaya fitur lama ikut masuk Supabase) + `reward_redemptions`.
5. PostgreSQL Function RPC `verify_deposit_qr(...)` yang bersifat **atomic transaction**:
   - Mengecek `qr_token` masih `pending` dan belum lewat `expires_at`.
   - Mengambil harga dari `price_list` drop-point terkait.
   - Menyimpan baris `deposit_items`, meng-update `deposits.status = 'verified'`, dan otomatis menulis `+total_points` ke `points_ledger`.
6. View `v_user_impact` dan `v_community_leaderboard` yang menghitung agregat `total_weight_kg`, `organik_weight_kg`, `total_co2e_kg`, `total_rp`, dan `points_balance` (` coalesce(sum(delta), 0)`).

FILE TARGET:
- `supabase/migrations/20261115000002_deposits_and_ledger.sql` (baru)

ACCEPTANCE CRITERIA:
- RPC `verify_deposit_qr` menolak QR yang sudah `verified` atau `expired` (anti-replay / sekali pakai).
- Saldo poin selalu konsisten dari `SUM(points_ledger.delta)`.
```

---

### TASK-08 · `[TRACK A]` Migrasi SQL & Seed Data Nyata Kabupaten Banyumas / Purwokerto
```text
Kerjakan TASK-08 dari docs/TASKS_ASTRA_MAX.md:

KONTEKS:
Lomba diadakan oleh HMSE Telkom University Purwokerto. Saat juri membuka peta, daftar komunitas, dan leaderboard, mereka harus langsung melihat lokasi-lokasi nyata di Purwokerto / Banyumas (bukan Jakarta).

TUGAS:
Buat `supabase/migrations/20261115000003_seed_banyumas.sql` yang mengisi data awal:
1. **8 Komunitas Lokal Banyumas**:
   - Sivitas Telkom University Purwokerto (D.I. Panjaitan)
   - RT 05 RW 02 Kel. Karangpucung, Purwokerto Selatan
   - RT 03 RW 04 Kel. Sumampir, Purwokerto Utara
   - RT 01 RW 06 Kel. Berkoh, Purwokerto Selatan
   - Komunitas Mahasiswa Unsoed Grendeng
   - Desa Kedungrandu, Patikraja
   - Kel. Sokanegara, Purwokerto Timur
   - RT 04 RW 01 Bancarkembar
2. **10 Titik Drop-Point (TPST / KSM / Bank Sampah) di Banyumas** beserta koordinat lat/lng akurat di sekitar Purwokerto:
   - TPST Kedungrandu Banyumas (`-7.4695, 109.2264`)
   - PDU / TPST Sumampir Purwokerto Utara (`-7.4022, 109.2435`)
   - Bank Sampah Induk Banyumas / Karangpucung (`-7.4458, 109.2472`)
   - KSM Berkoh Lestaridekat RS Margono (`-7.4391, 109.2668`)
   - Drop-Point Eco Kampus Tel-U Purwokerto (`-7.4353, 109.2491`)
   - KSM Pabuwaran Bersih (`-7.3965, 109.2512`)
   - TPST Tanjung Purwokerto Selatan (`-7.4340, 109.2225`)
   - Bank Sampah Sokanegara (`-7.4215, 109.2410`)
   - KSM Arcawinangun Mandiri (`-7.4178, 109.2630`)
   - Bank Sampah Bancarkembar (`-7.4085, 109.2520`)
3. Daftar harga (`price_list`) untuk ke-10 drop-point tersebut dan beberapa sampel histori setoran + leaderboard komunitas agar saat pertama kali dibuka grafik dampak kota Purwokerto langsung hidup.

FILE TARGET:
- `supabase/migrations/20261115000003_seed_banyumas.sql` (baru)

ACCEPTANCE CRITERIA:
- Semua koordinat berada di area Purwokerto/Banyumas (`lat` sekitar `-7.39` s/d `-7.47`, `lng` sekitar `109.22` s/d `109.27`).
```

---

### TASK-09 · `[TRACK A]` Edge Function `redeem-reward` & Dokumentasi Setup Supabase
```text
Kerjakan TASK-09 dari docs/TASKS_ASTRA_MAX.md:

KONTEKS:
Penukaran poin dengan hadiah (voucher/produk eco/donasi) harus divalidasi di sisi server agar saldo poin tidak bisa minus dan tidak bisa di-spam (idempoten).

TUGAS:
1. Tambahkan RPC PostgreSQL `redeem_user_reward(p_user_id text, p_reward_id text, p_reward_title text, p_points_cost int, p_idempotency_key text)` di akhir `supabase/migrations/20261115000002_deposits_and_ledger.sql` (atau file migrasi baru `20261115000004_redeem_rpc.sql`) yang:
   - Mengunci baris profil user (`FOR UPDATE`),
   - Menghitung saldo poin saat ini dari `points_ledger`,
   - Melempar error jika `saldo < p_points_cost`,
   - Mencatat transaksi negatif `-p_points_cost` di `points_ledger` dan membuat kode voucher simulasi unik (mis. `ZS-GOPAY-8F2A`).
2. Buat `supabase/README_SUPABASE_SETUP.md` berisi langkah-langkah singkat (5 menit) bagi developer untuk membuat project Supabase gratis, menjalankan 4 file SQL migrasi, membuat bucket Storage `waste-photos`, dan menaruh `SUPABASE_URL` + `SUPABASE_ANON_KEY` ke `.env`.

FILE TARGET:
- `supabase/migrations/20261115000004_redeem_rpc.sql` (baru)
- `supabase/README_SUPABASE_SETUP.md` (baru)

ACCEPTANCE CRITERIA:
- Dokumentasi jelas dan RPC menangani kondisi poin kurang serta mencegah double-spend.
```

---

### TASK-10 · `[TRACK B]` Dataset Lokal Banyumas (`banyumas_seed_data.dart`) untuk Fallback Offline/Demo
```text
Kerjakan TASK-10 dari docs/TASKS_ASTRA_MAX.md:

KONTEKS:
Saat penjurian live demo, koneksi internet gedung kampus sering tidak stabil. Semua service di aplikasi kita harus punya fallback data realistis Purwokerto/Banyumas di memori lokal jika Supabase belum terhubung atau sedang offline.

TUGAS:
1. Buat `lib/core/data/banyumas_seed_data.dart` yang berisi data konstanta Dart yang persis mencerminkan seed SQL di TASK-08:
   - 10 Drop-Point Purwokerto/Banyumas (TPST Kedungrandu, Drop-Point Tel-U Purwokerto, PDU Sumampir, KSM Berkoh, dll.) lengkap dengan koordinat, jam buka, kategori yang diterima, dan tabel harga per kg.
   - 8 Komunitas lokal Purwokerto dengan statistik awal (`totalKg`, `organikKg`, `co2eSavedKg`, `memberCount`, `activeDepositors`).
   - 5 Event Aksi Bersih & Edukasi Pilah Sampah di lokasi Purwokerto (mis. "Gerebek Pilah Sampah Kos Mahasiswa D.I. Panjaitan", "Bersih Bantaran Sungai Kranji Purwokerto", "Workshop Maggot BSF TPST Kedungrandu").
2. Ganti `_sampleEvents` yang masih memakai lokasi Jakarta (Sungai Ciliwung, PIK, Depok) di `lib/features/events/event_service.dart` agar menggunakan seed event Purwokerto dari `banyumas_seed_data.dart`.

FILE TARGET:
- `lib/core/data/banyumas_seed_data.dart` (baru)
- `lib/features/events/event_service.dart` (ubah)

ACCEPTANCE CRITERIA:
- Tidak ada lagi nama lokasi Jakarta di sample events.
- `flutter analyze` 0 error.
```

---

### TASK-11 · `[TRACK B]` Utilitas Kompresi Gambar & Ekstraksi Metadata Anti-Fraud (`ImageOptimizer`)
```text
Kerjakan TASK-11 dari docs/TASKS_ASTRA_MAX.md:

KONTEKS:
Di `report_screen.dart` dan `cleanup_verification_screen.dart`, aplikasi saat ini membaca seluruh bytes foto kamera dan mengirimkannya mentah-mentah ke Gemini atau base64. Foto 5–8 MB membuat request lambat (>15 detik) dan boros kuota.

TUGAS:
1. Tambahkan package `flutter_image_compress` (atau gunakan resizing bawaan `image_picker` dengan `maxWidth: 1024, maxHeight: 1024, imageQuality: 72` yang kompatibel di Web & Android tanpa native build issue).
2. Buat `lib/core/utils/image_optimizer.dart` yang menyediakan:
   - `pickAndOptimizeImage({required ImageSource source})`: mengambil foto dengan batas `maxWidth: 1024, maxHeight: 1024, imageQuality: 72`, memastikan ukuran hasil ≤ 300 KB.
   - Model `CapturedPhotoMeta`: menyimpan `XFile file`, `Uint8List bytes`, `int sizeInKb`, `DateTime capturedAt`, serta `Position? gpsPosition` (diambil paralel dengan timeout 4 detik lewat `Geolocator`).
3. Buat fungsi upload ke Supabase Storage (`waste-photos`) di `lib/core/supabase/storage_service.dart` yang mengembalikan public URL, atau fallback ke data URI terkompresi jika `EnvConfig.isDemoMode` aktif.

FILE TARGET:
- `lib/core/utils/image_optimizer.dart` (baru)
- `lib/core/supabase/storage_service.dart` (baru)

ACCEPTANCE CRITERIA:
- Semua pengambilan foto menghasilkan ukuran rata-rata < 300 KB.
- Fungsi tetap aman dijalankan di Android maupun Web (`kIsWeb`).
- `flutter analyze` 0 error.
```

---

## FASE 3 — Fitur F1: AI Scan & Pilah Sampah Terstruktur

### TASK-12 · `[TRACK A]` Supabase Edge Function `ai-waste-scan` (Proxy Gemini + Rate Limit)
```text
Kerjakan TASK-12 dari docs/TASKS_ASTRA_MAX.md:

KONTEKS:
Sesuai PRD bagian Keamanan, panggilan Gemini sebaiknya diproksi lewat Supabase Edge Function agar `GEMINI_API_KEY` tersimpan di server secret Supabase, bukan di dalam APK.

TUGAS:
1. Buat Supabase Edge Function `supabase/functions/ai-waste-scan/index.ts` (Deno):
   - Menerima payload `{ mode: 'scan_sort' | 'verify_cleanup' | 'chat', imageBase64?: string, afterImageBase64?: string, prompt?: string }`.
   - Memanggil Google Gemini (`gemini-2.5-flash` / `gemini-flash-latest`) menggunakan `Deno.env.get('GEMINI_API_KEY')`.
   - Untuk `mode === 'scan_sort'`, gunakan `responseMimeType: 'application/json'` dengan skema terstruktur yang memetakan setiap objek sampah di foto ke salah satu dari 10 `categoryId` di `waste_taxonomy.dart`.
   - Tambahkan validasi ukuran payload (maks 2 MB) dan CORS headers.
2. Update `lib/features/ai_chat/gemini_service.dart` agar:
   - Jika Supabase Edge Function tersedia, panggil `supabase.functions.invoke('ai-waste-scan', ...)`.
   - Jika Edge Function belum di-deploy (dev lokal), fallback otomatis ke SDK `google_generative_ai` dengan `EnvConfig.geminiApiKey`.

FILE TARGET:
- `supabase/functions/ai-waste-scan/index.ts` (baru)
- `lib/features/ai_chat/gemini_service.dart` (ubah)

ACCEPTANCE CRITERIA:
- Edge Function lengkap dan siap di-deploy dengan `supabase functions deploy ai-waste-scan`.
- Fallback lokal di `gemini_service.dart` tetap berjalan mulus tanpa memutus fitur yang sudah ada.
```

---

### TASK-13 · `[TRACK B]` Model & Parser AI Scan multi-item (`SmartSortResult`) + Kalkulasi Nilai Ekonomi
```text
Kerjakan TASK-13 dari docs/TASKS_ASTRA_MAX.md:

KONTEKS:
Warga memotret 1 item atau 1 kantong sampah, lalu AI mengidentifikasi daftar item di dalamnya. Namun **harga per kg, poin, dan CO₂e TIDAK boleh dikarang oleh AI** (agar tidak halusinasi)—melainkan dihitung di Dart menggunakan `waste_taxonomy.dart` atau `price_list` drop-point terdekat!

TUGAS:
1. Buat `lib/features/ai_scan/models/smart_sort_models.dart`:
   - `DetectedWasteItem`:
     - `String itemName` (mis. "Botol Air Mineral PET", "Bungkus Kopi Sachet", "Sisa Nasi & Sayur")
     - `WasteStreamCategory category` (dipetakan dari `categoryId` AI)
     - `double estimatedWeightKg` (estimasi berat item/kantong oleh AI, mis. `0.2`)
     - `String sortingInstruction` (instruksi spesifik, mis. "Kosongkan isi, lepas label, remukkan botol")
     - `bool isSellable` (otomatis `category.defaultPricePerKg > 0`)
     - `int estimatedRupiah` & `int estimatedPoints` & `double estimatedCo2eKg` (dihitung dari `waste_taxonomy.dart`)
   - `SmartSortScanResult`:
     - `List<DetectedWasteItem> items`
     - `int confidence` (0–100)
     - `String summaryTip` (edukasi *reduce/reuse* singkat relevan SDG 12)
     - Getter agregat: `totalEstimatedWeightKg`, `totalEstimatedRupiah`, `totalEstimatedPoints`, `totalEstimatedCo2eKg`, `sellableItemsCount`.
2. Tambahkan method `Future<SmartSortScanResult> scanWasteForSorting(XFile imageFile)` di `lib/features/ai_chat/gemini_service.dart` lengkap dengan prompt JSON ketat dan fallback cerdas jika response gagal di-parse.

FILE TARGET:
- `lib/features/ai_scan/models/smart_sort_models.dart` (baru)
- `lib/features/ai_chat/gemini_service.dart` (ubah)

ACCEPTANCE CRITERIA:
- Unit-testable JSON parser yang tahan terhadap markdown fence atau field kosong.
- Harga Rp, poin, dan CO₂e 100% dihitung dari tabel `WasteStreamCategory`, bukan angka mentah dari LLM.
```

---

### TASK-14 · `[TRACK B]` Layar Utama `AiScanSortScreen` (Kamera/Galeri -> Kartu Hasil Pilah -> CTA Setor QR)
```text
Kerjakan TASK-14 dari docs/TASKS_ASTRA_MAX.md:

KONTEKS:
Tab 1 (`Pilah AI`) harus menjadi fitur andalan yang langsung memukau juri. Bukan sekadar ruang chat polos, melainkan punya 2 mode di atas (`Scan & Pilah Instan` dan `Tanya EcoBot`).

TUGAS:
1. Buat `lib/features/ai_scan/ai_scan_sort_screen.dart`:
   - Bagian atas memiliki SegmentedButton / TabBar:
     - **Tab 1: Scan & Pilah (AI Vision)** (default)
     - **Tab 2: Tanya EcoBot (Chat)** (menampilkan isi `AiChatScreen` yang sudah ada)
   - Di **Scan & Pilah**:
     - Tombol besar "Foto Sampahmu Sekarang" (Kamera) & "Pilih dari Galeri" (memakai `ImageOptimizer`).
     - Tombol **"Coba Sampel Demo"** (1 klik langsung menampilkan simulasi hasil scan kantong sampah rumah tangga berisi Botol PET + Sisa Makanan + Sachet, supaya saat demo di panggung tetap jalan dalam 1 detik walau tanpa kamera/internet).
     - Ringkasan hasil scan: Total Estimasi Nilai (`Rp`), Poin (`+Poin`), dan Emisi Dicegah (`kg CO₂e`).
     - Daftar **Kartu Item Terdeteksi**: menampilkan badge kategori (`Organik`, `Daur Ulang`, `Residu`, `B3`), label target SDG (`SDG 12.3` / `12.5`), cara pilah langkah demi langkah, dan status `"Laku Dijual di Bank Sampah"` vs `"Residu / Kurangi Pemakaian"`.
     - Fallback manual: tombol `"Koreksi / Pilih Kategori Manual"` jika user ingin mengubah kategori hasil AI.
     - Tombol utama di bagian bawah (sticky CTA): **"Setor ke Drop-Point Terdekat (Buat QR)"** yang mengirim daftar `DetectedWasteItem` ke state tiket setoran dan mengarahkan user ke Tab 2 (`Setor QR`).
2. Hubungkan `AiScanSortScreen` ke Tab 1 di `HomeScreen`.

FILE TARGET:
- `lib/features/ai_scan/ai_scan_sort_screen.dart` (baru)
- `lib/features/home/home_screen.dart` (ubah)

ACCEPTANCE CRITERIA:
- Hasil scan tampil sebagai kartu visual yang kaya informasi, bukan paragraf chat.
- Klik "Setor ke Drop-Point Terdekat" otomatis mengisi form tiket setoran di Tab 2.
- `flutter analyze` 0 error.
```

---

### TASK-15 · `[TRACK B]` Fitur Suara Pembaca Hasil Scan (TTS Aksesibilitas Lansia/Low-Literacy)
```text
Kerjakan TASK-15 dari docs/TASKS_ASTRA_MAX.md:

KONTEKS:
Sesuai PRD bagian Aksesibilitas (poin penilaian utama Kategori Mobile SEVENT X), hasil AI Scan harus bisa **dibacakan dengan suara (Text-to-Speech)** dalam Bahasa Indonesia untuk memudahkan lansia, pengguna low-vision, atau warga dengan literasi rendah.

TUGAS:
1. Tambahkan package `flutter_tts` ke `pubspec.yaml` (atau bungkus dalam service yang aman di Web & Android).
2. Buat `lib/core/accessibility/tts_service.dart` dengan provider `ttsServiceProvider`:
   - Konfigurasi bahasa `id-ID`, speech rate ramah (`0.48`).
   - Method `speakScanResult(SmartSortScanResult result)` yang menyusun kalimat ringkas dan jelas, contoh: *"Terdeteksi 3 jenis sampah. Pertama, botol plastik PET, bisa dijual sekitar 3.000 rupiah per kilogram. Cara pilah: kosongkan isi dan remukkan..."*
   - Method `stop()` dan state `isSpeaking`.
3. Tambahkan tombol **"🔊 Bacakan Hasil Pilah"** dengan `Semantics(label: 'Bacakan hasil identifikasi sampah dengan suara')` di bagian atas kartu hasil `AiScanSortScreen`.

FILE TARGET:
- `pubspec.yaml`
- `lib/core/accessibility/tts_service.dart` (baru)
- `lib/features/ai_scan/ai_scan_sort_screen.dart` (ubah)

ACCEPTANCE CRITERIA:
- Tombol "Bacakan Hasil Pilah" dapat memutar dan menghentikan pembacaan suara Bahasa Indonesia tanpa error di Android maupun Web.
```

---

## FASE 4 — Fitur F2 & F3: Setor Sampah via QR & Mode Operator Bank Sampah

### TASK-16 · `[TRACK A]` Model, Repository & State `DepositService` (Tiket QR, Riwayat, Verifikasi)
```text
Kerjakan TASK-16 dari docs/TASKS_ASTRA_MAX.md:

KONTEKS:
Kita membangun jantung transaksi ZeroSampah v2: pembuatan tiket setoran QR oleh Warga dan verifikasi timbangan oleh Operator.

TUGAS:
Buat `lib/features/deposit/deposit_models.dart` dan `lib/features/deposit/deposit_service.dart`:
1. Model `DepositTicketItem`:
   - `WasteStreamCategory category`
   - `double estimatedWeightKg`
   - `double? actualWeightKg`
   - `int rpEarned`
   - `int pointsEarned`
   - `double co2eSavedKg`
2. Model `DepositTicket`:
   - `String id`
   - `String qrToken` (format JSON ringkas atau kode bertanda tangan `ZSDEP|<id>|<userId>|<dropPointId>|<timestamp>` agar tetap bisa di-scan dan diverifikasi saat demo offline antar 2 HP!)
   - `String userId`
   - `String userName`
   - `String dropPointId`
   - `String dropPointName`
   - `DepositStatus status` (`pending`, `verified`, `expired`)
   - `List<DepositTicketItem> items`
   - `DateTime createdAt`, `DateTime expiresAt`, `DateTime? verifiedAt`
   - `String? verifiedByOperator`
   - Getter total: `totalWeightKg`, `totalRp`, `totalPoints`, `totalCo2eKg`.
3. `DepositNotifier` (`NotifierProvider<DepositNotifier, List<DepositTicket>>`):
   - `createTicket(...)`: menyimpan ke tabel `deposits` di Supabase (jika aktif) + state lokal, mengembalikan `DepositTicket` dengan `qrToken` unik yang berlaku 24 jam.
   - `verifyTicketByQr({...})`: memanggil RPC `verify_deposit_qr` di Supabase (dan meng-update state lokal), menandai `qrToken` sudah terpakai (menolak jika di-scan ulang), menghitung poin & Rp aktual dari berat timbangan operator, serta menambahkan poin ke ledger user.
   - Sediakan 3 riwayat setoran awal yang realistis di Purwokerto agar layar riwayat tidak kosong saat pertama dibuka.

FILE TARGET:
- `lib/features/deposit/deposit_models.dart` (baru)
- `lib/features/deposit/deposit_service.dart` (baru)

ACCEPTANCE CRITERIA:
- Payload QR (`qrToken`) mengandung cukup metadata terstruktur sehingga dalam skenario live demo 2 HP (HP 1 = Warga, HP 2 = Operator) tanpa backend sekalipun, HP Operator yang men-scan QR dari layar HP Warga langsung mengenali nama warga, drop-point, dan daftar item sampahnya!
- QR yang sama tidak bisa diverifikasi dua kali.
```

---

### TASK-17 · `[TRACK B]` Layar Warga `DepositHubScreen`: Buat Tiket Setor, Tampilan QR (`qr_flutter`), & Riwayat
```text
Kerjakan TASK-17 dari docs/TASKS_ASTRA_MAX.md:

KONTEKS:
Package `qr_flutter: ^4.1.0` sudah ada di `pubspec.yaml` tetapi belum dipakai. Kita akan menggunakannya di Tab 2 (`Setor QR`) agar warga bisa membuat tiket setoran dan menunjukkan kode QR ke operator Bank Sampah/KSM.

TUGAS:
Lengkapi `lib/features/deposit/deposit_hub_screen.dart`:
1. Bagian atas menampilkan kartu ringkasan saldo bank sampah warga (`Saldo Tabungan Sampah: Rp ...` & `Total Disetor: ... kg`).
2. Form **"Buat Tiket Setoran Baru"**:
   - Dropdown pilih **Drop-Point Tujuan** (diurutkan otomatis dari yang terdekat di Purwokerto, mis. "Drop-Point Eco Kampus Tel-U Purwokerto — 0,4 km").
   - Checklist / Chips pilih **Kategori Sampah & Estimasi Berat (kg)** (bisa terisi otomatis jika user datang dari tombol CTA di `AiScanSortScreen`!).
   - Estimasi langsung muncul: `"Estimasi dapat: +Rp ... · +... Poin · Cegah ... kg CO₂e"`.
   - Tombol **"Buat QR Setoran"**.
3. Modal / Kartu **Tiket QR Aktif**:
   - Menampilkan widget `QrImageView` dari `qr_flutter` dengan kontras tinggi (hitam di atas putih), kode token teks (untuk input manual jika kamera operator bermasalah), countdown masa berlaku 24 jam, dan tombol **"Simulasikan Scan Operator (Demo 1 HP)"** untuk mengetes alur tanpa HP kedua.
4. Daftar **Riwayat Setoran** (`Pending` vs `Terverifikasi`) lengkap dengan rincian kg per kategori, Rp, poin, dan CO₂e.

FILE TARGET:
- `lib/features/deposit/deposit_hub_screen.dart` (ubah)

ACCEPTANCE CRITERIA:
- QR code tampil tajam dengan `QrImageView`.
- Mendukung pre-fill otomatis dari hasil `AiScanSortScreen`.
- `flutter analyze` 0 error.
```

---

### TASK-18 · `[TRACK A]` Layar Operator `OperatorScanScreen`: Scan QR (`mobile_scanner`) + Input Timbangan Cepat ≤ 30 Detik
```text
Kerjakan TASK-18 dari docs/TASKS_ASTRA_MAX.md:

KONTEKS:
Package `mobile_scanner: ^7.2.0` sudah ada di `pubspec.yaml`. Operator Bank Sampah/KSM harus bisa men-scan QR warga, menginput berat aktual (kg) per kategori, opsional memotret timbangan, dan menekan Konfirmasi dalam waktu ≤ 30 detik.

TUGAS:
Lengkapi `lib/features/operator/operator_scan_screen.dart`:
1. View kamera `MobileScanner` dengan frame bidik QR dan tombol Torch/Flash, plus tombol **"Input Kode QR Manual / Pilih Tiket Pending"** (penting untuk pengujian di emulator/Web atau jika kamera tidak diizinkan).
2. Saat QR `ZSDEP|...` berhasil di-scan (atau dipilih dari daftar tiket pending):
   - Buka bottom sheet / halaman konfirmasi **Verifikasi Timbangan Operator**.
   - Tampilkan nama warga, drop-point, dan daftar kategori sampah.
   - Sediakan input angka cepat (`+0.5 kg`, `+1.0 kg`, atau ketik desimal) untuk **Berat Aktual (kg)** per kategori, dengan tombol "+ Tambah Kategori Lain".
   - Tampilkan kalkulasi real-time berdasarkan tabel harga drop-point: **Total Berat (kg)**, **Total Bayar ke Saldo Warga (Rp)**, **Poin Diberikan**, dan **CO₂e Dicegah**.
   - Opsional: tombol "Foto Bukti Timbangan".
   - Tombol **"Konfirmasi & Kirim Saldo/Poin"**.
3. Setelah dikonfirmasi, tampilkan struk digital singkat dan cegah QR yang sama di-scan ulang.

FILE TARGET:
- `lib/features/operator/operator_scan_screen.dart` (ubah)

ACCEPTANCE CRITERIA:
- Alur scan -> input berat -> konfirmasi selesai dalam < 30 detik (≤ 3 tap jika berat sesuai estimasi).
- Menolak QR yang sudah terverifikasi atau kadaluarsa dengan pesan error yang jelas.
```

---

### TASK-19 · `[TRACK B]` Layar Operator `OperatorDashboardScreen`: Rekap Harian & Kelola Harga Drop-Point
```text
Kerjakan TASK-19 dari docs/TASKS_ASTRA_MAX.md:

KONTEKS:
Sesuai PRD Fitur F3 (Mode Operator), operator Bank Sampah/KSM membutuhkan rekap setoran hari ini per kategori sampah dan fitur untuk memperbarui harga beli per kg di drop-point miliknya.

TUGAS:
Lengkapi `lib/features/operator/operator_dashboard_screen.dart`:
1. Header Drop-Point yang dikelola (mis. `"TPST Kedungrandu Banyumas"` atau `"Bank Sampah Induk Purwokerto"`—bisa diganti lewat dropdown untuk keperluan demo).
2. Kartu **Rekap Operasional Hari Ini**:
   - Jumlah warga penyetor hari ini
   - Total kg terkumpul (dibagi menjadi bar **Organik/Maggot**, **Anorganik Daur Ulang**, **Minyak Jelantah**, **Residu**)
   - Total saldo Rp yang disalurkan ke warga.
3. Tab / Seksi **"Daftar Harga Beli Sampah (Rp/kg)"**:
   - Menampilkan harga per kg untuk setiap `WasteStreamCategory` di drop-point tersebut.
   - Tombol edit (dialog/bottom sheet) agar operator bisa mengubah `rpPerKg` (mis. menaikkan harga Botol PET dari Rp3.000 menjadi Rp3.500/kg) dan menyimpannya ke state/Supabase.

FILE TARGET:
- `lib/features/operator/operator_dashboard_screen.dart` (ubah)

ACCEPTANCE CRITERIA:
- Perubahan harga per kg di Mode Operator langsung berdampak pada kalkulasi setoran berikutnya di drop-point tersebut.
- `flutter analyze` 0 error.
```

---

### TASK-20 · `[TRACK B]` Notifikasi & Efek Selebrasi Real-time Saat Setoran Selesai Diverifikasi
```text
Kerjakan TASK-20 dari docs/TASKS_ASTRA_MAX.md:

KONTEKS:
Di skenario demo 3 menit (PRD Seksi 12): begitu Pak Darto (Operator) menekan Konfirmasi, layar Rina (Warga) harus menampilkan feedback instan yang dramatis: `+Poin`, `+Rp`, `"Kamu mencegah X kg CO₂e"`, dan kontribusi ke peringkat RT.

TUGAS:
1. Buat dialog/sheet selebrasi `DepositVerifiedCelebrationDialog` di `lib/features/deposit/widgets/deposit_verified_celebration_dialog.dart`:
   - Menampilkan rincian dampak dari setoran yang baru diverifikasi:
     - `+X Poin Masuk ke Ledger`
     - `+Rp Y Ditambahkan ke Saldo Bank Sampah`
     - `Z kg Sampah Dialihkan dari TPA (Setara cegah W kg CO₂e)`
     - Kontribusi ke komunitas (mis. `"RT 05 Karangpucung bertambah +2.4 kg!"`).
2. Panggil dialog ini secara otomatis ketika status tiket warga berubah menjadi `verified` (baik lewat realtime listener Supabase maupun saat simulasi demo).

FILE TARGET:
- `lib/features/deposit/widgets/deposit_verified_celebration_dialog.dart` (baru)
- `lib/features/deposit/deposit_hub_screen.dart` (ubah)

ACCEPTANCE CRITERIA:
- Saat tiket setoran diverifikasi, warga langsung melihat dialog selebrasi berisi 3 angka dampak utama (kg, CO₂e, Rp) + Poin.
```

---

## FASE 5 — Fitur F4, F5, F6: Dashboard Dampak, Peta Drop-Point, & Ledger Rewards

### TASK-21 · `[TRACK A]` Service Agregasi Dampak (`ImpactService`) — Personal, Komunitas RT/Kampus, & Kota Purwokerto
```text
Kerjakan TASK-21 dari docs/TASKS_ASTRA_MAX.md:

KONTEKS:
Saat ini `user_stats_service.dart` hanya mengambil `{points, reportsCount, eventsAttendedCount, rank, impact}` dari endpoint lama `/api/users/$id/stats` yang selalu gagal jika server lama mati (sehingga angka selalu 0). Kita harus menggantinya dengan metrik dampak SDG 12 yang terhitung otomatis dari setoran, laporan, dan event.

TUGAS:
1. Perbarui `lib/features/home/user_stats_service.dart` (dan buat `lib/features/impact/impact_models.dart`):
   - Model `PersonalImpactStats`:
     - `int pointsBalance` (dari ledger)
     - `int rupiahBalance` (total tabungan bank sampah)
     - `double totalDivertedKg` (total kg sampah tidak jadi ke TPA)
     - `double organicDivertedKg` (khusus SDG 12.3 sisa makanan/organik)
     - `double recyclableDivertedKg` (khusus SDG 12.5 daur ulang)
     - `double totalCo2eSavedKg` (total emisi CO₂e yang dicegah)
     - `int depositsCount`, `int verifiedCleanupsCount`, `int reportsCount`, `int weeklyStreak`
     - `String rankTitle` (`Pemula Hijau`, `Pemilah Aktif`, `Pahlawan Sirkular`, `Juara ZeroWaste`)
   - Model `CommunityImpactStats`:
     - `String communityName`
     - `double totalCommunityKg`, `double totalCommunityCo2eKg`
     - `int activeHouseholds`, `int currentRank`
     - `List<double> weeklyKgTrend` (7 minggu terakhir untuk grafik)
2. Buat provider reaktif `personalImpactProvider` dan `cityImpactProvider` yang menghitung angka secara live dari `deposit_service` + `points_ledger` (Supabase jika terhubung, atau dihitung dinamis dari state transaksi di memori supaya setiap kali user setor sampah / tukar poin saat demo, semua kartu di Beranda langsung berubah real-time!).

FILE TARGET:
- `lib/features/impact/impact_models.dart` (baru)
- `lib/features/home/user_stats_service.dart` (ubah)

ACCEPTANCE CRITERIA:
- Setiap kali user menyelesaikan 1 setoran QR atau menukar hadiah, angka di `personalImpactProvider` dan `cityImpactProvider` langsung ter-update tanpa perlu restart app.
```

---

### TASK-22 · `[TRACK B]` Redesign Beranda (`HomeScreen` Dashboard) menjadi Dashboard Dampak Terukur SDG 12
```text
Kerjakan TASK-22 dari docs/TASKS_ASTRA_MAX.md:

KONTEKS:
Beranda adalah layar pertama yang dilihat juri SEVENT X. Harus langsung memancarkan tema *"Tech for Society: Building Smart, Scalable and Intuitive Solutions"* dan **SDG 12 (Responsible Consumption & Production)**.

TUGAS:
Perbarui `_DashboardPage` di `lib/features/home/home_screen.dart`:
1. **Hero Impact Card (Personal)**:
   - Menampilkan **Kg Dialihkan dari TPA**, **Estimasi CO₂e Dicegah (kg)**, **Saldo Tabungan Sampah (Rp)**, dan **Poin Aktif** + Streak Mingguan.
   - Tombol ikon info (`ⓘ Metodologi Perhitungan`) yang membuka bottom sheet penjelasan faktor emisi IPCC / US EPA WARM & keterkaitan dengan target **SDG 12.3 & 12.5**.
2. **Quick Action Bar (4 Aksi Utama)**:
   - `Foto & Pilah AI` (ke Tab 1)
   - `Setor Sampah QR` (ke Tab 2)
   - `Cari Bank Sampah` (ke Tab 3)
   - `Verifikasi Bersih AI` (membuka `CleanupVerificationScreen`)
3. **Kartu Dampak Komunitas & Banyumas Zero Waste**:
   - Menampilkan kontribusi komunitas user (mis. `"Sivitas Tel-U Purwokerto — Peringkat #2"`) dan total agregat kota Purwokerto lengkap dengan grafik bar mingguan (`Organik Terolah` vs `Anorganik Didaur Ulang`).
4. Pertahankan seksi **Panduan Pemilahan Cepat**, **Event Mendatang**, dan **Laporan Terbaru** di bagian bawah dengan tampilan yang rapi.

FILE TARGET:
- `lib/features/home/home_screen.dart` (ubah)

ACCEPTANCE CRITERIA:
- Semua metrik utama PRD F4 (kg, CO₂e, Rp, streak, grafik komunitas, modal metodologi ilmiah) tampil di Beranda.
- Tidak ada pixel overflow pada layar kecil maupun `textScaleFactor` 200%.
```

---

### TASK-23 · `[TRACK A]` Service Drop-Point (`DropPointService`) + Kalkulasi Jarak Terdekat (`Geolocator`)
```text
Kerjakan TASK-23 dari docs/TASKS_ASTRA_MAX.md:

KONTEKS:
Warga perlu menemukan Bank Sampah, KSM, atau TPST terdekat dari lokasinya saat ini, melihat jam buka, kategori sampah yang diterima, dan daftar harga beli per kg di titik tersebut.

TUGAS:
Buat `lib/features/maps/drop_point_models.dart` dan `lib/features/maps/drop_point_service.dart`:
1. Model `DropPoint`:
   - `id`, `name`, `type` (`Bank Sampah`, `KSM`, `TPST`, `PDU`), `address`, `latitude`, `longitude`, `openingHours`, `List<WasteStreamCategory> acceptedCategories`, `Map<WasteStreamCategory, int> pricePerKg`, `String? phone`.
   - Method `double distanceKmFrom(double lat, double lng)` menggunakan `Distance` dari package `latlong2`.
2. Provider `dropPointsProvider` (mengambil dari Supabase `drop_points` + `price_list`, fallback ke `banyumas_seed_data.dart`).
3. Provider `nearestDropPointsProvider` yang mengambil posisi GPS user (atau default ke koordinat Kampus Telkom University Purwokerto `-7.4353, 109.2491` jika izin lokasi ditolak/emulator) dan mengurutkan drop-point dari yang paling dekat.

FILE TARGET:
- `lib/features/maps/drop_point_models.dart` (baru)
- `lib/features/maps/drop_point_service.dart` (baru)

ACCEPTANCE CRITERIA:
- Mengembalikan minimal 10 titik drop-point di Purwokerto/Banyumas terurut berdasarkan jarak km.
- Memungkinkan update harga per kg dari Mode Operator (TASK-19) tercermin langsung di detail drop-point.
```

---

### TASK-24 · `[TRACK B]` Upgrade `MapsScreen`: Multi-Layer (Drop-Point Bank Sampah/KSM + Titik Sampah Liar) & Fallback Tile OSM
```text
Kerjakan TASK-24 dari docs/TASKS_ASTRA_MAX.md:

KONTEKS:
Di `lib/features/maps/maps_screen.dart` saat ini:
1. Default center masih di Jakarta (`-6.200000, 106.816666`).
2. Jika `MAPBOX_ACCESS_TOKEN` kosong/expired, peta kosong/error.
3. Hanya menampilkan marker merah laporan sampah liar, belum ada marker Drop-Point Bank Sampah/KSM/TPST.

TUGAS:
1. Ubah `initialCenter` ke Purwokerto (`LatLng(-7.4244, 109.2396)`, zoom `13.0`).
2. Gunakan tile Mapbox jika `EnvConfig.mapboxAccessToken` tersedia, dan otomatis gunakan fallback `https://tile.openstreetmap.org/{z}/{x}/{y}.png` jika token Mapbox kosong supaya peta **dijamin 100% selalu tampil** di semua perangkat.
3. Tambahkan filter chip di bagian atas peta:
   - `Semua`
   - `♻️ Drop-Point & Bank Sampah (10)` (marker hijau/biru sesuai tipe KSM/TPST/Bank Sampah)
   - `⚠️ Titik Sampah Liar` (marker merah/oranye)
4. Tambahkan tombol floating **"📍 Terdekat dari Saya"** yang mengurutkan daftar bottom sheet drop-point terdekat dan menggerakkan kamera peta.
5. Saat marker Drop-Point diklik, tampilkan bottom sheet berisi: Nama, Tipe, Jarak (km), Jam Buka, Kategori yang diterima, Tabel Harga Rp/kg, dan tombol **"Setor ke Sini (Buat QR)"** yang langsung membuka Tab 2 dengan drop-point tersebut terpilih!

FILE TARGET:
- `lib/features/maps/maps_screen.dart` (ubah)

ACCEPTANCE CRITERIA:
- Peta langsung terbuka di Purwokerto dengan 10 marker Drop-Point + marker laporan sampah liar.
- Tetap merender peta dengan lancar walaupun `MAPBOX_ACCESS_TOKEN` kosong.
- Klik "Setor ke Sini" mengarahkan ke pembuatan QR untuk drop-point tersebut.
```

---

### TASK-25 · `[TRACK A]` Ledger Poin Server-Grade (`PointsLedgerService`) & Integrasi Semua Sumber Poin
```text
Kerjakan TASK-25 dari docs/TASKS_ASTRA_MAX.md:

KONTEKS:
Sesuai PRD Fitur F6, poin tidak boleh cuma angka statis. Harus ada **buku besar (ledger) mutasi poin** yang transparan: kapan poin masuk (dari setoran QR, verifikasi cleanup AI, laporan sampah) dan kapan poin keluar (penukaran hadiah).

TUGAS:
1. Buat `lib/features/rewards/points_ledger_service.dart`:
   - Model `LedgerEntry`: `id`, `delta` (`+` atau `-`), `source` (`Setor Sampah QR`, `Verifikasi Bersih AI`, `Lapor Titik Sampah`, `Tukar Hadiah`, `Tantangan Mingguan`), `description`, `referenceId`, `createdAt`.
   - `PointsLedgerNotifier` (`NotifierProvider<PointsLedgerNotifier, List<LedgerEntry>>`):
     - Menyinkronkan mutasi dengan tabel `points_ledger` di Supabase (dan mempertahankan state lokal).
     - Getter `currentBalance` yang merupakan `fold(0, (sum, item) => sum + item.delta)`.
     - Method `recordEarn(...)` dan `redeemReward(Reward reward)` yang mengecek kecukupan saldo, mencegah double click (idempotency guard), mengurangi saldo secara permanen di sesi & database, dan menghasilkan kode voucher/sertifikat donasi unik.
2. Hubungkan `DepositNotifier.verifyTicketByQr`, `CleanupVerificationScreen._submitReport`, dan `ReportScreen._submitReport` agar setiap aksi terverifikasi otomatis memanggil `recordEarn(...)` di `PointsLedgerNotifier`.

FILE TARGET:
- `lib/features/rewards/points_ledger_service.dart` (baru)
- `lib/features/deposit/deposit_service.dart` (ubah)
- `lib/features/cleanup_verification/cleanup_verification_screen.dart` (ubah)
- `lib/features/reports/report_screen.dart` (ubah)

ACCEPTANCE CRITERIA:
- Saldo poin di seluruh aplikasi (Beranda, Rewards, Leaderboard) membaca satu sumber kebenaran yang sama (`PointsLedgerNotifier`).
- Saat hadiah ditukar, saldo poin benar-benar berkurang dan tercatat di mutasi ledger.
```

---

### TASK-26 · `[TRACK B]` Update `RewardsScreen`: Riwayat Mutasi Ledger, Kode Voucher, & Label "Mitra Simulasi MVP"
```text
Kerjakan TASK-26 dari docs/TASKS_ASTRA_MAX.md:

KONTEKS:
Di `lib/features/rewards/rewards_screen.dart` saat ini:
1. Saat user menukar hadiah, poin `userPoints` tidak berkurang karena hanya menambah item ke `redemptionHistoryProvider` lokal tanpa mengurangi saldo ledger.
2. Sesuai PRD F6, katalog hadiah yang membawa nama brand (GoPay, OVO, ShopeePay, Grab) wajib diberi badge/disclaimer jujur **"Mitra Simulasi MVP"** agar juri menghargai kejujuran bisnis tim.

TUGAS:
Perbarui `lib/features/rewards/rewards_screen.dart`:
1. Ambil saldo poin aktif dari `pointsLedgerProvider` (`currentBalance`).
2. Tambahkan badge **"Mitra Simulasi (Demo MVP)"** pada kartu voucher brand komersial dan di dialog konfirmasi penukaran.
3. Saat penukaran berhasil:
   - Panggil `PointsLedgerNotifier.redeemReward(reward)` sehingga saldo poin langsung berkurang.
   - Tampilkan kode voucher / nomor sertifikat donasi pohon di tab Riwayat Penukaran.
4. Tambahkan tab/bottom sheet **"Riwayat Mutasi Poin (Ledger)"** di `RewardsScreen` sehingga user dan juri bisa mengaudit setiap poin yang masuk (`+`) dan keluar (`-`).

FILE TARGET:
- `lib/features/rewards/rewards_screen.dart` (ubah)
- `lib/features/rewards/rewards_service.dart` (ubah)

ACCEPTANCE CRITERIA:
- Menukar hadiah mengurangi saldo poin secara nyata dan menuliskan baris negatif `-poin` di Riwayat Mutasi Poin.
- Tidak bisa menukar hadiah jika saldo poin kurang.
- Label "Mitra Simulasi" terlihat jelas namun elegan.
```

---

## FASE 6 — Aksesibilitas, Optimasi Performa & Pengujian (Poin Utama Kategori Mobile)

### TASK-27 · `[TRACK B]` Audit & Implementasi Aksesibilitas Menyeluruh (TalkBack, Kontras WCAG AA, Touch Target ≥ 48dp)
```text
Kerjakan TASK-27 dari docs/TASKS_ASTRA_MAX.md:

KONTEKS:
Buku panduan SEVENT X Kategori Mobile secara eksplisit menyebutkan: *"Kategori mobile mengutamakan pembuatan aplikasi mobile yang responsif & aksesibel... cross-platform, optimasi aplikasi & aksesibilitas menjadi poin yang dipertimbangkan."* Kita harus menjadikan aksesibilitas sebagai senjata utama untuk menang.

TUGAS:
1. Buat `lib/core/accessibility/accessibility_settings_provider.dart`:
   - Menyediakan toggle di menu Profil / AppBar:
     - **Mode Kontras Tinggi (WCAG AAA)**
     - **Mode Teks Besar Ramah Lansia (130% / 160%)**
     - **Bantuan Suara (TTS Otomatis)**
2. Lakukan pass aksesibilitas di seluruh screen utama (`HomeScreen`, `AiScanSortScreen`, `DepositHubScreen`, `OperatorScanScreen`, `MapsScreen`, `RewardsScreen`, `LeaderboardScreen`):
   - Bungkus kartu statistik dan tombol ikon dengan `Semantics(label: ..., button: ...)`.
   - Pastikan semua `IconButton` punya `tooltip` Bahasa Indonesia dan ukuran tap minimal `48x48`.
   - Pastikan setiap indikator status (mis. `Mendatang`, `Berlangsung`, `Terverifikasi`, `Organik`, `B3`) **selalu memiliki Ikon + Teks**, tidak pernah mengandalkan warna saja (ramah buta warna).

FILE TARGET:
- `lib/core/accessibility/accessibility_settings_provider.dart` (baru)
- `lib/main.dart` (hubungkan text scaler & high contrast theme jika diaktifkan)
- Screen utama di `lib/features/**`

ACCEPTANCE CRITERIA:
- User/juri bisa menyalakan "Mode Aksesibilitas (Teks Besar & Kontras Tinggi)" langsung dari aplikasi saat demo.
- Semua tombol ikon memiliki `tooltip` / `Semantics`.
```

---

### TASK-28 · `[TRACK B]` Responsivitas Layout Ekstrem (Layar Kecil 320–360dp, Tablet/Web Split-View, & `textScaleFactor` 200%)
```text
Kerjakan TASK-28 dari docs/TASKS_ASTRA_MAX.md:

KONTEKS:
Banyak aplikasi Flutter mengalami `RenderFlex overflowed by XX pixels` saat ukuran font sistem Android dinaikkan ke 200% atau saat dibuka di layar lebar (tablet/web).

TUGAS:
1. Buat widget helper responsif `ResponsiveContentShell` di `lib/core/widgets/responsive_content_shell.dart` yang membatasi lebar konten maksimum (`maxWidth: 680` untuk form/feed, atau grid 2 kolom di layar `width >= 720`) agar tampilan di Tablet dan Chrome Web tetap proporsional.
2. Audit semua penggunaan `Row` dan `SizedBox(height: ...)` di `home_screen.dart`, `rewards_screen.dart`, `events_screen.dart`, `leaderboard_screen.dart`, dan `cleanup_verification_screen.dart`:
   - Ganti teks di dalam `Row` yang berpotensi panjang dengan `Flexible` / `Expanded`.
   - Ganti kartu dengan `height` tetap yang berisi teks menjadi `constraints: BoxConstraints(minHeight: ...)` agar kartu ikut membesar mengikuti ukuran font 200%.

FILE TARGET:
- `lib/core/widgets/responsive_content_shell.dart` (baru)
- Screen di `lib/features/**`

ACCEPTANCE CRITERIA:
- Tidak ada `RenderFlex overflowed` saat diuji pada ukuran layar `320x640` dengan `TextScaler.linear(2.0)`.
```

---

### TASK-29 · `[TRACK A]` Optimasi Performa, Caching, & Konfigurasi Build Release Android (`--split-per-abi`)
```text
Kerjakan TASK-29 dari docs/TASKS_ASTRA_MAX.md:

KONTEKS:
Optimasi aplikasi adalah poin penilaian eksplisit di kategori mobile SEVENT X. Kita juga perlu menyiapkan metrik teknis (ukuran APK per ABI, cold start, penghematan ukuran upload foto) yang bisa dikutip di slide presentasi.

TUGAS:
1. Periksa `android/app/build.gradle.kts`:
   - Pastikan label aplikasi di `AndroidManifest.xml` diubah dari `"zerosampah_flutter"` menjadi `"ZeroSampah"`.
   - Tambahkan permission `<uses-permission android:name="android.permission.CAMERA"/>` di `android/app/src/main/AndroidManifest.xml` agar `mobile_scanner` dan `image_picker` berjalan lancar di semua versi Android.
   - Konfigurasikan build release agar mendukung minify/shrink resources dengan aman.
2. Optimalkan rebuild widget di `HomeScreen` dan list panjang menggunakan `ListView.builder` + `const` constructor.
3. Buat skrip PowerShell `scripts/build_optimized_apk.ps1` yang menjalankan:
   `flutter build apk --release --split-per-abi --obfuscate --split-debug-info=build/debug-info`
   dan mencetak ukuran file `.apk` yang dihasilkan dalam MB.

FILE TARGET:
- `android/app/src/main/AndroidManifest.xml` (ubah)
- `android/app/build.gradle.kts` (ubah)
- `scripts/build_optimized_apk.ps1` (baru)

ACCEPTANCE CRITERIA:
- Nama aplikasi di launcher Android adalah `ZeroSampah` (bukan `zerosampah_flutter`).
- Permission kamera sudah terdaftar di `AndroidManifest.xml`.
- `flutter analyze` 0 error.
```

---

### TASK-30 · `[TRACK A]` Unit Tests & Widget Tests Inti (Termasuk Test Overflow Aksesibilitas 200%)
```text
Kerjakan TASK-30 dari docs/TASKS_ASTRA_MAX.md:

KONTEKS:
Saat ini `test/widget_test.dart` masih minimal. Memiliki rangkaian automated test yang menguji logika bisnis SDG 12, anti-fraud QR, ledger poin, dan ketahanan UI pada teks 200% akan menjadi bukti kualitas software engineering di depan juri HMSE Tel-U.

TUGAS:
Buat/perbarui test di folder `test/`:
1. `test/waste_taxonomy_test.dart`: menguji perhitungan harga, poin, dan faktor emisi CO₂e (`WasteStreamCategory`).
2. `test/smart_sort_parser_test.dart`: menguji parsing JSON response AI Scan & fallback saat format rusak.
3. `test/deposit_and_ledger_test.dart`:
   - Membuat tiket setoran QR,
   - Memverifikasi tiket sebagai operator -> memastikan poin dan saldo Rp bertambah sesuai berat aktual,
   - Mencoba memverifikasi QR yang sama untuk kedua kalinya -> memastikan ditolak (anti-replay),
   - Menukar reward -> memastikan saldo poin berkurang dan gagal jika poin tidak cukup.
4. `test/accessibility_overflow_test.dart`: me-render `DepositHubScreen` dan `RewardsScreen` di dalam `MediaQuery(data: MediaQueryData(size: Size(360, 800), textScaler: TextScaler.linear(2.0)))` dan memastikan tidak ada exception overflow.

FILE TARGET:
- `test/waste_taxonomy_test.dart` (baru)
- `test/smart_sort_parser_test.dart` (baru)
- `test/deposit_and_ledger_test.dart` (baru)
- `test/accessibility_overflow_test.dart` (baru)
- `test/widget_test.dart` (ubah)

ACCEPTANCE CRITERIA:
- `flutter test` lulus 100% (semua test hijau).
```

---

## FASE 7 — Fitur P1 Penguat Skor Juri (Kerjakan Setelah T01–T30 Selesai)

### TASK-31 · `[TRACK A]` Fitur F7: Leaderboard Komunitas (RT / Kelurahan / Kampus Purwokerto) Berbasis Kg per Kapita
```text
Kerjakan TASK-31 dari docs/TASKS_ASTRA_MAX.md:

KONTEKS:
Sesuai PRD Fitur F7, leaderboard individual saja kurang mencerminkan gerakan masyarakat (*Tech for Society*). Kita tambahkan peringkat antar-komunitas di Banyumas yang dihitung berdasarkan **kg sampah terpilah per 100 warga (per kapita)** agar adil bagi RT kecil dibanding kampus besar.

TUGAS:
Perbarui `lib/features/leaderboard/leaderboard_service.dart` dan `lib/features/leaderboard/leaderboard_screen.dart`:
1. Tambahkan toggle di bagian atas `LeaderboardScreen`:
   - **🏆 Peringkat Komunitas (RT / Kampus)** (default)
   - **👤 Peringkat Warga Individu**
2. Di Peringkat Komunitas:
   - Tampilkan 8 komunitas Purwokerto dari `banyumas_seed_data.dart` + data live setoran.
   - Tampilkan metrik: **Kg / 100 Warga**, **Total Kg Terpilah**, **CO₂e Dicegah**, dan badge komunitas user saat ini.
   - Sediakan tombol **"Pilih / Ganti Komunitas Saya"** agar user bisa bergabung ke RT atau Kampus Tel-U Purwokerto.

FILE TARGET:
- `lib/features/leaderboard/leaderboard_service.dart` (ubah)
- `lib/features/leaderboard/leaderboard_screen.dart` (ubah)

ACCEPTANCE CRITERIA:
- Setoran baru dari user langsung menaikkan total kg komunitasnya di Leaderboard Komunitas.
```

---

### TASK-32 · `[TRACK B]` Fitur F8: Upgrade Anti-Fraud di `CleanupVerificationScreen` (Validasi Jarak GPS & Timestamp Foto Before/After)
```text
Kerjakan TASK-32 dari docs/TASKS_ASTRA_MAX.md:

KONTEKS:
`CleanupVerificationScreen` sudah membandingkan foto Sebelum & Sesudah memakai Gemini Vision. Kita perkuat sisi rekayasa perangkat lunaknya dengan validasi metadata lokasi GPS & waktu pengambilan foto.

TUGAS:
Perbarui `lib/features/cleanup_verification/cleanup_verification_screen.dart` dan `waste_detection_models.dart`:
1. Saat foto SEBELUM diambil, simpan `beforeTimestamp` dan `beforePosition` (koordinat GPS).
2. Saat foto SESUDAH diambil, simpan `afterTimestamp` dan `afterPosition`, lalu hitung jarak meter antara kedua titik menggunakan `Geolocator.distanceBetween(...)`.
3. Tampilkan badge verifikasi berlapis di kartu hasil:
   - `✅ Lokasi GPS Cocok (Jarak < 50m)` (atau peringatan jika jarak terlalu jauh)
   - `✅ Urutan Waktu Valid`
   - `✅ Verifikasi Visual AI (Skor Kebersihan: XX/100)`
4. Saat disubmit, tambahkan poin ke `PointsLedgerNotifier` (mis. `+30 Poin` untuk cleanup terverifikasi).

FILE TARGET:
- `lib/features/cleanup_verification/waste_detection_models.dart` (ubah)
- `lib/features/cleanup_verification/cleanup_verification_screen.dart` (ubah)

ACCEPTANCE CRITERIA:
- Kartu hasil menampilkan 3 indikator anti-fraud (GPS, Timestamp, AI Vision) dan memberikan poin ke ledger saat disubmit.
```

---

### TASK-33 · `[TRACK A]` Fitur F9: Tantangan Mingguan *Reduce & Sort* (SDG 12.3 & 12.5)
```text
Kerjakan TASK-33 dari docs/TASKS_ASTRA_MAX.md:

KONTEKS:
SDG 12 bukan hanya soal *recycle*, tetapi juga **reduce** (pencegahan timbulan sampah di hulu) dan pengurangan sampah makanan (12.3).

TUGAS:
1. Buat `lib/features/challenges/weekly_challenge_service.dart` dan widget `WeeklyChallengeBanner` di `lib/features/challenges/weekly_challenge_widget.dart`:
   - Daftar 3 tantangan aktif mingguan:
     1. **Target SDG 12.3 — "Zero Food Waste Week"**: Setor minimal 2,0 kg sampah organik/sisa makanan untuk pakan maggot BSF (`Hadiah: +50 Poin`).
     2. **Target SDG 12.5 — "Minggu Tanpa Sachet"**: Scan & pilah minimal 3 jenis kemasan daur ulang (`Hadiah: +40 Poin`).
     3. **Gerakan Komunitas**: Lakukan 1x setoran QR di Bank Sampah/KSM Purwokerto minggu ini (`Hadiah: +30 Poin`).
   - Progress bar tiap tantangan otomatis ter-update dari histori setoran & scan user, dan tombol **"Klaim Bonus Poin"** aktif begitu target tercapai.
2. Pasang `WeeklyChallengeBanner` di Beranda (`HomeScreen`).

FILE TARGET:
- `lib/features/challenges/weekly_challenge_service.dart` (baru)
- `lib/features/challenges/weekly_challenge_widget.dart` (baru)
- `lib/features/home/home_screen.dart` (ubah)

ACCEPTANCE CRITERIA:
- Progress tantangan terhitung otomatis dari aksi nyata user dan bonus poin masuk ke `PointsLedgerNotifier` saat diklaim.
```

---

### TASK-34 · `[TRACK B]` Fitur F10: Antrean Offline (`OfflineQueueService`) & Banner Status Sinkronisasi
```text
Kerjakan TASK-34 dari docs/TASKS_ASTRA_MAX.md:

KONTEKS:
Di lapangan (bank sampah RT atau lokasi kerja bakti), sinyal seluler sering lemah. Tiket setoran QR dan laporan sampah harus bisa dibuat secara offline dan disinkronkan saat koneksi kembali.

TUGAS:
1. Buat `lib/core/offline/offline_queue_service.dart`:
   - Menyimpan daftar aksi tertunda (`pendingSyncCount`) ketika request ke backend gagal karena jaringan.
   - Menyediakan method `retrySyncAll()` yang mengirim ulang item di antrean.
2. Tambahkan chip/banner kecil yang informatif di Beranda jika ada item di antrean offline atau jika aplikasi berjalan dalam `Mode Demo Lokal`, lengkap dengan tombol `"Sinkronkan"`.

FILE TARGET:
- `lib/core/offline/offline_queue_service.dart` (baru)
- `lib/features/home/home_screen.dart` (ubah)

ACCEPTANCE CRITERIA:
- Jika jaringan mati saat buat tiket setor atau lapor sampah, aksi tetap tersimpan di aplikasi dan tidak hilang.
```

---

### TASK-35 · `[TRACK A]` Tombol "Reset & Siapkan Skenario Demo Juri" (1-Click Stage Preset)
```text
Kerjakan TASK-35 dari docs/TASKS_ASTRA_MAX.md:

KONTEKS:
Saat latihan presentasi dan saat tampil di depan juri SEVENT X, tim membutuhkan cara cepat untuk me-reset data demo ke kondisi awal skenario 3 menit (Rina sebagai warga RT 05 Karangpucung / Tel-U Purwokerto, memiliki 1 tiket siap setor, komunitas berada di peringkat #3 dan hanya butuh 2,0 kg lagi untuk naik ke peringkat #2!).

TUGAS:
1. Buat `DemoScenarioController` di `lib/core/data/demo_scenario_controller.dart`:
   - Method `resetToJudgeDemoPreset()` yang mengatur state awal sehingga:
     - Saldo awal Rina = `185 Poin` (cukup untuk ditukar hadiah, atau tambah 1 setoran lagi untuk tembus `>200 Poin` dan naik pangkat jadi `Juara ZeroWaste`!).
     - Komunitas Rina berada tipis `1,5 kg` di bawah peringkat #2, sehingga saat operator memverifikasi setoran `2,4 kg` di panggung, peringkat komunitas langsung naik dari `#3` ke `#2` secara live!
2. Tambahkan tombol **"🎬 Reset ke Skenario Demo Juri"** di dalam `DemoRoleSwitcherCard` pada menu Profil.

FILE TARGET:
- `lib/core/data/demo_scenario_controller.dart` (baru)
- `lib/features/home/widgets/demo_role_switcher_card.dart` (ubah)

ACCEPTANCE CRITERIA:
- 1 klik me-reset seluruh state demo ke posisi paling dramatis untuk presentasi 3 menit sesuai PRD Seksi 12.
```

---

### TASK-36 · `[TRACK B]` Dokumentasi Lomba: `README.md` Standar Juara, Panduan Demo 3 Menit, & Pemolesan Akhir Bahasa Indonesia
```text
Kerjakan TASK-36 dari docs/TASKS_ASTRA_MAX.md:

KONTEKS:
Juri Software Development akan memeriksa repo GitHub/bundle proyek dan `README.md`, serta menilai konsistensi antarmuka (masih ada beberapa teks Bahasa Inggris di `ReportScreen` dan `MapsScreen` seperti `'Waste Map'`, `'Report Waste'`, `'Tap to take a photo'`).

TUGAS:
1. Terjemahkan semua sisa string Bahasa Inggris di `lib/features/reports/report_screen.dart` dan `lib/features/maps/maps_screen.dart` ke Bahasa Indonesia yang ramah dan konsisten.
2. Tulis ulang `README.md` di root proyek agar tampil profesional untuk juri **SEVENT X Telkom University Purwokerto**:
   - Judul, Tagline, & Pemetaan **SDG 12 (Target 12.3, 12.5, 12.8)** + posisi melengkapi **Salinmas Banyumas**.
   - Arsitektur Sistem & Tech Stack (Flutter, Riverpod v3, Clerk Auth, Supabase Postgres/Edge Functions, Gemini Vision AI, QR Verification).
   - Keunggulan Penilaian Kategori Mobile: **Aksesibilitas (TalkBack, TTS Bahasa Indonesia, High Contrast, 200% Text Scaling)**, **Optimasi (Image Compression ≤300KB, Split-per-ABI)**, dan **Cross-Platform (Android, iOS, Web)**.
   - Cara Instalasi, Konfigurasi `.env`, dan Cara Menjalankan **Skenario Live Demo 3 Menit (Warga <-> Operator Bank Sampah)**.
3. Jalankan `flutter analyze` dan `flutter test` untuk memastikan seluruh proyek bersih 100%.

FILE TARGET:
- `lib/features/reports/report_screen.dart` (ubah)
- `lib/features/maps/maps_screen.dart` (ubah)
- `README.md` (ubah)

ACCEPTANCE CRITERIA:
- Seluruh UI aplikasi 100% berbahasa Indonesia.
- `README.md` lengkap, rapi, dan siap dinilai juri.
- `flutter analyze` 0 issues & `flutter test` semua hijau.
```
