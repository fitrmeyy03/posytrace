/**
 * Cloud Functions PosyTrace (Posyandu Kejora).
 *
 * Butuh paket Blaze di Firebase. Tanpa fungsi ini aplikasi tetap jalan:
 * notifikasi tampil saat aplikasi dibuka dan pengingat H-1 dijadwalkan di HP
 * orang tua. Dengan fungsi ini:
 *  1. kirimPushNotifikasi  : setiap dokumen notifikasi baru dikirim sebagai push (FCM).
 *  2. pengingatJadwalH1    : tiap hari pukul 16.00 WIB, orang tua diingatkan jadwal besok.
 *  3. resetSandi           : kader me-reset sandi orang tua, bidan me-reset sandi kader.
 *  4. sinkronStatusAkun    : akun yang dinonaktifkan tidak bisa masuk lagi.
 */
const { initializeApp } = require('firebase-admin/app');
const { getFirestore } = require('firebase-admin/firestore');
const { getAuth } = require('firebase-admin/auth');
const { getMessaging } = require('firebase-admin/messaging');
const { setGlobalOptions, logger } = require('firebase-functions/v2');
const { onDocumentCreated, onDocumentUpdated } = require('firebase-functions/v2/firestore');
const { onSchedule } = require('firebase-functions/v2/scheduler');
const { onCall, HttpsError } = require('firebase-functions/v2/https');
const { buatSandiSementara, bolehReset } = require('./bantuan');
const { kirimPengingatBesok } = require('./pengingat');

initializeApp();
setGlobalOptions({ region: 'asia-southeast2', maxInstances: 5 });

const db = () => getFirestore();

// 1. Push notifikasi ---------------------------------------------------------
exports.kirimPushNotifikasi = onDocumentCreated('notifikasi/{id}', async (event) => {
  const n = event.data && event.data.data();
  if (!n || !n.id_penerima) return;
  const ref = db().collection('pengguna').doc(n.id_penerima);
  const p = (await ref.get()).data();
  const token = p && p.token_fcm;
  if (!token || p.status_akun !== 'aktif') return;
  try {
    await getMessaging().send({
      token,
      notification: { title: n.judul || 'PosyTrace', body: n.pesan || '' },
      data: { id_notifikasi: event.params.id, jenis: n.jenis || '' },
      android: {
        priority: n.jenis === 'gizi_buruk' ? 'high' : 'normal',
        notification: { channelId: 'posytrace_umum' },
      },
    });
  } catch (e) {
    const kode = e && e.code;
    if (kode === 'messaging/registration-token-not-registered' || kode === 'messaging/invalid-argument') {
      // Token lama (aplikasi dihapus/HP ganti): kosongkan supaya tidak dicoba lagi.
      await ref.update({ token_fcm: null });
    } else {
      logger.error('Push gagal', e);
    }
  }
});

// 2. Pengingat H-1 pukul 16.00 WIB --------------------------------------------
exports.pengingatJadwalH1 = onSchedule(
  { schedule: '0 16 * * *', timeZone: 'Asia/Jakarta' },
  async () => {
    const n = await kirimPengingatBesok(db());
    logger.info(`Pengingat H-1 dibuat: ${n}`);
  },
);

// 3. Reset kata sandi -------------------------------------------------------
exports.resetSandi = onCall(async (req) => {
  if (!req.auth) throw new HttpsError('unauthenticated', 'Silakan masuk dulu.');
  const uid = req.data && req.data.uid;
  if (typeof uid !== 'string' || !uid) throw new HttpsError('invalid-argument', 'Akun tujuan tidak jelas.');
  const [pemanggil, target] = await Promise.all([
    db().collection('pengguna').doc(req.auth.uid).get(),
    db().collection('pengguna').doc(uid).get(),
  ]);
  if (!target.exists) throw new HttpsError('not-found', 'Akun tidak ditemukan.');
  if (!bolehReset(pemanggil.data(), target.data())) {
    throw new HttpsError('permission-denied', 'Anda tidak berhak me-reset kata sandi akun ini.');
  }
  const sandi = buatSandiSementara();
  await getAuth().updateUser(uid, { password: sandi });
  await getAuth().revokeRefreshTokens(uid);
  await target.ref.update({ sandi_sementara: true });
  return { sandi };
});

// 4. Status akun ------------------------------------------------------------
exports.sinkronStatusAkun = onDocumentUpdated('pengguna/{uid}', async (event) => {
  const lama = event.data.before.data();
  const baru = event.data.after.data();
  if (!lama || !baru || lama.status_akun === baru.status_akun) return;
  const nonaktif = baru.status_akun === 'nonaktif';
  try {
    await getAuth().updateUser(event.params.uid, { disabled: nonaktif });
    if (nonaktif) await getAuth().revokeRefreshTokens(event.params.uid);
  } catch (e) {
    if (e.code !== 'auth/user-not-found') throw e;
    logger.warn(`Akun ${event.params.uid} tidak ada di Firebase Authentication.`);
  }
});
