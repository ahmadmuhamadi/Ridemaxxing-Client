import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';

import '../theme/app_theme.dart';
import '../widgets/app_header.dart';
import '../widgets/map_background.dart';
import '../widgets/profile_page_widgets.dart';
import 'ride_history_page.dart';

class ProfilePage extends StatefulWidget {
  const ProfilePage({
    required this.onOpenSettings,
    this.onOpenRideHistory,
    this.onSwitchToDriving,
    super.key,
  });

  final VoidCallback onOpenSettings;
  final VoidCallback? onOpenRideHistory;
  final VoidCallback? onSwitchToDriving;

  @override
  State<ProfilePage> createState() => _ProfilePageState();
}

class _ProfilePageState extends State<ProfilePage> {
  String _name = 'Ahmed M.';
  final List<SavedPlaceItem> _savedPlaces = [
    const SavedPlaceItem(
      icon: Icons.home_outlined,
      label: 'Home',
      address: 'Maple Ave',
    ),
    const SavedPlaceItem(
      icon: Icons.work_outline,
      label: 'Office',
      address: 'Downtown, near City Hall',
    ),
  ];

  @override
  void initState() {
    super.initState();
    _loadCurrentUserName();
  }

  void _loadCurrentUserName() {
    try {
      final user = FirebaseAuth.instance.currentUser;
      final displayName = user?.displayName?.trim();
      if (displayName != null && displayName.isNotEmpty) {
        _name = displayName;
      }
    } catch (_) {
      // Firebase may not be initialized in isolated widget tests.
    }
  }

  String get _initials {
    final parts = _name.trim().split(RegExp(r'\s+'));
    if (parts.isEmpty || parts.first.isEmpty) return 'U';
    if (parts.length == 1) return parts.first[0].toUpperCase();
    return '${parts.first[0]}${parts.last[0]}'.toUpperCase();
  }

  void _openRideHistory() {
    if (widget.onOpenRideHistory != null) {
      widget.onOpenRideHistory!();
      return;
    }
    Navigator.push(
      context,
      MaterialPageRoute(builder: (_) => const RideHistoryPage()),
    );
  }

  Future<void> _openEditNameDialog() async {
    final updated = await showDialog<String>(
      context: context,
      builder: (_) => EditProfileNameDialog(initialName: _name),
    );

    if (updated == null || updated.isEmpty) return;
    setState(() => _name = updated);
    try {
      await FirebaseAuth.instance.currentUser?.updateDisplayName(updated);
    } catch (_) {
      // Ignore if offline or running without Firebase.
    }
  }

  Future<void> _openAddPlaceSheet() async {
    final created = await showModalBottomSheet<SavedPlaceItem>(
      context: context,
      isScrollControlled: true,
      builder: (_) => const AddPlaceSheet(),
    );

    if (created != null && mounted) {
      setState(() => _savedPlaces.add(created));
    }
  }

  void _showNotAvailable(String feature) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text('$feature will be available soon.')),
    );
  }

  @override
  Widget build(BuildContext context) {
    final c = context.colors;

    return Stack(
      children: [
        const MapBackground(),
        Scaffold(
          backgroundColor: Colors.transparent,
          appBar: AppHeader(
            avatar: true,
            initials: _initials,
            actionIcon: Icons.settings_outlined,
            onAvatar: widget.onOpenSettings,
          ),
          body: ListView(
            padding: EdgeInsets.fromLTRB(
              16,
              10,
              16,
              MediaQuery.paddingOf(context).bottom + 112,
            ),
            children: [
              Text(
                'Profile',
                style: TextStyle(
                  fontSize: 28,
                  fontWeight: FontWeight.w700,
                  letterSpacing: -0.5,
                  color: c.ink,
                ),
              ),
              const SizedBox(height: 14),
              ProfileAccountCard(
                name: _name,
                initials: _initials,
                onEditName: _openEditNameDialog,
              ),
              const SizedBox(height: 14),
              SwitchToDrivingCard(
                onTap: widget.onSwitchToDriving ??
                    () => _showNotAvailable('Driver Today'),
              ),
              const SizedBox(height: 20),
              const ProfileSectionTitle('Upcoming'),
              const SizedBox(height: 8),
              UpcomingRideCard(onTap: _openRideHistory),
              const SizedBox(height: 20),
              const ProfileSectionTitle('Saved places'),
              const SizedBox(height: 8),
              SavedPlacesCard(
                places: _savedPlaces,
                onPlaceTap: (place) => _showNotAvailable(place.label),
                onAddPlace: _openAddPlaceSheet,
              ),
              const SizedBox(height: 14),
              ProfileActivityCard(
                onOpenRideHistory: _openRideHistory,
                onOpenPaymentMethods: () =>
                    _showNotAvailable('Payment methods'),
                onOpenHelp: () => _showNotAvailable('Help center'),
              ),
            ],
          ),
        ),
      ],
    );
  }
}
