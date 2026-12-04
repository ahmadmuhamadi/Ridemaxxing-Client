import 'package:flutter/material.dart';

import '../theme/app_theme.dart';
import 'glass.dart';
import 'initials_avatar.dart';

class SavedPlaceItem {
  const SavedPlaceItem({
    required this.icon,
    required this.label,
    required this.address,
  });

  final IconData icon;
  final String label;
  final String address;
}

class ProfileTopBar extends StatelessWidget {
  const ProfileTopBar({required this.onOpenSettings, super.key});

  final VoidCallback onOpenSettings;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return Glass(
      radius: 0,
      child: SafeArea(
        bottom: false,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 12, 8, 12),
          child: Row(
            children: [
              Expanded(
                child: Text(
                  'Profile',
                  style: TextStyle(
                    fontSize: 32,
                    fontWeight: FontWeight.w700,
                    letterSpacing: -0.64,
                    color: c.ink,
                  ),
                ),
              ),
              IconButton(
                tooltip: 'Settings',
                onPressed: onOpenSettings,
                icon: Icon(Icons.settings_outlined, color: c.ink, size: 24),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class ProfileSectionTitle extends StatelessWidget {
  const ProfileSectionTitle(this.text, {super.key});

  final String text;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return Padding(
      padding: const EdgeInsets.only(left: 4),
      child: Text(
        text,
        style: TextStyle(
          fontSize: 13,
          fontWeight: FontWeight.w600,
          color: c.muted,
        ),
      ),
    );
  }
}

class ProfileAccountCard extends StatelessWidget {
  const ProfileAccountCard({
    required this.name,
    required this.initials,
    required this.onEditName,
    super.key,
  });

  final String name;
  final String initials;
  final VoidCallback onEditName;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return Glass(
      padding: const EdgeInsets.all(16),
      child: Column(
        children: [
          Row(
            children: [
              InitialsAvatar(initials, size: 64),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      name,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontSize: 20,
                        fontWeight: FontWeight.w700,
                        color: c.ink,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Row(
                      children: [
                        Icon(Icons.star_rounded, size: 15, color: c.gold),
                        const SizedBox(width: 3),
                        Text(
                          '4.9',
                          style: TextStyle(
                            fontSize: 13,
                            fontWeight: FontWeight.w600,
                            color: c.gold,
                          ),
                        ),
                        const SizedBox(width: 5),
                        Text(
                          'rider rating',
                          style: TextStyle(fontSize: 13, color: c.muted),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              Material(
                color: c.primarySoft,
                borderRadius: BorderRadius.circular(12),
                child: InkWell(
                  onTap: onEditName,
                  borderRadius: BorderRadius.circular(12),
                  child: Padding(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 14,
                      vertical: 11,
                    ),
                    child: Text(
                      'Edit',
                      style: TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.w600,
                        color: c.primary,
                      ),
                    ),
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          Divider(height: 1, color: c.line),
          const SizedBox(height: 14),
          Row(
            children: [
              const ProfileStat(value: '42', label: 'Rides'),
              Container(width: 1, height: 44, color: c.line),
              const SizedBox(width: 12),
              const ProfileStat(value: '860', label: 'Miles shared'),
              Container(width: 1, height: 44, color: c.line),
              const SizedBox(width: 12),
              ProfileStat(
                value: '\$96',
                label: 'Saved on gas',
                valueColor: c.gold,
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class SwitchToDrivingCard extends StatelessWidget {
  const SwitchToDrivingCard({required this.onTap, super.key});

  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return Glass(
      borderColor: c.gold,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(Radii.card),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
          child: Row(
            children: [
              Container(
                width: 44,
                height: 44,
                decoration: BoxDecoration(
                  color: c.goldSoft,
                  borderRadius: BorderRadius.circular(14),
                ),
                child: Icon(
                  Icons.directions_car_outlined,
                  size: 22,
                  color: c.gold,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Switch to driving',
                      style: TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w600,
                        color: c.ink,
                      ),
                    ),
                    const SizedBox(height: 3),
                    Text(
                      'Offer your empty seats and cover your gas',
                      style: TextStyle(fontSize: 13, color: c.muted),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              Icon(Icons.chevron_right, size: 20, color: c.ink),
            ],
          ),
        ),
      ),
    );
  }
}

class UpcomingRideCard extends StatelessWidget {
  const UpcomingRideCard({required this.onTap, super.key});

  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return Glass(
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(Radii.card),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
          child: Row(
            children: [
              Column(
                crossAxisAlignment: CrossAxisAlignment.center,
                children: [
                  Text('7:45', style: numStyle(26, c.ink)),
                  Text(
                    'Tomorrow',
                    style: TextStyle(fontSize: 13, color: c.muted),
                  ),
                ],
              ),
              const SizedBox(width: 16),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Maple Ave to City Hall',
                      style: TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w600,
                        color: c.ink,
                      ),
                    ),
                    const SizedBox(height: 3),
                    Text(
                      'With Sara K., 1 seat booked',
                      style: TextStyle(fontSize: 13, color: c.muted),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              Icon(Icons.chevron_right, size: 20, color: c.ink),
            ],
          ),
        ),
      ),
    );
  }
}

class SavedPlacesCard extends StatelessWidget {
  const SavedPlacesCard({
    required this.places,
    required this.onPlaceTap,
    required this.onAddPlace,
    super.key,
  });

  final List<SavedPlaceItem> places;
  final ValueChanged<SavedPlaceItem> onPlaceTap;
  final VoidCallback onAddPlace;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return Glass(
      radius: 20,
      child: Column(
        children: [
          for (final place in places) ...[
            SavedPlaceRow(
              icon: place.icon,
              title: place.label,
              subtitle: place.address,
              onTap: () => onPlaceTap(place),
            ),
            Divider(height: 1, color: c.line),
          ],
          AddPlaceRow(onTap: onAddPlace),
        ],
      ),
    );
  }
}

class ProfileActivityCard extends StatelessWidget {
  const ProfileActivityCard({
    required this.onOpenRideHistory,
    required this.onOpenPaymentMethods,
    required this.onOpenHelp,
    super.key,
  });

  final VoidCallback onOpenRideHistory;
  final VoidCallback onOpenPaymentMethods;
  final VoidCallback onOpenHelp;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return Glass(
      radius: 20,
      child: Column(
        children: [
          ProfileMenuRow(
            title: 'Ride history',
            onTap: onOpenRideHistory,
          ),
          Divider(height: 1, color: c.line),
          ProfileMenuRow(
            title: 'Payment methods',
            trailingText: 'Visa ending 4242',
            onTap: onOpenPaymentMethods,
          ),
          Divider(height: 1, color: c.line),
          ProfileMenuRow(
            title: 'Help',
            onTap: onOpenHelp,
          ),
        ],
      ),
    );
  }
}

class EditProfileNameDialog extends StatefulWidget {
  const EditProfileNameDialog({required this.initialName, super.key});

  final String initialName;

  @override
  State<EditProfileNameDialog> createState() => _EditProfileNameDialogState();
}

class _EditProfileNameDialogState extends State<EditProfileNameDialog> {
  late final TextEditingController _controller = TextEditingController(
    text: widget.initialName,
  );

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: const Text('Edit profile'),
      content: TextField(
        controller: _controller,
        autofocus: true,
        textCapitalization: TextCapitalization.words,
        decoration: const InputDecoration(
          labelText: 'Display name',
          hintText: 'Enter your name',
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: const Text('Cancel'),
        ),
        FilledButton(
          onPressed: () => Navigator.pop(context, _controller.text.trim()),
          child: const Text('Save'),
        ),
      ],
    );
  }
}

class AddPlaceSheet extends StatefulWidget {
  const AddPlaceSheet({super.key});

  @override
  State<AddPlaceSheet> createState() => _AddPlaceSheetState();
}

class _AddPlaceSheetState extends State<AddPlaceSheet> {
  final TextEditingController _labelController = TextEditingController();
  final TextEditingController _addressController = TextEditingController();

  @override
  void dispose() {
    _labelController.dispose();
    _addressController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final bottom = MediaQuery.viewInsetsOf(context).bottom;
    return Padding(
      padding: EdgeInsets.fromLTRB(20, 20, 20, bottom + 24),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            'Add a place',
            style: TextStyle(
              fontSize: 20,
              fontWeight: FontWeight.w700,
              color: context.colors.ink,
            ),
          ),
          const SizedBox(height: 14),
          TextField(
            controller: _labelController,
            autofocus: true,
            textCapitalization: TextCapitalization.words,
            decoration: const InputDecoration(
              labelText: 'Label',
              hintText: 'e.g. Gym, Campus, Airport',
            ),
          ),
          const SizedBox(height: 12),
          TextField(
            controller: _addressController,
            textCapitalization: TextCapitalization.sentences,
            decoration: const InputDecoration(
              labelText: 'Address',
              hintText: 'e.g. 120 Oak St',
            ),
          ),
          const SizedBox(height: 18),
          FilledButton(
            onPressed: () {
              final label = _labelController.text.trim();
              final address = _addressController.text.trim();
              if (label.isEmpty || address.isEmpty) return;
              Navigator.pop(
                context,
                SavedPlaceItem(
                  icon: Icons.place_outlined,
                  label: label,
                  address: address,
                ),
              );
            },
            child: const Text('Save place'),
          ),
        ],
      ),
    );
  }
}

class ProfileStat extends StatelessWidget {
  const ProfileStat({
    required this.value,
    required this.label,
    this.valueColor,
    super.key,
  });

  final String value;
  final String label;
  final Color? valueColor;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return Expanded(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(value, style: numStyle(28, valueColor ?? c.ink)),
          const SizedBox(height: 2),
          Text(label, style: TextStyle(fontSize: 13, color: c.muted)),
        ],
      ),
    );
  }
}

class SavedPlaceRow extends StatelessWidget {
  const SavedPlaceRow({
    required this.icon,
    required this.title,
    required this.subtitle,
    this.onTap,
    super.key,
  });

  final IconData icon;
  final String title;
  final String subtitle;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return InkWell(
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
        child: Row(
          children: [
            Icon(icon, size: 20, color: c.gold),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.w600,
                      color: c.ink,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    subtitle,
                    style: TextStyle(fontSize: 13, color: c.muted),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class AddPlaceRow extends StatelessWidget {
  const AddPlaceRow({required this.onTap, super.key});

  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return InkWell(
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 15),
        child: Row(
          children: [
            Icon(Icons.add, size: 20, color: c.primary),
            const SizedBox(width: 12),
            Text(
              'Add a place',
              style: TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.w600,
                color: c.primary,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class ProfileMenuRow extends StatelessWidget {
  const ProfileMenuRow({
    required this.title,
    required this.onTap,
    this.trailingText,
    super.key,
  });

  final String title;
  final VoidCallback onTap;
  final String? trailingText;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return InkWell(
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
        child: Row(
          children: [
            Expanded(
              child: Text(
                title,
                style: TextStyle(fontSize: 16, color: c.ink),
              ),
            ),
            if (trailingText != null)
              Text(
                trailingText!,
                style: TextStyle(fontSize: 13, color: c.muted),
              )
            else
              Icon(Icons.chevron_right, size: 20, color: c.muted),
          ],
        ),
      ),
    );
  }
}
