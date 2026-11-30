# Logo ZeroSampah

Angka nol bergaya serif yang dicoret sehelai daun: **nol sampah** yang tumbuh
kembali menjadi sumber daya. Daun dipotong dari angka nol dengan celah tipis
agar keduanya tetap terbaca terpisah pada ukuran ikon kecil.

| Berkas | Pemakaian |
|---|---|
| `zerosampah-mark-1024.png` | Ikon persegi penuh (tanpa sudut membulat), mis. untuk toko aplikasi |
| `zerosampah-mark-rounded-1024.png` | Ikon dengan sudut membulat dan latar transparan, untuk dokumen dan slide |
| `zerosampah-glyph-1024.png` | Simbol saja tanpa latar, untuk dicetak di atas warna hutan |
| `zerosampah-lockup.png` | Simbol dan nama "ZeroSampah" (DM Serif Text), untuk kop dokumen |

## Warna

| Nama | Hex | Peran |
|---|---|---|
| Hutan | `#163D32` | Latar ikon dan panel buku setoran |
| Krem | `#FFF8E8` | Angka nol |
| Emas | `#F3D18D` | Sisi terang daun |
| Emas tua | `#D6A24A` | Sisi gelap daun dan tangkai |
| Tinta judul | `#14532D` | Nama "ZeroSampah" di atas latar terang |

## Sumber

Semua berkas di folder ini serta ikon Android, iOS, web, Windows, dan macOS
digambar dari satu sumber, `BrandMarkPainter` di
`lib/core/widgets/ui_kit/brand.dart`, yang juga dipakai logo di dalam aplikasi.
Setelah mengubah bentuk atau warna logo, buat ulang semua ikon dengan:

```powershell
flutter test tool/generate_app_icons_test.dart
```

Berkas XML yang memasang ikon (ikon adaptif Android, tema splash, manifest web)
dirawat manual di samping gambarnya.
