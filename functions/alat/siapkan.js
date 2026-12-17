#!/usr/bin/env node
/**
 * Menyiapkan data awal PosyTrace.
 *
 *   node alat/siapkan.js awal --nama "Bidan Ratna Sari" --hp 081211112222 \
 *        --puskesmas "Puskesmas ..." --lokasi "Balai Dusun Krajan"
 *       Membuat akun bidan pertama (kata sandi sementara dicetak di layar)
 *       dan dokumen pengaturan/aplikasi untuk Posyandu Kejora.
 *
 *   node alat/siapkan.js cloud-functions-aktif
 *       Menandai bahwa Cloud Functions sudah dipasang (paket Blaze).
 *
 *   node alat/siapkan.js contoh
 *       HANYA untuk Firebase Emulator: mengisi data contoh yang sama dengan
 *       "Mode contoh" di aplikasi (semua akun bersandi "posytrace").
 *
 * Ke emulator: jalankan emulator dulu, lalu set
 *   FIRESTORE_EMULATOR_HOST=127.0.0.1:8080 FIREBASE_AUTH_EMULATOR_HOST=127.0.0.1:9099 GCLOUD_PROJECT=demo-posytrace
 * Ke proyek asli: set GOOGLE_APPLICATION_CREDENTIALS ke file kunci akun layanan
 * dan GCLOUD_PROJECT ke ID proyek Firebase.
 */
const fs = require('node:fs');
const path = require('node:path');
const { initializeApp } = require('firebase-admin/app');
const { getFirestore, Timestamp, FieldValue } = require('firebase-admin/firestore');
const { getAuth } = require('firebase-admin/auth');
const { buatSandiSementara } = require('../bantuan');

const emailDariHp = (hp) => `${normalisasiHp(hp)}@posytrace.local`;
// Sama dengan normalisasiHp di lib/data/backend.dart.
function normalisasiHp(hp) {
  let d = String(hp).replace(/\D/g, '');
  if (d.startsWith('62')) d = '0' + d.slice(2);
  if (d.startsWith('8')) d = '0' + d;
  return d;
}

function argumen() {
  const [, , perintah, ...sisa] = process.argv;
  const opsi = {};
  for (let i = 0; i < sisa.length; i++) {
    if (sisa[i].startsWith('--')) {
      const k = sisa[i].slice(2);
      const v = sisa[i + 1] && !sisa[i + 1].startsWith('--') ? sisa[++i] : true;
      opsi[k] = v;
    }
  }
  return { perintah, opsi };
}

function waktu(v) {
  if (v && typeof v === 'object' && !Array.isArray(v)) {
    if (v.__waktu) return Timestamp.fromDate(new Date(v.__waktu));
    return Object.fromEntries(Object.entries(v).map(([k, x]) => [k, waktu(x)]));
  }
  if (Array.isArray(v)) return v.map(waktu);
  return v;
}

async function awal(db, opsi) {
  if (!opsi.nama || !opsi.hp) throw new Error('Isi --nama dan --hp untuk akun bidan.');
  const hp = normalisasiHp(opsi.hp);
  if (!/^08[0-9]{8,12}$/.test(hp)) throw new Error('Nomor HP harus diawali 08, 10–14 angka.');
  const sandi = buatSandiSementara();
  const u = await getAuth().createUser({ email: emailDariHp(hp), password: sandi, displayName: opsi.nama });
  await db.collection('pengguna').doc(u.uid).set({
    nama: opsi.nama,
    no_hp: hp,
    peran: 'bidan',
    status_akun: 'aktif',
    sandi_sementara: true,
    token_fcm: null,
    dibuat_pada: FieldValue.serverTimestamp(),
  });
  await db.collection('pengaturan').doc('aplikasi').set({
    nama_posyandu: 'Posyandu Kejora',
    lokasi_default: opsi.lokasi || 'Balai Dusun Krajan',
    puskesmas: opsi.puskesmas || 'Puskesmas',
    cloud_functions_aktif: false,
  }, { merge: true });
  console.log(`Akun bidan dibuat.\n  No. HP        : ${hp}\n  Sandi sementara: ${sandi}`);
  console.log('Bidan diminta mengganti kata sandi saat pertama masuk.');
}

async function contoh(db) {
  if (!process.env.FIRESTORE_EMULATOR_HOST || !process.env.FIREBASE_AUTH_EMULATOR_HOST) {
    throw new Error('Data contoh hanya boleh diisi ke Firebase Emulator.');
  }
  const data = JSON.parse(fs.readFileSync(path.join(__dirname, 'data_contoh.json'), 'utf8'));
  for (const p of data.pengguna) {
    await getAuth().createUser({
      uid: p.id,
      email: emailDariHp(p.data.no_hp),
      password: data.sandi_semua_akun,
      displayName: p.data.nama,
      disabled: p.data.status_akun === 'nonaktif',
    }).catch((e) => { if (e.code !== 'auth/uid-already-exists') throw e; });
  }
  const batch = db.batch();
  for (const koleksi of ['pengguna', 'balita', 'kunjungan', 'jadwal', 'artikel', 'notifikasi']) {
    for (const d of data[koleksi]) batch.set(db.collection(koleksi).doc(d.id), waktu(d.data));
  }
  batch.set(db.collection('pengaturan').doc('aplikasi'), data.pengaturan);
  await batch.commit();
  console.log(`Data contoh diisi. Semua akun bersandi "${data.sandi_semua_akun}".`);
}

async function main() {
  const { perintah, opsi } = argumen();
  initializeApp({ projectId: process.env.GCLOUD_PROJECT || 'demo-posytrace' });
  const db = getFirestore();
  if (perintah === 'awal') return awal(db, opsi);
  if (perintah === 'contoh') return contoh(db);
  if (perintah === 'cloud-functions-aktif') {
    await db.collection('pengaturan').doc('aplikasi').set({ cloud_functions_aktif: true }, { merge: true });
    return console.log('Ditandai: Cloud Functions aktif.');
  }
  console.log('Perintah: awal | contoh | cloud-functions-aktif (lihat keterangan di atas berkas ini).');
}

main().catch((e) => { console.error(e.message || e); process.exit(1); });
