import 'package:flutter/material.dart';

import '../theme/app_theme.dart';
import '../widgets/app_header.dart';
import '../widgets/glass.dart';
import '../widgets/initials_avatar.dart';
import '../widgets/profile_page_widgets.dart';

class ProfilePage extends StatelessWidget {
  const ProfilePage({required this.onOpenSettings, super.key});

  final VoidCallback onOpenSettings;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return Scaffold(
      appBar: AppHeader(
        avatar: true,
        initials: 'WW',
        actionIcon: Icons.settings_outlined,
        onAvatar: onOpenSettings,
      ),
      body: ListView(
        padding: EdgeInsets.fromLTRB(
          16,
          12,
          16,
          MediaQuery.paddingOf(context).bottom + 112,
        ),
        children: [
          Text(
            'Your profile',
            style: TextStyle(
              fontSize: 26,
              fontWeight: FontWeight.w700,
              letterSpacing: -.5,
              color: c.ink,
            ),
          ),
          const SizedBox(height: 14),
          Glass(
            padding: const EdgeInsets.all(16),
            child: Row(
              children: [
                const InitialsAvatar('WW', size: 58),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Walter W.',
                        style: TextStyle(
                          fontSize: 20,
                          fontWeight: FontWeight.w700,
                          color: c.ink,
                        ),
                      ),
                      const SizedBox(height: 3),
                      Text(
                        'Member since 2021',
                        style: TextStyle(fontSize: 13, color: c.muted),
                      ),
                      const SizedBox(height: 9),
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 9,
                          vertical: 5,
                        ),
                        decoration: BoxDecoration(
                          color: c.goldSoft,
                          borderRadius: BorderRadius.circular(Radii.pill),
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(Icons.star_rounded, size: 15, color: c.gold),
                            const SizedBox(width: 4),
                            Text(
                              '4.8 rider rating',
                              style: TextStyle(
                                fontSize: 12,
                                fontWeight: FontWeight.w600,
                                color: c.ink,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
                IconButton(
                  tooltip: 'Settings',
                  onPressed: onOpenSettings,
                  icon: Icon(Icons.more_horiz, color: c.muted),
                ),
              ],
            ),
          ),
          const SizedBox(height: 12),
          Glass(
            padding: const EdgeInsets.symmetric(vertical: 16, horizontal: 8),
            child: const Row(
              children: [
                ProfileStat(value: '131', label: 'Rides'),
                ProfileStat(value: '45', label: 'Places'),
                ProfileStat(value: '3,350', label: 'EGP / mo'),
              ],
            ),
          ),
          const SizedBox(height: 22),
          ProfileSectionHeading(
            title: 'Saved places',
            action: 'Add',
            onAction: () => _showNotAvailable(context, 'Adding a saved place'),
          ),
          const SizedBox(height: 10),
          Glass(
            padding: const EdgeInsets.all(12),
            child: Row(
              children: const [
                SavedPlaceTile(icon: Icons.home_outlined, label: 'Home'),
                SizedBox(width: 8),
                SavedPlaceTile(icon: Icons.park_outlined, label: 'Park'),
                SizedBox(width: 8),
                SavedPlaceTile(icon: Icons.beach_access_outlined, label: 'Beach'),
              ],
            ),
          ),
          const SizedBox(height: 22),
          Text(
            'Your activity',
            style: TextStyle(
              fontSize: 17,
              fontWeight: FontWeight.w700,
              color: c.ink,
            ),
          ),
          const SizedBox(height: 10),
          Glass(
            padding: const EdgeInsets.symmetric(horizontal: 14),
            child: Column(
              children: [
                ProfileActionLink(
                  icon: Icons.route_outlined,
                  title: 'Ride history',
                  onTap: () => _showNotAvailable(context, 'Ride history'),
                ),
                Divider(height: 1, color: c.line),
                ProfileActionLink(
                  icon: Icons.credit_card_outlined,
                  title: 'Payment methods',
                  onTap: () => _showNotAvailable(context, 'Payment methods'),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  static void _showNotAvailable(BuildContext context, String feature) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text('$feature will be available soon.')),
    );
  }
}
