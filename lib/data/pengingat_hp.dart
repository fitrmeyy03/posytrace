import 'package:flutter/foundation.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:timezone/data/latest.dart' as tzdata;
import 'package:timezone/timezone.dart' as tz;

import 'models.dart';
import 'pengingat.dart';
import 'tanggal.dart';

/// Notifikasi di HP memakai flutter_local_notifications.
///
/// Pengingat jadwal dikirim sekali, sehari sebelum jadwal (H-1) pukul
/// 16.00 WIB, sesuai keputusan Fitri.
class PengingatHp implements Pengingat {
  final _plugin = FlutterLocalNotificationsPlugin();
  bool _siap = false;
  late tz.Location _wib;

  static const _kanal = AndroidNotificationDetails(
    'posytrace_umum',
    'Notifikasi PosyTrace',
    channelDescription: 'Jadwal Posyandu, artikel baru, dan hasil penimbangan',
    importance: Importance.high,
    priority: Priority.high,
    icon: '@mipmap/ic_launcher',
  );

  Future<void> siapkan() async {
    if (kIsWeb || _siap) return;
    try {
      tzdata.initializeTimeZones();
      _wib = tz.getLocation('Asia/Jakarta');
      await _plugin.initialize(
        settings: const InitializationSettings(
          android: AndroidInitializationSettings('@mipmap/ic_launcher'),
          iOS: DarwinInitializationSettings(),
        ),
      );
      await _plugin
          .resolvePlatformSpecificImplementation<AndroidFlutterLocalNotificationsPlugin>()
          ?.requestNotificationsPermission();
      _siap = true;
    } catch (e) {
      debugPrint('Notifikasi HP tidak tersedia: $e');
    }
  }

  @override
  Future<void> tampilkan(Notifikasi n) async {
    if (!_siap) return;
    await _plugin.show(
      id: n.id.hashCode & 0x7fffffff,
      title: n.judul,
      body: n.pesan,
      notificationDetails: const NotificationDetails(android: _kanal, iOS: DarwinNotificationDetails()),
    );
  }

  /// Id tetap per jadwal supaya penjadwalan ulang tidak membuat ganda.
  static int idPengingat(String idJadwal) => ('pengingat:$idJadwal').hashCode & 0x7fffffff;

  final _terjadwal = <int>{};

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
      );
    }
    // Jadwal yang dihapus: batalkan pengingatnya.
    for (final id in _terjadwal.difference(baru)) {
      await _plugin.cancel(id: id);
    }
    _terjadwal
      ..clear()
      ..addAll(baru);
  }

  @override
  Future<void> batalSemua() async {
    if (!_siap) return;
    _terjadwal.clear();
    await _plugin.cancelAll();
  }
}
