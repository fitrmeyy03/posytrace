# Backend Firebase PosyTrace

Backend memakai Firebase untuk **satu Posyandu: Posyandu Kejora**.

| Layanan | Dipakai untuk | Paket |
| --- | --- | --- |
| Authentication (email/sandi) | Masuk dengan nomor HP. Nomor HP diubah menjadi `08xxx@posytrace.local` | Spark (gratis) |
| Cloud Firestore | Semua data: pengguna, balita, kunjungan, jadwal, artikel, notifikasi | Spark (gratis) |
| Cloud Messaging (FCM) | Push notifikasi saat aplikasi tertutup | Gratis, tapi pengirimnya Cloud Functions |
| Cloud Functions | Push, pengingat H-1 pukul 16.00 WIB, reset kata sandi, menonaktifkan akun | **Blaze (bayar sesuai pemakaian)** |

## Tanpa Cloud Functions (paket Spark) vs dengan Cloud Functions (Blaze)

Aplikasi tetap bisa dipakai penuh di paket Spark, dengan beberapa batasan:

| Fitur | Spark | Blaze + Cloud Functions |
| --- | --- | --- |
| Masuk, catat kunjungan, grafik, jadwal, artikel | Ya | Ya |
| Notifikasi gizi buruk, jadwal baru, artikel baru | Muncul saat aplikasi dibuka | Push ke HP walau aplikasi tertutup |
| Pengingat H-1 pukul 16.00 | Dijadwalkan di HP orang tua (setelah orang tua membuka aplikasi sejak jadwal dibuat) | Dari server untuk semua orang tua aktif |
| Reset kata sandi oleh kader/bidan | Tidak bisa | Ya |
| Akun dinonaktifkan | Ditolak saat masuk dan oleh aturan keamanan | Juga diblokir di Authentication |

Untuk satu Posyandu, pemakaian Cloud Functions biasanya masih di bawah kuota gratis
bulanan Blaze, tetapi Blaze tetap meminta kartu pembayaran dan tagihan bisa muncul bila
pemakaian melewati kuota. Tetapkan batas anggaran (budget alert) di Google Cloud.

## Isi folder

```
firebase.json              # konfigurasi Firebase CLI dan emulator
.firebaserc                # ID proyek (ganti dengan proyek milik sendiri)
firestore.rules            # aturan keamanan per peran
firestore.indexes.json     # indeks (isi artikel tidak diindeks)
functions/
  index.js                 # Cloud Functions
  pengingat.js             # pengingat H-1
  bantuan.js               # fungsi kecil yang diuji
  alat/siapkan.js          # skrip data awal (akun bidan pertama, pengaturan)
  alat/data_contoh.json    # data contoh untuk emulator (sama dengan Mode contoh)
  uji/                     # uji aturan keamanan dan Cloud Functions di emulator
tool/ekspor_data_contoh_test.dart  # membuat ulang data_contoh.json dari Mode contoh
```

## Struktur data (Firestore)

Mengikuti kamus data skripsi, dengan beberapa tambahan yang ditandai *.

| Koleksi | ID dokumen | Kolom |
| --- | --- | --- |
| `pengguna` | UID Authentication | nama, no_hp, peran (`kader`/`bidan`/`orang_tua`), status_akun (`aktif`/`nonaktif`), sandi_sementara, token_fcm, terakhir_masuk*, dibuat_pada |
| `balita` | kode balita, contoh `KJR-024`* | id_orang_tua, nama, jenis_kelamin (`L`/`P`), tanggal_lahir (`yyyy-MM-dd`), dibuat_pada |
| `kunjungan` | otomatis | id_balita, id_orang_tua*, id_kader, id_jadwal, tanggal_ukur, umur_bulan, berat_badan, tinggi_badan, lingkar_kepala, lingkar_lengan, zscore_bbu/tbu/bbtb, status_bbu/tbu/bbtb, dibuat_pada |
| `jadwal` | otomatis | id_kader, tanggal, jam_mulai, jam_selesai, lokasi, kegiatan, pengingat_terkirim |
| `artikel` | otomatis | id_bidan, nama_penulis*, judul, kategori (Gizi/PMT/Imunisasi/Stimulasi), isi, gambar_sampul (`asset:<id>` template bawaan, mis. `asset:gizi-2`), status (`terbit`/`draf`), tanggal_terbit, dibaca* |
| `notifikasi` | otomatis, pengingat: `pengingat_<idJadwal>_<idOrangTua>` | id_penerima, jenis, id_kunjungan, id_jadwal, id_artikel, judul, pesan, sudah_dibaca, dibuat_pada |
| `pengaturan/aplikasi`* | tetap | nama_posyandu, lokasi_default, puskesmas, cloud_functions_aktif |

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
cd functions
npm install
npm run uji                          # uji aturan keamanan + Cloud Functions
npx firebase emulators:start --project demo-posytrace
```

Di terminal lain, isi data contoh lalu jalankan aplikasi ke emulator:

```bash
cd functions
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
   `npx firebase deploy --only firestore:rules,firestore:indexes`
4. Buat akun bidan pertama dan pengaturan Posyandu Kejora. Unduh kunci akun layanan
   (Project settings → Service accounts), simpan di luar folder proyek, lalu:

   ```bash
   cd functions
   GOOGLE_APPLICATION_CREDENTIALS=/lokasi/kunci.json GCLOUD_PROJECT=<id-proyek> \
     node alat/siapkan.js awal --nama "Bidan ..." --hp 08xxxxxxxxxx \
     --puskesmas "Puskesmas ..." --lokasi "Balai Dusun Krajan"
   ```

   Sandi sementara dicetak di layar; bidan menggantinya saat pertama masuk. Kunci akun
   layanan jangan dibagikan atau dimasukkan ke Git.
5. (Opsional, paket Blaze) Pasang Cloud Functions lalu tandai aktif:

   ```bash
   npx firebase deploy --only functions
   node alat/siapkan.js cloud-functions-aktif   # dengan variabel lingkungan seperti langkah 4
   ```

Selanjutnya bidan membuat akun kader dari aplikasi, dan kader membuat akun orang tua
beserta data balitanya.
