// Uji Cloud Functions di Firebase Emulator (auth, firestore, functions).
const { test, before } = require('node:test');
const assert = require('node:assert');
const { initializeApp } = require('firebase-admin/app');
const { getFirestore } = require('firebase-admin/firestore');
const { getAuth } = require('firebase-admin/auth');
const { tanggalBesokJakarta, pesanPengingat, buatSandiSementara, bolehReset } = require('../bantuan');
const { kirimPengingatBesok } = require('../pengingat');

const PROYEK = 'demo-posytrace';
let db;
before(async () => {
  // Mulai dari Firestore kosong (data uji aturan dihapus).
  await fetch(`http://${process.env.FIRESTORE_EMULATOR_HOST}/emulator/v1/projects/${PROYEK}/databases/(default)/documents`, { method: 'DELETE' });
  initializeApp({ projectId: PROYEK }, 'uji-fungsi');
  db = getFirestore(require('firebase-admin/app').getApp('uji-fungsi'));
});
const auth = () => getAuth(require('firebase-admin/app').getApp('uji-fungsi'));
const tunggu = (ms) => new Promise((r) => setTimeout(r, ms));

test('tanggal besok mengikuti WIB', () => {
  // 17 Des 2026 pukul 16.00 WIB = 09.00 UTC
  assert.strictEqual(tanggalBesokJakarta(new Date('2026-12-17T09:00:00Z')), '2026-12-18');
  // 17 Des 23.30 WIB masih tanggal 17 → besok 18
  assert.strictEqual(tanggalBesokJakarta(new Date('2026-12-17T16:30:00Z')), '2026-12-18');
  // 18 Des 00.30 WIB (17 Des 17.30 UTC) → besok 19
  assert.strictEqual(tanggalBesokJakarta(new Date('2026-12-17T17:30:00Z')), '2026-12-19');
});

test('teks pengingat sama dengan aplikasi', () => {
  const t = pesanPengingat({ tanggal: '2026-12-18', jam_mulai: '08.00', jam_selesai: '11.00', lokasi: 'Balai Dusun Krajan', kegiatan: 'Penimbangan rutin' });
  assert.strictEqual(t.pesan, 'Penimbangan rutin, Jumat, 18 Desember pukul 08.00–11.00 di Balai Dusun Krajan.');
});

test('sandi sementara dan hak reset', () => {
  assert.match(buatSandiSementara(), /^[A-Z]{2}[0-9]{4}$/);
  assert.ok(bolehReset({ peran: 'kader', status_akun: 'aktif' }, { peran: 'orang_tua' }));
  assert.ok(bolehReset({ peran: 'bidan', status_akun: 'aktif' }, { peran: 'kader' }));
  assert.ok(!bolehReset({ peran: 'kader', status_akun: 'aktif' }, { peran: 'kader' }));
  assert.ok(!bolehReset({ peran: 'kader', status_akun: 'nonaktif' }, { peran: 'orang_tua' }));
  assert.ok(!bolehReset({ peran: 'orang_tua', status_akun: 'aktif' }, { peran: 'orang_tua' }));
});

test('pengingat H-1 dibuat sekali untuk tiap orang tua aktif', async () => {
  await Promise.all([
    db.doc('pengguna/pf1').set({ peran: 'orang_tua', status_akun: 'aktif', nama: 'A' }),
    db.doc('pengguna/pf2').set({ peran: 'orang_tua', status_akun: 'aktif', nama: 'B' }),
    db.doc('pengguna/pf3').set({ peran: 'orang_tua', status_akun: 'nonaktif', nama: 'C' }),
    db.doc('pengguna/pk1').set({ peran: 'kader', status_akun: 'aktif', nama: 'K' }),
    db.doc('jadwal/pj1').set({ tanggal: '2027-03-02', jam_mulai: '08.00', jam_selesai: '11.00', lokasi: 'Balai', kegiatan: 'Penimbangan rutin', pengingat_terkirim: false }),
    db.doc('jadwal/pj2').set({ tanggal: '2027-03-09', jam_mulai: '08.00', jam_selesai: '11.00', lokasi: 'Balai', kegiatan: 'Imunisasi', pengingat_terkirim: false }),
  ]);
  const sekarang = new Date('2027-03-01T09:00:00Z'); // 1 Maret 16.00 WIB
  // Satu sudah dibuat HP orang tua lebih dulu.
  await db.doc('notifikasi/pengingat_pj1_pf1').set({ id_penerima: 'pf1', jenis: 'pengingat_jadwal', sudah_dibaca: true });
  assert.strictEqual(await kirimPengingatBesok(db, sekarang), 1);
  assert.strictEqual(await kirimPengingatBesok(db, sekarang), 0);
  const n = await db.doc('notifikasi/pengingat_pj1_pf2').get();
  assert.strictEqual(n.data().id_jadwal, 'pj1');
  assert.strictEqual((await db.doc('notifikasi/pengingat_pj1_pf1').get()).data().sudah_dibaca, true);
  assert.ok(!(await db.doc('notifikasi/pengingat_pj1_pf3').get()).exists);
  assert.ok(!(await db.doc('notifikasi/pengingat_pj2_pf1').get()).exists);
  assert.strictEqual((await db.doc('jadwal/pj1').get()).data().pengingat_terkirim, true);
});

async function masukEmulator(email, sandi) {
  const r = await fetch(`http://${process.env.FIREBASE_AUTH_EMULATOR_HOST}/identitytoolkit.googleapis.com/v1/accounts:signInWithPassword?key=uji`, {
    method: 'POST', headers: { 'content-type': 'application/json' },
    body: JSON.stringify({ email, password: sandi, returnSecureToken: true }),
  });
  return r.json();
}

test('reset sandi lewat fungsi (kader → orang tua)', async () => {
  const k = await auth().createUser({ email: '081200000001@posytrace.local', password: 'rahasia1' });
  const f = await auth().createUser({ email: '081200000002@posytrace.local', password: 'rahasia2' });
  await db.doc(`pengguna/${k.uid}`).set({ peran: 'kader', status_akun: 'aktif', nama: 'K' });
  await db.doc(`pengguna/${f.uid}`).set({ peran: 'orang_tua', status_akun: 'aktif', nama: 'F', sandi_sementara: false });
  const { idToken } = await masukEmulator('081200000001@posytrace.local', 'rahasia1');
  const panggil = (uid, token) => fetch(`http://127.0.0.1:5001/${PROYEK}/asia-southeast2/resetSandi`, {
    method: 'POST',
    headers: { 'content-type': 'application/json', ...(token ? { authorization: `Bearer ${token}` } : {}) },
    body: JSON.stringify({ data: { uid } }),
  }).then((r) => r.json());

  const hasil = await panggil(f.uid, idToken);
  assert.match(hasil.result.sandi, /^[A-Z]{2}[0-9]{4}$/);
  assert.strictEqual((await db.doc(`pengguna/${f.uid}`).get()).data().sandi_sementara, true);
  const masuk = await masukEmulator('081200000002@posytrace.local', hasil.result.sandi);
  assert.ok(masuk.idToken, 'orang tua bisa masuk dengan sandi baru');

  const ditolak = await panggil(k.uid, idToken);
  assert.strictEqual(ditolak.error.status, 'PERMISSION_DENIED');
  const tanpaMasuk = await panggil(f.uid, null);
  assert.strictEqual(tanpaMasuk.error.status, 'UNAUTHENTICATED');
});

test('akun dinonaktifkan tidak bisa masuk', async () => {
  const k = await auth().createUser({ email: '081200000003@posytrace.local', password: 'rahasia3' });
  await db.doc(`pengguna/${k.uid}`).set({ peran: 'kader', status_akun: 'aktif', nama: 'K' });
  await db.doc(`pengguna/${k.uid}`).update({ status_akun: 'nonaktif' });
  let u;
  for (let i = 0; i < 40; i++) {
    u = await auth().getUser(k.uid);
    if (u.disabled) break;
    await tunggu(250);
  }
  assert.ok(u.disabled);
  const gagal = await masukEmulator('081200000003@posytrace.local', 'rahasia3');
  assert.ok(gagal.error);
  await db.doc(`pengguna/${k.uid}`).update({ status_akun: 'aktif' });
  for (let i = 0; i < 40; i++) {
    u = await auth().getUser(k.uid);
    if (!u.disabled) break;
    await tunggu(250);
  }
  assert.ok(!u.disabled);
});
