# PosyTrace

Aplikasi pemantauan tumbuh kembang anak dan kegiatan Posyandu, dikembangkan sebagai
skripsi. Satu aplikasi dengan tiga peran pengguna:

| Peran | Fokus layar |
| --- | --- |
| Orang tua | Beranda anak (kartu bisa digeser), perkembangan anak (grafik garis + riwayat), jadwal, artikel, notifikasi |
| Kader | Data orang tua dan balita, catat kunjungan (BB, TB, lingkar kepala, LiLA), jadwal posyandu |
| Bidan | Pemantauan status gizi, kelola akun kader, artikel edukasi |

Aplikasi dipakai untuk satu Posyandu: **Posyandu Kejora**. Status gizi dihitung dengan
Z-score WHO untuk BB/U, TB/U dan BB/TB dengan label Permenkes No. 2 Tahun 2020; LiLA dicatat
dan ditampilkan saja.

## Status

Siap dipakai dengan Firebase paket Spark yang gratis (Authentication dan Firestore), tanpa
Cloud Functions. Notifikasi dibuat oleh HP pengguna sendiri: pengingat jadwal H-1 pukul 16.00
dijadwalkan di HP orang tua, dan notifikasi lain dicek di latar belakang kira-kira tiap 15 menit.
Selama `lib/firebase_options.dart` belum dibuat dengan `flutterfire configure`, aplikasi
berjalan dalam **Mode contoh**: data contoh di HP, tanpa internet. Akun contoh (sandi
`posytrace`): kader 081234567890, orang tua 081398765432, bidan 081211112222.

## Menjalankan

Prasyarat: Flutter 3.38.3 (Dart 3.10.1) atau lebih baru.

```bash
flutter pub get
flutter run                       # Mode contoh bila Firebase belum dikonfigurasi
flutter build apk --release       # file APK di build/app/outputs/flutter-apk/
```

Menghubungkan ke Firebase, data awal dan aturan keamanan dijelaskan di
[docs/backend.md](docs/backend.md).

## Pengujian

```bash
flutter analyze
flutter test
cd backend && npm install && npm run uji     # aturan keamanan Firestore (emulator)
```

## Struktur proyek

```
lib/
├── main.dart, bootstrap.dart # entry point, pemilihan backend
├── core/                     # tema, warna, widget, perhitungan status gizi WHO
├── data/                     # model, AppState, FirebaseBackend, DemoBackend
└── features/                 # halaman per peran: auth, onboarding, parent, kader, midwife, shared
backend/                      # skrip data awal + uji aturan di emulator
firestore.rules               # aturan keamanan Firestore
```

Penjelasan lengkap dan aturan penempatan kode ada di [docs/architecture.md](docs/architecture.md).

## Alur kerja Git

Repositori memakai tiga branch tetap yang tidak dihapus setelah merge:

| Branch | Peran |
| --- | --- |
| `main` | Production — stabil, siap sidang. PR + CI wajib, force-push dilarang |
| `staging` | Pra-rilis — uji sebelum masuk `main` |
| `develop` | Integrasi harian |

Pekerjaan dilakukan di branch sementara `feat/...`, `fix/...`, `docs/...`, atau `chore/...`,
lalu naik tahap lewat pull request: `feat` → `develop` → `staging` → `main`. Rilis ditandai
tag `vX.Y.Z`. Riwayat perubahan dicatat di [CHANGELOG.md](CHANGELOG.md).

Detail perintah dan aturannya ada di [docs/git-workflow.md](docs/git-workflow.md).

## Dokumen pendukung

Diagram alur dan ERD tersimpan di root repositori dalam format Mermaid (`.mmd`):

- `posytrace_flowchart.mmd`, `posytrace_erd.mmd` — alur umum dan rancangan basis data
- `flowchart_*.mmd` — alur per fitur (login, jadwal, pengukuran, notifikasi, artikel, grafik)
- `posytrace_activity*.mmd` — activity diagram
