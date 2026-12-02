import 'package:flutter/material.dart';

import 'screens/home_warga_screen.dart';
import 'screens/kalkulator_screen.dart';
import 'screens/login_gate_screen.dart';
import 'screens/panduan_screen.dart';
import 'screens/petugas_screen.dart';
import 'services/api_service.dart';
import 'widgets/zona_meter_card.dart';

void main() {
  runApp(const SiTumbuhApp());
}

class SiTumbuhApp extends StatelessWidget {
  const SiTumbuhApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'SiTumbuh Posyandu',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        useMaterial3: true,
        brightness: Brightness.light,
        scaffoldBackgroundColor: AppPalette.bg,
        colorScheme: ColorScheme.fromSeed(
          seedColor: AppPalette.primary,
          brightness: Brightness.light,
          surface: AppPalette.surface,
        ),
        appBarTheme: const AppBarTheme(
          backgroundColor: AppPalette.surface,
          foregroundColor: AppPalette.ink,
          elevation: 0,
          centerTitle: false,
          titleTextStyle: TextStyle(
            fontSize: 18,
            fontWeight: FontWeight.w800,
            color: AppPalette.ink,
          ),
        ),
      ),
      home: const AuthGate(),
    );
  }
}

class AuthGate extends StatefulWidget {
  const AuthGate({super.key});

  @override
  State<AuthGate> createState() => _AuthGateState();
}

class _AuthGateState extends State<AuthGate> {
  bool _initializing = true;
  bool _enteredAsGuest = false;

  @override
  void initState() {
    super.initState();
    _checkSavedSession();
  }

  Future<void> _checkSavedSession() async {
    await ApiService.restoreSession();
    if (!mounted) return;
    setState(() {
      _initializing = false;
    });
  }

  void _onLoginSuccess() {
    setState(() {
      _enteredAsGuest = false;
    });
  }

  void _onContinueWithoutLogin() {
    setState(() {
      _enteredAsGuest = true;
    });
  }

  void _onOpenLoginGate() {
    setState(() {
      _enteredAsGuest = false;
    });
  }

  Future<void> _onLogout() async {
    await ApiService.logoutPetugas();
    if (!mounted) return;
    setState(() {
      _enteredAsGuest = false;
    });
  }

  @override
  Widget build(BuildContext context) {
    if (_initializing) {
      return const Scaffold(
        backgroundColor: AppPalette.bg,
        body: Center(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(
                Icons.health_and_safety_rounded,
                size: 56,
                color: AppPalette.primary,
              ),
              SizedBox(height: 14),
              CircularProgressIndicator(color: AppPalette.primary),
            ],
          ),
        ),
      );
    }

    final isLoggedIn = ApiService.currentPetugas != null;
    if (!isLoggedIn && !_enteredAsGuest) {
      return LoginGateScreen(
        onLoginSuccess: _onLoginSuccess,
        onContinueWithoutLogin: _onContinueWithoutLogin,
      );
    }

    return MainShell(
      isLoggedIn: isLoggedIn,
      onOpenLoginGate: _onOpenLoginGate,
      onLogout: _onLogout,
    );
  }
}

class MainShell extends StatefulWidget {
  final bool isLoggedIn;
  final VoidCallback onOpenLoginGate;
  final Future<void> Function() onLogout;

  const MainShell({
    super.key,
    required this.isLoggedIn,
    required this.onOpenLoginGate,
    required this.onLogout,
  });

  @override
  State<MainShell> createState() => _MainShellState();
}

class _MainShellState extends State<MainShell> {
  int _index = 0;

  @override
  void didUpdateWidget(covariant MainShell oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (!widget.isLoggedIn && _index >= 3) {
      _index = 0;
    }
  }

  @override
  Widget build(BuildContext context) {
    final pages = <Widget>[
      const HomeWargaScreen(),
      const KalkulatorScreen(),
      PanduanScreen(
        onOpenLogin: widget.onOpenLoginGate,
        onLogout: widget.onLogout,
      ),
      if (widget.isLoggedIn)
        PetugasScreen(onLoggedOut: widget.onLogout),
    ];

    final destinations = <NavigationDestination>[
      const NavigationDestination(
        icon: Icon(Icons.child_care_outlined),
        selectedIcon: Icon(Icons.child_care_rounded, color: AppPalette.primaryDark),
        label: 'Cek Anak',
      ),
      const NavigationDestination(
        icon: Icon(Icons.calculate_outlined),
        selectedIcon: Icon(Icons.calculate_rounded, color: AppPalette.primaryDark),
        label: 'Cek Mandiri',
      ),
      const NavigationDestination(
        icon: Icon(Icons.menu_book_outlined),
        selectedIcon: Icon(Icons.menu_book_rounded, color: AppPalette.primaryDark),
        label: 'Panduan',
      ),
      if (widget.isLoggedIn)
        const NavigationDestination(
          icon: Icon(Icons.admin_panel_settings_outlined),
          selectedIcon: Icon(
            Icons.admin_panel_settings_rounded,
            color: AppPalette.primaryDark,
          ),
          label: 'Kelola',
        ),
    ];

    final safeIndex = _index >= pages.length ? 0 : _index;

    return Scaffold(
      body: IndexedStack(
        index: safeIndex,
        children: pages,
      ),
      bottomNavigationBar: NavigationBar(
        selectedIndex: safeIndex,
        backgroundColor: AppPalette.surface,
        indicatorColor: AppPalette.primarySoft,
        onDestinationSelected: (i) => setState(() => _index = i),
        destinations: destinations,
      ),
    );
  }
}
