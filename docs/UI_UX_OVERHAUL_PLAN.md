# ZeroSampah UI/UX Overhaul Master Plan (v2 — "Banyumas Botanical Craft")

> **Tujuan Dokumen:** Rencana eksekusi **end-to-end** yang lengkap, konkret, dan siap dikerjakan langsung oleh coding agent untuk merombak total desain UI/UX seluruh 27 file UI di `ZeroSampahFlutter` — mengubah tampilan prototipe wireframe Material default menjadi aplikasi **eco-fintech Indonesia modern yang rapi, hangat, kredibel, dan layak juara SEVENT X (Kategori Mobile, SDG 12)** tanpa merusak satupun alur backend, aksesibilitas 200%, demo offline, maupun test suite.

---

## Daftar Isi

1. [Diagnosis Audit: Kenapa UI/UX Saat Ini Terlihat Jelek](#1-diagnosis-audit-kenapa-uiux-saat-ini-terlihat-jelek)
2. [Arah Desain & Design System v2 ("Banyumas Botanical Craft")](#2-arah-desain--design-system-v2-banyumas-botanical-craft)
3. [Guardrails Wajib & Matriks Kompatibilitas Test](#3-guardrails-wajib--matriks-kompatibilitas-test)
4. [Master Context untuk Coding Agent](#4-master-context-untuk-coding-agent)
5. [Peta Fase, Dependensi & Paralelisasi (UI-01 s.d. UI-20)](#5-peta-fase-dependensi--paralelisasi-ui-01-sd-ui-20)
6. [Spesifikasi Task Detail (UI-01 – UI-20)](#6-spesifikasi-task-detail-ui-01--ui-20)
   - [Fase 1 — Fondasi Design System & Core UI Kit (UI-01 – UI-04)](#fase-1--fondasi-design-system--core-ui-kit-ui-01--ui-04)
   - [Fase 2 — Entry, Auth, App Shell & System Chrome (UI-05 – UI-07)](#fase-2--entry-auth-app-shell--system-chrome-ui-05--ui-07)
   - [Fase 3 — Pengalaman Inti Warga: Beranda, Pilah AI & EcoBot (UI-08 – UI-10)](#fase-3--pengalaman-inti-warga-beranda-pilah-ai--ecobot-ui-08--ui-10)
   - [Fase 4 — Ekonomi Sirkular: Setor QR, Selebrasi & Peta (UI-11 – UI-13)](#fase-4--ekonomi-sirkular-setor-qr-selebrasi--peta-ui-11--ui-13)
   - [Fase 5 — Komunitas, Kegiatan, Lapor, Verifikasi AI & Aksesibilitas (UI-14 – UI-17)](#fase-5--komunitas-kegiatan-lapor-verifikasi-ai--aksesibilitas-ui-14--ui-17)
   - [Fase 6 — Mode Operator, Polish & Gerbang Rilis QA (UI-18 – UI-20)](#fase-6--mode-operator-polish--gerbang-rilis-qa-ui-18--ui-20)
7. [Checklist Pelacakan Progres](#7-checklist-pelacakan-progres)

---

## 1. Diagnosis Audit: Kenapa UI/UX Saat Ini Terlihat Jelek

Hasil audit menyeluruh pada seluruh 27 file UI di `lib/` menemukan **10 akar masalah struktural** yang membuat aplikasi terasa seperti *developer CRUD wireframe*:

| # | Akar Masalah | Bukti Konkret di Codebase |
|---|---|---|
| 1 | **Tidak ada sistem tipografi** | `app_theme.dart:86` memakai `base.textTheme` mentah. Akibatnya layar hardcode `fontSize` acak (`11, 12, 13, 14, 16, 18, 20, 22, 24, 26, 28, 30`) di >55 lokasi. Judul seksi sejajar saja beda ukuran (`20` di operator, `22` di dashboard/deposit, `26` di events/leaderboard). |
| 2 | **Nol ritme spasi & permukaan datar** | `scaffoldBackgroundColor: Colors.white` + kartu putih + border `green100` menciptakan tampilan kaku seperti tabel HTML. `PageLayout` (`page_layout.dart:11-17`) **tidak memberi jarak vertikal antar-anak**, sehingga kartu, tombol, dan teks saling menempel atau ditambal `SizedBox` acak. |
| 3 | **Tema komponen M3 tidak dikonfigurasi** | `app_theme.dart` tidak memiliki tema untuk `Chip`, `ListTile`, `ExpansionTile`, `SnackBar`, `Dialog`, `BottomSheet`, `TabBar`, maupun `ProgressIndicator`. Di `create_event_screen.dart` (7×) dan `report_screen.dart` (3×), `border: OutlineInputBorder()` inline menimpa radius 14 tema dengan border kotak default 4px. |
| 4 | **Ketidakkonsistenan ekstrem antar-layar** | `login_screen.dart` (radius 28 + gradient card) dan `cleanup_verification_screen.dart` (8× container putih copy-paste radius 16 + 91 hardcoded `Colors.*`) kontras drastis dengan layar `PageLayout` yang super polos. Radius bercampur: `4, 8, 10, 11, 12, 14, 16, 18, 20, 24, 28`. |
| 5 | **Warna kategori & status tidak terbaca** | Seluruh 10 kategori di `waste_taxonomy.dart` sama-sama hijau (`green700/800/900`, `emerald600/700`, `teal500`). Sebaliknya, chart dashboard memakai `Colors.blue.shade700` (off-palette), sementara `cleanup_verification_screen.dart` memakai ~91 hardcoded `Colors.grey`/`orange`/`red` yang **mematahkan Mode Kontras Tinggi**. |
| 6 | **Bug struktural: Nested Scaffold & AppBar** | `community_hub_screen.dart` menanam `LeaderboardScreen`, `RewardsScreen`, dan `EventsScreen` (masing-masing punya `Scaffold` + `AppBar` sendiri) di dalam `TabBarView`, ditambah tombol penuh "Laporkan Sampah Liar" tepat di atas `AppBar` `EventsScreen` — menghasilkan header bertumpuk yang membingungkan. |
| 7 | **Tembok teks tergabung (` - `, `\n`) & data mentah** | Metrik kunci (Rp, kg, poin, CO₂e) digabung menjadi satu `Text` polos (`"0.65 kg - Rp2.730 - 13 poin"`). Tanggal tampil mentah (`toString().substring(0, 16)` di rewards, `d/m/yyyy` di events), koordinat GPS tampil mentah (`-7.4243123, 109.2345678`), berat operator tampil double mentah (`1.4999999`), dan Markdown EcoBot (`**EcoBot**`) muncul sebagai tanda bintang mentah. |
| 8 | **Loading, Error & Empty State kasar** | Loading hanya `LinearProgressIndicator` atau `CircularProgressIndicator` polos tanpa skeleton. Error hanya 1 baris `Text` tanpa tombol "Coba lagi". List kosong (events, reports, challenges, filtered maps) tidak menampilkan ilustrasi, panduan, maupun CTA. |
| 9 | **Kebocoran jargon developer & teks demo di mana-mana** | Istilah `"MVP"`, `"live"`, `"ledger"`, `"backend"`, `"kunci yang sama"`, `"demo 1 HP"`, `"Event"` (campur dengan `"Kegiatan"`), dan hint `"Bersih-Bersih Pantai Ancol, Jakarta Utara"` di aplikasi Banyumas! Ditambah `OfflineQueueBanner` selalu menampilkan bar abu-abu permanen di atas setiap tab saat mode demo, memakan ruang vertikal dan menduplikasi chip demo di dashboard. |
| 10 | **Hierarki aksi & alur UX lemah** | `ImpactDashboard` menaruh 4 tombol CTA setara di bawah 4 kartu stat tanpa 1 aksi utama yang menonjol. `DepositTicketScreen` me-rebuild seluruh layar setiap detik lewat `Timer.periodic`. `OperatorScanScreen` tidak punya reticle pemindai QR, tidak ada tombol tutup kamera, dan tidak ada konfirmasi sebelum kirim saldo/poin. `signup_screen.dart` adalah *dead code*. |

---

## 2. Arah Desain & Design System v2 ("Banyumas Botanical Craft")

ZeroSampah adalah aplikasi **ekonomi sirkular warga** (gabungan edukasi pilah sampah, bank sampah digital, dan dampak komunitas). Nuansanya harus terasa seperti **aplikasi consumer/fintech Indonesia kelas atas** (bersih, hangat, cepat dipindai, ramah warga berbagai usia, berwibawa untuk operator bank sampah) — **bukan** template hijau neon klise.

### 2.1 Arsitektur Warna & Permukaan

Gunakan sistem permukaan berlapis (*layered surface elevation*) alih-alih putih-di-atas-putih berborder hijau tebal:

| Peran Token | Light Mode (Default) | High Contrast Mode (`AppTheme.highContrast`) | Pemakaian |
|---|---|---|---|
| **Canvas (`scaffoldBg`)** | `#F6F8F5` *(Warm Alabaster Leaf)* | `#FFFFFF` | Latar belakang utama semua `Scaffold` |
| **Card (`surfaceCard`)** | `#FFFFFF` | `#FFFFFF` | Kartu utama, container konten |
| **Tinted Surface (`surfaceTinted`)** | `#EDF6F0` *(Soft Mint Mist)* | `#F2F7F3` | Highlight panel, tip box, preview, chip aktif |
| **Warm Surface (`surfaceWarm`)** | `#FAF7F0` *(Warm Sand)* | `#FFFBEB` | Banner poin/hadiah, highlight non-hijau |
| **Border Subtle (`borderSubtle`)** | `#E2EBE4` *(1px)* | `#14532D` *(1.5px)* | Hairline border kartu & divider |
| **Primary (`primary`)** | `#15803D` *(Forest Emerald)* | `#0B4A23` | Aksi utama, ikon aktif, progres |
| **Primary Deep (`primaryDeep`)** | `#14532D` *(Deep Canopy)* | `#052E16` | Hero card gradient start, heading utama |
| **Secondary (`secondary`)** | `#0D9488` *(Botanical Teal)* | `#0F5B54` | Seri chart anorganik, badge sekunder |
| **Accent Gold (`rewardGold`)** | `#D97706` / bg `#FEF3C7` | `#92400E` / bg `#FDE68A` | Poin, podium #1, tantangan, streak |
| **Text Primary (`textPrimary`)** | `#112217` *(Deep Pine Ink)* | `#000000` | Judul & angka utama (kontras > 13:1) |
| **Text Muted (`textMuted`)** | `#4B6053` *(Sage Slate)* | `#1F2937` | Subjudul, metadata, label (kontras ≥ 6.2:1 — lulus WCAG AA!) |
| **Success / Container** | `#15803D` / `#DCFCE7` | `#065F46` / `#D1FAE5` | Terverifikasi, organik, lolos AI |
| **Warning / Container** | `#B45309` / `#FEF3C7` | `#78350F` / `#FDE68A` | Menunggu, perlu cek GPS, hampir kedaluwarsa |
| **Danger / Container** | `#DC2626` / `#FEE2E2` | `#991B1B` / `#FECACA` | Error, sampah liar, kedaluwarsa, aksi hapus |
| **Info / Container** | `#0F766E` / `#CCFBF1` | `#115E59` / `#99F6E4` | Badge simulasi halus, tips, metodologi |

> [!IMPORTANT]
> **Aturan Keras Warna:** Tidak boleh ada `Colors.grey`, `Colors.blue`, `Colors.orange`, `Colors.red`, `Colors.green`, atau `Colors.white` hardcode untuk teks/kartu di layar fitur. Semua layar membaca `Theme.of(context).colorScheme` dan `context.semanticColors` (`ThemeExtension<AppSemanticColors>`). Pengecualian tunggal: latar putih murni `#FFFFFF` khusus di dalam kotak QR (`QrImageView`) agar kamera pemindai selalu bisa membaca kontras QR.

### 2.2 Warna Aksen Kategori Sampah (`waste_taxonomy.dart`)

Tetap **selalu pasangkan ikon + teks label** (aksesibilitas buta warna), namun bedakan warna tiap kategori agar mudah dipindai sekejap mata:

| Kategori (`WasteStreamCategory`) | Warna Utama (WCAG AA) | Tint Background | Ikon |
|---|---|---|---|
| `organikSisaMakanan` | `#15803D` (Forest Green) | `#DCFCE7` | `Icons.restaurant_outlined` |
| `organikKebun` | `#3F6212` (Olive Leaf) | `#ECFCCB` | `Icons.yard_outlined` |
| `plastikPet` | `#0284C7` (Sky Bottle) | `#E0F2FE` | `Icons.local_drink_outlined` |
| `plastikKeras` | `#0F766E` (Deep Teal) | `#CCFBF1` | `Icons.recycling_outlined` |
| `kertasKarton` | `#B45309` (Kraft Amber) | `#FEF3C7` | `Icons.description_outlined` |
| `logamKaleng` | `#475569` (Steel Slate) | `#F1F5F9` | `Icons.inventory_2_outlined` |
| `kacaBotol` | `#047857` (Bottle Jade) | `#D1FAE5` | `Icons.wine_bar_outlined` |
| `minyakJelantah` | `#A16207` (Golden Oil) | `#FEF9C3` | `Icons.oil_barrel_outlined` |
| `b3Elektronik` | `#B91C1C` (Hazard Crimson) | `#FEE2E2` | `Icons.battery_alert_outlined` |
| `residuSachet` | `#52525B` (Charcoal Zinc) | `#F4F4F5` | `Icons.delete_outline` |

### 2.3 Tipografi & Font Lokal (100% Offline-Safe)

- **Font Family Utama:** Bundel **Plus Jakarta Sans** (`Regular 400`, `Medium 500`, `SemiBold 600`, `Bold 700`) secara **lokal** di `assets/fonts/` (di-register di `pubspec.yaml`, dengan `Roboto` tetap dipertahankan sebagai fallback).
  - **DILARANG** memakai package `google_fonts` yang mengunduh font lewat HTTP saat runtime! `scripts/verify_web_demo.py` memblokir semua request eksternal (`externalRequests == 0`) dan mengecek piksel font tergambar di CanvasKit.
  - **Budget ukuran:** 4 file TTF Plus Jakarta Sans (atau subset Latin) hanya ~180–300 KB total — sangat aman di bawah target APK < 25 MB/ABI.
  - **Fallback plan bila file TTF Plus Jakarta Sans belum tersedia offline di lingkungan agent:** konfigurasi lengkap `TextTheme` di atas `Roboto` yang sudah ada di `assets/fonts/Roboto-*.ttf`, lalu sediakan slot `AppTheme.fontFamily` yang tinggal ditukar 1 konstanta begitu TTF Plus Jakarta Sans ditambahkan.
- **Skala Tipografi M3 Terstandar (`AppTheme`):**
  - `displaySmall`: `28sp`, `w700`, `height: 1.2`, `letterSpacing: -0.5` — angka hero utama (poin/kg/Rp), pakai `FontFeature.tabularFigures()`
  - `headlineMedium`: `24sp`, `w700`, `height: 1.25`, `letterSpacing: -0.4` — judul halaman utama
  - `headlineSmall`: `20sp`, `w700`, `height: 1.3`, `letterSpacing: -0.2` — judul kartu besar / dialog / nama lokasi
  - `titleLarge`: `18sp`, `w700`, `height: 1.3` — **SectionHeader** standar di seluruh aplikasi
  - `titleMedium`: `15sp`, `w600`, `height: 1.35` — judul item list / kartu
  - `titleSmall`: `14sp`, `w600`, `height: 1.35` — sub-header / label grup
  - `bodyLarge`: `15sp`, `w400`, `height: 1.5` — teks utama mudah dibaca
  - `bodyMedium`: `14sp`, `w400`, `height: 1.45` — isi kartu & deskripsi
  - `bodySmall`: `12.5sp`, `w400`, `height: 1.4` — caption, metadata, catatan metodologi
  - `labelLarge`: `14sp`, `w600`, `letterSpacing: 0.1` — label tombol & CTA
  - `labelMedium`: `12sp`, `w600`, `letterSpacing: 0.2` — chip, badge, tab
  - `labelSmall`: `11sp`, `w600`, `letterSpacing: 0.2` — label bottom nav & micro-badge

### 2.4 Grid Spasi, Radius, Elevasi & Gerakan (`lib/core/theme/design_tokens.dart`)

- **Spasi (`AppSpacing`):** `xxs = 4`, `xs = 8`, `sm = 12`, `md = 16`, `lg = 20`, `xl = 24`, `xxl = 32`.
- **Radius (`AppRadius`):** `xs = 8` (badge), `sm = 12` (input, tombol, thumbnail), `md = 16` (kartu standar & dialog), `lg = 20` (hero card), `xl = 24` (bottom sheet top & auth card), `pill = 999`.
- **Elevasi (`AppShadows`):** bayangan ambient sangat halus bertint hijau gelap (`Color(0x0D14532D)`, blur `16`, offset `(0, 4)`), otomatis `const []` saat `AppTheme.highContrast`.
- **Motion (`AppMotion`):** transisi halus `180ms` / `280ms` (`Curves.easeOutCubic`), **wajib** mengecek `MediaQuery.disableAnimationsOf(context)` untuk menonaktifkan animasi bagi pengguna sensitif gerak.

### 2.5 Panduan Copywriting & Format Indonesia

- **Register tunggal:** ramah-profesional memakai **"kamu"** / **"-mu"** (atau netral tanpa ganti-ganti antara "Anda" dan "kamu").
- **Hapus jargon developer dari UI pengguna:**
  - `"MVP"` → hapus atau ganti `"simulasi"` di badge halus
  - `"ledger"` → `"saldo poin"` / `"catatan poin"`
  - `"live"` → `"akun aktif"` / `"terverifikasi"` (kecuali jika ada test eksplisit — cek Bagian 3!)
  - `"backend"` → `"sistem pengelola"` / `"admin bank sampah"`
  - `"Event"` → `"Kegiatan"` di seluruh layar events
  - `"Pantai Ancol, Jakarta Utara"` → `"Alun-Alun Purwokerto / Sungai Pelus, Banyumas"`
  - `"kunci yang sama"` → `"permintaan yang sama"`
- **Pemisah terstandar:** gunakan `•` untuk metadata inline (bukan campur `-`, `·`, `—`), dan elipsis `…` tunggal.
- **Format angka & tanggal (`lib/core/utils/formatters.dart`):**
  - Rupiah: `Rp3.705` (titik ribuan)
  - Tanggal: `19 Nov 2026` / `19 November 2026, 08.30` (bukan `2026-11-19T08:30` atau `19/11/2026`)
  - Berat display: `1,50 kg` atau `0,65 kg` — **kecuali** string spesifik yang di-assert test (`core_screens_test.dart`, lihat Bagian 3!).

---

## 3. Guardrails Wajib & Matriks Kompatibilitas Test

> [!CAUTION]
> **JANGAN PERNAH melanggar salah satu aturan di tabel ini!** Setiap task WAJIB menjaga test suite hijau dan skrip verifikasi juri lulus 100%.

### 3.1 Kontrak Aksesibilitas & Responsivitas Global
1. **320dp × 640dp pada `textScaleFactor = 2.0` (200%):** Setiap layar di `test/core_screens_test.dart` dirender pada lebar 320dp dengan teks 2× lipat.
   - **DILARANG** memakai `Row` berisi banyak teks panjang tanpa `Expanded`/`Flexible` atau fallback `Wrap`/`LayoutBuilder`.
   - **DILARANG** memberi `height` tetap pada kartu yang berisi teks (gunakan `ConstrainedBox(minHeight: ...)`).
   - Grid 2-kolom (seperti metric tile / podium) **wajib** otomatis jatuh ke 1-kolom atau `Wrap` saat `maxWidth < 360` atau `textScale >= 1.5`.
2. **Touch target minimal `48×48 dp`** pada semua tombol, ikon interaktif, dan chip aksi.
3. **Semantik & Kontras:** Semua `IconButton` dan kartu interaktif memiliki `tooltip` / `Semantics(label: ...)`. Status tidak pernah hanya mengandalkan warna (selalu `ikon + teks`).
4. **Offline Web & Ukuran APK:**
   - **0 request jaringan eksternal** saat `python scripts/verify_web_demo.py` dijalankan (dilarang memakai CDN font atau gambar jaringan untuk UI dasar).
   - Jangan menambah dependency baru di `pubspec.yaml` bila bisa dibangun dengan Flutter SDK murni (`CustomPainter`, animasi implisit, `RichText`), agar `pubspec.lock` stabil dan APK tetap `< 25 MB` per ABI.

### 3.2 Matriks Assertion Test Eksisting (Wajib Dipertahankan / Disinkronkan Hati-Hati)

| File Test / Script | Widget / String / Struktur yang Di-Assert | Aturan bagi Agent |
|---|---|---|
| `test/core_screens_test.dart` | Constructor tanpa argumen wajib (`const AiScanSortScreen()`, `ImpactDashboard()`, `LeaderboardScreen()`, `WeeklyChallengeBanner()`, `RewardsScreen()`, `EventsScreen()`, `CleanupVerificationScreen()`, `ReportScreen()`, `AccessibilitySettingsScreen()`, `DepositHubScreen()`, `OperatorScanScreen()`, `OperatorDashboardScreen()`) | Semua parameter baru (misal `embedded`) **wajib opsional dengan default `false`**. |
| `test/core_screens_test.dart` (`AI`) | `find.text('Coba contoh demo')`, `find.text('Contoh simulasi')`, `find.byTooltip('Koreksi Botol Air Mineral PET')`, `AlertDialog` + `TextFormField` + `find.text('Simpan')`, `find.text('Botol Air Mineral PET')`, `find.text('Botol Plastik PET')`, `find.text('0.65 kg - Rp2.730 - 13 poin (estimasi)')`, `find.text('Lanjut buat tiket setoran')` | Pertahankan string & tooltip ini persis (atau jika memecah format estimasi item di UI-09, update juga 1 baris ekspektasi test terkait **hanya** jika tetap menyajikan angka yang sama persis — rekomendasi: pertahankan baris ringkasan ini sebagai subtitle ramah-screen-reader agar test tidak pecah!). |
| `test/core_screens_test.dart` (`Setoran`) | `DepositHubScreen.initialDropPointId`, `TextField` dengan `decoration.labelText == 'Botol Plastik PET (kg)'` & teks `'0.65'`, teks `'Berat dan nilai akhir ditentukan setelah penimbangan operator.'`, `find.textContaining('Estimasi Rp3.705')` | Pertahankan format `labelText: '${category.label} (kg)'`, disclaimer persis, dan ringkasan mengandung `'Estimasi Rp...'`. |
| `test/core_screens_test.dart` (`Peringkat`) | `find.text('Warga individu')` (dapat di-tap), `find.textContaining('nama samaran')` | Pastikan label `'Warga individu'` ada di toggle/segmented button dan catatan privasi tetap menyebut `'nama samaran'`. |
| `test/cleanup_evidence_test.dart` | Public widget `CleanupEvidenceCard(evidence:, visualResult:)` menampilkan `find.textContaining('GPS perlu diperiksa')`, `find.text('Urutan waktu valid')`, `find.text('Verifikasi visual AI: 90/100')` dan lulus 320dp/200% | Pertahankan nama kelas, parameter constructor, dan 3 pola teks tersebut; bungkus bagian dalamnya dengan kartu berdesain baru. |
| `test/widget_test.dart` | Layar setup: `'Konfigurasi diperlukan'`, `'CLERK_PUBLISHABLE_KEY'`, `'SUPABASE_URL'`, `'SUPABASE_ANON_KEY'`, `'DEMO_MODE'`, `SingleChildScrollView`. Launcher demo: `'Coba demo tanpa internet'`. Aksesibilitas: tooltip `'Pengaturan aksesibilitas'`, teks `'Kontras tinggi'`, `'200%'`, `'Bantuan suara otomatis'`, **tepat 2 `SwitchListTile`** urutan `[highContrast, autoSpeak]`, `ChoiceChip` dengan `'200%'`, dan `AppTheme.highContrast.colorScheme.primary`. | Jangan ganti 2 `SwitchListTile` menjadi `Switch` kustom, jangan tambah `SwitchListTile` ke-3, jangan ganti `ChoiceChip` skala teks menjadi `SegmentedButton`, dan jangan ubah `AssetManifest` test tanpa memastikan `widget_test.dart` tetap hijau! |
| `test/demo_scenario_test.dart` | `'Coba demo tanpa internet'`, tipe `HomeScreen`, tooltip `'Profil dan skenario demo'`, teks `'Reset ke Skenario Demo Juri'` | Pertahankan tooltip & label tombol reset demo di dalam bottom sheet profil demo. |
| `test/navigation_test.dart` | `HomeNavigationBar`, tepat 5 `NavigationDestination` (warga) / 3 (operator), label `'Komunitas'` & `'Beranda Warga'` tidak wrap (`didExceedMaxLines == false`) di 360dp (1× dan 2×) | Tetap gunakan `NavigationBar` + `NavigationDestination` di dalam `HomeNavigationBar`. |
| `scripts/verify_web_demo.py` | `'Coba demo tanpa internet'`, tab `'Pilah AI'`, loading `'Mengenali foto dan menyiapkan panduan pilah...'`, `'Galeri'`, `'Belum ada hasil pemilahan'`, `'Pilih manual'`, `'Tambah jenis sampah'`, `'Pengaturan aksesibilitas'`, `'Aksesibilitas'`, `'200%'`, `externalRequests == 0`, CanvasKit painted pixels | Pertahankan seluruh label & teks loading persis dan **0 request eksternal**. |

### 3.3 Aturan Isolasi Logika vs UI (Anti-Regresi)
Enam layar berikut memiliki *coupling* tinggi antara logika bisnis dan widget UI:
1. `lib/features/ai_scan/ai_scan_sort_screen.dart` (pick/compress/classify/timing/TTS)
2. `lib/features/deposit/deposit_hub_screen.dart` (kg parsing, Realtime listener, `DepositTicketScreen` + `depositStatusLabel` yang diimpor `operator_scan_screen.dart`)
3. `lib/features/operator/operator_scan_screen.dart` (role filter, upload + verify)
4. `lib/features/operator/operator_dashboard_screen.dart` (agregasi harian, tarif)
5. `lib/features/cleanup_verification/cleanup_verification_screen.dart` (step machine 1286 baris, payload JSON report)
6. `lib/core/offline/offline_queue_banner.dart` (timer retry & `WidgetsBindingObserver` background sync)

**Aturan Wajib:** Pisahkan komponen presentasional murni (*stateless widgets* yang menerima data & callback) ke sub-folder `widgets/` di masing-masing fitur. **Jangan mengubah kontrak Riverpod provider, payload Supabase, idempotency key, atau timing instrumentation (`ScanRequestTiming`) saat mengerjakan restyling UI.**

---

## 4. Master Context untuk Coding Agent

Copas blok ini sekali di awal setiap sesi baru sebelum menjalankan task `UI-XX`:

```text
Kamu adalah Senior Flutter UI/UX Engineer yang mengerjakan perombakan desain ZeroSampahFlutter berdasarkan spesifikasi tertulis dan alur aplikasi:
- docs/UI_UX_OVERHAUL_PLAN.md
- Layar Flutter yang dijalankan dengan data demo warga dan operator.

Aturan Teknis & Desain Wajib:
1. Baca Bagian 2 (Design System v2), Bagian 3 (Guardrails & Matriks Test), dan spesifikasi task. Sesuai arahan pemilik proyek, lewati gambar contoh di docs/ui_mockups/. Nilai hierarki tindakan, keterbacaan data, dan responsivitas pada hasil render aplikasi.
2. State management memakai flutter_riverpod v3 (Notifier/AsyncNotifier/FutureProvider). JANGAN ubah kontrak backend Supabase/Clerk/Edge Function atau memutus logic di State.
3. JANGAN hardcode warna (Colors.grey/blue/orange/red/green/white) atau fontSize mentah di layar fitur; gunakan Theme.of(context).colorScheme, Theme.of(context).textTheme, context.semanticColors (AppSemanticColors), AppSpacing, dan AppRadius.
4. JANGAN tambah dependency pihak ketiga di pubspec.yaml (termasuk google_fonts CDN) — seluruh aset/font harus 100% lokal/offline. Gunakan Material Icons (`Icons.*_rounded`), bukan emoji mentah seperti di HTML pratinjau.
5. Semua layar WAJIB lulus tampilan 320x640dp pada textScaleFactor 2.0 (200%) tanpa overflow, touch target >= 48dp, tooltip/Semantics lengkap, dan tampil kontras penuh pada AppTheme.highContrast.
6. Setelah menyelesaikan 1 task:
   - Jalankan `flutter analyze` (wajib 0 error / 0 warning baru).
   - Jalankan `flutter test` (wajib 100% hijau).
   - Centang progres di docs/UI_UX_OVERHAUL_PLAN.md (jika diminta) dan ringkas file yang dibuat/diubah.
```

---

## 5. Peta Fase, Dependensi & Paralelisasi (UI-01 s.d. UI-20)

Fase 1 harus selesai **berurutan terlebih dahulu** karena menjadi fondasi token & komponen bersama. Mulai Fase 2 ke atas, task di dalam fase yang sama **dapat dikerjakan paralel** (Track A & Track B) karena menyentuh folder fitur yang saling terpisah.

```mermaid
flowchart TD
  P1["Fase 1: Fondasi Design System (UI-01 -> UI-02 -> UI-03 -> UI-04)"]
  P2A["UI-05: Entry & Auth"]
  P2B["UI-06: Nav Shell & Profile"]
  P2C["UI-07: Offline Sync & Banner"]
  P3A["UI-08: Home Dashboard & Challenges"]
  P3B["UI-09: AI Scan & Sort"]
  P3C["UI-10: EcoBot Chat"]
  P4A["UI-11 & UI-12: Deposit QR & Celebration"]
  P4B["UI-13: Drop-Point Maps"]
  P5A["UI-14: Community, Leaderboard & Rewards"]
  P5B["UI-15: Events & Create Event"]
  P5C["UI-16: Reports & AI Cleanup"]
  P5D["UI-17: Accessibility Settings"]
  P6A["UI-18: Operator Scan & Weigh"]
  P6B["UI-19: Operator Dashboard"]
  P7["UI-20: Cross-App QA, High Contrast & Release Gate"]

  P1 --> P2A & P2B & P2C
  P2B --> P3A & P5A
  P2C --> P3A
  P1 --> P3B & P3C & P4A & P4B & P5B & P5C & P5D & P6A & P6B
  P2A & P3A & P3B & P3C & P4A & P4B & P5A & P5B & P5C & P5D & P6A & P6B --> P7
```

| Fase | Track A (Core / Warga) | Track B (Sekunder / Operator) | Estimasi Dampak Visual |
|---|---|---|---|
| **Fase 1 — Fondasi** | `UI-01` → `UI-02` → `UI-03` | `UI-04` (setelah `UI-01`) | Mengubah warna dasar, font, kartu, dan input seluruh app sekaligus |
| **Fase 2 — Shell & Entry** | `UI-05` (Entry & Auth), `UI-06` (Nav & Profile) | `UI-07` (Offline Banner decoupled) | Menghilangkan bar abu-abu permanen & merapikan kesan pertama |
| **Fase 3 — Alur Inti Warga** | `UI-08` (Dashboard + Challenges), `UI-09` (AI Scan) | `UI-10` (EcoBot Chat + Markdown) | Mengangkat layar utama yang paling lama dilihat juri |
| **Fase 4 — Ekonomi Sirkular** | `UI-11` (Deposit Hub + Boarding Pass QR), `UI-12` (Celebration) | `UI-13` (Maps + Legend + Sheet) | Mengubah flow setoran QR menjadi pengalaman fintech yang meyakinkan |
| **Fase 5 — Komunitas & Aksi** | `UI-14` (Fix Nested Scaffold + Leaderboard + Rewards), `UI-15` (Events) | `UI-16` (Reports + Cleanup 91-color overhaul), `UI-17` (Accessibility) | Menghapus bug double AppBar & menghidupkan High Contrast di semua layar |
| **Fase 6 — Operator & QA** | `UI-18` (Operator Scanner POS), `UI-19` (Operator Dashboard) | `UI-20` (Grep Audit + Expanded Tests + Web & APK Release Check) | Menyempurnakan demo 2-HP Warga ↔ Operator & mengunci kualitas rilis |

---

## 6. Spesifikasi Task Detail (UI-01 – UI-20)

---

### Fase 1 — Fondasi Design System & Core UI Kit (`UI-01` – `UI-04`)

#### `UI-01` · Design Tokens, `AppSemanticColors`, Tipografi & Full M3 Theme
**File target:**
- Buat: `lib/core/theme/design_tokens.dart`
- Buat: `lib/core/theme/app_semantic_colors.dart`
- Ubah: `lib/core/theme/app_theme.dart`
- Ubah: `lib/core/constants/waste_taxonomy.dart`
- Opsional (jika TTF lokal tersedia): `assets/fonts/PlusJakartaSans-*.ttf` + `pubspec.yaml`

**Spesifikasi pekerjaan:**
1. Buat `lib/core/theme/design_tokens.dart`:
   - `AppSpacing`: `xxs=4, xs=8, sm=12, md=16, lg=20, xl=24, xxl=32`, plus helper `EdgeInsets` standar (`pagePadding`, `cardPadding`, `sheetPadding`).
   - `AppRadius`: `xs=8, sm=12, md=16, lg=20, xl=24, pill=999` + helper `BorderRadius.circular(...)`.
   - `AppShadows`: `card(BuildContext)` (halus `0x0D14532D` blur 16 offset `(0,4)` di light, kosong di highContrast), `hero`, `stickyBar`.
   - `AppMotion`: `fast=160ms`, `normal=260ms`, `slow=400ms`, `curve=Curves.easeOutCubic`, helper `Duration effectiveDuration(BuildContext, Duration)` yang mengembalikan `Duration.zero` jika `MediaQuery.disableAnimationsOf(context)`.
2. Buat `lib/core/theme/app_semantic_colors.dart` sebagai `ThemeExtension<AppSemanticColors>` dengan `copyWith`, `lerp`, dan extension `BuildContext.semanticColors`:
   - Token lengkap untuk **Light** dan **High Contrast**: `canvas`, `surfaceCard`, `surfaceTinted`, `surfaceWarm`, `borderSubtle`, `textPrimary`, `textMuted`, `success`, `successContainer`, `onSuccessContainer`, `warning`, `warningContainer`, `onWarningContainer`, `danger`, `dangerContainer`, `onDangerContainer`, `info`, `infoContainer`, `onInfoContainer`, `rewardGold`, `rewardGoldContainer`, `onRewardGoldContainer`, `chartOrganic`, `chartInorganic`, `isHighContrast`.
3. Perbarui `lib/core/theme/app_theme.dart`:
   - Pertahankan kelas `AppColors` (kompatibilitas mundur) dan tambahkan warna permukaan baru (`canvas = Color(0xFFF6F8F5)`, `surfaceTinted = Color(0xFFEDF6F0)`, `surfaceWarm = Color(0xFFFAF7F0)`, `borderSubtle = Color(0xFFE2EBE4)`, `ink = Color(0xFF112217)`, `slateMuted = Color(0xFF4B6053)`, `amber600 = Color(0xFFD97706)`, `amber100 = Color(0xFFFEF3C7)`, `teal600 = Color(0xFF0D9488)`).
   - Tambahkan `heroGradient` (`#14532D` → `#166534` → `#0F766E`, diagonal `topLeft` → `bottomRight`) dan `goldGradient` (`#B45309` → `#D97706`).
   - Definisikan fungsi `_buildTextTheme(TextTheme base, Color ink, Color muted)` yang mengisi lengkap semua 12 role `TextTheme` sesuai Bagian 2.3 (dengan `FontFeature.tabularFigures()` pada `displaySmall` dan helper `TextStyle tabularNumbers(TextStyle)`).
   - Pastikan **keduanya** (`AppTheme.light` dan `AppTheme.highContrast`) mendaftarkan `extensions: [AppSemanticColors.light / .highContrast]` dan mengonfigurasi lengkap:
     - `scaffoldBackgroundColor`: `#F6F8F5` (light) / `#FFFFFF` (highContrast)
     - `appBarTheme`: `centerTitle: false` (modern mobile alignment, atau konsisten bersih) dengan `titleTextStyle` dari `titleLarge`, `scrolledUnderElevation: 0.5`, `surfaceTintColor: Colors.transparent`
     - `cardTheme`: putih, elevation `0`, radius `AppRadius.md` (16), border `borderSubtle` (`1px` light / `1.5px` highContrast), `margin: EdgeInsets.zero` (agar tidak ada margin 4px misterius!)
     - `inputDecorationTheme`: filled putih/mint-tipis, radius `AppRadius.sm` (12), padding nyaman `16×14`, border `borderSubtle`, focused border `primary` 2px, error border `danger`
     - `filledButtonTheme`, `elevatedButtonTheme`, `outlinedButtonTheme`, `textButtonTheme`: `minimumSize: Size(48, 48)`, radius `AppRadius.sm` (12), padding `16×14`, `textStyle` `labelLarge`
     - `chipTheme`: radius `AppRadius.pill` atau `10`, selected tint `surfaceTinted` + border `primary`, label `labelMedium`, `side` halus
     - `listTileTheme`: radius `AppRadius.sm`, `contentPadding: EdgeInsets.symmetric(horizontal: 16, vertical: 6)`
     - `expansionTileTheme`: `shape: const Border()`, `collapsedShape: const Border()`, icon color `primary`
     - `dialogTheme`: radius `AppRadius.lg` (20), background `surfaceCard`, `surfaceTintColor: Colors.transparent`
     - `bottomSheetTheme`: radius atas `AppRadius.xl` (24), background `surfaceCard`, `showDragHandle: true`, `dragHandleColor: borderSubtle`
     - `snackBarTheme`: `behavior: SnackBarBehavior.floating`, radius `AppRadius.sm`, background `ink`, teks putih
     - `tabBarTheme`: `dividerColor: borderSubtle`, `indicatorSize: TabBarIndicatorSize.tab`, `labelStyle` `labelLarge`
     - `progressIndicatorTheme`: `borderRadius: BorderRadius.circular(999)`, `linearMinHeight: 8`, `linearTrackColor: surfaceTinted`
     - `dividerTheme`: `color: borderSubtle`, `thickness: 1`, `space: 1`
   - Jaga `AppTheme.highContrast.colorScheme.primary` tetap deterministik (`AppColors.green900`) agar `test/widget_test.dart:154-155` tetap lulus!
4. Perbarui `lib/core/constants/waste_taxonomy.dart`:
   - Perbarui properti `color` pada enum `WasteStreamCategory` sesuai palet 10 warna distingtif WCAG-AA di Bagian 2.2, dan tambahkan getter `Color get tintColor` untuk background badge/ikonnya.
   - **Jangan ubah** `id`, `label`, `sdgTarget`, harga/poin/CO₂e, maupun rumus `_calculateImpact`.

**Verifikasi:** `flutter analyze && flutter test`

---

#### `UI-02` · Utilitas Format Indonesia, `PageLayout` v2 & Hapus Dead Code
**File target:**
- Buat: `lib/core/utils/formatters.dart`
- Ubah: `lib/core/widgets/page_layout.dart`
- Ubah: `lib/core/widgets/responsive_content_shell.dart`
- Hapus: `lib/features/auth/signup_screen.dart`

**Spesifikasi pekerjaan:**
1. Buat `lib/core/utils/formatters.dart` (pure Dart, tanpa dependency `intl` tambahan):
   - `formatRupiah(num value)` → `'Rp3.705'` (re-export dari `page_layout.dart` agar semua import lama tetap jalan).
   - `formatKg(double value, {int decimals = 2, bool idDecimal = true})` → `'1,50 kg'` (atau `'1.50 kg'` saat `idDecimal: false` untuk baris yang di-assert test).
   - `formatCo2e(double value)` → `'2,40 kg CO₂e'`.
   - `formatPoints(num value)` → `'185 poin'` (dengan pemisah ribuan titik bila ≥ 1.000).
   - `formatTanggal(DateTime date, {bool shortMonth = true})` → `'19 Nov 2026'` / `'19 November 2026'` (menggantikan `_formatDate` di `create_event_screen.dart`, `${d}/${m}/${y}` di `events_screen.dart`, dan `substring(0, 16)` di `rewards_screen.dart`).
   - `formatTanggalWaktu(DateTime date)` → `'19 Nov 2026 • 08.30'`.
   - `formatDistance(double km)` → `'< 100 m'` / `'450 m'` / `'1,2 km'`.
   - `formatCoordinatesFriendly(double lat, double lng)` → `'Sekitar -7,424°, 109,235°'` (maksimal 3 desimal, rapi).
   - `parseWeightKg(String raw)` & `validateWeightKg(String? raw)` → menyatukan 4 duplikasi parser/validator kg dari `deposit_hub_screen.dart` dan `operator_scan_screen.dart`!
2. Perbarui `lib/core/widgets/page_layout.dart`:
   - Tambahkan parameter opsional pada `PageLayout`: `double gap = AppSpacing.md`, `EdgeInsetsGeometry padding = const EdgeInsets.fromLTRB(16, 12, 16, 28)`, `ScrollPhysics? physics`, `Widget? header` (opsional full-bleed / constrained di paling atas), `Future<void> Function()? onRefresh` (bila diisi, bungkus otomatis dengan `RefreshIndicator`).
   - Gunakan `ListView.separated` dengan `separatorBuilder: (_, _) => SizedBox(height: gap)` (atau hanya menyisipkan gap antar widget non-`SizedBox.shrink()`), sehingga **seluruh layar langsung punya ritme spasi 16px yang bernapas** tanpa tumpang tindih!
   - Perbarui `InfoCard` agar mendukung opsional `EdgeInsetsGeometry? padding`, `Color? backgroundColor`, `Color? borderColor`, `VoidCallback? onTap`, serta shadow lembut dari `AppShadows.card(context)`.
3. Perbarui `lib/core/widgets/responsive_content_shell.dart`:
   - Pertahankan `maxWidth = 680`, tambahkan kenyamanan alignment pada tablet/web (misal layar > 900px tetap terpusat rapi).
4. Hapus `lib/features/auth/signup_screen.dart` (verifikasi 0 referensi dengan grep terlebih dahulu).

**Verifikasi:** `flutter analyze && flutter test`

---

#### `UI-03` · Shared UI Kit Bagian 1 (Cards, Headers, Metrics, Badges & Banners)
**File target:**
- Buat barrel export: `lib/core/widgets/ui_kit.dart`
- Buat komponen di `lib/core/widgets/ui_kit/`:
  - `app_surface_card.dart`
  - `hero_summary_card.dart`
  - `section_header.dart`
  - `stat_tile.dart`
  - `status_badge.dart`
  - `waste_category_badge.dart`
  - `info_banner.dart`

**Spesifikasi komponen (semua wajib aman pada 320dp × 200% text):**
1. `AppSurfaceCard`: kartu standar v2 (`surfaceCard` / `surfaceTinted` / `surfaceWarm`), radius `16`, hairline `borderSubtle`, shadow lembut (0 di highContrast), opsional `onTap` dengan `InkWell` clipped, opsional `accentStripColor` di sisi kiri atau atas.
2. `HeroSummaryCard`: kartu gradien (`AppColors.heroGradient` atau `goldGradient`, fallback solid deep color di High Contrast) dengan motif lingkaran organik lembut via `CustomPainter` (bukan gambar berat), slot `eyebrow` (misal badge demo/lokasi), `title`, `bigMetric`, `subtitle`, dan `footer` / `action`.
3. `PageHeader` & `SectionHeader`:
   - `PageHeader(title, subtitle, trailing?)` — memakai `headlineMedium` + `bodyMedium` muted, spasi vertikal 4px.
   - `SectionHeader(title, subtitle?, actionLabel?, onAction?, icon?)` — memakai `titleLarge` + opsional `TextButton` kanan (otomatis `Wrap` bila teks 200% terlalu lebar!).
4. `StatTile` & `ResponsiveMetricGrid`:
   - `StatTile(icon, value, label, accentColor?, tintColor?, caption?)`: ikon dalam kotak bulat/rounded `36×36` bertint warna, angka besar `headlineSmall` + `tabularFigures`, label `bodySmall` muted.
   - `ResponsiveMetricGrid(children, minTileWidth = 148)`: memakai `LayoutBuilder` untuk menampilkan **2 kolom rata tinggi** di layar standar (≥ 340dp pada scale normal) dan **otomatis jatuh ke 1 kolom** saat `textScale >= 1.5` atau layar sempit (< 340dp) — anti overflow total!
5. `StatusBadge` & `DemoPill`:
   - `StatusBadge(label, icon, tone: StatusTone.success | warning | danger | info | neutral | gold)` — selalu menampilkan `icon + label` (WCAG non-color-only), background container + border lembut + teks kontras tinggi, `Flexible` teks agar tidak pernah overflow di 200%.
   - `DemoPill({String label = 'Mode simulasi'})` — pill ringkas, elegan, konsisten menggantikan ~15 teks disclaimer mentah di seluruh app.
6. `WasteCategoryBadge`: menampilkan kotak ikon berwarna khas kategori (`category.tintColor` + `category.color`) + label kategori + opsional sublabel `sdgTarget` / tarif Rp/kg.
7. `InfoBanner`: pengganti teks error/peringatan polos — mendukung varian `info`, `warning`, `danger`, `success`, `demo`, dengan ikon kiri, pesan utama, opsional pesan sekunder, dan tombol aksi kanan/bawah.

**Verifikasi:** `flutter analyze && flutter test` + tambah unit/widget smoke test singkat untuk `ResponsiveMetricGrid` & `StatusBadge` pada 320dp × 200%.

---

#### `UI-04` · Shared UI Kit Bagian 2 (States, Buttons, Media, Code Copy & Dialogs)
**File target:**
- Buat di `lib/core/widgets/ui_kit/`:
  - `async_state_views.dart` (`SkeletonBox`, `SkeletonCardList`, `AppErrorView`, `AppEmptyView`)
  - `busy_button.dart` (`BusyFilledButton`, `BusyOutlinedButton`, + perbarui `GradientButton` di `app_theme.dart`)
  - `photo_capture_card.dart`
  - `code_copy_box.dart`
  - `label_value_row.dart`
  - `sticky_bottom_action_bar.dart`
  - `app_confirm_dialog.dart`
- Update export di `lib/core/widgets/ui_kit.dart`

**Spesifikasi komponen:**
1. `async_state_views.dart`:
   - `SkeletonBox(height, width?, radius)`: animasi shimmer/pulse halus dengan `AnimationController` (statis bila `disableAnimationsOf(context)`).
   - `SkeletonCardList(count: 3)`: pengganti `LinearProgressIndicator` / `CircularProgressIndicator` polos di seluruh feed.
   - `AppErrorView(title, message, onRetry?)`: kartu ramah dengan ikon warning dalam lingkaran bertint, pesan manusiawi (bukan raw exception), dan tombol `FilledButton.tonalIcon("Coba lagi")`.
   - `AppEmptyView(icon, title, description, actionLabel?, onAction?)`: ilustrasi ikon bertint lembut, judul `titleMedium`, deskripsi `bodyMedium` muted, dan tombol CTA opsional.
2. `busy_button.dart` & `GradientButton` v2:
   - `BusyFilledButton` / `BusyOutlinedButton`: saat `busy == true`, menonaktifkan tombol dan menampilkan spinner `18×18` rapi di sebelah label busy (tidak sekadar mengganti teks tanpa indikator).
   - Upgrade `GradientButton` (`app_theme.dart`): tambahkan `busy`, `minHeight: 50`, `AppRadius.sm` (12), high-contrast fallback solid `AppColors.green900` tanpa shadow, dan dukungan teks multi-baris aman di 200%.
3. `PhotoCaptureCard`: satu komponen terpadu untuk `ReportScreen`, `CleanupVerificationScreen`, dan `AiScanSortScreen`:
   - Keadaan kosong: dropzone bergaris putus-putus (*dashed border* via `CustomPainter`) bertint `surfaceTinted`, ikon kamera dalam lingkaran emerald, judul ajakan, subtitle tips foto jelas, dan tombol "Ambil Foto" / "Galeri".
   - Keadaan terisi: foto dibingkai radius `16` dengan rasio/tinggi adaptif (`ConstrainedBox(maxHeight: 240)`), overlay badge sudut "Foto siap" + tombol jelas **"Ambil ulang"** (touch target ≥ 48dp, `tooltip` lengkap) dan opsional **"Hapus"**.
   - Keadaan error validasi: border `danger` + teks helper inline di bawah kartu.
4. `CodeCopyBox`: menampilkan kode tiket/voucher dalam kotak monospace bertint (`surfaceTinted`, `borderSubtle`) + tombol salin 48dp dengan umpan balik `SnackBar("Kode disalin ke papan klip")` otomatis.
5. `LabelValueRow` & `PassFailRow`: baris label-nilai responsif (`Row` pada lebar normal, otomatis fallback `Column` bila `textScale >= 1.6` agar tidak pernah sesak di 320dp!).
6. `StickyBottomActionBar`: bar bawah terpadu (`surfaceCard` + hairline top border + `AppShadows.stickyBar` + `SafeArea(top: false)`) yang mendukung tombol sekunder opsional + tombol primer lebar.
7. `showAppConfirmDialog`: helper dialog konfirmasi terstandar (`destructive: true/false`, ikon header, judul, pesan jelas, tombol "Batal" + tombol konfirmasi berwarna semantik).

**Verifikasi:** `flutter analyze && flutter test`

---

### Fase 2 — Entry, Auth, App Shell & System Chrome (`UI-05` – `UI-07`)

#### `UI-05` · Pengalaman Entry, Launcher Demo, Setup & Login Screen
**File target:**
- Buat: `lib/core/widgets/ui_kit/brand_logo.dart`
- Ubah: `lib/features/auth/login_screen.dart`
- Ubah: `lib/main.dart` (`DemoEntryApp`, `_SetupNeededApp`)

**Spesifikasi pekerjaan:**
1. Buat `BrandLogo(size, showWordmark, showTagline)`:
   - Tile ikon daun/daur ulang dalam kotak gradien `AppColors.logoGradient` radius `16` dengan border highlight tipis, diikuti wordmark `"ZeroSampah"` dalam warna `primaryDeep` (`fontWeight: w800`, letterSpacing `-0.5`), konsisten dipakai di Launcher, Login, dan AppBar.
2. Redesign `lib/features/auth/login_screen.dart`:
   - **Perbaiki urutan terbalik:** tampilkan `BrandLogo` di atas, baru subjudul ramah `"Masuk untuk mulai memilah, setor QR, dan pantau dampakmu"` di bawahnya (ganti "Anda" → "kamu").
   - Bungkus seluruh konten dengan `ResponsiveContentShell(maxWidth: 440)` agar di tablet/web tidak melebar penuh layar!
   - Kartu auth memakai `AppSurfaceCard` radius `AppRadius.xl` (24) dengan top accent strip tipis `4px` (`AppColors.accentGradient`), tanpa hardcoded `Colors.white` / `Colors.grey[600]` / `fontSize`.
   - Status "Mengalihkan ke beranda…" tampil dalam kartu elegan dengan `BrandLogo` + spinner halus.
   - Footer memakai ikon Material (`Icons.eco_outlined`) alih-alih emoji mentah, dengan teks `bodySmall` muted.
3. Redesign `DemoEntryApp` di `lib/main.dart`:
   - Ubah halaman launcher polos (hanya ikon + 2 tombol melayang di ruang putih) menjadi **Welcome Hero Screen** yang memikat juri sejak detik pertama:
     - Latar halus bergradasi lembut (`canvas` → `surfaceTinted`) dengan `ResponsiveContentShell(maxWidth: 460)`.
     - `BrandLogo` besar + headline `"Pilah dari rumah, dampaknya terukur."` + 3 pill ringkas keunggulan (`Pilah AI`, `Setor QR`, `Dampak Nyata`).
     - Kartu aksi utama berisi tombol primer `FilledButton.icon` **`"Coba demo tanpa internet"`** *(pertahankan teks persis untuk `widget_test.dart`, `demo_scenario_test.dart`, dan `verify_web_demo.py`!)* + keterangan singkat simulasi profil Rina dalam `InfoBanner(tone: info)` ringkas.
     - Tombol sekunder `OutlinedButton.icon` **`"Masuk dengan Clerk"`** di bawahnya.
   - Rapikan `_SetupNeededApp` di `lib/main.dart`: tetap gunakan `SingleChildScrollView` *(wajib untuk `widget_test.dart:94`)*, bungkus daftar variabel `.env` dalam `AppSurfaceCard` rapi dengan chip/ikon konfigurasi, sambil mempertahankan persis seluruh teks wajib (`Konfigurasi diperlukan`, `CLERK_PUBLISHABLE_KEY`, `SUPABASE_URL`, `SUPABASE_ANON_KEY`, `DEMO_MODE`).

**Verifikasi:** `flutter analyze && flutter test test/widget_test.dart test/demo_scenario_test.dart test/auth_router_test.dart`

---

#### `UI-06` · Navigation Shell, Profile Sheet & Demo Role Switcher
**File target:**
- Ubah: `lib/features/home/home_screen.dart`
- Ubah: `lib/features/home/widgets/demo_role_switcher_card.dart`

**Spesifikasi pekerjaan:**
1. Upgrade `HomeNavigationBar` di `lib/features/home/home_screen.dart`:
   - Bungkus dengan container bergaris atas halus (`borderSubtle`) + `surfaceCard` background agar terpisah jelas dari konten scroll.
   - Atur `NavigationBarTheme` dengan `indicatorColor: semantic.surfaceTinted`, `indicatorShape: const StadiumBorder()`, warna ikon aktif `colorScheme.primary`, ikon non-aktif `semantic.textMuted`, dan label aktif `w700`.
   - **WAJIB pertahankan:** `LayoutBuilder` + horizontal scroll fallback untuk text scale besar, `NavigationDestination` count (5 warga / 3 operator), serta label persis `'Beranda'`, `'Pilah AI'`, `'Setor QR'`, `'Peta'`, `'Komunitas'`, `'Scan Setoran'`, `'Rekap & Harga'`, `'Beranda Warga'` agar `test/navigation_test.dart` 100% lulus.
2. Upgrade `_ProfileMenu` & `_DemoProfileMenu`:
   - `_DemoProfileMenu`: tampilkan avatar inisial **"R"** dalam lingkaran emerald bertint (lebih hidup daripada `Icons.account_circle_outlined`), **tetap pertahankan `tooltip: 'Profil dan skenario demo'`** *(wajib untuk `demo_scenario_test.dart`!)*.
   - Di dalam bottom sheet profil demo, **hapus pola kartu-di-dalam-sheet** (`Card` di dalam `ModalBottomSheet`). Jadikan satu layout sheet bersih: header avatar Rina + chip `"RT 05 RW 02 Karangpucung"` + `DemoPill(label: 'Simulasi lokal')`, divider halus, kontrol peran & reset demo inline, lalu tombol `"Keluar dari demo"` bergaya danger tonal di bagian bawah.
   - `_ProfileMenu` (mode live): samakan gaya visual `PopupMenuItem` (jangan campur `ListTile` pada item 1 dengan `Row` manual pada item 2 & 3!), gunakan warna dari `context.semanticColors` (hapus hardcoded `Color(0xFFEF4444)`).
3. Upgrade `lib/features/home/widgets/demo_role_switcher_card.dart`:
   - Tambahkan parameter `bool embeddedInSheet = true` agar tidak membuat `Card` ganda di dalam bottom sheet.
   - Saat berpindah peran Warga ↔ Operator, tampilkan `SnackBar` konfirmasi (`"Beralih ke mode Operator Bank Sampah"` / `"Beralih ke mode Warga"`).
   - Saat bukan mode demo, tampilkan badge status peran yang rapi (`"Peran aktif: Warga"` / `"Operator Bank Sampah"`) alih-alih kartu kosong 1 baris.
   - Tombol **`"Reset ke Skenario Demo Juri"`** *(pertahankan label persis untuk `demo_scenario_test.dart:192`!)*: bungkus aksi reset dengan `showAppConfirmDialog` (konfirmasi agar tidak tak sengaja menghapus progres) — cek `demo_scenario_test.dart` apakah mengetap tombol itu (di test hanya `expect(find.text('Reset ke Skenario Demo Juri'), findsOneWidget)`, jadi dialog konfirmasi aman!).

**Verifikasi:** `flutter analyze && flutter test test/navigation_test.dart test/demo_scenario_test.dart`

---

#### `UI-07` · Pisahkan Sync Driver dari `OfflineQueueBanner` & Hapus Bar Demo Permanen
**File target:**
- Ubah: `lib/core/offline/offline_queue_banner.dart`
- Ubah: `lib/features/home/home_screen.dart`

**Spesifikasi pekerjaan:**
1. **Pisahkan tanggung jawab side-effect dari UI:**
   - Ekstrak `OfflineSyncDriver` (widget wrapper tipis `child:` yang menjaga `WidgetsBindingObserver`, timer periodik 20 detik, dan pemicu `syncNow()`). Bungkus body `HomeScreen` dengan `OfflineSyncDriver` sehingga logika sinkronisasi background **tidak pernah terputus** bahkan saat banner disembunyikan!
2. **Redesign `OfflineQueueBanner` menjadi `StatusBanner` cerdas:**
   - **Di mode demo tanpa antrean pending:** **JANGAN tampilkan bar abu-abu permanen di atas setiap tab!** Ruang vertikal AppBar seluruh 5 tab langsung bersih; indikator simulasi cukup tampil elegan sebagai `DemoPill` di header Beranda & sheet profil.
   - Hanya muncul saat benar-benar ada kondisi aktif:
     - `pendingCount > 0` (warning banner + ikon `Icons.cloud_upload_outlined`, copy jelas: `"X data menunggu koneksi"` bukan `"X aksi"`, plus tombol `"Sinkronkan"` dengan spinner saat `syncing`).
     - `error != null` (danger banner + ikon `Icons.cloud_off_outlined` + pesan ramah + tombol `"Coba lagi"`).
   - Tambahkan umpan balik halus `SnackBar("Semua data tertunda berhasil disinkronkan")` saat transisi `pendingCount > 0 → 0` setelah sync sukses.
   - Beri transisi `AnimatedSize` + `AnimatedSwitcher` (menghormati `disableAnimationsOf`) agar banner muncul/hilang mulus tanpa melompat.

**Verifikasi:** `flutter analyze && flutter test test/offline_queue_test.dart test/offline_queue_transport_test.dart`

---

### Fase 3 — Pengalaman Inti Warga: Beranda, Pilah AI & EcoBot (`UI-08` – `UI-10`)

#### `UI-08` · Redesign Total Beranda (`ImpactDashboard`) & Tantangan Mingguan
**File target:**
- Ubah: `lib/features/home/impact_dashboard.dart`
- Buat sub-widgets: `lib/features/home/widgets/impact_hero_card.dart`, `lib/features/home/widgets/quick_action_strip.dart`, `lib/features/home/widgets/impact_trend_chart.dart`, `lib/features/home/widgets/quick_sort_guide_section.dart`
- Ubah: `lib/features/challenges/weekly_challenge_widget.dart`

**Spesifikasi pekerjaan:**
1. **Hierarki Informasi Baru `ImpactDashboard`** (urut dari paling penting ke eksplorasi):
   - **AppBar bersih:** `BrandLogo(size: 28, showWordmark: true)` di kiri, tombol `IconButton` aksesibilitas *(WAJIB pertahankan `tooltip: 'Pengaturan aksesibilitas'`!)* dan `profileMenu` di kanan.
   - **1. Hero Impact Card (`ImpactHeroCard`):**
     - Gradien `AppColors.heroGradient`, salam ramah `"Halo, [Nama]"` + `DemoPill` tipis (bila mode demo), angka utama besar (`totalWeightKg` terpilah + `points` aktif dalam pill emas), sub-row ringkas: peringkat komunitas + streak mingguan + total setoran dalam pill transparan (menggantikan string `"Peringkat #3 - Streak 4 hari - ..."`).
   - **2. Quick Action Strip (`QuickActionStrip`):** *(pindah ke atas, tepat di bawah hero!)*
     - **1 Primary CTA menonjol:** kartu/tombol lebar `"Pilah Sampah dengan AI"` (ikon kamera/sparkle) sebagai aksi utama harian.
     - **3 Secondary Quick Tiles** sejajar (responsive `Wrap`/grid): `"Setor QR"`, `"Cari Drop-Point"`, `"Tanya EcoBot"` — masing-masing punya kotak ikon bertint + label pendek 1–2 kata. Menghilangkan 4 tombol besar yang saling berebut fokus!
   - **3. Ringkasan Dampak (`ResponsiveMetricGrid` 2×2):**
     - 4 `StatTile` sejajar rapi: **Sampah Terpilah (kg)**, **Estimasi Nilai (Rp)**, **Estimasi CO₂e (kg)**, **Poin Aktif**.
     - Link halus `"Cara menghitung dampak"` (ikon `Icons.info_outline`) di sudut kanan `SectionHeader` yang membuka **Bottom Sheet Metodologi** tertata rapi (judul, ringkasan 3 poin mudah dicerna tentang CO₂e/SDG 12.3/12.5, lalu `ExpansionTile` "Rujukan ilmiah lengkap (EPA WARM & IPCC)" berisi `kEmissionMethodologyNote` agar tidak jadi tembok teks!).
   - **4. Tantangan Mingguan (`WeeklyChallengeBanner` redesign):**
     - `SectionHeader("Tantangan minggu ini")` + caption singkat (ringkasan reset Senin WIB dipindah ke ikon info/caption `bodySmall` muted).
     - Tiap tantangan dalam `AppSurfaceCard` dengan: ikon kategori/target di kiri, judul `titleMedium`, **Gold Points Pill (`+N poin`)** di kanan atas, deskripsi `bodySmall`, progress bar tebal rounded (`height: 10`) + angka `"1,2 / 2,0 kg (60%)"`, dan aksi adaptif:
       - Belum selesai → progress teks motivatif (`"Kurang 0,8 kg lagi"`, bukan tombol abu-abu mati!)
       - Siap diklaim → `BusyFilledButton` berwarna emerald/gold `"Klaim +N poin"` (per-challenge busy ID agar tidak mendisable kartu lain!) + `SnackBar` selebrasi saat berhasil
       - Sudah diklaim → `StatusBadge("Bonus sudah diklaim", Icons.check_circle, tone: success)`
     - Tambahkan `AppEmptyView` bila daftar tantangan kosong.
   - **5. Grafik Tren & Dampak Komunitas (`ImpactTrendChart`):**
     - Ganti `_TrendChart` bar kotak mentah + `Colors.blue.shade700` dengan **Custom Rounded Stacked Bar Chart** (`CustomPainter` + label hari + nilai tertinggi di atas bar + legenda swatch kotak warna `semantic.chartOrganic` vs `semantic.chartInorganic`).
     - Kelompokkan Tren Pribadi, Komunitas RT/RW, dan Dampak Kota Banyumas ke dalam **1 kartu dengan switcher tab kecil (`Pribadi` | `Komunitas` | `Banyumas`)** agar panjang halaman turun drastis dan data jauh lebih mudah dibandingkan!
     - Bila `community == null`, tampilkan `AppEmptyView` + tombol CTA `"Pilih komunitas"` yang langsung menavigasi ke tab Komunitas.
   - **6. Panduan Pemilahan Cepat (`QuickSortGuideSection`):**
     - 3 kartu ringkas berikon kategori berwarna (`Organik`, `Daur Ulang`, `B3 & Residu`) dengan `ExpansionTile` bersih tanpa garis divider kasar.
   - **7. Kegiatan Mendatang & Laporan Terbaru:**
     - Gunakan `SectionHeader` dengan tombol `"Lihat semua"`.
     - Item kegiatan tampil dengan **badge tanggal mini** di kiri, lokasi berikon, dan tap menuju `EventDetailScreen` spesifik (bukan hanya membuka `EventsScreen` generik!).
     - Item laporan tampil dengan ikon kategori, nama rapi, dan `StatusBadge` (bukan subtitle teks polos).
     - Tambahkan `AppEmptyView` yang ramah jika belum ada kegiatan atau laporan.
   - **Loading & Error:** ganti `LinearProgressIndicator` dengan `SkeletonCardList`, dan ganti teks error polos dengan `AppErrorView(onRetry: ...)` + pull-to-refresh di `PageLayout`.

**Verifikasi:** `flutter analyze && flutter test test/core_screens_test.dart test/weekly_challenge_test.dart test/points_impact_test.dart`

---

#### `UI-09` · Redesign AI Scan & Pilah (`AiScanSortScreen`)
**File target:**
- Ubah: `lib/features/ai_scan/ai_scan_sort_screen.dart`
- Buat sub-widgets: `lib/features/ai_scan/widgets/scan_hero_dropzone.dart`, `lib/features/ai_scan/widgets/scan_result_item_card.dart`, `lib/features/ai_scan/widgets/scan_totals_card.dart`

**Spesifikasi pekerjaan:**
1. **Isolasi logika dulu:** Biarkan `_scan`, `_classify`, `ScanRequestTiming`, dan `_edit` tetap utuh di State; ekstrak UI ke 3 widget presentasional di `widgets/`.
2. **Keadaan Awal (Empty Hero Dropzone — `ScanHeroDropzone`):**
   - Sebelum ada foto, tampilkan **Hero Capture Card** bergaya viewfinder kamera modern dengan ikon scan/daun, judul `"Kenali, pilah, lalu setorkan"`, subjudul singkat 1 kalimat, tombol primer lebar `"Foto sampah"` (ikon kamera), diikuti baris sekunder `"Galeri"` *(pertahankan label persis untuk `verify_web_demo.py`!)* + `"Pilih manual"` *(pertahankan label persis!)*, dan link/tombol subtle `"Coba contoh demo"` *(pertahankan teks persis untuk `core_screens_test.dart`!)* saat mode demo.
   - Promosikan **EcoBot** bukan hanya lewat ikon kecil di AppBar, melainkan juga kartu tip ramping di bawah dropzone (`"Bingung jenis sampahnya? Tanya EcoBot →"`).
3. **Keadaan Memindai (Scanning Overlay):**
   - Tampilkan pratinjau foto dalam bingkai radius `16` dengan overlay gelap halus + animasi garis/pulse pemindai + kartu status yang **WAJIB menampilkan teks persis `'Mengenali foto dan menyiapkan panduan pilah...'`** *(di-assert oleh `scripts/verify_web_demo.py:29`!)*.
4. **Tampilan Hasil Pemilahan:**
   - **Header Hasil:** `AppSurfaceCard` bertint lembut menampilkan `StatusBadge` tingkat keyakinan AI (misal `"Keyakinan AI 92%"` warna success/warning), badge **`"Contoh simulasi"`** *(pertahankan teks persis untuk `core_screens_test.dart:83`!)* jika demo, serta ringkasan tip singkat.
   - Jika hasil kosong/gagal (`Belum ada hasil pemilahan...`), tampilkan `AppErrorView` / `InfoBanner(tone: warning)` dengan teks yang tetap diawali **`'Belum ada hasil pemilahan'`** *(wajib untuk `verify_web_demo.py:45`!)* + tombol langsung `"Foto ulang"` & `"Pilih manual"`.
   - **Kartu Per Item (`ScanResultItemCard`):**
     - Header memakai `Row` rapi (bukan `Wrap` yang membuat tombol jatuh acak): kiri `WasteCategoryBadge` (ikon berwarna kategori + nama item `titleMedium` + sublabel kategori), kanan tombol edit (`tooltip: 'Koreksi ${item.name}'` — **WAJIB pertahankan format tooltip persis untuk `core_screens_test.dart:139`!**) & hapus (dengan **Undo SnackBar** saat item dihapus!).
     - Baris estimasi nilai terstruktur dengan warna & tipografi jelas — **WAJIB pertahankan teks `'${item.estimatedWeightKg.toStringAsFixed(2)} kg - ${formatRupiah(...)} - ${...} poin (estimasi)'`** agar `core_screens_test.dart:154` tetap lulus (tampilkan dalam pill/highlight container yang rapi dengan `tabularFigures`).
     - Box panduan penanganan bertint `surfaceTinted` dengan ikon `Icons.tips_and_updates_outlined` + badge `SDG 12.x`.
   - **Kartu Total & Aksi (`ScanTotalsCard`):**
     - `ResponsiveMetricGrid` mini (Total Berat · Estimasi Nilai · Estimasi Poin · Estimasi CO₂e) + info drop-point tujuan rekomendasi.
     - **Prioritaskan CTA Utama di atas sekunder:** tombol primer lebar **`"Lanjut buat tiket setoran"`** *(pertahankan label persis!)* — bila disabled (berat ≤ 0), tampilkan teks helper jelas di bawahnya (`"Isi berat minimal 1 item untuk membuat tiket"`).
     - Tombol sekunder `"Bacakan hasil pilah"` (TTS) dan `"Tambah jenis sampah"` *(pertahankan label persis untuk `verify_web_demo.py:48`!)* ditata sejajar di bawah/sampingnya.
     - `ExpansionTile` "Cara menghitung dampak" di dalam `AppSurfaceCard` rapi di bagian bawah.
5. **Dialog Edit/Tambah Manual:** tetap memakai `AlertDialog` dengan `DropdownButtonFormField`, `TextFormField`, dan tombol `'Simpan'` *(wajib untuk `core_screens_test.dart:143-148`)*, menggunakan input tema v2 tanpa override border.

**Verifikasi:** `flutter analyze && flutter test test/core_screens_test.dart test/scan_models_test.dart`

---

#### `UI-10` · Redesign EcoBot AI Chat (`AiChatScreen`) + Renderer Markdown Ringan
**File target:**
- Ubah: `lib/features/ai_chat/ai_chat_screen.dart`
- Buat: `lib/features/ai_chat/widgets/chat_markdown_text.dart`
- Buat: `lib/features/ai_chat/widgets/chat_typing_indicator.dart`
- Buat: `lib/features/ai_chat/widgets/chat_composer_bar.dart`

**Spesifikasi pekerjaan:**
1. **Renderer Markdown Ringan (`ChatMarkdownText` — pure Flutter, 0 dependency baru):**
   - Parse `**bold**`, `*italic*`, `` `code` ``, bullet list (`- ` / `• ` / `* `), dan numbered list menjadi `RichText` / `SelectableText.rich` (`TextSpan`) yang patuh `textScaler` 200%. Menghapus masalah `**EcoBot**` mentah yang saat ini tampil jelek!
2. **AppBar & Identitas Bot:**
   - Ganti emoji `🤖` dengan `BrandBotAvatar` (lingkaran gradien `AppColors.logoGradient` + ikon `Icons.eco_rounded` / `Icons.auto_awesome` putih).
   - Status `"Asisten Pilah Sampah"` dengan dot hijau halus.
   - Tombol hapus percakapan kini menampilkan `showAppConfirmDialog` dulu sebelum menghapus, dan memakai **satu konstanta pesan selamat datang tunggal** (hapus duplikasi di L56 vs L180, hilangkan emoji berlebihan).
3. **Layout Percakapan Responsif:**
   - Bungkus body chat dengan `ResponsiveContentShell(maxWidth: 720)` agar rapi di tablet/web.
   - Bubble memiliki `ConstrainedBox(maxWidth: min(constraints.maxWidth * 0.82, 520))`, radius asimetris yang serasi (`16` dengan sudut `4` di sisi pengirim), warna `primary` (pengirim) vs `surfaceCard` berborder `borderSubtle` (EcoBot), serta timestamp `bodySmall` halus.
   - **Perbaiki bubble error & foto:** jika respons merupakan pesan error/offline, beri aksen `dangerContainer` + tombol `"Coba kirim ulang"`. Saat mengirim foto, tampilkan pratinjau foto dalam bubble pengguna tanpa teks status palsu `"📸 Menganalisis gambar sampah..."` yang tertinggal permanen; tampilkan status analisis pada `ChatTypingIndicator` (3 titik memantul halus, statis bila `disableAnimations`).
4. **Prompt Cepat & Composer Bar (`ChatComposerBar`):**
   - Ganti `Map<String, Object>` dengan typed record/class `QuickPrompt(IconData icon, String label, String prompt)`.
   - Sediakan tombol ikon sparkle/lamp di composer untuk membuka/menutup ulang chip saran pertanyaan kapan saja (tidak hilang selamanya setelah pesan pertama).
   - Composer berbentuk pill modern dengan tombol lampiran (bottom sheet pilih **Kamera** atau **Galeri**, bukan kamera saja!), input tetap bisa diketik saat bot sedang membalas (hanya tombol kirim yang disabled saat loading), dan auto-scroll halus saat pesan baru masuk atau keyboard terbuka.

**Verifikasi:** `flutter analyze && flutter test`

---

### Fase 4 — Ekonomi Sirkular: Setor QR, Selebrasi & Peta (`UI-11` – `UI-13`)

#### `UI-11` · Redesign Setor QR (`DepositHubScreen`) & Tiket Boarding-Pass (`DepositTicketScreen`)
**File target:**
- Ubah: `lib/features/deposit/deposit_hub_screen.dart`
- Buat sub-widgets: `lib/features/deposit/widgets/deposit_balance_hero.dart`, `lib/features/deposit/widgets/deposit_weight_card.dart`, `lib/features/deposit/widgets/deposit_history_tile.dart`, `lib/features/deposit/widgets/ticket_countdown_badge.dart`, `lib/features/deposit/widgets/deposit_ticket_card.dart`

**Spesifikasi pekerjaan:**
1. **Jaga kontrak publik & test:**
   - Pertahankan ekspor `DepositHubScreen({this.initialDropPointId})`, `DepositTicketScreen`, dan `depositStatusLabel` (diimpor `operator_scan_screen.dart` & `maps_screen.dart`).
   - Pertahankan `ValueKey(point.id)` pada dropdown drop-point, `_form` key, `labelText: '${category.label} (kg)'` pada field berat *(wajib untuk `core_screens_test.dart:169`)*, disclaimer `'Berat dan nilai akhir ditentukan setelah penimbangan operator.'` *(wajib untuk L179)*, dan ringkasan mengandung `'Estimasi Rp...'` *(wajib untuk L181)*.
2. **Struktur Baru `DepositHubScreen`:**
   - **1. Hero Balance Card (`DepositBalanceHero`):** kartu gradien hijau dengan saldo estimasi (`Rp`), total kg terverifikasi, jumlah tiket aktif/selesai, dan `DemoPill` halus.
   - **2. Kartu Pembuat Tiket Setoran (Step-by-step visual dalam 1 kartu bersih):**
     - **Langkah 1 — Pilih Lokasi:** `DropdownButtonFormField` bergaya tema v2 + kartu info alamat & jam buka di bawahnya (`surfaceTinted` + ikon `Icons.location_on_outlined`).
     - **Langkah 2 — Pilih Jenis Sampah:** `FilterChip` dengan ikon & warna kategori (`WasteStreamCategory`), `Wrap(spacing: 8, runSpacing: 8)`.
     - **Langkah 3 — Perkiraan Berat:** tiap kategori terpilih menjadi `DepositWeightCard` rapi dengan badge warna kategori, `TextFormField` berlabel `'${category.label} (kg)'` + suffix `'kg'` + tombol hapus jelas.
     - **Peringatan Kategori Tidak Diterima:** tampilkan dalam `InfoBanner(tone: warning)` (bukan teks polos!).
     - **Kartu Ringkasan Estimasi:** `AppSurfaceCard(surfaceTinted)` menampilkan breakdown **Estimasi Rp** (font besar + `tabularFigures`), berat total, poin, dan CO₂e — tetap memuat string `'Estimasi Rp...'` dan disclaimer operator dalam `bodySmall` berikon info.
     - **CTA Utama:** `BusyFilledButton` / `GradientButton` `"Buat QR setoran"` dengan spinner saat membuat tiket.
   - **3. Riwayat Setoran (`DepositHistoryTile`):**
     - `SectionHeader("Riwayat setoran")` + `AppEmptyView` bila kosong.
     - Setiap riwayat berupa `AppSurfaceCard` dengan badge status berwarna (`StatusBadge`: Menunggu = warning, Terverifikasi = success, Kedaluwarsa = danger), nama drop-point, tanggal terformat, dan baris angka `kg • Rp • +poin` yang rapi.
   - Ganti `LinearProgressIndicator` loading dengan `SkeletonCardList` dan error dengan `AppErrorView(onRetry)`.
3. **Redesign `DepositTicketScreen` (Digital Boarding-Pass / Receipt):**
   - **Ekstrak `TicketCountdownBadge` menjadi `StatefulWidget` tersendiri** yang memegang `Timer.periodic`, sehingga detik yang berjalan **hanya me-rebuild badge kecil itu**, bukan seluruh halaman QR! Ubah warna badge ke `warning` saat sisa < 2 jam.
   - **Status Pending:** kartu bergaya *boarding pass* dengan header nama drop-point + `StatusBadge`, garis sobekan/perforasi tipis (`CustomPainter`), **bingkai QR elegan** (latar `#FFFFFF` + sudut framing hijau + caption jelas `"Tunjukkan QR ini ke petugas bank sampah"`), `TicketCountdownBadge`, rincian item dalam `LabelValueRow`, serta `CodeCopyBox` untuk kode manual di dalam `ExpansionTile` bersih.
   - Letakkan tombol demo `"Simulasikan scan operator (demo 1 HP)"` terpisah di dalam kotak berlabel jelas `"Simulasi Demo"` (`surfaceWarm` + border putus-putus) agar tidak rancu dengan aksi nyata.
   - **Status Verified:** hero badge centang emerald dalam lingkaran bertint + kartu ringkasan berat akhir, rupiah, poin, dan CO₂e.
   - **Status Expired / Cancelled:** hero banner `danger`/`neutral` yang jelas dengan ikon status + tombol `"Buat tiket baru"`.

**Verifikasi:** `flutter analyze && flutter test test/core_screens_test.dart test/deposit_service_test.dart`

---

#### `UI-12` · Redesign Selebrasi Setoran Terverifikasi (`DepositVerifiedCelebrationDialog`)
**File target:**
- Ubah: `lib/features/deposit/widgets/deposit_verified_celebration_dialog.dart`

**Spesifikasi pekerjaan:**
1. Ganti `AlertDialog` polos dengan `Dialog` berkartu radius `24` (maxWidth `400`, scrollable agar tetap aman di 320dp × 200% text!).
2. Header selebrasi:
   - Latar gradien lembut `heroGradient` di bagian atas kartu dengan `CustomPainter` **dekorasi konfeti/bintang organik ringan** (statis bila `disableAnimationsOf`, animasi scale-bounce halus `350ms` saat normal).
   - Ikon `Icons.verified_rounded` besar dalam lingkaran bercahaya + judul `"Setoran Terverifikasi!"` + **Gold Hero Pill `"+N Poin"`** dengan teks ramah `"Poin ditambahkan ke saldo poinmu"` (hapus jargon `"ledger"`!).
3. Isi dampak: `ResponsiveMetricGrid` 2×2 menampilkan **Nilai (Rp)**, **Berat Terverifikasi (kg)**, **Estimasi CO₂e**, dan **Komunitas** (jika ada).
4. Bila demo, tampilkan `DemoPill` ringkas di bawah grid.
5. Tombol primer lebar `GradientButton` / `FilledButton`: `"Lanjutkan aksi baik"`.

**Verifikasi:** `flutter analyze && flutter test`

---

#### `UI-13` · Redesign Peta Drop-Point (`MapsScreen`)
**File target:**
- Ubah: `lib/features/maps/maps_screen.dart`
- Buat sub-widgets: `lib/features/maps/widgets/drop_point_detail_sheet.dart`, `lib/features/maps/widgets/map_legend_bar.dart`

**Spesifikasi pekerjaan:**
1. **Filter & Kontrol Peta:**
   - Bar filter chip (`Bank sampah`, `KSM / TPST / PDU`, `Sampah liar`) memakai ikon & warna pembeda yang serasi dengan pin peta (`Wrap(spacing: 8, runSpacing: 8)`). Jelaskan akronim KSM/TPST secara ramah di legenda/sheet.
2. **Kontainer Peta Interaktif:**
   - Tinggi peta adaptif (`LayoutBuilder` / `MediaQuery`: `280` di layar kecil/textScale tinggi, hingga `380` di layar besar/tablet) dalam bingkai radius `20` berborder halus.
   - **Custom Pin Markers:** pin bulat berbingkai putih + bayangan + ikon jelas:
     - Bank Sampah: `AppColors.green700` + `Icons.recycling`
     - KSM/TPST/PDU: `AppColors.teal600` + `Icons.warehouse_outlined`
     - Sampah Liar: `semantic.danger` + `Icons.report_problem_rounded`
     - **Pin Lokasi Pengguna (Baru!):** titik biru-teal berhalo lembut di posisi `currentLocationProvider`.
   - **Overlay Kontrol di Peta:**
     - Sudut kanan bawah: tombol **Recenter ke Lokasi Saya** (`48×48`, `tooltip: 'Pusatkan ke lokasiku'`) yang benar-benar memanggil `_controller.move(userPos, 14)`!
     - Sudut kiri bawah: **1 pill atribusi OSM tunggal** (hapus teks atribusi ganda di bawah peta!).
   - Di bawah peta, tampilkan **`MapLegendBar`** horizontal ringkas (3 swatch warna + ikon + arti).
   - Tile error tampil dalam `InfoBanner(tone: warning)` halus, bukan teks mentah.
3. **Daftar "Tujuan Terdekat":**
   - Pindahkan indikator loading ke **atas** daftar (`SkeletonCardList`), tampilkan `AppEmptyView` dengan tombol `"Reset filter"` bila semua hasil tersembunyi oleh filter.
   - Tiap baris lokasi dalam `AppSurfaceCard` dengan: kotak ikon tipe lokasi, nama `titleMedium`, jarak (`formatDistance`) dalam pill emerald, status/jam buka ringkas, serta 2 aksi natural: tap kartu **memfokuskan peta ke marker tersebut** dan membuka `DropPointDetailSheet`.
4. **Redesign `DropPointDetailSheet`:**
   - Header nama lokasi (`headlineSmall`) + `StatusBadge` tipe lokasi + `DemoPill` jika simulasi.
   - Info lokasi terstruktur (`LabelValueRow` dengan ikon): alamat, jam operasional, dan **nomor telepon dengan tombol salin** (plus `SnackBar` konfirmasi).
   - **Tabel Daftar Harga Beli:** daftar kategori dengan `WasteCategoryBadge` + kolom kanan `"RpX.XXX / kg"` & `"+N poin/kg"` yang sangat jelas (tidak ambigu lagi!).
   - Sticky CTA bawah: `FilledButton.icon("Setor ke sini")` lebar penuh.
5. **Dialog/Sheet Detail Laporan Sampah Liar:** ganti `AlertDialog` mentah dengan bottom sheet bersih menampilkan `StatusBadge`, jenis sampah, perkiraan jumlah, dan keterangan.

**Verifikasi:** `flutter analyze && flutter test test/core_screens_test.dart test/banyumas_data_test.dart`

---

### Fase 5 — Komunitas, Kegiatan, Lapor, Verifikasi AI & Aksesibilitas (`UI-14` – `UI-17`)

#### `UI-14` · Perbaiki Nested Scaffold `CommunityHubScreen` + Redesign `LeaderboardScreen` & `RewardsScreen`
**File target:**
- Ubah: `lib/features/community/community_hub_screen.dart`
- Ubah: `lib/features/leaderboard/leaderboard_screen.dart`
- Ubah: `lib/features/rewards/rewards_screen.dart`
- Ubah (tambah flag `embedded` saja di task ini): `lib/features/events/events_screen.dart`
- Buat sub-widgets: `lib/features/leaderboard/widgets/leaderboard_podium.dart`, `lib/features/rewards/widgets/reward_catalog_card.dart`, `lib/features/rewards/widgets/voucher_ticket_card.dart`

**Spesifikasi pekerjaan:**
1. **Perbaiki Bug Nested Scaffold (`CommunityHubScreen`):**
   - Tambahkan parameter opsional `final bool embedded;` (default `false`) pada `LeaderboardScreen`, `RewardsScreen`, dan `EventsScreen`. Saat `embedded == true`, ketiganya **hanya mengembalikan body-nya** (tanpa `Scaffold` & `AppBar` ganda!). Saat `embedded == false` (default — termasuk saat dirender langsung di `test/core_screens_test.dart`), tetap mengembalikan `Scaffold` lengkap dengan `AppBar`.
   - `CommunityHubScreen` menjadi satu-satunya `Scaffold` dengan:
     - `AppBar` bersih berjudul `"Komunitas"` + aksi kanan tombol `IconButton` / pill `"Lapor"` (`tooltip: 'Laporkan sampah liar'`) yang membuka `ReportScreen` — tidak ada lagi tombol raksasa yang menggantung di atas `AppBar` kedua!
     - `TabBar` modern bergaya *pill indicator* (dalam container `surfaceTinted` radius `14`, 3 tab berikon: `Peringkat`, `Hadiah`, `Kegiatan`).
     - Di tab `Kegiatan`, tampilkan banner aksi rapi atau `FloatingActionButton.extended("Lapor Sampah Liar")` agar alur pelaporan tetap mudah ditemukan tanpa merusak struktur header.
2. **Redesign `LeaderboardScreen`:**
   - Header ringkas: pill **"Poin aktifmu: N poin"** (emas) + toggle bersih **`Komunitas` | `Warga individu`** *(WAJIB pertahankan teks `'Warga individu'` dapat di-tap dan catatan privasi mengandung `'nama samaran'` untuk `core_screens_test.dart:88-91`!)*. Hapus istilah `"live"`.
   - **Podium Top-3 (`LeaderboardPodium`):** 3 kartu peringkat teratas dengan medali **Emas (#1), Perak (#2), Perunggu (#3)** (ikon piala/medali + angka + warna kontras AA). Otomatis tumpuk vertikal rapi saat lebar < 340dp atau `textScale >= 1.5`!
   - **Kartu Komunitas:** perbaiki bug `Chip("Komunitas saya")` yang saat ini melebar full-width! Gunakan `Row`/`Wrap` agar `StatusBadge("Komunitas saya", Icons.check_circle, tone: success)` pas sesuai isi. Sorot kartu komunitas sendiri dengan border `primary` 1.5px + `surfaceTinted`. Tampilkan metrik `kg/kapita`, total kg, dan anggota dalam mini stat strip.
   - Saat ganti komunitas: tampilkan `showAppConfirmDialog`, busy indicator **per-kartu** (bukan menonaktifkan semua kartu!), dan `SnackBar("Berhasil bergabung ke [Nama Komunitas]")`.
   - **Tab Warga Individu:** baris peringkat dengan avatar inisial, nomor peringkat bergaya badge, nama samaran, poin + kg dalam `tabularFigures`, dan highlight pada baris pengguna sendiri.
   - Loading = `SkeletonCardList`, error = `AppErrorView(onRetry)`, kosong = `AppEmptyView`.
3. **Redesign `RewardsScreen`:**
   - **Hero Gold Points Card:** gradien emas hangat (`AppColors.goldGradient` / solid deep amber di High Contrast) menampilkan `"N Poin Aktif"`, keterangan sumber poin, dan `DemoPill(label: 'Katalog simulasi')` (hapus semua kata `"MVP"` dan `"live"`!). Tampilkan `ledger.error` lewat `InfoBanner(tone: warning)` yang ramah.
   - **Filter Kategori:** horizontal chip scroll / `Wrap(spacing: 8, runSpacing: 8)` yang rapi.
   - **Kartu Hadiah (`RewardCatalogCard`):**
     - Header/ikon kategori bertint warna lembut (mempercantik emoji katalog dengan latar badge terstruktur), judul `titleMedium`, subjudul contoh hadiah, dan **Gold Cost Pill (`N poin`)**.
     - Jika poin cukup → `BusyFilledButton("Tukar Sekarang")`.
     - Jika poin belum cukup → tampilkan **mini progress bar** + teks `"Kurang X poin lagi"` (jauh lebih memotivasi daripada tombol abu-abu mati!).
   - **Voucher Saya (`VoucherTicketCard`):** kartu bergaya kupon/tiket dengan header nama voucher, `CodeCopyBox` (salin 1-tap + `SnackBar` konfirmasi!), dan status simulasi halus.
   - **Riwayat Poin:** baris transaksi dengan ikon `+` (emerald) vs `-` (danger/coral), nominal `+25 poin` / `-50 poin` berwarna semantik & `tabularFigures`, serta tanggal terformat via `formatTanggalWaktu` (hapus `toString().substring(0, 16)`!).
   - **Dialog Tukar & Sukses:** bersihkan copy (hapus `"kunci yang sama"` dan `"MVP"`), tambahkan feedback `SnackBar` saat tombol `"Salin kode"` ditekan.

**Verifikasi:** `flutter analyze && flutter test test/core_screens_test.dart`

---

#### `UI-15` · Redesign Kegiatan Komunitas (`EventsScreen`, `EventDetailScreen`, `CreateEventScreen`)
**File target:**
- Ubah: `lib/features/events/events_screen.dart`
- Ubah: `lib/features/events/event_detail_screen.dart`
- Ubah: `lib/features/events/create_event_screen.dart`
- Buat sub-widget: `lib/features/events/widgets/event_card.dart`

**Spesifikasi pekerjaan:**
1. **Bersihkan istilah & konteks lokal Banyumas di ke-3 file:**
   - Ganti seluruh `"Event"` → `"Kegiatan"` (`Buat Kegiatan Baru`, `Judul Kegiatan`, `Kegiatan berhasil dibuat!`).
   - Ganti hint Jakarta (`"Bersih-Bersih Pantai Ancol"`, `"Pantai Ancol, Jakarta Utara"`) → `"Aksi Bersih Sungai Pelus"` dan `"Taman Andhang Pangrenan, Purwokerto"`.
   - Hapus istilah `"MVP"` dan `"live"`.
2. **Redesign `EventsScreen` & `EventCard`:**
   - Header ringkas + `FilterChip` status (`Semua`, `Mendatang`, `Berlangsung`, `Selesai`) dengan `runSpacing: 8`.
   - `EventCard`: tata letak modern dengan **Calendar Date Pill** (misal `19 / NOV`) di kiri/atas, `StatusBadge` (Mendatang = info, Berlangsung = success, Selesai = neutral) + badge **`"Kamu ikut"`** bila `event.isJoined`, judul `titleMedium`, baris lokasi (`Icons.location_on_outlined`) & waktu (`Icons.schedule_outlined`), serta **progress bar kapasitas peserta** (`"14 / 30 peserta"`).
   - Pull-to-refresh + feedback `SnackBar` saat refresh selesai/gagal.
   - Empty state memakai `AppEmptyView` (ikon kalender komunitas + pesan ramah + tombol `"Buat kegiatan"` bila demo).
3. **Redesign `EventDetailScreen`:**
   - Ekstrak logika join/leave dari `onPressed` ke metode `_toggleParticipation()`.
   - Header hero card bertint dengan judul `headlineSmall`, `StatusBadge`, dan `DemoPill` jika simulasi.
   - `AppSurfaceCard` detail terstruktur: `LabelValueRow` berikon untuk Tanggal (`formatTanggal`), Waktu, Lokasi, Penyelenggara, dan Kapasitas Peserta dengan progress bar.
   - Kartu Deskripsi terpisah yang nyaman dibaca (`bodyLarge`).
   - Not-found state memakai `AppEmptyView` + tombol `"Kembali"`.
   - **Aksi Partisipasi Cerdas:**
     - Belum ikut & aktif → `BusyFilledButton("Ikuti kegiatan")`
     - Sudah ikut & aktif → `BusyOutlinedButton("Batalkan kepesertaan")` bergaya danger subtle + **`showAppConfirmDialog`** sebelum membatalkan!
     - Kegiatan selesai → `InfoBanner(tone: neutral, title: "Kegiatan ini telah selesai")` (tidak lagi tombol mati berlabel `"Ikuti kegiatan"`!).
4. **Redesign `CreateEventScreen`:**
   - Bungkus body dengan `PageLayout` (konsisten maxWidth `680` & spasi ritmis).
   - **HAPUS semua 7 `border: OutlineInputBorder()` inline** agar tema input radius `12` tampil konsisten!
   - Samakan header gradien dengan `HeroSummaryCard` (pakai `AppColors.heroGradient`, bukan teal/primary berbeda sendiri).
   - Pemilih tanggal & jam memakai kartu sentuh berikon dengan `borderRadius` sesuai tema + **tambahkan validasi `endTime > startTime`** (tampilkan error jelas bila jam selesai ≤ jam mulai).
   - Tambahkan state `_submitting` + `BusyFilledButton("Buat Kegiatan")` untuk mencegah *double submit*.

**Verifikasi:** `flutter analyze && flutter test test/core_screens_test.dart`

---

#### `UI-16` · Redesign Lapor Sampah Liar & Perombakan Total Verifikasi Pembersihan AI
**File target:**
- Ubah: `lib/features/reports/report_screen.dart`
- Ubah: `lib/features/cleanup_verification/cleanup_verification_screen.dart`
- Buat sub-widgets: `lib/features/cleanup_verification/widgets/cleanup_stepper.dart`, `lib/features/cleanup_verification/widgets/cleanup_step_views.dart`, `lib/features/cleanup_verification/widgets/cleanup_results_summary.dart`

**Spesifikasi pekerjaan:**
1. **Redesign `ReportScreen` (`report_screen.dart`):**
   - Bungkus dengan `PageLayout` (`maxWidth: 680`).
   - **Perjelas 2 jalur di bagian atas:** tampilkan `AppSurfaceCard` highlight bertint emerald `"Ingin langsung bersihkan lokasi ini?"` dengan tombol `"Buka Verifikasi Pembersihan AI →"` (jika `Navigator.push` mengembalikan `true`, tampilkan feedback atau pop sesuai konteks), lalu divider bersih `"Atau laporkan titik sampah liar"` sebelum form.
   - Ganti kontainer foto abu-abu mentah (`Colors.grey[200]`) dengan **`PhotoCaptureCard`** terpadu (preview terbingkai, tombol ambil ulang, dan pesan error validasi inline bila belum ada foto saat submit!).
   - **HAPUS semua 3 `border: OutlineInputBorder()` inline** dan properti warna duplikat pada `ElevatedButton`.
   - Pertahankan `_markChanged` pada semua input; ganti dropdown jenis sampah polos dengan `ChoiceChip` berikon kategori (atau dropdown bertema v2 yang bersih) + input perkiraan jumlah + `LocationField` dengan **spinner loading** saat tombol GPS ditekan dan format koordinat rapi.
   - Tombol kirim memakai `BusyFilledButton("Kirim Laporan")` (kapitalisasi konsisten). Jika layar dibuka via `Navigator.push` (`Navigator.canPop(context)`), tampilkan dialog/snackbar sukses dengan opsi kembali.
2. **Perombakan Total `CleanupVerificationScreen` (hapus 91 hardcoded `Colors.*` & 8 container duplikat!):**
   - **JANGAN ubah** mesin state/logic L42–241 kecuali menambahkan `try/catch` yang aman pada `_takeBeforePhoto` & `_takeAfterPhoto` agar error AI menampilkan `InfoBanner(tone: danger)` + tombol `"Coba lagi"` (tidak pernah unhandled exception!).
   - **Ganti seluruh 91 `Colors.grey`/`orange`/`red`/`white` dan 8 container copy-paste** dengan `AppSurfaceCard` + `context.semanticColors` + `Theme.of(context).textTheme` sehingga **Mode Kontras Tinggi akhirnya bekerja 100% di seluruh alur 4 langkah!**
   - **Labeled Stepper (`CleanupStepper`):** 4 langkah berlabel jelas (`1. Sebelum`, `2. Bersihkan`, `3. Sesudah`, `4. Hasil`), otomatis menyembunyikan teks panjang / mempersingkat saat 320dp × 200% text agar zero overflow.
   - **Konfirmasi Keluar:** tombol kembali di `AppBar` menampilkan `showAppConfirmDialog` jika user sudah mengambil foto (mencegah kehilangan progres).
   - **Langkah 0 (Foto Sebelum):** `PhotoCaptureCard` + overlay loading rapi saat analisis AI + kartu hasil deteksi bersih. Jika `wasteDetected == false`, tampilkan `InfoBanner(tone: warning)` dengan instruksi jelas `"Belum terdeteksi tumpukan sampah. Ambil ulang foto lebih dekat dan terang."` + tombol langsung `"Ambil ulang foto"`.
   - **Langkah 1 (Pembersihan):** pratinjau foto sebelum dalam bingkai rapi + kartu panduan checklist singkat + chip jenis sampah terdeteksi.
   - **Langkah 2 (Foto Sesudah):** `PhotoCaptureCard` + kartu hasil perbandingan AI (baris `PassFailRow` + skor progres tebal rounded + ringkasan dalam `surfaceTinted`).
   - **Langkah 3 (Hasil — hapus pengulangan 3–4×!):**
     - Banner hasil utama (`StatusBadge` + skor `x/100` besar + penjelasan jujur bila belum terverifikasi otomatis akan ditinjau pengelola).
     - **Kartu Perbandingan Sebelum vs Sesudah** berdampingan dengan label pill `"Sebelum"` & `"Sesudah"` (otomatis vertikal saat sempit/200%).
     - **`CleanupEvidenceCard` (WAJIB jaga kontrak `test/cleanup_evidence_test.dart`!):** bungkus dengan `AppSurfaceCard` berjudul `"Bukti Verifikasi"`, tampilkan 3 baris indikator rapi yang **WAJIB tetap memuat persis `'GPS perlu diperiksa'` (saat gagal), `'Urutan waktu valid'`, dan `'Verifikasi visual AI: $score/100'`**, plus catatan sopan tanpa jargon `"live"`/`"Metadata perangkat"`.
     - 1 kartu ringkas lokasi (`formatCoordinatesFriendly`) & jenis sampah yang dibersihkan (hilangkan duplikasi 3 kartu sebelumnya!).
   - **Bottom Bar Terpadu:** ganti duplikasi bottom bar L1127–1222 dengan 1 `StickyBottomActionBar` bersih (hilangkan dead check `_currentStep > 0` di step 3).

**Verifikasi:** `flutter analyze && flutter test test/core_screens_test.dart test/cleanup_evidence_test.dart`

---

#### `UI-17` · Ekstrak & Redesign Layar Aksesibilitas (`AccessibilitySettingsScreen`)
**File target:**
- Buat: `lib/features/settings/accessibility_settings_screen.dart`
- Ubah: `lib/core/accessibility/accessibility_settings_provider.dart` (re-export `accessibility_settings_screen.dart` agar semua import lama termasuk `test/core_screens_test.dart` tetap jalan tanpa perubahan!)

**Spesifikasi pekerjaan:**
1. Pisahkan UI `AccessibilitySettingsScreen` dari file provider ke `lib/features/settings/accessibility_settings_screen.dart`, lalu tambahkan `export '../../features/settings/accessibility_settings_screen.dart';` di `accessibility_settings_provider.dart`.
2. Susun ulang dalam `PageLayout` menjadi **3 kartu pengaturan yang rapi & berikon:**
   - **Kartu 1 — Tampilan & Kontras:** header kecil `"Tampilan"`, di dalamnya **`SwitchListTile` #1** dengan ikon `Icons.contrast_rounded`, judul persis **`'Kontras tinggi'`**, dan subjudul manfaat yang jelas.
   - **Kartu 2 — Ukuran Teks:** header `"Ukuran teks minimum"` + caption singkat + **`ChoiceChip` untuk `100%`, `130%`, `160%`, `200%`** (`Wrap(spacing: 8, runSpacing: 8)`), lalu tepat di bawahnya **Kartu Pratinjau Langsung** (`surfaceTinted` berlabel `"Pratinjau tampilan teks"`) sehingga pengguna langsung melihat efek ukuran & kontras saat mengetap!
   - **Kartu 3 — Bantuan Suara:** header `"Audio"`, di dalamnya **`SwitchListTile` #2** dengan ikon `Icons.record_voice_over_outlined`, judul persis **`'Bantuan suara otomatis'`**, dan subjudul singkat.
3. **GUARDRAIL KERAS (`test/widget_test.dart:160-171`):**
   - Harus tetap tepat **2 `SwitchListTile`** dalam urutan `[highContrast, autoSpeak]`.
   - Pilihan skala teks harus tetap memakai **`ChoiceChip`** dengan teks persis `'100%'`, `'130%'`, `'160%'`, `'200%'`.
   - Judul AppBar tetap **`'Aksesibilitas'`** *(untuk `verify_web_demo.py`)*.

**Verifikasi:** `flutter analyze && flutter test test/widget_test.dart test/core_screens_test.dart`

---

### Fase 6 — Mode Operator, Polish & Gerbang Rilis QA (`UI-18` – `UI-20`)

#### `UI-18` · Redesign Pemindai & Timbangan Operator (`OperatorScanScreen` & `WeightVerificationScreen`)
**File target:**
- Ubah: `lib/features/operator/operator_scan_screen.dart`
- Buat sub-widgets: `lib/features/operator/widgets/qr_scanner_viewfinder.dart`, `lib/features/operator/widgets/operator_weight_item_card.dart`, `lib/features/operator/widgets/operator_payout_summary.dart`

**Spesifikasi pekerjaan:**
1. **Redesign `OperatorScanScreen`:**
   - AppBar `"Scan setoran"` dilengkapi tombol `IconButton` refresh *(konsisten dengan semua layar lain! Hapus `TextButton` "Perbarui tiket" di bawah list)*.
   - **Viewfinder Kamera (`QrScannerViewfinder`):**
     - Saat kamera tertutup: kartu hero pemindai dengan ikon QR besar, panduan 1 kalimat, dan tombol primer lebar `"Buka kamera pemindai"`.
     - Saat kamera terbuka: `ClipRRect(borderRadius: 20)` berisi `MobileScanner` + **custom QR corner reticle overlay (`CustomPainter`)** + bar kontrol mengambang di bawah viewfinder: tombol **Lampu (Torch)** yang mencerminkan state aktif/nonaktif (`Icons.flash_on` vs `Icons.flash_off`) + tombol **Tutup kamera** (`Icons.close`).
   - **Input Kode Manual:** `AppSurfaceCard` rapi dengan field kode QR + tombol `"Periksa kode"` sejajar/adaptif. Error tampil lewat `InfoBanner(tone: danger)` (bukan teks mentah).
   - **Antrean Tiket Menunggu:** `SectionHeader("Tiket menunggu penimbangan")` dengan badge jumlah tiket, `AppEmptyView` saat antrean kosong, dan kartu tiket dengan badge status, nama warga/drop-point, **berat terformat rapi via `formatKg`** (memperbaiki bug `1.4999999`!), serta ikon chevron kanan.
2. **Redesign `WeightVerificationScreen` (Antarmuka POS Timbangan Lapangan):**
   - Header kartu info setoran (nama warga/tiket + nama drop-point + kode singkat).
   - **Kartu Timbang Per Kategori (`OperatorWeightItemCard`):**
     - `WasteCategoryBadge` + tombol hapus di kanan.
     - Field berat dengan suffix `'kg'`, menggunakan validator terpadu dari `formatters.dart`.
     - Tombol quick-add taktil seragam berbahasa Indonesia: **`+0,5 kg`**, **`+1,0 kg`**, dan tombol cepat **`Reset`**.
   - **Tambah Kategori Lain:** `SectionHeader` kecil + `ActionChip` dengan ikon kategori.
   - **Kartu Ringkasan Pembayaran (`OperatorPayoutSummary`):** kartu menonjol (`surfaceTinted` / `primary` accent) dengan angka besar `tabularFigures`: **Total Berat**, **Total Nilai (Rp)**, **Poin Warga**, dan **CO₂e**.
   - **Bukti Foto Timbangan:** gunakan `PhotoCaptureCard` (pratinjau berbingkai + tombol ambil ulang/hapus; pisahkan error foto dengan `SnackBar` agar tidak menimpa `_error` verifikasi!).
   - **Sticky CTA & Konfirmasi Anti-Salah-Ketik:**
     - `BusyFilledButton("Konfirmasi & kirim saldo/poin")` — jika disabled karena `point == null`, tampilkan `InfoBanner(tone: warning)` yang menjelaskan alasannya.
     - Sebelum menjalankan `_verify()`, tampilkan **`showAppConfirmDialog`** yang meringkas `"Total X,XX kg • RpY.YYY • +Z poin akan dikirim ke warga. Lanjutkan?"` (kritis untuk aksi transaksi finansial/poin!).

**Verifikasi:** `flutter analyze && flutter test test/core_screens_test.dart`

---

#### `UI-19` · Redesign Rekap & Daftar Harga Operator (`OperatorDashboardScreen`)
**File target:**
- Ubah: `lib/features/operator/operator_dashboard_screen.dart`
- Buat sub-widgets: `lib/features/operator/widgets/operator_kpi_strip.dart`, `lib/features/operator/widgets/tariff_price_tile.dart`

**Spesifikasi pekerjaan:**
1. **State Loading / Error / Belum Ditugaskan:**
   - Loading → `SkeletonCardList` (bukan `CircularProgressIndicator` polos).
   - Error → `AppErrorView(onRetry: ...)`
   - Belum ada penugasan drop-point → `AppEmptyView` ramah dengan ikon `Icons.storefront_outlined` dan teks manusiawi `"Akun operator belum terhubung ke drop-point. Hubungi admin bank sampah untuk penugasan lokasi."` (hapus jargon `"backend"`!).
2. **Header Lokasi & Tanggal Hari Ini:**
   - AppBar `"Rekap & harga"` dengan tombol refresh + pull-to-refresh di `PageLayout`.
   - Di atas KPI: selector lokasi (dropdown rapi jika demo/multi-lokasi, atau `AppSurfaceCard` header lokasi berikon jika 1 lokasi) + pill tanggal **`"Hari ini • ${formatTanggal(DateTime.now())}"`**.
3. **KPI Operasional Hari Ini (`OperatorKpiStrip`):**
   - Hitung agregasi **1 kali saja** sebelum membangun widget (hapus *double fold* di dalam loop!).
   - `ResponsiveMetricGrid` menampilkan 3 `StatTile`: **Setoran Hari Ini**, **Total Berat (kg)**, dan **Total Nilai Beli (Rp)** dengan `tabularFigures`.
   - Di bawahnya: **Komposisi Kategori Hari Ini** dengan ikon kategori, berat + persentase (`"62%"`), dan progress bar tebal berwarna sesuai `category.color` (`height: 10`, radius pill). Jika hari ini belum ada setoran, tampilkan `AppEmptyView` ringkas di dalam kartu.
4. **Manajemen Harga Beli Sampah (`TariffPriceTile`):**
   - `SectionHeader("Harga beli sampah")` + subtitle ringkas (atau `DemoPill` saat simulasi).
   - Daftar 10 kategori dalam `AppSurfaceCard` rapi: `WasteCategoryBadge` di kiri, nominal **`Rp3.000/kg`** (`titleMedium` + `tabularFigures`) & sublabel poin di tengah/kanan, serta tombol edit `48×48` berikon `Icons.edit_outlined`.
   - **Dialog Ubah Harga:** input dengan `prefixText: 'Rp '`, keyboard angka, pratinjau format rupiah langsung, tombol `BusyFilledButton("Simpan")`, dan **`SnackBar("Harga [Kategori] diperbarui ke RpX.XXX/kg")`** saat sukses (sebelumnya tidak ada umpan balik sukses!).

**Verifikasi:** `flutter analyze && flutter test test/core_screens_test.dart`

---

#### `UI-20` · Cross-App Visual Audit, Perluasan Widget Tests & Gerbang Rilis QA
**File target:**
- Ubah: `test/core_screens_test.dart`
- Audit seluruh `lib/`

**Spesifikasi pekerjaan:**
1. **Audit Otomatis Kebersihan Kode UI (PowerShell / grep):**
   - Cek sisa `Colors.grey`, `Colors.blue`, `Colors.orange`, `Colors.red`, `Colors.green` di `lib/features/` → target **0** (kecuali putih khusus kotak QR).
   - Cek sisa `fontSize:` di `lib/features/` → target **0** (kecuali kasus super khusus yang didokumentasikan, misal micro-badge peta).
   - Cek sisa `OutlineInputBorder()` inline → target **0**.
   - Cek sisa jargon `"MVP"`, `"ledger"`, `"backend"`, `"Pantai Ancol"`, `"Buat Event"` → target **0** di string UI pengguna.
2. **Perluas Coverage Test Responsivitas & High Contrast (`test/core_screens_test.dart`):**
   - Tambahkan skenario smoke test 320dp × 200% text untuk layar yang sebelumnya belum teruji: `CommunityHubScreen`, `CreateEventScreen`, `EventDetailScreen`, dan `LoginScreen`.
   - Tambahkan minimal 1 loop test merender layar kunci (`ImpactDashboard`, `AiScanSortScreen`, `DepositHubScreen`, `CleanupVerificationScreen`, `OperatorScanScreen`) di dalam **`AppTheme.highContrast`** untuk memastikan tidak ada exception dan `AppSemanticColors` terpasang utuh.
3. **Gerbang Verifikasi Rilis Lengkap:**
   - `flutter analyze` → **0 errors, 0 warnings**
   - `flutter test` → **100% pass**
   - Web Demo Check (jika Chrome/Playwright tersedia di host):
     ```powershell
     flutter build web --release
     python scripts/verify_web_demo.py build/web
     ```
     Pastikan `externalRequests == 0`, `pageErrors == 0`, `scanLoadingPainted == True`, `titlePainted == True`, `restored200Percent == True`.
   - APK Release Check (opsional di tahap final sebelum submisi):
     ```powershell
     powershell -ExecutionPolicy Bypass -File scripts/build_optimized_apk.ps1
     ```
     Pastikan setiap split APK `< 25 MB` dan `scripts/inspect_apk.py` lulus `PASS`.

---

## 7. Checklist Pelacakan Progres

| Task | Lingkup | Verifikasi implementasi |
|---|---|---|
| `UI-01` | Tema Material 3, warna semantik, tipografi | Tema terang dan kontras tinggi diuji. Plus Jakarta Sans dimuat dari aset aplikasi. |
| `UI-02` | Format Indonesia dan tata letak halaman | Pengujian format rupiah, berat, jarak dan tanggal. Formulir masuk memakai satu alur. |
| `UI-03` | Kartu, judul, metrik, badge dan banner | Judul dengan tindakan dan kisi angka diuji pada lebar 320 dp dengan teks 200%. |
| `UI-04` | Status, tombol, foto dan salin kode | Alur foto, keadaan memindai dan formulir manual diuji. Tiket dan voucher memakai kontrol salin yang sama. |
| `UI-05` | Layar masuk, konfigurasi dan peluncur demo | Peluncur dibuka di Chrome. Pengujian widget mencakup konfigurasi kosong dan rute yang memerlukan akun. |
| `UI-06` | Navigasi, profil dan pergantian peran | Demo berpindah dari profil warga ke pemindai dan rekap operator. |
| `UI-07` | Sinkronisasi dan pemberitahuan antrean | Pengujian antrean lokal dan pengiriman ulang lulus. |
| `UI-08` | Beranda dan tren dampak | Grafik, angka terverifikasi dan aksi pilah tampil di beranda. Perhitungan dampak dan tantangan mingguan diuji. |
| `UI-09` | Pilah AI dan estimasi per jenis | Memuat, contoh hasil, koreksi manual, hapus dan urungkan diuji. Urungkan memulihkan estimasi barang yang sama. |
| `UI-10` | Percakapan EcoBot | Pesan, saran cepat, panduan offline per topik dan kirim ulang diuji. Draf tetap tersedia setelah memilih saran. |
| `UI-11` | Pembuatan tiket dan Setor QR | QR, hitung mundur dan bagian kode manual tersedia. Harga estimasi, berat akhir dan masa berlaku tiket diuji. |
| `UI-12` | Konfirmasi setoran terverifikasi | Transaksi simulasi menampilkan berat akhir, tabungan, poin dan dampak masyarakat. |
| `UI-13` | Peta dan detail drop-point | Peta offline memakai koordinat lokasi. Memilih penanda lalu membuat setoran ke lokasi yang sama diuji di 320 dp dan teks 200%. |
| `UI-14` | Peringkat, hadiah dan komunitas | Podium dan peringkat komunitas sendiri tampil di Chrome. Tab hadiah dan kegiatan dapat dibuka dari halaman yang sama. |
| `UI-15` | Daftar, detail dan pembuatan kegiatan | Agenda warga berilustrasi cukil Banyumas, detail pengumuman, filter status, tab Saya ikuti, dan formulir jadwal diuji pada ponsel, tablet, desktop, serta 320 dp kontras tinggi teks 200%. |
| `UI-16` | Laporan sampah dan bukti pembersihan | Pengujian mencakup alur tampilan, asal foto, jarak lokasi, urutan dan usia bukti. |
| `UI-17` | Pengaturan aksesibilitas | Kontras tinggi dan teks 200% diuji. Pilihan ukuran teks dipulihkan saat demo dibuka kembali. |
| `UI-18` | Pemindaian operator dan penimbangan | Simulasi QR dan konfirmasi pembayaran diuji. Uji kamera serta lampu memerlukan ponsel Android fisik. |
| `UI-19` | Rekap dan harga operator | Lokasi, jumlah setoran, berat, nilai dan daftar harga tampil di rekap operator. |
| `UI-20` | Audit antarmuka dan paket rilis | Hasil otomatis dan cakupan perangkat dicatat di bawah tabel. |

### Hasil verifikasi · 24 November 2026

Layar yang ditinjau menggunakan hasil render aplikasi Flutter dengan data simulasi Banyumas. [Lihat enam layar dari demo warga dan operator](UI_PREVIEW.jpg).

- `flutter analyze --no-pub` selesai tanpa temuan. Seluruh 127 pengujian `flutter test --no-pub` lulus, termasuk tampilan 320 dp dengan ukuran teks 200%, kontras tinggi, pemulihan item pilah dan kirim ulang di EcoBot.
- Demo web lulus pemeriksaan Chrome pada lebar 360 px. Indikator pemindaian terlihat, formulir manual terbuka saat offline dan ukuran teks 200% pulih setelah dimuat ulang. Penelusuran 17 tampilan mencatat nol permintaan jaringan eksternal dan nol galat halaman. Setoran simulasi 2,40 kg tampil di rekap operator senilai Rp7.200.
- Tiga APK demo rilis lolos `scripts/inspect_apk.py`, termasuk pemeriksaan pemindai dan konfigurasi publik. Ukuran `armeabi-v7a` 14,63 MB, `arm64-v8a` 15,21 MB, dan `x86_64` 15,73 MB. Paket demo menggunakan ID `com.example.zerosampah_flutter.preview` dan bisa dipasang berdampingan dengan aplikasi utama.
- Audit `lib/features` menemukan nol penggunaan warna Material generik, `fontSize` langsung dan `OutlineInputBorder()` kosong yang tercantum dalam UI-20. Istilah internal yang diperiksa hanya muncul dalam kode atau komentar.
- Pengujian perangkat fisik yang masih terbuka adalah memindai QR cetak atau dari layar kedua dan menyalakan lampu kamera. `flutter devices` mendeteksi Windows, Chrome dan Edge pada sesi ini.
