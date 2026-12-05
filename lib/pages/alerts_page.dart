import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';

import '../services/fcm_service.dart';
import '../theme/app_theme.dart';
import '../widgets/app_header.dart';
import 'ride_history_page.dart';

class AlertsPage extends StatefulWidget {
  const AlertsPage({this.onOpenRideHistory, super.key});

  final VoidCallback? onOpenRideHistory;

  @override
  State<AlertsPage> createState() => _AlertsPageState();
}

class _AlertsPageState extends State<AlertsPage> {
  bool _sendingTest = false;

  Future<void> _sendTestNotification() async {
    final uid = FirebaseAuth.instance.currentUser?.uid;
    if (uid == null) {
      _showMessage('Sign in first to test notifications.');
      return;
    }

    setState(() => _sendingTest = true);
    try {
      await FcmService.instance.sendNotificationToUser(
        recipientId: uid,
        title: 'Test ride update',
        body: 'Your driver is 3 minutes away.',
        type: 'ride_update',
        data: const {'type': 'ride_update'},
      );
      _showMessage('Test notification added to Alerts.');
    } catch (error) {
      _showMessage('Failed to send test notification: $error');
    } finally {
      if (mounted) setState(() => _sendingTest = false);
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
    if (type == 'ride_update') {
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

  void _showMessage(String text) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(text)));
  }

  @override
  Widget build(BuildContext context) {
    final c = context.colors;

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
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 12, 16, 14),
                child: Row(
                  children: [
                    Expanded(
                      child: Text(
                        'Alerts',
                        style: TextStyle(
                          fontSize: 26,
                          fontWeight: FontWeight.w700,
                          letterSpacing: -.5,
                          color: c.ink,
                        ),
                      ),
                    ),
                    if (hasUnread)
                      TextButton(
                        onPressed: () => _markAllAsRead(docs),
                        child: Text(
                          'Mark all read',
                          style: TextStyle(
                            fontWeight: FontWeight.w600,
                            color: c.primary,
                          ),
                        ),
                      ),
                    const SizedBox(width: 4),
                    FilledButton.tonalIcon(
                      onPressed: _sendingTest ? null : _sendTestNotification,
                      icon: _sendingTest
                          ? SizedBox(
                              width: 14,
                              height: 14,
                              child: CircularProgressIndicator(
                                strokeWidth: 2,
                                color: c.primary,
                              ),
                            )
                          : const Icon(Icons.notifications_active_outlined,
                              size: 16),
                      label: const Text('Send test'),
                      style: FilledButton.styleFrom(
                        backgroundColor: c.primarySoft,
                        foregroundColor: c.primary,
                        padding: const EdgeInsets.symmetric(
                          horizontal: 12,
                          vertical: 8,
                        ),
                        textStyle: const TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              Expanded(
                child: _buildBody(context, snapshot, docs),
              ),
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
      return Center(
        child: Padding(
          padding: EdgeInsets.fromLTRB(
            24,
            0,
            24,
            MediaQuery.paddingOf(context).bottom + 96,
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(
                Icons.notifications_none_rounded,
                size: 48,
                color: c.muted,
              ),
              const SizedBox(height: 12),
              Text(
                'No alerts yet',
                style: TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.w700,
                  color: c.ink,
                ),
              ),
              const SizedBox(height: 6),
              Text(
                'Ride updates, messages, and deals will appear here. Tap "Send test" above to try one now.',
                textAlign: TextAlign.center,
                style: TextStyle(color: c.muted),
              ),
            ],
          ),
        ),
      );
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
        return _AlertCard(
          data: doc.data(),
          onTap: () => _onTapAlert(doc),
        );
      },
    );
  }
}

class _AlertCard extends StatelessWidget {
  const _AlertCard({
    required this.data,
    required this.onTap,
  });

  final Map<String, dynamic> data;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final isRead = data['read'] == true;
    final type = data['type'] as String? ?? 'notification';
    final title = data['title'] as String? ?? 'Notification';
    final body = data['body'] as String? ?? '';
    final createdAt = (data['createdAt'] as Timestamp?)?.toDate();

    final icon = switch (type) {
      'ride_update' => Icons.directions_car_outlined,
      'message' => Icons.chat_bubble_outline,
      'deal' => Icons.local_offer_outlined,
      _ => Icons.notifications_none,
    };

    return Material(
      color: isRead ? c.surface : c.primarySoft,
      borderRadius: BorderRadius.circular(Radii.card),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(Radii.card),
        child: Container(
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(Radii.card),
            border: Border.all(
              color: isRead ? c.line : c.primary.withValues(alpha: 0.3),
            ),
          ),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                width: 40,
                height: 40,
                decoration: BoxDecoration(
                  color: isRead ? c.bg : c.surface,
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Icon(icon, size: 20, color: c.primary),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: Text(
                            title,
                            style: TextStyle(
                              fontSize: 15,
                              fontWeight:
                                  isRead ? FontWeight.w600 : FontWeight.w700,
                              color: c.ink,
                            ),
                          ),
                        ),
                        if (createdAt != null)
                          Text(
                            _formatRelativeTime(createdAt),
                            style: TextStyle(
                              fontSize: 12,
                              color: c.muted,
                            ),
                          ),
                      ],
                    ),
                    if (body.isNotEmpty) ...[
                      const SizedBox(height: 4),
                      Text(
                        body,
                        style: TextStyle(
                          fontSize: 13.5,
                          color: c.muted,
                        ),
                      ),
                    ],
                  ],
                ),
              ),
              if (!isRead) ...[
                const SizedBox(width: 8),
                Container(
                  width: 8,
                  height: 8,
                  margin: const EdgeInsets.only(top: 6),
                  decoration: BoxDecoration(
                    color: c.primary,
                    shape: BoxShape.circle,
                  ),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }

  String _formatRelativeTime(DateTime time) {
    final diff = DateTime.now().difference(time);
    if (diff.inMinutes < 1) return 'Just now';
    if (diff.inHours < 1) return '${diff.inMinutes}m';
    if (diff.inDays < 1) return '${diff.inHours}h';
    return '${diff.inDays}d';
  }
}
