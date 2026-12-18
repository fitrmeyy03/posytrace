# Changelog

Semua perubahan penting pada proyek ini dicatat di file ini.
Format mengikuti [Keep a Changelog](https://keepachangelog.com/id/1.1.0/).

## [Unreleased]

### Ditambahkan

- Backend Firebase paket Spark (gratis): login nomor HP, data per peran di Firestore, aturan
  keamanan per peran, skrip data awal dan uji di Firebase Emulator. Tanpa Cloud Functions:
  notifikasi dicek HP di latar belakang kira-kira tiap 15 menit (workmanager) dan pengingat
  H-1 pukul 16.00 WIB dijadwalkan di HP orang tua
- Mode contoh dengan data Posyandu Kejora (kode balita KJR-024 dst.) bila Firebase belum
  dikonfigurasi
- Status gizi Z-score WHO (BB/U, TB/U, BB/TB) dengan label Permenkes 2/2020; LiLA dicatat
- Notifikasi gizi buruk untuk bidan dan orang tua; notifikasi jadwal baru dan artikel terbit
  untuk orang tua; pengingat jadwal H-1 pukul 16.00
- Orang tua: halaman Perkembangan Anak (grafik garis dengan garis bantu + riwayat)
- Kader: catat kunjungan dengan hasil langsung, kelola jadwal (pop-up catat kunjungan hanya
  untuk jadwal hari ini), buat akun orang tua dan data balita
- Bidan: kelola akun kader (aktif/nonaktif), artikel dengan draf dan sampul bawaan (16 template, 4 per topik; tanpa unggah gambar)

- Peran kader: pengelolaan data orang tua, pencatatan kunjungan, dan jadwal posyandu
- Halaman surveilans status gizi dan pengelolaan Posyandu untuk bidan
- Halaman detail anak, grafik pertumbuhan, dan ganti kata sandi
- Dokumen alur (flowchart), activity diagram, dan ERD dalam format Mermaid
- Workflow CI untuk `flutter analyze` dan `flutter test`
- Animasi splash screen (maskot memantul, melambai, berkedip) dan splash native oranye
  untuk Android, tanpa paket tambahan
- Animasi masuk tiap slide onboarding: maskot menyapa, kartu dan teks muncul bertahap

### Diubah

- Halaman lintas peran dipindah dari `core/shared/pages/` ke
  `features/shared/presentation/pages/`
- Model `ChildProfile` dipindah ke `core/models/`

### Dihapus

- Sisa multi-Posyandu (Posyandu Melati, Mawar, Anggrek) dan halaman kelola Posyandu
- Data dummy lama `core/data/demo_data.dart` dan model di `core/models/`
- Halaman pendaftaran dan lupa kata sandi
- Beberapa pengujian lama yang sudah tidak relevan
