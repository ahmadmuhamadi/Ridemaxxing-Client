import 'package:flutter/material.dart';

import '../theme/app_theme.dart';

class SettingsSection extends StatelessWidget {
  const SettingsSection({
    required this.title,
    required this.children,
    super.key,
  });

  final String title;
  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.only(left: 4, bottom: 7),
          child: Text(
            title,
            style: TextStyle(
              fontFamily: 'WorkSans',
              fontSize: 12,
              fontWeight: FontWeight.w900,
              letterSpacing: 1.1,
              color: c.muted,
            ),
          ),
        ),
        Container(
          decoration: BoxDecoration(
            color: c.surface,
            borderRadius: BorderRadius.circular(14),
            border: Border.all(color: c.line, width: 1.3),
          ),
          clipBehavior: Clip.antiAlias,
          child: Column(children: children),
        ),
      ],
    );
  }
}

class SettingsPreferenceItem extends StatelessWidget {
  const SettingsPreferenceItem({
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.child,
    super.key,
  });

  final IconData icon;
  final String title;
  final String subtitle;
  final Widget child;

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.fromLTRB(14, 14, 14, 12),
    decoration: BoxDecoration(
      border: Border(bottom: BorderSide(color: context.colors.line)),
    ),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            _SettingsIcon(icon: icon),
            const SizedBox(width: 12),
            Expanded(child: _TitleSubtitle(title: title, subtitle: subtitle)),
          ],
        ),
        Padding(
          padding: const EdgeInsets.only(left: 38, top: 12),
          child: child,
        ),
      ],
    ),
  );
}

class SettingsSwitchItem extends StatelessWidget {
  const SettingsSwitchItem({
    required this.icon,
    required this.title,
    required this.value,
    required this.onChanged,
    this.last = false,
    super.key,
  });

  final IconData icon;
  final String title;
  final bool value;
  final ValueChanged<bool> onChanged;
  final bool last;

  @override
  Widget build(BuildContext context) => Container(
    constraints: const BoxConstraints(minHeight: 58),
    padding: const EdgeInsets.symmetric(horizontal: 14),
    decoration: BoxDecoration(
      border: last ? null : Border(bottom: BorderSide(color: context.colors.line)),
    ),
    child: Row(
      children: [
        _SettingsIcon(icon: icon),
        const SizedBox(width: 12),
        Expanded(child: Text(title, style: _titleStyle(context))),
        Switch.adaptive(
          value: value,
          onChanged: onChanged,
          activeThumbColor: context.colors.primary,
        ),
      ],
    ),
  );
}

class SettingsActionItem extends StatelessWidget {
  const SettingsActionItem({
    required this.icon,
    required this.title,
    required this.onTap,
    super.key,
  });

  final IconData icon;
  final String title;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => Material(
    color: Colors.transparent,
    child: InkWell(
      onTap: onTap,
      child: Container(
        constraints: const BoxConstraints(minHeight: 58),
        padding: const EdgeInsets.symmetric(horizontal: 14),
        decoration: BoxDecoration(
          border: Border(bottom: BorderSide(color: context.colors.line)),
        ),
        child: Row(
          children: [
            _SettingsIcon(icon: icon),
            const SizedBox(width: 12),
            Expanded(child: Text(title, style: _titleStyle(context))),
            Icon(Icons.chevron_right, color: context.colors.muted),
          ],
        ),
      ),
    ),
  );
}

class SettingsChoicePills extends StatelessWidget {
  const SettingsChoicePills({
    required this.values,
    required this.selected,
    required this.onChanged,
    super.key,
  });

  final List<String> values;
  final String selected;
  final ValueChanged<String> onChanged;

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.all(3),
    decoration: BoxDecoration(
      color: context.colors.bg,
      borderRadius: BorderRadius.circular(10),
    ),
    child: Row(
      children: values.map((value) {
        final active = value == selected;
        return Expanded(
          child: GestureDetector(
            onTap: () => onChanged(value),
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 150),
              padding: const EdgeInsets.symmetric(vertical: 8),
              decoration: BoxDecoration(
                color: active ? context.colors.primary : Colors.transparent,
                borderRadius: BorderRadius.circular(8),
              ),
              child: Text(
                value,
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontFamily: 'WorkSans',
                  fontSize: 13,
                  fontWeight: FontWeight.w800,
                  color: active ? context.colors.onPrimary : context.colors.ink,
                ),
              ),
            ),
          ),
        );
      }).toList(),
    ),
  );
}

class _SettingsIcon extends StatelessWidget {
  const _SettingsIcon({required this.icon});
  final IconData icon;

  @override
  Widget build(BuildContext context) => Container(
    width: 34,
    height: 34,
    decoration: BoxDecoration(
      color: context.colors.bg,
      borderRadius: BorderRadius.circular(10),
    ),
    child: Icon(icon, size: 20, color: context.colors.ink),
  );
}

class _TitleSubtitle extends StatelessWidget {
  const _TitleSubtitle({required this.title, required this.subtitle});
  final String title;
  final String subtitle;

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      Text(title, style: _titleStyle(context)),
      const SizedBox(height: 2),
      Text(
        subtitle,
        style: TextStyle(
          fontFamily: 'WorkSans',
          fontSize: 12,
          color: context.colors.muted,
        ),
      ),
    ],
  );
}

TextStyle _titleStyle(BuildContext context) => TextStyle(
  fontFamily: 'WorkSans',
  fontSize: 14,
  fontWeight: FontWeight.w800,
  color: context.colors.ink,
);
