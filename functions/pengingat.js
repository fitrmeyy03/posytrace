const { FieldValue } = require('firebase-admin/firestore');
const { pesanPengingat, tanggalBesokJakarta } = require('./bantuan');

/**
 * Membuat notifikasi "Posyandu besok" untuk semua orang tua aktif, untuk
 * setiap jadwal besok (WIB). Aman dijalankan berulang: ID notifikasi tetap.
 * Mengembalikan jumlah notifikasi yang baru dibuat.
 */
async function kirimPengingatBesok(db, sekarang = new Date()) {
  const besok = tanggalBesokJakarta(sekarang);
  const jadwal = await db.collection('jadwal').where('tanggal', '==', besok).get();
  if (jadwal.empty) return 0;
  const ortu = await db.collection('pengguna')
    .where('peran', '==', 'orang_tua').where('status_akun', '==', 'aktif').get();
  let dibuat = 0;
  for (const j of jadwal.docs) {
    const { judul, pesan } = pesanPengingat(j.data());
    for (const o of ortu.docs) {
      // ID tetap: kalau HP orang tua sudah membuatnya, tidak dibuat dobel.
      const ref = db.collection('notifikasi').doc(`pengingat_${j.id}_${o.id}`);
      try {
        await ref.create({
          id_penerima: o.id,
          jenis: 'pengingat_jadwal',
          id_kunjungan: null,
          id_jadwal: j.id,
          id_artikel: null,
          judul,
          pesan,
          sudah_dibaca: false,
          dibuat_pada: FieldValue.serverTimestamp(),
        });
        dibuat++;
      } catch (e) {
        if (e.code !== 6 /* ALREADY_EXISTS */) throw e;
      }
    }
    await j.ref.update({ pengingat_terkirim: true });
  }
  return dibuat;
}

module.exports = { kirimPengingatBesok };
