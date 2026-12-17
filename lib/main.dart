import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';

import 'bootstrap.dart';
import 'core/theme/app_theme.dart';
import 'data/app_state.dart';
import 'data/demo_backend.dart';
import 'features/auth/presentation/pages/login_page.dart';
import 'features/kader/presentation/pages/kader_main_shell.dart';
import 'features/midwife/presentation/pages/midwife_main_shell.dart';
import 'features/onboarding/presentation/pages/onboarding_page.dart';
import 'features/onboarding/presentation/pages/splash_screen.dart';
import 'features/parent/presentation/pages/main_shell.dart';
import 'features/shared/presentation/pages/change_password_page.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  final state = await siapkanAplikasi();
  runApp(MyApp(state: state));
}

class MyApp extends StatefulWidget {
  /// Tanpa [state], aplikasi memakai data contoh (dipakai di tes).
  final AppState? state;
  const MyApp({super.key, this.state});

  @override
  State<MyApp> createState() => _MyAppState();
}

class _MyAppState extends State<MyApp> {
  late final AppState _state = widget.state ?? AppState(DemoBackend());
  final _navigator = GlobalKey<NavigatorState>();
  bool _tadiMasuk = false;

  @override
  void initState() {
    super.initState();
    _tadiMasuk = _state.sudahMasuk;
    _state.addListener(_pantauSesi);
  }

  /// Bila sesi berakhir dari luar (mis. akun dinonaktifkan bidan),
  /// kembali ke halaman masuk.
  void _pantauSesi() {
    final masuk = _state.sudahMasuk;
    if (_tadiMasuk && !masuk) {
      _navigator.currentState?.pushNamedAndRemoveUntil('/login', (_) => false);
    }
    _tadiMasuk = masuk;
  }

  @override
  void dispose() {
    _state.removeListener(_pantauSesi);
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AppScope(
      state: _state,
      child: MaterialApp(
        title: 'PosyTrace',
        navigatorKey: _navigator,
        debugShowCheckedModeBanner: false,
        theme: AppTheme.lightTheme,
        locale: const Locale('id', 'ID'),
        supportedLocales: const [Locale('id', 'ID'), Locale('en')],
        localizationsDelegates: const [
          GlobalMaterialLocalizations.delegate,
          GlobalWidgetsLocalizations.delegate,
          GlobalCupertinoLocalizations.delegate,
        ],
        initialRoute: '/',
        routes: {
          '/': (context) => const SplashScreen(),
          '/onboarding': (context) => const OnboardingPage(),
          '/login': (context) => const LoginPage(),
          '/ganti-sandi-wajib': (context) => const ChangePasswordPage(wajib: true),
          '/home': (context) => const MainShell(),
          '/kader-home': (context) => const KaderMainShell(),
          '/midwife-home': (context) => const MidwifeMainShell(),
        },
      ),
    );
  }
}
