import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';

import '../services/fcm_service.dart';
import '../theme/app_theme.dart';
import '../widgets/alerts_page_widgets.dart';
import '../widgets/app_header.dart';
import 'ride_history_page.dart';

class AlertsPage extends StatefulWidget {
  const AlertsPage({this.onOpenRideHistory, super.key});

  final VoidCallback? onOpenRideHistory;

  @override
  State<AlertsPage> createState() => _AlertsPageState();
}

class _AlertsPageState extends State<AlertsPage> {
  // Created once: building it in build() would resubscribe on every rebuild.
  late final Stream<QuerySnapshot<Map<String, dynamic>>> _alerts =
      Stream.fromFuture(
        Future<void>.delayed(const Duration(seconds: _debugLoadDelaySeconds)),
      ).asyncExpand(
        (_) => FcmService.instance.notificationsStream(
          includeMetadataChanges: true,
        ),
      );

  // shortcut: 1s demo delay so the skeleton is visible, set 0 (or --dart-define=ALERTS_LOAD_DELAY=0) before release.
  static const int _debugLoadDelaySeconds = int.fromEnvironment(
    'ALERTS_LOAD_DELAY',
    defaultValue: 1,
  );

  bool _refreshing = false;

  Future<void> _refresh() async {
    setState(() => _refreshing = true);
    try {
      await Future.wait([
        FcmService.instance.refreshNotifications(),
        Future<void>.delayed(const Duration(seconds: _debugLoadDelaySeconds)),
      ]);
    } catch (_) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Could not refresh alerts. Check your connection.'),
        ),
      );
    } finally {
      if (mounted) setState(() => _refreshing = false);
    }
  }

  Future<void> _markAllAsRead(
    List<QueryDocumentSnapshot<Map<String, dynamic>>> docs,
  ) async {
    final unread = docs.where((d) => d.data()['read'] != true);
    await Future.wait(
      unread.map((d) => FcmService.instance.markNotificationAsRead(d.id)),
    );
  }

  void _onTapAlert(QueryDocumentSnapshot<Map<String, dynamic>> doc) {
    final data = doc.data();
    if (data['read'] != true) {
      FcmService.instance.markNotificationAsRead(doc.id);
    }

    final type = data['type'] as String?;
    if (type == FcmService.typeRideUpdate) {
      if (widget.onOpenRideHistory != null) {
        widget.onOpenRideHistory!();
      } else {
        Navigator.push(
          context,
          MaterialPageRoute(builder: (_) => const RideHistoryPage()),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: const AppHeader(avatar: true),
      body: StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
        stream: _alerts,
        builder: (context, snapshot) {
          final docs = snapshot.data?.docs ?? const [];
          final hasUnread = docs.any((d) => d.data()['read'] != true);

          return Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              AlertsHeader(
                hasUnread: hasUnread,
                onMarkAllRead: () => _markAllAsRead(docs),
              ),
              Expanded(child: _buildBody(context, snapshot, docs)),
            ],
          );
        },
      ),
    );
  }

  Widget _buildBody(
    BuildContext context,
    AsyncSnapshot<QuerySnapshot<Map<String, dynamic>>> snapshot,
    List<QueryDocumentSnapshot<Map<String, dynamic>>> docs,
  ) {
    final c = context.colors;
    if (_refreshing) return const AlertsSkeleton();

    // An empty cache result is not "no alerts" yet: wait for the server.
    // shortcut: offline with an empty cache keeps the skeleton, add a timeout if that matters.
    final fromCache = snapshot.data?.metadata.isFromCache ?? false;
    if (docs.isEmpty &&
        !snapshot.hasError &&
        (snapshot.connectionState == ConnectionState.waiting || fromCache)) {
      return const AlertsSkeleton();
    }

    if (snapshot.hasError) {
      return _pullable(
        Center(
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: Text(
              'Could not load alerts: ${snapshot.error}',
              textAlign: TextAlign.center,
              style: TextStyle(color: c.muted),
            ),
          ),
        ),
      );
    }

    if (docs.isEmpty) {
      return _pullable(const AlertsEmptyState());
    }

    return RefreshIndicator(
      color: c.primary,
      onRefresh: _refresh,
      child: ListView.separated(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: EdgeInsets.fromLTRB(
          16,
          2,
          16,
          MediaQuery.paddingOf(context).bottom + 112,
        ),
        itemCount: docs.length,
        separatorBuilder: (_, _) => const SizedBox(height: 10),
        itemBuilder: (context, index) {
          final doc = docs[index];
          return AlertCard(data: doc.data(), onTap: () => _onTapAlert(doc));
        },
      ),
    );
  }

  /// Makes non-list content pull-to-refresh while keeping it full height.
  Widget _pullable(Widget child) {
    return RefreshIndicator(
      color: context.colors.primary,
      onRefresh: _refresh,
      child: LayoutBuilder(
        builder: (context, box) => SingleChildScrollView(
          physics: const AlwaysScrollableScrollPhysics(),
          child: ConstrainedBox(
            constraints: BoxConstraints(minHeight: box.maxHeight),
            child: child,
          ),
        ),
      ),
    );
  }
}
