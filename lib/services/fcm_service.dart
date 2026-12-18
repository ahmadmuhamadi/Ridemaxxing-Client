import 'dart:async';
import 'dart:convert';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';

import '../firebase_options.dart';

/// Top-level background handler required by `firebase_messaging`.
@pragma('vm:entry-point')
Future<void> firebaseMessagingBackgroundHandler(RemoteMessage message) async {
  try {
    if (Firebase.apps.isEmpty) {
      await Firebase.initializeApp(
        options: DefaultFirebaseOptions.currentPlatform,
      );
    }
  } catch (error) {
    debugPrint('FCM background Firebase init failed: $error');
  }
  debugPrint('FCM background message received: ${message.messageId}');
}

/// User notification preferences persisted on `users/{uid}`.
class NotificationPreferences {
  const NotificationPreferences({
    this.rideUpdates = true,
    this.messages = true,
    this.deals = false,
  });

  factory NotificationPreferences.fromMap(Map<String, dynamic>? map) {
    if (map == null) return const NotificationPreferences();
    return NotificationPreferences(
      rideUpdates: map['rideUpdates'] as bool? ?? true,
      messages: map['messages'] as bool? ?? true,
      deals: map['deals'] as bool? ?? false,
    );
  }

  final bool rideUpdates;
  final bool messages;
  final bool deals;

  Map<String, dynamic> toMap() => {
    'rideUpdates': rideUpdates,
    'messages': messages,
    'deals': deals,
  };

  NotificationPreferences copyWith({
    bool? rideUpdates,
    bool? messages,
    bool? deals,
  }) {
    return NotificationPreferences(
      rideUpdates: rideUpdates ?? this.rideUpdates,
      messages: messages ?? this.messages,
      deals: deals ?? this.deals,
    );
  }
}

/// Client-side Firebase Cloud Messaging (FCM) service.
///
/// Manages notification permissions, device token lifecycle in Firestore,
/// topic subscriptions, user notification preferences, foreground local
/// notifications, and notification tap streams.
class FcmService {
  FcmService._();

  static final FcmService instance = FcmService._();

  /// Optional Web Push VAPID key passed via `--dart-define=FCM_WEB_VAPID_KEY=...`.
  static const String _webVapidKey = String.fromEnvironment(
    'FCM_WEB_VAPID_KEY',
  );

  /// Topic names matching the notification toggles in `SettingsPage`.
  static const String topicRideUpdates = 'ride_updates';
  static const String topicMessages = 'messages';
  static const String topicDeals = 'deals';

  /// Values of the `type` field on `notifications/{id}` documents.
  static const String typeRideUpdate = 'ride_update';
  static const String typeMessage = 'message';
  static const String typeDeal = 'deal';

  static const AndroidNotificationChannel _defaultChannel =
      AndroidNotificationChannel(
        'ridemaxxing_notifications',
        'RideMaxxing Notifications',
        description: 'Ride updates, messages, and deals.',
        importance: Importance.high,
      );

  final FlutterLocalNotificationsPlugin _localNotifications =
      FlutterLocalNotificationsPlugin();

  final StreamController<RemoteMessage> _foregroundController =
      StreamController<RemoteMessage>.broadcast();
  final StreamController<RemoteMessage> _openedAppController =
      StreamController<RemoteMessage>.broadcast();
  final StreamController<Map<String, dynamic>> _tapDataController =
      StreamController<Map<String, dynamic>>.broadcast();

  StreamSubscription<String>? _tokenRefreshSub;
  StreamSubscription<User?>? _authSub;
  StreamSubscription<RemoteMessage>? _foregroundSub;
  StreamSubscription<RemoteMessage>? _openedAppSub;

  bool _initialized = false;
  bool _localNotificationsReady = false;
  String? _currentToken;

  FirebaseMessaging get _messaging => FirebaseMessaging.instance;
  FirebaseAuth get _auth => FirebaseAuth.instance;
  FirebaseFirestore get _firestore => FirebaseFirestore.instance;

  /// Stream of messages received while the app is in the foreground.
  Stream<RemoteMessage> get foregroundMessages => _foregroundController.stream;

  /// Stream of FCM messages that opened the app from background/terminated.
  Stream<RemoteMessage> get openedAppMessages => _openedAppController.stream;

  /// Unified stream of notification `data` payloads from both FCM and local taps.
  Stream<Map<String, dynamic>> get notificationTaps =>
      _tapDataController.stream;

  /// Returns the latest cached FCM device token, if any.
  String? get currentToken => _currentToken;

  /// Initializes FCM listeners, local notifications, permissions, and sync.
  Future<void> initialize() async {
    if (_initialized) return;
    _initialized = true;

    if (!kIsWeb) {
      FirebaseMessaging.onBackgroundMessage(firebaseMessagingBackgroundHandler);
      await _initLocalNotifications();
    }

    final granted = await requestPermission();
    if (!granted) {
      debugPrint('FCM permission not granted.');
      return;
    }

    if (!kIsWeb) {
      await _messaging.setForegroundNotificationPresentationOptions(
        alert: true,
        badge: true,
        sound: true,
      );
    }

    final token = await getToken();
    await saveTokenToUser(token);
    if (_auth.currentUser != null) {
      await syncNotificationPreferences();
    }

    listenToTokenRefresh();
    _listenToAuthChanges();
    await checkInitialMessage();
    listenToForegroundMessages();
    listenToMessageOpenedApp();
  }

  Future<void> _initLocalNotifications() async {
    if (kIsWeb) return;
    try {
      const androidInit = AndroidInitializationSettings('@mipmap/ic_launcher');
      const darwinInit = DarwinInitializationSettings();
      const initSettings = InitializationSettings(
        android: androidInit,
        iOS: darwinInit,
        macOS: darwinInit,
      );

      await _localNotifications.initialize(
        settings: initSettings,
        onDidReceiveNotificationResponse: (response) {
          final payload = response.payload;
          if (payload == null || payload.isEmpty) return;
          try {
            final data = jsonDecode(payload) as Map<String, dynamic>;
            if (!_tapDataController.isClosed) {
              _tapDataController.add(data);
            }
          } catch (error) {
            debugPrint('Failed to decode local notification payload: $error');
          }
        },
      );

      await _localNotifications
          .resolvePlatformSpecificImplementation<
            AndroidFlutterLocalNotificationsPlugin
          >()
          ?.createNotificationChannel(_defaultChannel);

      _localNotificationsReady = true;
    } catch (error) {
      debugPrint('Local notifications init failed: $error');
    }
  }

  /// Requests notification permissions from the OS.
  Future<bool> requestPermission() async {
    try {
      final settings = await _messaging.requestPermission(
        alert: true,
        badge: true,
        sound: true,
      );
      return settings.authorizationStatus == AuthorizationStatus.authorized ||
          settings.authorizationStatus == AuthorizationStatus.provisional;
    } catch (error) {
      debugPrint('FCM requestPermission failed: $error');
      return false;
    }
  }

  /// Retrieves the current FCM registration token for this device.
  Future<String?> getToken() async {
    try {
      _currentToken = await _messaging.getToken(
        vapidKey: kIsWeb && _webVapidKey.isNotEmpty ? _webVapidKey : null,
      );
      return _currentToken;
    } catch (error) {
      debugPrint('FCM getToken failed: $error');
      return null;
    }
  }

  /// Persists the FCM token to `users/{uid}.fcmTokens` in Firestore.
  Future<void> saveTokenToUser(String? token) async {
    final uid = _auth.currentUser?.uid;
    if (uid == null || token == null || token.isEmpty) return;

    _currentToken = token;
    try {
      await _firestore.collection('users').doc(uid).set({
        'uid': uid,
        'fcmTokens': FieldValue.arrayUnion([token]),
        'updatedAt': FieldValue.serverTimestamp(),
      }, SetOptions(merge: true));
    } catch (error) {
      debugPrint('FCM saveTokenToUser failed: $error');
    }
  }

  /// Removes the current device's FCM token from Firestore and deletes it.
  Future<void> removeTokenFromUser() async {
    if (kIsWeb) {
      _currentToken = null;
      return;
    }

    final uid = _auth.currentUser?.uid;
    final token = _currentToken;

    if (uid != null && token != null && token.isNotEmpty) {
      try {
        await _firestore.collection('users').doc(uid).set({
          'uid': uid,
          'fcmTokens': FieldValue.arrayRemove([token]),
          'updatedAt': FieldValue.serverTimestamp(),
        }, SetOptions(merge: true));
      } catch (error) {
        debugPrint('FCM removeTokenFromUser Firestore update failed: $error');
      }
    }

    try {
      await _messaging.deleteToken();
    } catch (error) {
      debugPrint('FCM deleteToken failed: $error');
    }
    _currentToken = null;
  }

  /// Listens for FCM token refreshes and updates Firestore.
  void listenToTokenRefresh() {
    _tokenRefreshSub?.cancel();
    _tokenRefreshSub = _messaging.onTokenRefresh.listen(
      (newToken) async {
        _currentToken = newToken;
        await saveTokenToUser(newToken);
      },
      onError: (Object error) =>
          debugPrint('FCM onTokenRefresh error: $error'),
    );
  }

  void _listenToAuthChanges() {
    _authSub?.cancel();
    _authSub = _auth.authStateChanges().listen((user) async {
      if (user == null) return;
      final token = _currentToken ?? await getToken();
      await saveTokenToUser(token);
      await syncNotificationPreferences();
    });
  }

  /// Checks if the app was launched from a terminated state via a notification.
  Future<void> checkInitialMessage() async {
    try {
      final initialMessage = await _messaging.getInitialMessage();
      if (initialMessage != null) {
        await handleMessageOpenedApp(initialMessage);
      }
    } catch (error) {
      debugPrint('FCM checkInitialMessage failed: $error');
    }
  }

  /// Subscribes to messages received while the app is in the foreground.
  void listenToForegroundMessages() {
    _foregroundSub?.cancel();
    _foregroundSub = FirebaseMessaging.onMessage.listen(
      handleForegroundMessage,
      onError: (Object error) =>
          debugPrint('FCM foreground listener error: $error'),
    );
  }

  /// Subscribes to notification taps while the app is in the background.
  void listenToMessageOpenedApp() {
    _openedAppSub?.cancel();
    _openedAppSub = FirebaseMessaging.onMessageOpenedApp.listen(
      handleMessageOpenedApp,
      onError: (Object error) =>
          debugPrint('FCM opened-app listener error: $error'),
    );
  }

  /// Shows a local heads-up notification (where supported) and emits to listeners.
  Future<void> handleForegroundMessage(RemoteMessage message) async {
    debugPrint('FCM foreground message: ${message.messageId}');
    if (!_foregroundController.isClosed) {
      _foregroundController.add(message);
    }

    if (!_localNotificationsReady) return;
    final title =
        message.notification?.title ?? message.data['title'] as String?;
    final body = message.notification?.body ?? message.data['body'] as String?;
    if (title == null && body == null) return;

    try {
      await _localNotifications.show(
        id: message.hashCode,
        title: title,
        body: body,
        notificationDetails: NotificationDetails(
          android: AndroidNotificationDetails(
            _defaultChannel.id,
            _defaultChannel.name,
            channelDescription: _defaultChannel.description,
            importance: Importance.high,
            priority: Priority.high,
            icon: '@mipmap/ic_launcher',
          ),
          iOS: const DarwinNotificationDetails(),
        ),
        payload: jsonEncode(message.data),
      );
    } catch (error) {
      debugPrint('Showing local notification failed: $error');
    }
  }

  /// Forwards tapped notifications to navigation listeners.
  Future<void> handleMessageOpenedApp(RemoteMessage message) async {
    debugPrint('FCM notification opened app: ${message.messageId}');
    if (!_openedAppController.isClosed) {
      _openedAppController.add(message);
    }
    if (!_tapDataController.isClosed) {
      _tapDataController.add(message.data);
    }
  }

  /// Loads the signed-in user's notification preferences from Firestore.
  Future<NotificationPreferences> loadNotificationPreferences() async {
    final uid = _auth.currentUser?.uid;
    if (uid == null) return const NotificationPreferences();

    try {
      final doc = await _firestore.collection('users').doc(uid).get();
      final prefsMap =
          doc.data()?['notificationPreferences'] as Map<String, dynamic>?;
      return NotificationPreferences.fromMap(prefsMap);
    } catch (error) {
      debugPrint('FCM loadNotificationPreferences failed: $error');
      return const NotificationPreferences();
    }
  }

  /// Persists updated notification preferences and syncs FCM topics.
  Future<void> updateNotificationPreference({
    bool? rideUpdates,
    bool? messages,
    bool? deals,
  }) async {
    final current = await loadNotificationPreferences();
    final updated = current.copyWith(
      rideUpdates: rideUpdates,
      messages: messages,
      deals: deals,
    );

    final uid = _auth.currentUser?.uid;
    if (uid != null) {
      try {
        await _firestore.collection('users').doc(uid).set({
          'uid': uid,
          'notificationPreferences': updated.toMap(),
          'updatedAt': FieldValue.serverTimestamp(),
        }, SetOptions(merge: true));
      } catch (error) {
        debugPrint('FCM updateNotificationPreference failed: $error');
      }
    }

    if (rideUpdates != null) {
      await setTopicEnabled(topicRideUpdates, enabled: rideUpdates);
    }
    if (messages != null) {
      await setTopicEnabled(topicMessages, enabled: messages);
    }
    if (deals != null) {
      await setTopicEnabled(topicDeals, enabled: deals);
    }
  }

  /// Syncs all FCM topic subscriptions with the user's saved preferences.
  Future<void> syncNotificationPreferences() async {
    final prefs = await loadNotificationPreferences();
    await Future.wait([
      setTopicEnabled(topicRideUpdates, enabled: prefs.rideUpdates),
      setTopicEnabled(topicMessages, enabled: prefs.messages),
      setTopicEnabled(topicDeals, enabled: prefs.deals),
    ]);
  }

  /// Subscribes the device to an FCM topic.
  Future<void> subscribeToTopic(String topic) async {
    if (kIsWeb) return;
    try {
      await _messaging.subscribeToTopic(topic);
    } catch (error) {
      debugPrint('FCM subscribeToTopic($topic) failed: $error');
    }
  }

  /// Unsubscribes the device from an FCM topic.
  Future<void> unsubscribeFromTopic(String topic) async {
    if (kIsWeb) return;
    try {
      await _messaging.unsubscribeFromTopic(topic);
    } catch (error) {
      debugPrint('FCM unsubscribeFromTopic($topic) failed: $error');
    }
  }

  /// Updates a single topic subscription.
  Future<void> setTopicEnabled(String topic, {required bool enabled}) {
    return enabled ? subscribeToTopic(topic) : unsubscribeFromTopic(topic);
  }

  /// Saves a notification document to Firestore `notifications/{id}`.
  ///
  /// The `onNotificationCreated` Cloud Function listens for new documents here
  /// and delivers the FCM push to `recipientId`.
  Future<void> sendNotificationToUser({
    required String recipientId,
    required String title,
    required String body,
    String type = typeMessage,
    Map<String, String> data = const {},
  }) async {
    final senderId = _auth.currentUser?.uid;
    if (senderId == null) {
      throw StateError('Must be signed in to send a notification.');
    }

    await _firestore.collection('notifications').add({
      'recipientId': recipientId,
      'senderId': senderId,
      'type': type,
      'title': title,
      'body': body,
      'data': data,
      'read': false,
      'createdAt': FieldValue.serverTimestamp(),
    });
  }

  Query<Map<String, dynamic>>? _notificationsQuery() {
    final uid = _auth.currentUser?.uid;
    if (uid == null) return null;

    return _firestore
        .collection('notifications')
        .where('recipientId', isEqualTo: uid)
        .orderBy('createdAt', descending: true);
  }

  /// Streams the signed-in user's notifications ordered newest first.
  ///
  /// Set [includeMetadataChanges] to also get the event fired when cached
  /// results are confirmed by the server (`metadata.isFromCache` flips).
  Stream<QuerySnapshot<Map<String, dynamic>>> notificationsStream({
    bool includeMetadataChanges = false,
  }) {
    final query = _notificationsQuery();
    if (query == null) return const Stream.empty();
    return query.snapshots(includeMetadataChanges: includeMetadataChanges);
  }

  /// Fetches notifications from the server; active streams receive the result.
  Future<void> refreshNotifications() async {
    await _notificationsQuery()?.get(const GetOptions(source: Source.server));
  }

  /// Marks a notification document as read.
  Future<void> markNotificationAsRead(String notificationId) async {
    await _firestore.collection('notifications').doc(notificationId).update({
      'read': true,
    });
  }

  /// Cancels active FCM and auth stream subscriptions.
  Future<void> dispose() async {
    await Future.wait([
      ?_tokenRefreshSub?.cancel(),
      ?_authSub?.cancel(),
      ?_foregroundSub?.cancel(),
      ?_openedAppSub?.cancel(),
    ]);
    _tokenRefreshSub = null;
    _authSub = null;
    _foregroundSub = null;
    _openedAppSub = null;
    _initialized = false;
    _localNotificationsReady = false;
  }
}
