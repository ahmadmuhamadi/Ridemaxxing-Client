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
        stream: FcmService.instance.notificationsStream(),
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

    if (snapshot.connectionState == ConnectionState.waiting && docs.isEmpty) {
      return Center(child: CircularProgressIndicator(color: c.primary));
    }

    if (snapshot.hasError) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Text(
            'Could not load alerts: ${snapshot.error}',
            textAlign: TextAlign.center,
            style: TextStyle(color: c.muted),
          ),
        ),
      );
    }

    if (docs.isEmpty) {
      return const AlertsEmptyState();
    }

    return ListView.separated(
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
    );
  }
}
