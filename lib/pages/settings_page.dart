import 'package:flutter/material.dart';

import '../services/fcm_service.dart';
import '../theme/app_theme.dart';
import '../widgets/app_header.dart';
import '../widgets/settings_page_widgets.dart';

/// Settings opened from the profile page.
class SettingsPage extends StatefulWidget {
  const SettingsPage({
    required this.onBack,
    required this.onSignOut,
    required this.themeMode,
    required this.onThemeModeChanged,
    super.key,
  });

  final VoidCallback onBack;
  final VoidCallback onSignOut;
  final ThemeMode themeMode;
  final ValueChanged<ThemeMode> onThemeModeChanged;

  @override
  State<SettingsPage> createState() => _SettingsPageState();
}

class _SettingsPageState extends State<SettingsPage> {
  late ThemeMode _themeMode;
  String _distance = 'km';
  bool _rideUpdates = true;
  bool _messages = true;
  bool _deals = false;
  bool _shareTrips = false;

  @override
  void initState() {
    super.initState();
    _themeMode = widget.themeMode;
    _loadNotificationPreferences();
  }

  Future<void> _loadNotificationPreferences() async {
    final prefs = await FcmService.instance.loadNotificationPreferences();
    if (!mounted) return;
    setState(() {
      _rideUpdates = prefs.rideUpdates;
      _messages = prefs.messages;
      _deals = prefs.deals;
    });
  }

  @override
  void didUpdateWidget(covariant SettingsPage oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.themeMode != widget.themeMode) {
      _themeMode = widget.themeMode;
    }
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    return Scaffold(
      backgroundColor: colors.bg,
      appBar: AppHeader(
        avatar: true,
        actionIcon: Icons.arrow_back,
        actionTooltip: 'Back to profile',
        onAvatar: widget.onBack,
      ),
      body: SafeArea(
        top: false,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 12, 20, 14),
              child: Text(
                'Settings',
                style: TextStyle(
                  fontSize: 28,
                  fontWeight: FontWeight.w700,
                  letterSpacing: -0.5,
                  color: colors.ink,
                ),
              ),
            ),
            Expanded(
              child: ListView(
                padding: const EdgeInsets.fromLTRB(16, 0, 16, 24),
                children: [
                  SettingsSection(title: 'PREFERENCES', children: [
                    SettingsPreferenceItem(
                      icon: Icons.palette_outlined,
                      title: 'Appearance',
                      subtitle: 'System, light or dark',
                      child: SettingsChoicePills(
                        values: const ['System', 'Light', 'Dark'],
                        selected: switch (_themeMode) {
                          ThemeMode.system => 'System',
                          ThemeMode.light => 'Light',
                          ThemeMode.dark => 'Dark',
                        },
                        onChanged: (value) {
                          final mode = switch (value) {
                            'Light' => ThemeMode.light,
                            'Dark' => ThemeMode.dark,
                            _ => ThemeMode.system,
                          };
                          setState(() => _themeMode = mode);
                          widget.onThemeModeChanged(mode);
                        },
                      ),
                    ),
                    SettingsPreferenceItem(
                      icon: Icons.straighten,
                      title: 'Distance',
                      subtitle: 'Choose your preferred unit',
                      child: SettingsChoicePills(
                        values: const ['km', 'mi'],
                        selected: _distance,
                        onChanged: (value) => setState(() => _distance = value),
                      ),
                    ),
                  ]),
                  const SizedBox(height: 14),
                  SettingsSection(title: 'NOTIFICATIONS', children: [
                    SettingsSwitchItem(
                      icon: Icons.directions_car_outlined,
                      title: 'Ride updates',
                      value: _rideUpdates,
                      onChanged: (value) {
                        setState(() => _rideUpdates = value);
                        FcmService.instance.updateNotificationPreference(
                          rideUpdates: value,
                        );
                      },
                    ),
                    SettingsSwitchItem(
                      icon: Icons.chat_bubble_outline,
                      title: 'Messages',
                      value: _messages,
                      onChanged: (value) {
                        setState(() => _messages = value);
                        FcmService.instance.updateNotificationPreference(
                          messages: value,
                        );
                      },
                    ),
                    SettingsSwitchItem(
                      icon: Icons.local_offer_outlined,
                      title: 'Deals',
                      value: _deals,
                      onChanged: (value) {
                        setState(() => _deals = value);
                        FcmService.instance.updateNotificationPreference(
                          deals: value,
                        );
                      },
                      last: true,
                    ),
                  ]),
                  const SizedBox(height: 14),
                  SettingsSection(title: 'SAFETY & PRIVACY', children: [
                    SettingsActionItem(
                      icon: Icons.shield_outlined,
                      title: 'Privacy',
                      onTap: () => _showComingSoon('Privacy settings'),
                    ),
                    SettingsActionItem(
                      icon: Icons.emergency_outlined,
                      title: 'Emergency contacts',
                      onTap: () => _showComingSoon('Emergency contacts'),
                    ),
                    SettingsSwitchItem(
                      icon: Icons.share_outlined,
                      title: 'Share trips automatically',
                      value: _shareTrips,
                      onChanged: (value) => setState(() => _shareTrips = value),
                      last: true,
                    ),
                  ]),
                  const SizedBox(height: 18),
                  SizedBox(
                    height: 54,
                    child: OutlinedButton.icon(
                      onPressed: widget.onSignOut,
                      icon: Icon(Icons.logout, color: colors.danger),
                      label: Text(
                        'Log out',
                        style: TextStyle(
                          fontFamily: 'WorkSans',
                          fontWeight: FontWeight.w800,
                          color: colors.danger,
                        ),
                      ),
                      style: OutlinedButton.styleFrom(
                        backgroundColor: colors.surface,
                        side: BorderSide(color: colors.line),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(14),
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  void _showComingSoon(String label) {
    ScaffoldMessenger.of(
      context,
    ).showSnackBar(SnackBar(content: Text('$label will be available soon.')));
  }
}
