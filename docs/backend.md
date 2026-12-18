# Backend Firebase PosyTrace

Backend memakai Firebase untuk **satu Posyandu: Posyandu Kejora**.

Proyek memakai paket **Spark (gratis, tanpa kartu pembayaran)** dan tidak memakai Cloud
Functions. Semua yang dulu dikerjakan server sekarang dikerjakan HP pengguna sendiri.

| Layanan | Dipakai untuk |
| --- | --- |
| Authentication (email/sandi) | Masuk dengan nomor HP. Nomor HP diubah menjadi `08xxx@posytrace.local` |
| Cloud Firestore | Semua data: pengguna, balita, kunjungan, jadwal, artikel, notifikasi |

## Notifikasi tanpa server

| Notifikasi | Cara kerja |
| --- | --- |
| Gizi buruk (bidan dan orang tua) | Saat kader menyimpan kunjungan dengan hasil gizi buruk, aplikasi kader menulis dokumen `notifikasi` untuk bidan dan orang tua. HP penerima mengecek notifikasi baru di latar belakang kira-kira tiap 15 menit (`lib/data/cek_latar.dart`, paket workmanager), lalu menampilkannya. Saat aplikasi terbuka, notifikasi langsung muncul. |
| Jadwal baru, artikel terbit (orang tua) | Sama: ditulis oleh aplikasi kader atau bidan, lalu dicek HP orang tua. |
| Pengingat jadwal H-1 pukul 16.00 WIB | Dijadwalkan sebagai notifikasi lokal di HP orang tua (`lib/data/pengingat_hp.dart`), saat aplikasi dibuka atau saat pengecekan latar belakang berjalan. Tetap muncul walau aplikasi tertutup. |

Batasan yang perlu diketahui:

- Pengecekan latar belakang paling cepat tiap 15 menit. Android atau iOS bisa menundanya
  saat baterai hemat, HP mati, atau tidak ada internet. iOS menentukan sendiri kapan tugas
  latar belakang dijalankan, dan tidak menjalankannya bila aplikasi ditutup paksa dari daftar
  aplikasi.
- Orang tua perlu masuk dan membuka aplikasi sekali di HP-nya, dan mengizinkan notifikasi.
- Akun yang dinonaktifkan bidan ditolak saat masuk dan oleh aturan keamanan, tetapi tetap ada
  di Authentication (tanpa server, status di Authentication tidak bisa diubah dari aplikasi).
- Reset kata sandi: menunggu keputusan cara reset (email asli atau skrip pengelola). Di mode
  Firebase tombol reset untuk sementara menampilkan pesan bahwa fitur belum tersedia.

## Isi folder

```
firebase.json              # konfigurasi Firebase CLI dan emulator
.firebaserc                # ID proyek (ganti dengan proyek milik sendiri)
firestore.rules            # aturan keamanan per peran
firestore.indexes.json     # indeks (isi artikel tidak diindeks)
backend/
  alat/siapkan.js          # skrip data awal (akun bidan pertama, pengaturan)
  alat/data_contoh.json    # data contoh untuk emulator (sama dengan Mode contoh)
  uji/aturan.test.js       # uji aturan keamanan di emulator
tool/ekspor_data_contoh_test.dart  # membuat ulang data_contoh.json dari Mode contoh
```

## Struktur data (Firestore)

Mengikuti kamus data skripsi, dengan beberapa tambahan yang ditandai *.

| Koleksi | ID dokumen | Kolom |
| --- | --- | --- |
| `pengguna` | UID Authentication | nama, no_hp, peran (`kader`/`bidan`/`orang_tua`), status_akun (`aktif`/`nonaktif`), sandi_sementara, terakhir_masuk*, dibuat_pada |
| `balita` | kode balita, contoh `KJR-024`* | id_orang_tua, nama, jenis_kelamin (`L`/`P`), tanggal_lahir (`yyyy-MM-dd`), dibuat_pada |
| `kunjungan` | otomatis | id_balita, id_orang_tua*, id_kader, id_jadwal, tanggal_ukur, umur_bulan, berat_badan, tinggi_badan, lingkar_kepala, lingkar_lengan, zscore_bbu/tbu/bbtb, status_bbu/tbu/bbtb, dibuat_pada |
| `jadwal` | otomatis | id_kader, tanggal, jam_mulai, jam_selesai, lokasi, kegiatan, pengingat_terkirim |
| `artikel` | otomatis | id_bidan, nama_penulis*, judul, kategori (Gizi/PMT/Imunisasi/Stimulasi), isi, gambar_sampul (`asset:<id>` template bawaan, mis. `asset:gizi-2`), status (`terbit`/`draf`), tanggal_terbit, dibaca* |
| `notifikasi` | otomatis, pengingat: `pengingat_<idJadwal>_<idOrangTua>` | id_penerima, jenis, id_kunjungan, id_jadwal, id_artikel, judul, pesan, sudah_dibaca, dibuat_pada |
| `pengaturan/aplikasi`* | tetap | nama_posyandu, lokasi_default, puskesmas |

`kunjungan.id_orang_tua` disalin dari balita supaya orang tua bisa membaca hasil
penimbangan anaknya sendiri tanpa membuka data balita lain.

## Aturan keamanan singkat

- Orang tua: hanya data anak sendiri, jadwal, artikel terbit, notifikasi sendiri.
- Kader: membuat akun orang tua, data balita, kunjungan (atas namanya sendiri), jadwal,
  notifikasi gizi buruk dan jadwal baru.
- Bidan: membaca semua data balita, membuat/menonaktifkan akun kader, menulis artikel,
  notifikasi artikel baru.
- Akun nonaktif tidak bisa membaca data apa pun selain akunnya sendiri.
- `pengaturan` hanya diubah lewat console atau skrip.

## Menjalankan di komputer sendiri (Firebase Emulator)

Butuh Node.js 22 dan Java 21 atau lebih baru.

```bash
cd backend
npm install
npm run uji                          # uji aturan keamanan
npx firebase emulators:start --project demo-posytrace
```

Di terminal lain, isi data contoh lalu jalankan aplikasi ke emulator:

```bash
cd backend
FIRESTORE_EMULATOR_HOST=127.0.0.1:8080 FIREBASE_AUTH_EMULATOR_HOST=127.0.0.1:9099 \
  GCLOUD_PROJECT=demo-posytrace node alat/siapkan.js contoh
cd ..
flutter run --dart-define=EMULATOR_HOST=10.0.2.2   # emulator Android; HP asli: IP komputer
```

Akun contoh (sandi `posytrace`): kader 081234567890, orang tua 081398765432,
bidan 081211112222.

## Menghubungkan ke proyek Firebase milik sendiri

1. Buat proyek di Firebase console, aktifkan **Authentication → Email/Password** dan
   **Firestore** (lokasi `asia-southeast2` / Jakarta).
2. Di folder aplikasi jalankan `flutterfire configure` dan pilih proyek tadi. Perintah ini
   mengganti `lib/firebase_options.dart` dan menambahkan `google-services.json`.
3. Ganti ID proyek di `.firebaserc`, lalu pasang aturan dan indeks:
   `cd backend && npm install && npx firebase login && npx firebase deploy --only firestore`.
   Tidak ada Cloud Functions yang dipasang, jadi paket Spark cukup.
4. Buat akun bidan pertama dan pengaturan Posyandu Kejora. Unduh kunci akun layanan
   (Project settings → Service accounts), simpan di luar folder proyek, lalu:

   ```bash
   cd backend
   GOOGLE_APPLICATION_CREDENTIALS=/lokasi/kunci.json GCLOUD_PROJECT=<id-proyek> \
     node alat/siapkan.js awal --nama "Bidan ..." --hp 08xxxxxxxxxx \
     --puskesmas "Puskesmas ..." --lokasi "Balai Dusun Krajan"
   ```

   Sandi sementara dicetak di layar; bidan menggantinya saat pertama masuk. Kunci akun
   layanan jangan dibagikan atau dimasukkan ke Git.
Selanjutnya bidan membuat akun kader dari aplikasi, dan kader membuat akun orang tua
beserta data balitanya.
