import 'dart:async';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/material.dart';

import 'firebase_options.dart';
import 'services/auth_service.dart';
import 'services/fcm_service.dart';
import 'pages/alerts_page.dart';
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
    await FcmService.instance.initialize();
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
  final GlobalKey<ScaffoldMessengerState> _scaffoldMessengerKey =
      GlobalKey<ScaffoldMessengerState>();
  final GlobalKey<NavigatorState> _navigatorKey = GlobalKey<NavigatorState>();
  final GlobalKey<_RiderTabsState> _riderTabsKey = GlobalKey<_RiderTabsState>();
  ThemeMode _themeMode = ThemeMode.system;
  StreamSubscription<RemoteMessage>? _foregroundMessageSub;
  StreamSubscription<Map<String, dynamic>>? _notificationTapSub;

  @override
  void initState() {
    super.initState();
    _foregroundMessageSub = FcmService.instance.foregroundMessages.listen(
      _showForegroundNotification,
    );
    _notificationTapSub = FcmService.instance.notificationTaps.listen(
      _handleNotificationTap,
    );
  }

  @override
  void dispose() {
    _foregroundMessageSub?.cancel();
    _notificationTapSub?.cancel();
    super.dispose();
  }

  void _showForegroundNotification(RemoteMessage message) {
    final notification = message.notification;
    final title = notification?.title ?? message.data['title'] as String?;
    final body = notification?.body ?? message.data['body'] as String?;
    if (title == null && body == null) return;

    final text = [title, body].whereType<String>().join(': ');
    _scaffoldMessengerKey.currentState?.showSnackBar(
      SnackBar(content: Text(text)),
    );
  }

  void _handleNotificationTap(Map<String, dynamic> data) {
    final type = data['type'] as String?;
    final navigator = _navigatorKey.currentState;
    if (navigator == null) return;

    switch (type) {
      case FcmService.typeRideUpdate:
        navigator.popUntil((route) => route.isFirst);
        final tabsState = _riderTabsKey.currentState;
        if (tabsState != null) {
          tabsState.selectTab(1);
        } else {
          navigator.push(
            MaterialPageRoute(builder: (_) => const RideHistoryPage()),
          );
        }
      default:
        final title = data['title'] as String? ?? 'Notification';
        final body = data['body'] as String? ?? '';
        final text = body.isEmpty ? title : '$title: $body';
        _scaffoldMessengerKey.currentState?.showSnackBar(
          SnackBar(content: Text(text)),
        );
    }
  }

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'RideMaxxing',
      navigatorKey: _navigatorKey,
      scaffoldMessengerKey: _scaffoldMessengerKey,
      debugShowCheckedModeBanner: false,
      theme: appTheme(Brightness.light),
      darkTheme: appTheme(Brightness.dark),
      themeMode: _themeMode,
      home: widget.firebaseReady
          ? AuthRouter(
              riderTabsKey: _riderTabsKey,
              themeMode: _themeMode,
              onThemeModeChanged: (mode) => setState(() => _themeMode = mode),
            )
          : const FirebaseSetupPage(),
    );
  }
}

class AuthRouter extends StatelessWidget {
  const AuthRouter({
    required this.riderTabsKey,
    required this.themeMode,
    required this.onThemeModeChanged,
    super.key,
  });

  final GlobalKey<_RiderTabsState> riderTabsKey;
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
          key: riderTabsKey,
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
  // Build Alerts on first open so its loading skeleton is seen, not hidden.
  bool _alertsOpened = false;

  void selectTab(int index) {
    if (!mounted || index < 0 || index > 3) return;
    setState(() => _tab = index);
  }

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
            await FcmService.instance.removeTokenFromUser();
            await widget.authService.signOut();
          },
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    if (_tab == 2) _alertsOpened = true;
    return StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
      stream: FcmService.instance.notificationsStream(),
      builder: (context, snapshot) {
        final unreadAlerts = snapshot.data?.docs
                .where((d) => d.data()['read'] != true)
                .length ??
            0;

        return Scaffold(
          extendBody: true,
          bottomNavigationBar: RiderTabBar(
            current: _tab,
            unreadAlerts: unreadAlerts,
            onTap: (i) => setState(() => _tab = i),
          ),
          body: IndexedStack(
            index: _tab,
            children: [
              const HomePage(),
              const RideHistoryPage(),
              if (_alertsOpened)
                AlertsPage(onOpenRideHistory: () => setState(() => _tab = 1))
              else
                const SizedBox.shrink(),
              ProfilePage(
                onOpenSettings: _openSettings,
                onOpenRideHistory: () => setState(() => _tab = 1),
              ),
            ],
          ),
        );
      },
    );
  }
}
