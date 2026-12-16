import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/material.dart';

import 'firebase_options.dart';
import 'services/auth_service.dart';
import 'pages/auth_page.dart';
import 'pages/home_page.dart';
import 'pages/profile_page.dart';
import 'pages/ride_history_page.dart';
import 'pages/settings_page.dart';
import 'theme/app_theme.dart';
import 'widgets/rider_tab_bar.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  var firebaseReady = false;
  try {
    await Firebase.initializeApp(
      options: DefaultFirebaseOptions.currentPlatform,
    );
    firebaseReady = true;
  } catch (error) {
    debugPrint('Firebase initialization failed: $error');
  }
  runApp(MyApp(firebaseReady: firebaseReady));
}

class MyApp extends StatefulWidget {
  const MyApp({required this.firebaseReady, super.key});

  final bool firebaseReady;

  @override
  State<MyApp> createState() => _MyAppState();
}

class _MyAppState extends State<MyApp> {
  ThemeMode _themeMode = ThemeMode.system;

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Ridemaxxing',
      debugShowCheckedModeBanner: false,
      theme: appTheme(Brightness.light),
      darkTheme: appTheme(Brightness.dark),
      themeMode: _themeMode,
      home: SplashGate(
        child: widget.firebaseReady
            ? AuthRouter(
                themeMode: _themeMode,
                onThemeModeChanged: (mode) =>
                    setState(() => _themeMode = mode),
              )
            : const FirebaseSetupPage(),
      ),
    );
  }
}

class SplashGate extends StatefulWidget {
  const SplashGate({required this.child, super.key});

  final Widget child;

  @override
  State<SplashGate> createState() => _SplashGateState();
}

class _SplashGateState extends State<SplashGate> {
  bool _showSplash = true;

  @override
  void initState() {
    super.initState();
    Future<void>.delayed(const Duration(milliseconds: 1800), () {
      if (mounted) setState(() => _showSplash = false);
    });
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    return AnimatedSwitcher(
      duration: const Duration(milliseconds: 450),
      child: _showSplash
          ? Scaffold(
              key: const ValueKey('splash'),
              backgroundColor: colors.bg,
              body: Center(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    TweenAnimationBuilder<double>(
                      tween: Tween(begin: 0.72, end: 1),
                      duration: const Duration(milliseconds: 700),
                      curve: Curves.easeOutBack,
                      builder: (context, scale, child) => Opacity(
                        opacity: scale.clamp(0.0, 1.0).toDouble(),
                        child: Transform.scale(scale: scale, child: child),
                      ),
                      child: Image.asset(
                        'assets/images/Route66.png',
                        width: 190,
                        height: 210,
                        fit: BoxFit.contain,
                      ),
                    ),
                    const SizedBox(height: 22),
                    Text(
                      'Ridemaxxing',
                      style: TextStyle(
                        color: colors.ink,
                        fontSize: 27,
                        fontWeight: FontWeight.w800,
                        letterSpacing: 1.2,
                      ),
                    ),
                  ],
                ),
              ),
            )
          : KeyedSubtree(key: const ValueKey('app'), child: widget.child),
    );
  }
}

class AuthRouter extends StatelessWidget {
  const AuthRouter({required this.themeMode, required this.onThemeModeChanged, super.key});

  final ThemeMode themeMode;
  final ValueChanged<ThemeMode> onThemeModeChanged;

  @override
  Widget build(BuildContext context) {
    final auth = AuthService();
    return StreamBuilder(
      stream: auth.authStateChanges,
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const Scaffold(
            body: Center(child: CircularProgressIndicator()),
          );
        }
        if (snapshot.data == null) return AuthPage(authService: auth);
        return RiderTabs(
          authService: auth,
          themeMode: themeMode,
          onThemeModeChanged: onThemeModeChanged,
        );
      },
    );
  }
}

class FirebaseSetupPage extends StatelessWidget {
  const FirebaseSetupPage({super.key});

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return Scaffold(
      backgroundColor: c.bg,
      body: Center(
        child: Padding(
          padding: const EdgeInsets.all(28),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(Icons.cloud_off_outlined, size: 48, color: c.primary),
              const SizedBox(height: 16),
              Text(
                'Connect Firebase to continue',
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontFamily: 'Overpass',
                  fontSize: 24,
                  fontWeight: FontWeight.w700,
                  color: c.ink,
                ),
              ),
              const SizedBox(height: 8),
              Text(
                'Run flutterfire configure for your Firebase project, then restart the app. Enable Email/Password Authentication and create a Firestore database.',
                textAlign: TextAlign.center,
                style: TextStyle(fontFamily: 'WorkSans', color: c.muted),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class RiderTabs extends StatefulWidget {
  const RiderTabs({required this.authService, required this.themeMode, required this.onThemeModeChanged, super.key});

  final AuthService authService;
  final ThemeMode themeMode;
  final ValueChanged<ThemeMode> onThemeModeChanged;

  @override
  State<RiderTabs> createState() => _RiderTabsState();
}

class _RiderTabsState extends State<RiderTabs> {
  int _tab = 0;

  void _openSettings() {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => SettingsPage(
          onBack: () => Navigator.pop(context),
          themeMode: widget.themeMode,
          onThemeModeChanged: widget.onThemeModeChanged,
          onSignOut: () async {
            Navigator.pop(context);
            await widget.authService.signOut();
          },
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      extendBody: true,
      bottomNavigationBar: RiderTabBar(
        current: _tab,
        onTap: (i) {
          if (i != 2) setState(() => _tab = i);
        },
      ),
      body: Stack(
        children: [
          _tabPage(0, const HomePage()),
          _tabPage(1, const RideHistoryPage()),
          _tabPage(
            2,
            ProfilePage(
              onOpenSettings: _openSettings,
              onOpenRideHistory: () => setState(() => _tab = 1),
            ),
          ),
        ],
      ),
    );
  }

  Widget _tabPage(int index, Widget child) {
    final active = (_tab == 3 ? 2 : _tab) == index;
    return Positioned.fill(
      child: IgnorePointer(
        ignoring: !active,
        child: TickerMode(
          enabled: active,
          child: AnimatedSlide(
            offset: active ? Offset.zero : const Offset(0, 0.035),
            duration: const Duration(milliseconds: 300),
            curve: Curves.easeOutCubic,
            child: AnimatedOpacity(
              opacity: active ? 1 : 0,
              duration: const Duration(milliseconds: 250),
              child: child,
            ),
          ),
        ),
      ),
    );
  }
}
