// Uji aturan keamanan Firestore dengan Firebase Emulator.
// Jalankan dari folder functions: npm run uji
const fs = require('node:fs');
const path = require('node:path');
const { test, before, beforeEach, after } = require('node:test');
const {
  initializeTestEnvironment, assertSucceeds, assertFails,
} = require('@firebase/rules-unit-testing');
const {
  doc, getDoc, setDoc, updateDoc, collection, query, where, getDocs, increment,
  serverTimestamp, Timestamp, documentId,
} = require('firebase/firestore');

let env;
const sebagai = (uid) => env.authenticatedContext(uid).firestore();

const kunjunganSah = (ubah = {}) => ({
  id_balita: 'KJR-024', id_orang_tua: 'f1', id_kader: 'k1', id_jadwal: null,
  tanggal_ukur: '2026-12-17', umur_bulan: 24, berat_badan: 11.2, tinggi_badan: 85.5,
  lingkar_kepala: 47, lingkar_lengan: 14.5, zscore_bbu: -0.8, zscore_tbu: -0.5, zscore_bbtb: -0.7,
  status_bbu: 'Berat badan normal', status_tbu: 'Normal', status_bbtb: 'Gizi baik', ...ubah,
});

const notifSah = (ubah = {}) => ({
  id_penerima: 'b1', jenis: 'gizi_buruk', id_kunjungan: 'v1', id_jadwal: null, id_artikel: null,
  judul: 'Peringatan gizi buruk', pesan: 'Isi pesan', sudah_dibaca: false,
  dibuat_pada: serverTimestamp(), ...ubah,
});

const artikelSah = (ubah = {}) => ({
  id_bidan: 'b1', nama_penulis: 'Bidan Ratna Sari', judul: 'Judul', kategori: 'Gizi',
  isi: 'Isi artikel', gambar_sampul: null, status: 'terbit', tanggal_terbit: Timestamp.now(),
  dibaca: 0, ...ubah,
});

before(async () => {
  env = await initializeTestEnvironment({
    projectId: 'demo-posytrace',
    firestore: { rules: fs.readFileSync(path.join(__dirname, '..', '..', 'firestore.rules'), 'utf8') },
  });
});
after(() => env.cleanup());

beforeEach(async () => {
  await env.clearFirestore();
  await env.withSecurityRulesDisabled(async (c) => {
    const db = c.firestore();
    const p = (id, peran, status = 'aktif') => setDoc(doc(db, 'pengguna', id), {
      nama: id, no_hp: '081200000000', peran, status_akun: status, sandi_sementara: false,
    });
    await Promise.all([
      p('k1', 'kader'), p('k3', 'kader', 'nonaktif'), p('b1', 'bidan'), p('f1', 'orang_tua'), p('f2', 'orang_tua'),
    ]);
    await setDoc(doc(db, 'balita', 'KJR-024'), { id_orang_tua: 'f1', nama: 'Aisyah', jenis_kelamin: 'P', tanggal_lahir: '2024-12-01' });
    await setDoc(doc(db, 'balita', 'KJR-031'), { id_orang_tua: 'f2', nama: 'Rizky', jenis_kelamin: 'L', tanggal_lahir: '2024-06-01' });
    await setDoc(doc(db, 'kunjungan', 'v1'), kunjunganSah());
    await setDoc(doc(db, 'kunjungan', 'v2'), kunjunganSah({ id_balita: 'KJR-031', id_orang_tua: 'f2' }));
    await setDoc(doc(db, 'jadwal', 'j1'), {
      id_kader: 'k1', tanggal: '2026-12-18', jam_mulai: '08.00', jam_selesai: '11.00',
      lokasi: 'Balai Dusun Krajan', kegiatan: 'Penimbangan rutin', pengingat_terkirim: false,
    });
    await setDoc(doc(db, 'artikel', 'a1'), artikelSah({ dibaca: 3 }));
    await setDoc(doc(db, 'artikel', 'a2'), artikelSah({ status: 'draf', tanggal_terbit: null }));
    await setDoc(doc(db, 'notifikasi', 'n1'), notifSah({ id_penerima: 'f1', jenis: 'jadwal_baru' }));
    await setDoc(doc(db, 'pengaturan', 'aplikasi'), { nama_posyandu: 'Posyandu Kejora' });
  });
});

test('orang tua hanya melihat data anaknya sendiri', async () => {
  const db = sebagai('f1');
  await assertSucceeds(getDoc(doc(db, 'balita', 'KJR-024')));
  await assertFails(getDoc(doc(db, 'balita', 'KJR-031')));
  await assertSucceeds(getDocs(query(collection(db, 'balita'), where('id_orang_tua', '==', 'f1'))));
  await assertFails(getDocs(collection(db, 'balita')));
  await assertSucceeds(getDocs(query(collection(db, 'kunjungan'), where('id_orang_tua', '==', 'f1'))));
  await assertFails(getDoc(doc(db, 'kunjungan', 'v2')));
  await assertFails(getDoc(doc(db, 'pengguna', 'f2')));
  await assertSucceeds(getDoc(doc(db, 'pengguna', 'f1')));
  // Kueri yang dipakai aplikasi orang tua untuk akunnya sendiri.
  await assertSucceeds(getDocs(query(collection(db, 'pengguna'), where(documentId(), '==', 'f1'))));
  await assertFails(getDocs(collection(db, 'pengguna')));
});

test('orang tua tidak bisa mengubah data penimbangan atau jadwal', async () => {
  const db = sebagai('f1');
  await assertFails(setDoc(doc(db, 'kunjungan', 'x'), kunjunganSah({ id_kader: 'f1' })));
  await assertFails(updateDoc(doc(db, 'balita', 'KJR-024'), { nama: 'Lain' }));
  await assertSucceeds(getDoc(doc(db, 'jadwal', 'j1')));
  await assertFails(updateDoc(doc(db, 'jadwal', 'j1'), { lokasi: 'Lain' }));
});

test('kader mencatat kunjungan dengan data yang sah', async () => {
  const db = sebagai('k1');
  await assertSucceeds(setDoc(doc(db, 'kunjungan', 'baru'), { ...kunjunganSah(), dibuat_pada: serverTimestamp() }));
  await assertFails(setDoc(doc(db, 'kunjungan', 'b2'), kunjunganSah({ id_kader: 'k2' })));
  await assertFails(setDoc(doc(db, 'kunjungan', 'b3'), kunjunganSah({ id_orang_tua: 'f2' })));
  await assertFails(setDoc(doc(db, 'kunjungan', 'b4'), kunjunganSah({ berat_badan: 55 })));
  await assertFails(setDoc(doc(db, 'kunjungan', 'b5'), kunjunganSah({ catatan: 'x' })));
});

test('kader mendaftarkan balita dengan kode KJR', async () => {
  const db = sebagai('k1');
  const b = { id_orang_tua: 'f1', nama: 'Bima', jenis_kelamin: 'L', tanggal_lahir: '2025-01-02', dibuat_pada: serverTimestamp() };
  await assertSucceeds(setDoc(doc(db, 'balita', 'KJR-025'), b));
  await assertFails(setDoc(doc(db, 'balita', 'MLT-025'), b));
  await assertFails(setDoc(doc(db, 'balita', 'KJR-026'), { ...b, id_orang_tua: 'k1' }));
});

test('akun nonaktif tidak bisa membaca data', async () => {
  const db = sebagai('k3');
  await assertSucceeds(getDoc(doc(db, 'pengguna', 'k3')));
  await assertFails(getDoc(doc(db, 'balita', 'KJR-024')));
  await assertFails(getDoc(doc(db, 'jadwal', 'j1')));
  await assertFails(getDoc(doc(env.unauthenticatedContext().firestore(), 'jadwal', 'j1')));
});

test('pembuatan akun mengikuti peran', async () => {
  const baru = (peran) => ({
    nama: 'Baru', no_hp: '081299998888', peran, status_akun: 'aktif',
    sandi_sementara: true, dibuat_pada: serverTimestamp(),
  });
  await assertSucceeds(setDoc(doc(sebagai('k1'), 'pengguna', 'u1'), baru('orang_tua')));
  await assertFails(setDoc(doc(sebagai('k1'), 'pengguna', 'u2'), baru('kader')));
  await assertFails(setDoc(doc(sebagai('k1'), 'pengguna', 'u3'), baru('bidan')));
  await assertSucceeds(setDoc(doc(sebagai('b1'), 'pengguna', 'u4'), baru('kader')));
  await assertFails(setDoc(doc(sebagai('b1'), 'pengguna', 'u5'), baru('bidan')));
  await assertFails(setDoc(doc(sebagai('f1'), 'pengguna', 'u6'), baru('orang_tua')));
});

test('pengguna hanya mengubah kolom yang boleh', async () => {
  const f1 = sebagai('f1');
  await assertSucceeds(updateDoc(doc(f1, 'pengguna', 'f1'), { terakhir_masuk: serverTimestamp() }));
  await assertFails(updateDoc(doc(f1, 'pengguna', 'f1'), { peran: 'bidan' }));
  await assertFails(updateDoc(doc(f1, 'pengguna', 'f1'), { token_fcm: 'abc' }));
  await assertFails(updateDoc(doc(f1, 'pengguna', 'f1'), { sandi_sementara: true }));
  await assertFails(updateDoc(doc(sebagai('k1'), 'pengguna', 'k1'), { status_akun: 'nonaktif' }));
  await assertSucceeds(updateDoc(doc(sebagai('k1'), 'pengguna', 'f1'), { nama: 'Ibu Dewi' }));
  await assertFails(updateDoc(doc(sebagai('k1'), 'pengguna', 'f1'), { status_akun: 'nonaktif' }));
  await assertSucceeds(updateDoc(doc(sebagai('b1'), 'pengguna', 'k1'), { status_akun: 'nonaktif' }));
  await assertFails(updateDoc(doc(sebagai('b1'), 'pengguna', 'f1'), { status_akun: 'nonaktif' }));
});

test('artikel: draf hanya untuk bidan, orang tua hanya menambah hitungan baca', async () => {
  const f1 = sebagai('f1');
  await assertSucceeds(getDoc(doc(f1, 'artikel', 'a1')));
  await assertFails(getDoc(doc(f1, 'artikel', 'a2')));
  await assertSucceeds(getDocs(query(collection(f1, 'artikel'), where('status', '==', 'terbit'))));
  await assertFails(getDocs(collection(f1, 'artikel')));
  await assertSucceeds(updateDoc(doc(f1, 'artikel', 'a1'), { dibaca: increment(1) }));
  await assertFails(updateDoc(doc(f1, 'artikel', 'a1'), { dibaca: increment(5) }));
  await assertFails(updateDoc(doc(f1, 'artikel', 'a1'), { judul: 'Ganti' }));
  await assertFails(setDoc(doc(sebagai('k1'), 'artikel', 'a3'), artikelSah()));
  await assertSucceeds(setDoc(doc(sebagai('b1'), 'artikel', 'a3'), artikelSah({ kategori: 'PMT' })));
  await assertFails(setDoc(doc(sebagai('b1'), 'artikel', 'a4'), artikelSah({ kategori: 'Lain' })));
  await assertSucceeds(setDoc(doc(sebagai('b1'), 'artikel', 'a5'), artikelSah({ gambar_sampul: 'asset:pmt-2' })));
  await assertFails(setDoc(doc(sebagai('b1'), 'artikel', 'a6'), artikelSah({ gambar_sampul: 'data:image/png;base64,iVBORw0KGgo=' })));
  await assertFails(setDoc(doc(sebagai('b1'), 'artikel', 'a7'), artikelSah({ gambar_sampul: 'https://contoh.com/a.png' })));
  await assertSucceeds(getDoc(doc(sebagai('b1'), 'artikel', 'a2')));
});

test('notifikasi: siapa boleh mengirim dan membaca', async () => {
  await assertSucceeds(setDoc(doc(sebagai('k1'), 'notifikasi', 'g1'), notifSah()));
  await assertSucceeds(setDoc(doc(sebagai('k1'), 'notifikasi', 'g2'), notifSah({ id_penerima: 'f1', jenis: 'jadwal_baru' })));
  await assertFails(setDoc(doc(sebagai('k1'), 'notifikasi', 'g3'), notifSah({ jenis: 'artikel_baru' })));
  await assertSucceeds(setDoc(doc(sebagai('b1'), 'notifikasi', 'g4'), notifSah({ id_penerima: 'f1', jenis: 'artikel_baru' })));
  await assertFails(setDoc(doc(sebagai('f1'), 'notifikasi', 'g5'), notifSah({ id_penerima: 'f1' })));
  const pengingat = notifSah({ id_penerima: 'f1', jenis: 'pengingat_jadwal', id_jadwal: 'j1', id_kunjungan: null });
  await assertSucceeds(setDoc(doc(sebagai('f1'), 'notifikasi', 'pengingat_j1_f1'), pengingat));
  await assertFails(setDoc(doc(sebagai('f1'), 'notifikasi', 'acak'), pengingat));
  await assertFails(setDoc(doc(sebagai('f1'), 'notifikasi', 'pengingat_j1_f2'), { ...pengingat, id_penerima: 'f2' }));

  await assertSucceeds(getDoc(doc(sebagai('f1'), 'notifikasi', 'n1')));
  await assertFails(getDoc(doc(sebagai('f2'), 'notifikasi', 'n1')));
  await assertSucceeds(getDocs(query(collection(sebagai('f1'), 'notifikasi'), where('id_penerima', '==', 'f1'))));
  await assertSucceeds(updateDoc(doc(sebagai('f1'), 'notifikasi', 'n1'), { sudah_dibaca: true }));
  await assertFails(updateDoc(doc(sebagai('f1'), 'notifikasi', 'n1'), { pesan: 'ubah' }));
});

test('kader mengelola jadwal, pengaturan hanya dibaca', async () => {
  const k1 = sebagai('k1');
  await assertSucceeds(setDoc(doc(k1, 'jadwal', 'j2'), {
    id_kader: 'k1', tanggal: '2027-01-15', jam_mulai: '08.00', jam_selesai: '11.00',
    lokasi: 'Balai Dusun Krajan', kegiatan: 'Penimbangan rutin', pengingat_terkirim: false, dibuat_pada: serverTimestamp(),
  }));
  await assertFails(setDoc(doc(sebagai('b1'), 'jadwal', 'j3'), { tanggal: '2027-01-15' }));
  await assertSucceeds(getDoc(doc(sebagai('f1'), 'pengaturan', 'aplikasi')));
  await assertFails(setDoc(doc(sebagai('b1'), 'pengaturan', 'aplikasi'), { nama_posyandu: 'Lain' }));
});
