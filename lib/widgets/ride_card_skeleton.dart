import 'package:flutter/material.dart';

import '../theme/app_theme.dart';
import 'glass.dart';

/// Placeholder shaped like a [RideCard] while rides load. Pulses gently
/// unless the platform asks to reduce motion.
class RideCardSkeleton extends StatefulWidget {
  const RideCardSkeleton({super.key});

  @override
  State<RideCardSkeleton> createState() => _RideCardSkeletonState();
}

class _RideCardSkeletonState extends State<RideCardSkeleton>
    with SingleTickerProviderStateMixin {
  late final _pulse = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 900),
  );

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (MediaQuery.disableAnimationsOf(context)) {
      _pulse
        ..stop()
        ..value = 0.5;
    } else if (!_pulse.isAnimating) {
      _pulse.repeat(reverse: true);
    }
  }

  @override
  void dispose() {
    _pulse.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return ExcludeSemantics(
      child: Glass(
        padding: const EdgeInsets.fromLTRB(16, 16, 16, 14),
        child: AnimatedBuilder(
          animation: _pulse,
          builder: (context, _) {
            final fill = c.ink.withValues(alpha: 0.06 + 0.06 * _pulse.value);
            Widget bar(double w, double h) => Container(
              width: w,
              height: h,
              decoration: BoxDecoration(
                color: fill,
                borderRadius: BorderRadius.circular(6),
              ),
            );
            return Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Row(
                  children: [
                    bar(72, 32),
                    const SizedBox(width: 12),
                    Expanded(child: Container(height: 1, color: c.line)),
                    const SizedBox(width: 12),
                    bar(72, 32),
                  ],
                ),
                const SizedBox(height: 12),
                Align(alignment: Alignment.centerLeft, child: bar(180, 13)),
                Padding(
                  padding: const EdgeInsets.symmetric(vertical: 14),
                  child: Container(height: 1, color: c.line),
                ),
                Row(
                  children: [
                    CircleAvatar(radius: 21, backgroundColor: fill),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          bar(120, 16),
                          const SizedBox(height: 6),
                          bar(160, 13),
                        ],
                      ),
                    ),
                    const SizedBox(width: 8),
                    bar(44, 30),
                  ],
                ),
              ],
            );
          },
        ),
      ),
    );
  }
}
