# PRD — ZeroSampah v2 (SEVENT X · Kategori Mobile)

> **Tagline:** *Pilah dari rumah, terverifikasi AI, dampaknya terukur.*
> **Sub-tema:** Responsible Consumption & Production (SDG 12)
> **Platform:** Flutter (prioritas Android, bisa jalan di iOS/Web) · **Waktu pengerjaan MVP:** 15 hari

---

## 1. Ringkasan

ZeroSampah v2 adalah aplikasi mobile yang mengubah warga jadi **pemilah sampah di sumber**. Warga memotret sampahnya, lalu AI memberi tahu cara memilahnya dan berapa nilainya. Sampah yang sudah dipilah disetor ke bank sampah atau KSM terdekat lewat **QR**, operator menimbangnya, lalu warga mendapat **poin + saldo**. Semua setoran tercatat sebagai **dampak terukur** (kg yang tidak jadi masuk TPA, estimasi CO₂e yang dicegah, dan nilai ekonominya), baik per orang, per RT/komunitas, maupun per kota.

Kami tidak membangun infrastruktur baru. Kami membangun **lapisan perilaku + verifikasi** di atas infrastruktur yang sudah ada (bank sampah, KSM, TPST). Karena itu solusinya **scalable**: daerah baru cukup didaftarkan sebagai *drop-point* tanpa perlu armada.

### Keterkaitan dengan target SDG 12

| Target | Bagaimana ZeroSampah menjawabnya |
|---|---|
| **12.5** Mengurangi timbulan sampah lewat pencegahan, reduce, reuse, recycle | Inti produk: pilah di sumber → setor → daur ulang. Metrik utama = kg yang dialihkan dari TPA |
| **12.3** Mengurangi separuh sampah makanan | Kategori **Organik/Sisa Makanan** disetor ke KSM maggot BSF/kompos; dilacak terpisah |
| **12.8** Masyarakat punya informasi & kesadaran gaya hidup berkelanjutan | AI Scan & Pilah + EcoBot sebagai edukasi *just-in-time* |
| *(Bonus)* SDG 8 | Saldo setoran = penghasilan tambahan warga; volume yang naik menghidupkan bank sampah/KSM |

---

## 2. Masalah

Data SIPSN 2024 (KLH). Angka ini wajib diverifikasi ulang sebelum dimasukkan ke pitch deck.
- Timbulan sampah nasional yang tercatat **±34 juta ton/tahun**, dan **±40% belum terkelola**.
- Komposisi terbesar adalah **sisa makanan (±39%)**, disusul **plastik (±20%)**.
- **Rumah tangga** menyumbang **±50%** sampah.

**Akar masalah yang dijawab aplikasi:**
1. **Tidak tahu cara memilah.** Warga bingung, misalnya "styrofoam masuk mana?" atau "kemasan sachet laku nggak?".
2. **Tidak ada insentif yang terasa.** Bank sampah konvensional masih dicatat manual di buku, saldonya tidak transparan, dan hasilnya tidak terlihat.
3. **Dampaknya tidak terlihat.** Warga, RT, maupun pemda tidak punya data real-time berapa sampah yang berhasil dialihkan.
4. **Rawan kecurangan.** Program poin atau bersih-bersih gampang dimanipulasi kalau tidak ada bukti yang terverifikasi.

**Konteks lokal (nilai jual ke juri Tel-U Purwokerto):** Banyumas dikenal sebagai daerah rujukan pengelolaan sampah (TPST, KSM, aplikasi **Salinmas** untuk penjemputan). Kalau Salinmas fokus di **logistik penjemputan**, ZeroSampah fokus di **perilaku warga, verifikasi, dan dampak terukur**. Posisinya *melengkapi*, bukan menyaingi. Ke depan, data setoran bisa diintegrasikan ke sistem pemda.

---

## 3. Evolusi dari versi saat ini (gap analysis)

| Fitur sekarang | Masalah dari sisi juri | Aksi di v2 |
|---|---|---|
| Lapor sampah liar + peta | Sifatnya *end-of-pipe* (lebih dekat ke SDG 11), bukan konsumsi/produksi | **Pertahankan sebagai fitur pendukung**; peta juga menampilkan *drop-point* bank sampah/KSM |
| Event bersih-bersih + verifikasi AI before/after | Bagus untuk anti-fraud, tapi bukan inti SDG 12 | **Pertahankan** sebagai "Aksi Komunitas"; mesin verifikasi AI dipakai ulang |
| EcoBot (chat AI) | Generik, hasilnya tidak berujung aksi | Diubah jadi **AI Scan & Pilah** yang terstruktur dan selalu diakhiri tombol "Setor ke drop-point terdekat" |
| Leaderboard (masih data sampel) | Individual, datanya dummy | **Leaderboard komunitas** (RT/kelurahan/kampus) dari data setoran nyata |
| Rewards (poin dihitung di client) | Sumber poin tidak jelas & rawan dicurangi | **Ledger poin di server**; poin hanya didapat dari aksi yang terverifikasi |
| — | Tidak ada loop ekonomi & data dampak | **BARU:** Setor via QR, Mode Operator, Dashboard Dampak |

---

## 4. Solusi — Core Loop

```mermaid
flowchart LR
    A["Scan & Pilah (AI)"] --> B["Setor ke drop-point (QR)"]
    B --> C["Operator timbang & verifikasi"]
    C --> D["Poin + saldo masuk"]
    D --> E["Dashboard dampak terukur"]
    E --> F["Leaderboard komunitas"]
    F --> A
    G["Lapor titik sampah liar"] --> H["Event bersih-bersih"]
    H --> I["Verifikasi AI before/after"]
    I --> D
```

---

## 5. Persona & Peran

| Peran | Siapa | Kebutuhan utama |
|---|---|---|
| **Warga** (utama) | Ibu rumah tangga, mahasiswa kos, pekerja | Cara pilah yang cepat, insentif nyata, bisa melihat dampaknya |
| **Operator Drop-point** | Pengelola bank sampah / KSM | Pencatatan setoran cepat (scan QR + input berat), rekap otomatis |
| **Koordinator Komunitas** | Ketua RT, BEM/UKM kampus | Memantau partisipasi anggota, menggerakkan event |

> [!NOTE]
> Dashboard pemda/DLH berbasis web **di luar scope MVP**. Di pitch, cukup ditunjukkan sebagai roadmap.

---

## 6. Fitur & Prioritas

### P0 — Wajib ada di demo

#### F1. AI Scan & Pilah *(upgrade dari EcoBot + `detectWaste`)*
- Warga memotret 1 item atau 1 kantong sampah. AI mengembalikan JSON: `items[]` berisi `{nama, kategori (organik/anorganik-daur-ulang/residu/B3), caraPilah, lakuDijual (bool), estimasiHargaPerKg}` + `tips`.
- Hasil ditampilkan sebagai **kartu**, bukan paragraf chat. Di bawahnya ada CTA **"Setor ke drop-point terdekat"** yang terhubung ke F2/F5.
- Harga diambil dari **tabel harga drop-point di server**, bukan dari AI, supaya tidak halusinasi. AI hanya mengklasifikasikan.
- **AC:** respons di bawah 6 detik di 4G, foto dikompres maksimal 1024px/≤300 KB sebelum dikirim, ada fallback manual "pilih kategori sendiri" kalau AI gagal.

#### F2. Setor Sampah via QR *(BARU, inti produk)*
- Warga membuat **tiket setoran**: memilih kategori & estimasi berat, lalu muncul **QR sekali pakai** (`qr_flutter`, sudah ada di dependencies) yang berlaku 24 jam.
- Di lokasi, operator men-scan QR (`mobile_scanner`, sudah ada), memasukkan **berat aktual per kategori**, opsional mengambil foto timbangan, lalu konfirmasi.
- Server menghitung poin & saldo dari tabel harga drop-point, menulis ke **ledger**, lalu mengirim notifikasi ke warga.
- **AC:** QR hanya bisa dipakai sekali, operator bisa menyelesaikan 1 setoran dalam ≤ 30 detik, dan riwayat setoran muncul di app warga.

#### F3. Mode Operator *(BARU)*
- Role `operator` (diset lewat metadata Clerk) membuka tab khusus berisi Scan QR, Setoran Hari Ini, dan Rekap kg per kategori.
- Operator bisa mengubah **harga per kg** di drop-point miliknya.

#### F4. Dashboard Dampak Terukur *(upgrade Home)*
- Kartu personal: **kg dialihkan dari TPA**, **estimasi CO₂e dicegah**, **Rp dihasilkan**, streak mingguan.
- Kartu komunitas/kota: total kg, jumlah warga aktif, serta grafik mingguan.
- Faktor emisi per kategori disimpan di config server, dan **sumbernya dicantumkan di app** (mis. US EPA WARM / IPCC). Ini penting supaya klaim "terukur" bisa dipertanggungjawabkan.

#### F5. Peta Drop-point *(upgrade Maps)*
- Layer drop-point (bank sampah/KSM/TPS3R) lengkap dengan jam buka & kategori yang diterima, plus layer laporan sampah liar.
- Fitur "Terdekat dari saya" memakai `geolocator`.
- **Seed data:** minimal 10 titik nyata/realistis di Purwokerto.

#### F6. Ledger Poin & Rewards *(perbaikan Rewards)*
- Poin hanya bertambah lewat **event server**: setoran terverifikasi, cleanup yang lolos AI, atau laporan yang divalidasi.
- Penukaran poin juga diproses di server (saldo tidak boleh minus, idempoten).
- Katalog tetap dipakai, tapi brand mitra (GoPay dll.) diberi label **"Mitra simulasi"** di MVP.

### P1 — Kalau waktu cukup (nilai tambah besar)

- **F7. Leaderboard Komunitas:** peringkat RT/kelurahan/kampus berdasarkan kg per kapita, bukan cuma total, supaya adil untuk komunitas kecil.
- **F8. Aksi Komunitas:** event + verifikasi AI before/after yang sudah ada, ditambah cek **GPS & timestamp** foto untuk anti-fraud.
- **F9. Tantangan Mingguan:** contoh "Minggu Tanpa Sachet" atau "Setor 2 kg organik". Ini mendorong *reduce* (12.5), tidak sekadar recycle.
- **F10. Antrean offline:** tiket setoran & laporan tetap bisa dibuat tanpa sinyal, lalu sinkron otomatis.

### P2 — Roadmap (cukup disebut di pitch)
Dashboard web DLH, integrasi Salinmas/penjemputan, pencairan saldo ke e-wallet, model klasifikasi on-device (TFLite) agar bisa offline, dan Bahasa Jawa Banyumasan.

---

## 7. Diferensiasi

| | Bank sampah manual | App jemput (mis. Salinmas) | **ZeroSampah** |
|---|---|---|---|
| Edukasi pilah | ✗ | Terbatas | **AI Scan per item** |
| Pencatatan | Buku | Digital | **QR + ledger** |
| Verifikasi anti-fraud | Manual | — | **Operator + AI before/after** |
| Dampak terukur (kg, CO₂e, Rp) | ✗ | Sebagian | **Real-time, personal → kota** |
| Gerakan komunitas | ✗ | ✗ | **Leaderboard + tantangan** |

---

## 8. Metrik Keberhasilan

- **North Star:** kg sampah terpilah yang tercatat dialihkan dari TPA per minggu.
- **Pendukung:** % warga yang menyetor ≥ 1×/minggu, akurasi AI Scan (yang dikoreksi operator vs. tidak), waktu proses setoran di operator, porsi organik dari total setoran.
- **Untuk demo:** tampilkan angka dari seed data, dan sebutkan secara jujur bahwa itu data simulasi.

---

## 9. Kebutuhan Non-Fungsional (poin penilaian kategori mobile)

### Aksesibilitas
- `Semantics` label di semua tombol ikon & kartu, lalu diuji dengan **TalkBack**.
- Tetap rapi saat `textScaleFactor` 200% (tanpa overflow), kontras teks **WCAG AA**, target sentuh ≥ 48dp.
- Hasil AI Scan bisa **dibacakan (TTS)**, berguna untuk lansia/low-literacy.
- Status tidak hanya dibedakan lewat warna (selalu ada ikon + teks).

### Optimasi
- Kompres gambar sebelum upload. Saat ini base64 ukuran penuh, jadi ini kritis.
- `cached_network_image`, pagination di list, dan `const` widget.
- Build `--split-per-abi` + `--obfuscate`. Target APK < 25 MB per ABI, cold start < 3 detik di HP mid-range.
- Matikan `LogInterceptor` di build release.

### Cross-platform & responsif
- Layout adaptif untuk ponsel kecil (360dp) hingga tablet.
- Bisa jalan di Android, iOS, dan Web (sebagian sudah disiapkan lewat `kIsWeb`).

### Keamanan
> [!WARNING]
> `.env` saat ini dibundel sebagai asset Flutter, sehingga **`CLERK_SECRET_KEY` ikut masuk ke APK** dan bisa diekstrak siapa pun. Hapus dari `.env` app sekarang juga dan rotasi key-nya. Panggilan Gemini juga sebaiknya dipindah ke backend (proxy) supaya API key tidak terekspos dan bisa diberi rate limit.

---

## 10. Arsitektur & Data Model (ringkas)

```mermaid
flowchart LR
    App["Flutter App (Warga / Operator)"] -->|"JWT Clerk"| API["Backend API (existing, API_BASE_URL)"]
    API --> DB[("Database")]
    API --> Gemini["Gemini API (proxy)"]
    API --> Storage["Object storage (foto)"]
```

Entitas baru/ubahan:
- `drop_points` (id, nama, tipe, lat, lng, jam_buka, operator_ids)
- `price_list` (drop_point_id, kategori, rp_per_kg, poin_per_kg)
- `deposits` (id, user_id, drop_point_id, status: `pending|completed|expired`, qr_token, created_at, verified_by, verified_at)
- `deposit_items` (deposit_id, kategori, berat_kg, rp, poin)
- `points_ledger` (id, user_id, delta, sumber: `deposit|cleanup|report|redeem`, ref_id, created_at) → saldo = SUM(delta)
- `communities` + `user_community`
- `emission_factors` (kategori, kgCO2e_per_kg, sumber)

Endpoint utama: `POST /api/deposits`, `POST /api/deposits/{token}/verify` (khusus operator), `GET /api/drop-points?near=`, `GET /api/impact/me`, `GET /api/impact/community/{id}`, `POST /api/ai/scan`, `POST /api/rewards/redeem`.

> [!IMPORTANT]
> Status backend saat ini belum diketahui. Flutter memanggil `/api/users/{id}/stats`, `/api/reports`, dan `/api/events`, jadi kemungkinan ada backend web app. **Hari ke-1 wajib dicek.** Kalau backend tidak bisa diubah, pakai **Supabase** (Postgres + Storage + Edge Function untuk proxy Gemini) dengan Clerk sebagai third-party auth.

---

## 11. Rencana 15 Hari

| Hari | Fokus | Output |
|---|---|---|
| 1 | Cek backend, kunci scope, rotasi secret | Keputusan backend, skema DB final |
| 2–3 | Backend: drop-points, price list, deposits, ledger, impact | Endpoint P0 bisa dipanggil |
| 4–6 | F2 + F3 (alur QR warga ↔ operator) | Alur setor berjalan end-to-end |
| 7–8 | F1 AI Scan terstruktur + kompresi gambar + proxy Gemini | Scan → kartu → CTA setor |
| 9 | F4 Dashboard Dampak | Kartu personal & komunitas |
| 10 | F5 Peta drop-point + F6 ledger rewards | Poin nyata dari setoran |
| 11 | Pass aksesibilitas (TalkBack, text scale, kontras, TTS) | Checklist a11y lulus |
| 12 | Optimasi (APK split, profiling, cache) + P1 kalau sempat | Angka performa untuk slide |
| 13 | Seed data Purwokerto, bug bash di 2–3 HP | Build release stabil |
| 14 | Video demo, pitch deck, README | Materi submit |
| 15 | **Buffer** + submit | ✅ |

**Pembagian kerja paralel** (kalau pakai beberapa akun AI/anggota tim): 
- **Track A:** Backend & data.
- **Track B:** Alur Setor + Mode Operator.
- **Track C:** AI Scan, Dashboard, aksesibilitas.

Integrasi dilakukan setiap sore.

---

## 12. Skenario Demo (±3 menit)

1. **Hook (20 dtk):** "40% sampah Indonesia tidak terkelola, setengahnya dari rumah tangga."
2. **Rina (warga)** memotret kantong sampah. AI memecah isinya: botol PET (laku Rp3.000/kg), sachet (residu), sisa nasi (organik → maggot).
3. Rina membuat tiket setoran, dan QR muncul.
4. Ganti HP: **Pak Darto (operator)** men-scan QR, memasukkan 2,4 kg, lalu konfirmasi.
5. Kembali ke HP Rina: notifikasi masuk berisi +poin, +Rp, **"Kamu mencegah X kg CO₂e"**, dan RT 05 naik ke peringkat 2.
6. Tunjukkan dampak kota, mode TalkBack, dan teks 200%. Ini poin penilaian aksesibilitas.
7. **Penutup:** model scale-up per drop-point dan roadmap integrasi dengan pemda.

---

## 13. Risiko & Mitigasi

| Risiko | Mitigasi |
|---|---|
| AI salah klasifikasi | Harga & poin diambil dari timbangan operator, bukan dari AI; ada koreksi manual |
| Backend tidak siap | Siapkan fallback Supabase sejak hari ke-1 |
| Kecurangan poin | QR sekali pakai, verifikasi oleh operator, ledger server, cek GPS/timestamp di cleanup |
| Kuota/latensi Gemini | Proxy + cache + kompresi gambar; fallback pilih kategori manual |
| Scope creep | P1/P2 baru dikerjakan setelah seluruh P0 lulus AC |

## 14. Di Luar Scope MVP
Dashboard web pemda, pencairan uang sungguhan, armada jemput, model on-device, multi-bahasa.
