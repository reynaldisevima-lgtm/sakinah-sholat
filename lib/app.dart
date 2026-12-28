import 'package:flutter/material.dart';

import 'screens/ibadah_screen.dart';
import 'screens/quotes_screen.dart';
import 'screens/schedule_screen.dart';
import 'screens/tracker_screen.dart';
import 'screens/wallpaper_alarm_screen.dart';
import 'state/sakinah_state.dart';
import 'widgets/prayer_lock_overlay.dart';

class SakinahApp extends StatefulWidget {
  const SakinahApp({super.key, this.state});

  final SakinahState? state;

  @override
  State<SakinahApp> createState() => _SakinahAppState();
}

class _SakinahAppState extends State<SakinahApp> {
  late final SakinahState _state;
  late final bool _ownsState;
  int _tabIndex = 0;

  @override
  void initState() {
    super.initState();
    _ownsState = widget.state == null;
    _state = widget.state ?? SakinahState();
    if (_ownsState) _state.init();
  }

  @override
  void dispose() {
    if (_ownsState) _state.dispose();
    super.dispose();
  }

  Future<void> _handleAuthAction(BuildContext context) async {
    if (_state.userSession != null) {
      await _state.signOut();
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Berhasil keluar dari akun Google.')),
        );
      }
      return;
    }
    final message = await _state.signInWithGoogle();
    if (context.mounted) {
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(message)));
    }
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _state,
      builder: (context, _) {
        final pages = [
          ScheduleScreen(state: _state),
          WallpaperAlarmScreen(state: _state),
          QuotesScreen(state: _state),
          TrackerScreen(state: _state),
          IbadahScreen(state: _state),
        ];

        final lightTheme = ThemeData(
          useMaterial3: true,
          scaffoldBackgroundColor: const Color(0xFFFAF9F5),
          colorScheme: ColorScheme.fromSeed(
            seedColor: const Color(0xFF114232),
            primary: const Color(0xFF114232),
            secondary: const Color(0xFFC6933A),
            surface: Colors.white,
          ),
        );

        final darkTheme = ThemeData(
          useMaterial3: true,
          brightness: Brightness.dark,
          scaffoldBackgroundColor: const Color(0xFF0C141D),
          colorScheme: ColorScheme.fromSeed(
            seedColor: const Color(0xFF16654A),
            brightness: Brightness.dark,
            primary: const Color(0xFFBEF264),
            secondary: const Color(0xFFE5B75A),
            surface: const Color(0xFF15212F),
          ),
        );

        return MaterialApp(
          title: 'Sakinah',
          debugShowCheckedModeBanner: false,
          theme: lightTheme,
          darkTheme: darkTheme,
          themeMode: _state.darkMode ? ThemeMode.dark : ThemeMode.light,
          home: Stack(
            children: [
              Scaffold(
                appBar: AppBar(
                  backgroundColor: _state.darkMode
                      ? const Color(0xFF0C141D)
                      : const Color(0xFFFAF9F5),
                  surfaceTintColor: Colors.transparent,
                  title: Row(
                    children: [
                      ClipRRect(
                        borderRadius: BorderRadius.circular(8),
                        child: Image.asset(
                          'assets/images/sakinah_logo.png',
                          width: 30,
                          height: 30,
                          fit: BoxFit.cover,
                          errorBuilder: (_, __, ___) => const Icon(
                            Icons.nights_stay_rounded,
                            color: Color(0xFF114232),
                          ),
                        ),
                      ),
                      const SizedBox(width: 10),
                      const Text(
                        'Sakinah',
                        style: TextStyle(fontWeight: FontWeight.w800),
                      ),
                    ],
                  ),
                  actions: [
                    IconButton(
                      tooltip: 'Mode Gelap / Terang',
                      onPressed: _state.toggleDarkMode,
                      icon: Icon(
                        _state.darkMode
                            ? Icons.light_mode_rounded
                            : Icons.dark_mode_rounded,
                      ),
                    ),
                    if (_state.isSyncing)
                      const Padding(
                        padding: EdgeInsets.symmetric(horizontal: 12),
                        child: SizedBox(
                          width: 18,
                          height: 18,
                          child: CircularProgressIndicator(strokeWidth: 2),
                        ),
                      )
                    else
                      TextButton.icon(
                        onPressed: () => _handleAuthAction(context),
                        icon: Icon(
                          _state.userSession != null
                              ? Icons.cloud_done_rounded
                              : Icons.login_rounded,
                          size: 18,
                        ),
                        label: Text(
                          _state.userSession != null ? 'Tersinkron' : 'Masuk',
                          style: const TextStyle(fontWeight: FontWeight.w700),
                        ),
                      ),
                  ],
                ),
                body: IndexedStack(index: _tabIndex, children: pages),
                bottomNavigationBar: NavigationBar(
                  selectedIndex: _tabIndex,
                  onDestinationSelected: (idx) => setState(() => _tabIndex = idx),
                  destinations: const [
                    NavigationDestination(
                      icon: Icon(Icons.mosque_outlined),
                      selectedIcon: Icon(Icons.mosque_rounded),
                      label: 'Jadwal',
                    ),
                    NavigationDestination(
                      icon: Icon(Icons.wallpaper_outlined),
                      selectedIcon: Icon(Icons.wallpaper_rounded),
                      label: 'Wallpaper',
                    ),
                    NavigationDestination(
                      icon: Icon(Icons.menu_book_outlined),
                      selectedIcon: Icon(Icons.menu_book_rounded),
                      label: "Al-Qur'an",
                    ),
                    NavigationDestination(
                      icon: Icon(Icons.bar_chart_outlined),
                      selectedIcon: Icon(Icons.bar_chart_rounded),
                      label: 'Tracker',
                    ),
                    NavigationDestination(
                      icon: Icon(Icons.explore_outlined),
                      selectedIcon: Icon(Icons.explore_rounded),
                      label: 'Ibadah',
                    ),
                  ],
                ),
              ),
              if (!_state.lockOnboardingShown)
                Positioned.fill(
                  child: _LockOnboardingOverlay(state: _state),
                ),
              if (_state.shouldShowPrayerLock)
                Positioned.fill(
                  child: PrayerLockOverlay(state: _state),
                ),
            ],
          ),
        );
      },
    );
  }
}

class _LockOnboardingOverlay extends StatelessWidget {
  const _LockOnboardingOverlay({required this.state});

  final SakinahState state;

  @override
  Widget build(BuildContext context) {
    final isAndroid = Theme.of(context).platform == TargetPlatform.android;
    return Material(
      color: Colors.black.withValues(alpha: 0.72),
      child: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(22),
            child: Container(
              constraints: const BoxConstraints(maxWidth: 440),
              padding: const EdgeInsets.all(24),
              decoration: BoxDecoration(
                gradient: const LinearGradient(
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                  colors: [Color(0xFF0A3427), Color(0xFF134B39)],
                ),
                borderRadius: BorderRadius.circular(26),
                border: Border.all(
                  color: const Color(0xFFF6DCA3).withValues(alpha: 0.45),
                ),
              ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Container(
                    width: 64,
                    height: 64,
                    decoration: BoxDecoration(
                      color: const Color(0xFFF6DCA3).withValues(alpha: 0.16),
                      borderRadius: BorderRadius.circular(20),
                    ),
                    child: const Icon(
                      Icons.lock_clock_rounded,
                      color: Color(0xFFF6DCA3),
                      size: 34,
                    ),
                  ),
                  const SizedBox(height: 14),
                  const Text(
                    'SELAMAT DATANG DI SAKINAH',
                    style: TextStyle(
                      color: Color(0xFFF6DCA3),
                      fontSize: 11,
                      fontWeight: FontWeight.w800,
                      letterSpacing: 1.2,
                    ),
                  ),
                  const SizedBox(height: 6),
                  const Text(
                    'Aktifkan Kunci Layar Pengingat Sholat?',
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      color: Colors.white,
                      fontSize: 21,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                  const SizedBox(height: 10),
                  Text(
                    isAndroid
                        ? 'Saat masuk waktu sholat, layar akan terkunci otomatis dengan ayat Al-Qur\'an sampai Anda melampirkan foto bukti sholat (tersedia tombol Tunda 5 Menit & Udzur Syar\'i).\n\nAgar tidak bisa ditutup sebelum sholat di Android, izinkan juga "Tampil di Atas Aplikasi Lain" dan Pinning Layar.'
                        : 'Saat masuk waktu sholat, layar aplikasi akan terkunci dengan ayat Al-Qur\'an sampai Anda melampirkan foto bukti sholat (tersedia tombol Tunda 5 Menit & Udzur Syar\'i).\n\nCatatan iPhone: Untuk kunci penuh tingkat sistem iOS, Anda juga bisa mengaktifkan "Akses Terpandu" (Guided Access) di Pengaturan iPhone.',
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      color: Colors.white.withValues(alpha: 0.88),
                      fontSize: 13,
                      height: 1.5,
                    ),
                  ),
                  const SizedBox(height: 18),
                  SizedBox(
                    width: double.infinity,
                    child: FilledButton.icon(
                      style: FilledButton.styleFrom(
                        backgroundColor: const Color(0xFFD6A347),
                        foregroundColor: const Color(0xFF1F1606),
                        padding: const EdgeInsets.symmetric(vertical: 14),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(14),
                        ),
                      ),
                      onPressed: () async {
                        await state.completeLockOnboarding(enableLock: true);
                        if (isAndroid) {
                          await state.requestStrictLockOverlayIfNeeded();
                        }
                      },
                      icon: const Icon(Icons.verified_user_rounded),
                      label: Text(
                        isAndroid
                            ? 'Ya, Aktifkan & Izinkan Anti-Tutup'
                            : 'Ya, Aktifkan Kunci Sholat',
                        style: const TextStyle(fontWeight: FontWeight.w800),
                      ),
                    ),
                  ),
                  const SizedBox(height: 10),
                  SizedBox(
                    width: double.infinity,
                    child: OutlinedButton(
                      style: OutlinedButton.styleFrom(
                        foregroundColor: Colors.white,
                        side: BorderSide(
                          color: Colors.white.withValues(alpha: 0.35),
                        ),
                        padding: const EdgeInsets.symmetric(vertical: 12),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(14),
                        ),
                      ),
                      onPressed: () =>
                          state.completeLockOnboarding(enableLock: false),
                      child: const Text('Nanti Saja (Hanya Alarm Adzan)'),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
