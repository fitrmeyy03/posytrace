# Struktur Kode

Dokumen ini menjelaskan pembagian folder di `lib/` dan aturan penempatan kode baru.
Tujuannya satu: saat menambah layar atau data baru, tidak perlu menebak file-nya
diletakkan di mana.

## Pohon direktori

```
lib/
├── main.dart                  # MaterialApp, rute, AppScope
├── bootstrap.dart             # memilih Firebase, emulator, atau Mode contoh
├── firebase_options.dart      # dibuat ulang oleh `flutterfire configure`
├── core/
│   ├── constants/app_colors.dart
│   ├── gizi/
│   │   ├── who_tables.dart    # tabel LMS WHO (BB/U, TB/U, BB/TB)
│   │   └── status_gizi.dart   # Z-score dan label Permenkes 2/2020
│   ├── theme/
│   └── widgets/               # widget dipakai ulang, termasuk grafik garis
├── data/
│   ├── models.dart            # Pengguna, Balita, Kunjungan, Jadwal, Artikel, Notifikasi
│   ├── backend.dart           # antarmuka Backend + DataPosyandu
│   ├── firebase_backend.dart  # Firebase Auth, Firestore, Functions
│   ├── demo_backend.dart      # Mode contoh (data di HP, tanpa internet)
│   ├── app_state.dart         # status aplikasi (ChangeNotifier) dan aturan bisnis
│   ├── pengingat*.dart        # notifikasi lokal dan pengingat H-1
│   └── tanggal.dart           # format tanggal Indonesia
└── features/
    ├── auth/  onboarding/  parent/  kader/  midwife/
    └── shared/presentation/   # halaman & widget lintas peran
```

## Aturan penempatan

**`core/` tidak berisi halaman.** Isinya hanya hal yang dipakai lebih dari satu fitur:
model, tema, konstanta, widget, dan data sementara. `core/` juga tidak boleh mengimpor
apa pun dari `features/`.

**`features/<nama>/` adalah satu domain atau satu peran.** Saat ini semua fitur masih
satu lapis, yaitu `presentation/pages/`. Lapis lain (`data/`, `domain/`) baru dibuat
ketika memang ada isinya — jangan bikin folder kosong untuk mengantisipasi masa depan.

**`features/shared/` untuk halaman yang dipakai lebih dari satu peran.** Contoh:
profil, notifikasi, grafik pertumbuhan, detail anak, dan ganti kata sandi dipakai oleh
orang tua, kader, maupun bidan. Halaman yang hanya dipakai satu peran tetap di dalam
folder peran tersebut.

**Data lewat `data/`.** Halaman membaca data dari `AppState` (`context.app`) dan tidak
memanggil Firebase langsung. `AppState` memakai `Backend`, yang diisi `FirebaseBackend`
atau `DemoBackend`, sehingga semua halaman bisa diuji tanpa Firebase.

## Konvensi penamaan

| Objek | Pola | Contoh |
| --- | --- | --- |
| Halaman | `<nama>_page.dart` | `record_visit_page.dart` |
| Widget yang dipakai ulang | `<nama>.dart` di `core/widgets/` | `app_mascot.dart` |
| Shell navigasi | `<peran>_main_shell.dart` | `kader_main_shell.dart` |

Impor antar folder memakai jalur relatif, mengikuti gaya yang sudah ada di kode.

## Yang sengaja belum ada

Struktur ini tidak memakai `repository`, `usecase`, atau `bloc`. Satu `AppState` dengan
`ChangeNotifier` cukup untuk satu Posyandu dan tiga peran. Backend Firebase dijelaskan di
[backend.md](backend.md).
