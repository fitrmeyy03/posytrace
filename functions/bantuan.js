// Fungsi kecil tanpa Firebase, supaya mudah diuji.
const crypto = require('node:crypto');

const HARI = ['Minggu', 'Senin', 'Selasa', 'Rabu', 'Kamis', 'Jumat', 'Sabtu'];
const BULAN = ['Januari', 'Februari', 'Maret', 'April', 'Mei', 'Juni', 'Juli',
  'Agustus', 'September', 'Oktober', 'November', 'Desember'];

/** "2026-12-18" untuk hari esok menurut jam WIB (UTC+7). */
function tanggalBesokJakarta(sekarang = new Date()) {
  const wib = new Date(sekarang.getTime() + 7 * 3600 * 1000);
  wib.setUTCDate(wib.getUTCDate() + 1);
  return wib.toISOString().slice(0, 10);
}

/** Sama dengan teks pengingat di aplikasi (lib/data/app_state.dart). */
function pesanPengingat(j) {
  const [y, m, d] = j.tanggal.split('-').map(Number);
  const t = new Date(Date.UTC(y, m - 1, d));
  const hari = `${HARI[t.getUTCDay()]}, ${d} ${BULAN[m - 1]}`;
  return {
    judul: 'Pengingat: Posyandu besok',
    pesan: `${j.kegiatan}, ${hari} pukul ${j.jam_mulai}–${j.jam_selesai} di ${j.lokasi}.`,
  };
}

/** Format sama dengan aplikasi: 2 huruf + 4 angka, contoh "KM4821". */
function buatSandiSementara() {
  const huruf = 'ABCDEFGHJKMNPQRSTUVWXYZ';
  return huruf[crypto.randomInt(huruf.length)] + huruf[crypto.randomInt(huruf.length)]
    + String(1000 + crypto.randomInt(9000));
}

/** Kader me-reset orang tua, bidan me-reset kader. Pemanggil harus aktif. */
function bolehReset(pemanggil, target) {
  if (!pemanggil || pemanggil.status_akun !== 'aktif' || !target) return false;
  return (pemanggil.peran === 'kader' && target.peran === 'orang_tua')
    || (pemanggil.peran === 'bidan' && target.peran === 'kader');
}

module.exports = { tanggalBesokJakarta, pesanPengingat, buatSandiSementara, bolehReset };
