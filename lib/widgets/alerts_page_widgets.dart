import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';

import '../services/fcm_service.dart';
import '../theme/app_theme.dart';

class AlertsHeader extends StatelessWidget {
  const AlertsHeader({
    required this.hasUnread,
    required this.onMarkAllRead,
    super.key,
  });

  final bool hasUnread;
  final VoidCallback onMarkAllRead;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;

    return Padding(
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
              onPressed: onMarkAllRead,
              child: Text(
                'Mark all read',
                style: TextStyle(fontWeight: FontWeight.w600, color: c.primary),
              ),
            ),
        ],
      ),
    );
  }
}

class AlertsEmptyState extends StatelessWidget {
  const AlertsEmptyState({super.key});

  @override
  Widget build(BuildContext context) {
    final c = context.colors;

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
            Icon(Icons.notifications_none_rounded, size: 48, color: c.muted),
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
              'Ride updates, messages, and deals will appear here.',
              textAlign: TextAlign.center,
              style: TextStyle(color: c.muted),
            ),
          ],
        ),
      ),
    );
  }
}

class AlertCard extends StatelessWidget {
  const AlertCard({required this.data, required this.onTap, super.key});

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
      FcmService.typeRideUpdate => Icons.directions_car_outlined,
      FcmService.typeMessage => Icons.chat_bubble_outline,
      FcmService.typeDeal => Icons.local_offer_outlined,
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
                              fontWeight: isRead
                                  ? FontWeight.w600
                                  : FontWeight.w700,
                              color: c.ink,
                            ),
                          ),
                        ),
                        if (createdAt != null)
                          Text(
                            _formatRelativeTime(createdAt),
                            style: TextStyle(fontSize: 12, color: c.muted),
                          ),
                      ],
                    ),
                    if (body.isNotEmpty) ...[
                      const SizedBox(height: 4),
                      Text(
                        body,
                        style: TextStyle(fontSize: 13.5, color: c.muted),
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

/// Placeholder list shown while alerts load; mirrors [AlertCard] layout.
class AlertsSkeleton extends StatefulWidget {
  const AlertsSkeleton({super.key});

  @override
  State<AlertsSkeleton> createState() => _AlertsSkeletonState();
}

class _AlertsSkeletonState extends State<AlertsSkeleton>
    with SingleTickerProviderStateMixin {
  // Pulses opacity so the placeholder reads as "loading", not as empty cards.
  late final AnimationController _pulse = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 800),
    lowerBound: 0.4,
  )..repeat(reverse: true);

  @override
  void dispose() {
    _pulse.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    // Respect the OS "remove animations" accessibility setting.
    if (MediaQuery.disableAnimationsOf(context)) {
      _pulse.value = 1;
      _pulse.stop();
    }
    Widget bar(double width, double height) => Container(
      width: width,
      height: height,
      decoration: BoxDecoration(
        color: c.line,
        borderRadius: BorderRadius.circular(6),
      ),
    );

    return FadeTransition(
      opacity: _pulse,
      child: ListView.separated(
        physics: const NeverScrollableScrollPhysics(),
        padding: const EdgeInsets.fromLTRB(16, 2, 16, 16),
        itemCount: 6,
        separatorBuilder: (_, _) => const SizedBox(height: 10),
        itemBuilder: (_, _) => Container(
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            color: c.surface,
            borderRadius: BorderRadius.circular(Radii.card),
            border: Border.all(color: c.line),
          ),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                width: 40,
                height: 40,
                decoration: BoxDecoration(
                  color: c.line,
                  borderRadius: BorderRadius.circular(12),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    bar(140, 14),
                    const SizedBox(height: 8),
                    bar(double.infinity, 12),
                    const SizedBox(height: 6),
                    bar(90, 10),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
