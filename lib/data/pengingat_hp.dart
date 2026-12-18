import 'package:flutter/foundation.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:timezone/data/latest.dart' as tzdata;
import 'package:timezone/timezone.dart' as tz;

import 'models.dart';
import 'pengingat.dart';
import 'tanggal.dart';

/// Notifikasi di HP memakai flutter_local_notifications, tanpa server.
///
/// Pengingat jadwal dikirim sekali, sehari sebelum jadwal (H-1) pukul
/// 16.00 WIB, sesuai keputusan Fitri. Notifikasi lain (gizi buruk,
/// artikel baru, jadwal baru) ditampilkan saat aplikasi terbuka atau
/// saat pengecekan latar belakang menemukan notifikasi baru.
class PengingatHp implements Pengingat {
  final _plugin = FlutterLocalNotificationsPlugin();
  bool _siap = false;
  late tz.Location _wib;

  static const _kunciTampil = 'notif_sudah_tampil';
  static const _awalanPengingat = 'pengingat:';

  static const _kanal = AndroidNotificationDetails(
    'posytrace_umum',
    'Notifikasi PosyTrace',
    channelDescription: 'Jadwal Posyandu, artikel baru, dan hasil penimbangan',
    importance: Importance.high,
    priority: Priority.high,
    icon: '@mipmap/ic_launcher',
  );

  /// [mintaIzin] false dipakai pengecekan latar belakang, karena di sana
  /// tidak ada layar untuk meminta izin.
  Future<void> siapkan({bool mintaIzin = true}) async {
    if (kIsWeb || _siap) return;
    try {
      tzdata.initializeTimeZones();
      _wib = tz.getLocation('Asia/Jakarta');
      await _plugin.initialize(
        settings: const InitializationSettings(
          android: AndroidInitializationSettings('@mipmap/ic_launcher'),
          iOS: DarwinInitializationSettings(
            requestAlertPermission: false,
            requestBadgePermission: false,
            requestSoundPermission: false,
          ),
        ),
      );
      if (mintaIzin) {
        await _plugin
            .resolvePlatformSpecificImplementation<AndroidFlutterLocalNotificationsPlugin>()
            ?.requestNotificationsPermission();
        await _plugin
            .resolvePlatformSpecificImplementation<IOSFlutterLocalNotificationsPlugin>()
            ?.requestPermissions(alert: true, badge: true, sound: true);
      }
      _siap = true;
    } catch (e) {
      debugPrint('Notifikasi HP tidak tersedia: $e');
    }
  }

  /// Mencatat id notifikasi yang sudah muncul di HP, supaya aplikasi dan
  /// pengecekan latar belakang tidak menampilkannya dua kali.
  Future<Set<String>> _sudahTampil() async {
    final p = await SharedPreferences.getInstance();
    await p.reload();
    return (p.getStringList(_kunciTampil) ?? const []).toSet();
  }

  Future<void> _simpanTampil(Set<String> ids) async {
    final p = await SharedPreferences.getInstance();
    // Cukup simpan 300 id terakhir.
    final daftar = ids.toList();
    await p.setStringList(_kunciTampil, daftar.length > 300 ? daftar.sublist(daftar.length - 300) : daftar);
  }

  @override
  Future<void> tandaiSudahTampil(Iterable<String> idNotifikasi) async {
    if (kIsWeb) return;
    try {
      final ids = await _sudahTampil();
      if (ids.containsAll(idNotifikasi)) return;
      await _simpanTampil(ids..addAll(idNotifikasi));
    } catch (_) {}
  }

  @override
  Future<void> tampilkan(Notifikasi n) => tampilkanBaru([n]);

  /// Menampilkan notifikasi yang belum pernah muncul di HP ini.
  Future<int> tampilkanBaru(List<Notifikasi> daftar) async {
    if (!_siap || daftar.isEmpty) return 0;
    final ids = await _sudahTampil();
    var jumlah = 0;
    for (final n in daftar) {
      if (!ids.add(n.id)) continue;
      await _plugin.show(
        id: n.id.hashCode & 0x7fffffff,
        title: n.judul,
        body: n.pesan,
        notificationDetails: const NotificationDetails(android: _kanal, iOS: DarwinNotificationDetails()),
      );
      jumlah++;
    }
    if (jumlah > 0) await _simpanTampil(ids);
    return jumlah;
  }

  /// Id tetap per jadwal supaya penjadwalan ulang tidak membuat ganda.
  static int idPengingat(String idJadwal) => ('pengingat:$idJadwal').hashCode & 0x7fffffff;

  @override
  Future<void> aturPengingatJadwal(List<Jadwal> jadwalMendatang) async {
    if (!_siap) return;
    final baru = <int>{};
    final now = tz.TZDateTime.now(_wib);
    for (final j in jadwalMendatang) {
      final h1 = j.tanggal.subtract(const Duration(days: 1));
      final waktu = tz.TZDateTime(_wib, h1.year, h1.month, h1.day, 16);
      if (!waktu.isAfter(now)) continue;
      final id = idPengingat(j.id);
      baru.add(id);
      await _plugin.zonedSchedule(
        id: id,
        scheduledDate: waktu,
        title: 'Pengingat: Posyandu besok',
        body: '${j.kegiatan}, ${fHari(j.tanggal)} pukul ${j.jam} di ${j.lokasi}.',
        notificationDetails: const NotificationDetails(android: _kanal, iOS: DarwinNotificationDetails()),
        androidScheduleMode: AndroidScheduleMode.inexactAllowWhileIdle,
        payload: '$_awalanPengingat${j.id}',
      );
    }
    // Jadwal yang dihapus atau diganti: batalkan pengingatnya. Daftar dibaca
    // dari HP, jadi pengingat yang dibuat pengecekan latar belakang ikut.
    final tertunda = await _plugin.pendingNotificationRequests();
    for (final r in tertunda) {
      if ((r.payload ?? '').startsWith(_awalanPengingat) && !baru.contains(r.id)) {
        await _plugin.cancel(id: r.id);
      }
    }
  }

  @override
  Future<void> batalSemua() async {
    if (!_siap) return;
    await _plugin.cancelAll();
    try {
      final p = await SharedPreferences.getInstance();
      await p.remove(_kunciTampil);
    } catch (_) {}
  }
}
