import 'package:flutter/material.dart';

import '../theme/app_theme.dart';

class RideAppBar extends StatelessWidget implements PreferredSizeWidget {
  const RideAppBar({
    this.showBackArrow = false,
    this.showAction = true,
    this.actionIcon,
    this.actionTooltip,
    this.onAction,
    super.key,
  });

  final bool showBackArrow;
  final bool showAction;

  /// When set, the action is a tappable icon button (e.g. settings gear or
  /// back arrow) instead of the avatar / static arrow.
  final IconData? actionIcon;
  final String? actionTooltip;
  final VoidCallback? onAction;

  @override
  Size get preferredSize => const Size.fromHeight(76);

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    return AppBar(
      toolbarHeight: preferredSize.height,
      backgroundColor: colors.bg,
      elevation: 0,
      scrolledUnderElevation: 0,
      leadingWidth: 62,
      leading: Padding(
        padding: const EdgeInsets.all(8),
        child: Image.asset('assets/images/Route66.png', fit: BoxFit.contain),
      ),
      title: Text(
        'Ride\nmaxxing',
        style: TextStyle(
          fontFamily: 'Rye',
          fontSize: 19,
          height: 1.05,
          color: colors.ink,
        ),
      ),
      actions: showAction
          ? [
              Padding(
                padding: const EdgeInsets.fromLTRB(4, 0, 16, 0),
                child: actionIcon != null
                    ? IconButton(
                        tooltip: actionTooltip,
                        onPressed: onAction,
                        icon: Icon(
                          actionIcon,
                          size: 28,
                          color: colors.ink,
                        ),
                      )
                    : showBackArrow
                    ? Icon(
                        Icons.arrow_back,
                        size: 28,
                        color: colors.ink,
                      )
                    : Container(
                        width: 44,
                        height: 44,
                        decoration: BoxDecoration(
                          color: colors.primary,
                          shape: BoxShape.circle,
                          border: Border.fromBorderSide(
                            BorderSide(color: colors.gold, width: 3),
                          ),
                        ),
                        alignment: Alignment.center,
                        child: Text(
                          'WW',
                          style: TextStyle(
                            fontFamily: 'Rye',
                            fontSize: 14,
                            color: colors.ink,
                          ),
                        ),
                      ),
              ),
            ]
          : null,
    );
  }
}
