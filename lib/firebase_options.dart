// File ini diganti otomatis oleh perintah `flutterfire configure`
// setelah aplikasi dihubungkan ke proyek Firebase milik Fitri.
// Selama belum diganti, aplikasi berjalan dalam "Mode contoh"
// (data contoh di HP, tanpa internet). Lihat backend/README.md.

import 'package:firebase_core/firebase_core.dart' show FirebaseOptions;

class DefaultFirebaseOptions {
  static FirebaseOptions get currentPlatform {
    throw UnsupportedError(
      'Firebase belum dikonfigurasi. Jalankan `flutterfire configure`.',
    );
  }
}
