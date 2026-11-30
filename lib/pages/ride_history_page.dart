import 'package:flutter/material.dart';

import '../data/ride_history_api.dart';
import '../models/ride_history.dart';
import '../theme/app_theme.dart';
import '../widgets/app_header.dart';
import '../widgets/glass.dart';
import '../widgets/ride_history_card.dart';

enum RideHistoryView { trips, drives }

typedef RideHistoryLoader = Future<RideHistoryData> Function();

class RideHistoryPage extends StatefulWidget {
  const RideHistoryPage({this.loadHistory = fetchRideHistory, super.key});

  final RideHistoryLoader loadHistory;

  @override
  State<RideHistoryPage> createState() => _RideHistoryPageState();
}

class _RideHistoryPageState extends State<RideHistoryPage> {
  RideHistoryView _view = RideHistoryView.trips;
  List<PassengerRide> _trips = const [];
  List<DriverRide> _drives = const [];
  bool _loading = true;
  bool _loadFailed = false;

  @override
  void initState() {
    super.initState();
    _loadHistory();
  }

  Future<void> _loadHistory({bool showLoading = true}) async {
    if (showLoading && mounted) {
      setState(() {
        _loading = true;
        _loadFailed = false;
      });
    }
    try {
      final history = await widget.loadHistory();
      if (!mounted) return;
      setState(() {
        _trips = [...history.passengerRides]
          ..sort((a, b) => b.departureAt.compareTo(a.departureAt));
        _drives = [...history.driverRides]
          ..sort((a, b) => b.departureAt.compareTo(a.departureAt));
        _loading = false;
        _loadFailed = false;
      });
    } catch (error) {
      debugPrint('[RideMaxxing] Loading ride history failed: $error');
      if (!mounted) return;
      setState(() {
        _loading = false;
        _loadFailed = true;
      });
    }
  }

  Future<void> _refresh() => _loadHistory(showLoading: false);

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final items = _view == RideHistoryView.trips
        ? _trips.cast<RideHistoryItem>()
        : _drives.cast<RideHistoryItem>();
    return Scaffold(
      appBar: const AppHeader(avatar: true),
      body: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 14),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Ride history',
                  style: TextStyle(
                    fontSize: 26,
                    fontWeight: FontWeight.w700,
                    letterSpacing: -.5,
                    color: c.ink,
                  ),
                ),
                const SizedBox(height: 14),
                _HistorySegmentedControl(
                  value: _view,
                  onChanged: (value) => setState(() => _view = value),
                ),
              ],
            ),
          ),
          Expanded(
            child: AnimatedSwitcher(
              duration: const Duration(milliseconds: 220),
              switchInCurve: Curves.easeOut,
              switchOutCurve: Curves.easeIn,
              child: _loading
                  ? const _HistoryLoading()
                  : items.isEmpty
                  ? _EmptyHistory(
                      view: _view,
                      onRefresh: _refresh,
                      failed: _loadFailed,
                    )
                  : RefreshIndicator(
                      key: ValueKey(_view),
                      color: c.primary,
                      onRefresh: _refresh,
                      child: ListView.separated(
                        physics: const AlwaysScrollableScrollPhysics(),
                        padding: EdgeInsets.fromLTRB(
                          16,
                          2,
                          16,
                          MediaQuery.paddingOf(context).bottom + 112,
                        ),
                        itemCount: items.length,
                        separatorBuilder: (_, _) => const SizedBox(height: 12),
                        itemBuilder: (_, index) => RideHistoryCard(
                          key: ValueKey(items[index].id),
                          ride: items[index],
                        ),
                      ),
                    ),
            ),
          ),
        ],
      ),
    );
  }
}

class _HistoryLoading extends StatelessWidget {
  const _HistoryLoading();

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return Center(
      key: const ValueKey('history-loading'),
      child: SizedBox.square(
        dimension: 24,
        child: CircularProgressIndicator(strokeWidth: 2.5, color: c.primary),
      ),
    );
  }
}

class _HistorySegmentedControl extends StatelessWidget {
  const _HistorySegmentedControl({
    required this.value,
    required this.onChanged,
  });

  final RideHistoryView value;
  final ValueChanged<RideHistoryView> onChanged;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return Glass(
      radius: 16,
      padding: const EdgeInsets.all(4),
      child: SizedBox(
        height: 44,
        child: Stack(
          children: [
            AnimatedAlign(
              duration: const Duration(milliseconds: 240),
              curve: Curves.easeInOutCubic,
              alignment: value == RideHistoryView.trips
                  ? Alignment.centerLeft
                  : Alignment.centerRight,
              child: FractionallySizedBox(
                widthFactor: .5,
                heightFactor: 1,
                child: Container(
                  decoration: BoxDecoration(
                    color: c.primarySoft,
                    borderRadius: BorderRadius.circular(12),
                  ),
                ),
              ),
            ),
            Row(
              children: [
                _Segment(
                  label: 'My Trips',
                  selected: value == RideHistoryView.trips,
                  onTap: () => onChanged(RideHistoryView.trips),
                ),
                _Segment(
                  label: 'My Drives',
                  selected: value == RideHistoryView.drives,
                  onTap: () => onChanged(RideHistoryView.drives),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _Segment extends StatelessWidget {
  const _Segment({
    required this.label,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return Expanded(
      child: Semantics(
        button: true,
        selected: selected,
        child: GestureDetector(
          onTap: onTap,
          behavior: HitTestBehavior.opaque,
          child: Center(
            child: AnimatedDefaultTextStyle(
              duration: const Duration(milliseconds: 180),
              style: TextStyle(
                fontSize: 14,
                fontWeight: FontWeight.w700,
                color: selected ? c.primary : c.muted,
              ),
              child: Text(label),
            ),
          ),
        ),
      ),
    );
  }
}

class _EmptyHistory extends StatelessWidget {
  const _EmptyHistory({
    required this.view,
    required this.onRefresh,
    required this.failed,
  });

  final RideHistoryView view;
  final Future<void> Function() onRefresh;
  final bool failed;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final trips = view == RideHistoryView.trips;
    return RefreshIndicator(
      key: ValueKey(view),
      color: c.primary,
      onRefresh: onRefresh,
      child: ListView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.fromLTRB(16, 36, 16, 120),
        children: [
          Glass(
            padding: const EdgeInsets.all(28),
            child: Column(
              children: [
                Icon(
                  failed
                      ? Icons.cloud_off_outlined
                      : trips
                      ? Icons.luggage_outlined
                      : Icons.route_outlined,
                  size: 40,
                  color: c.muted,
                ),
                const SizedBox(height: 12),
                Text(
                  failed
                      ? 'Ride history unavailable'
                      : trips
                      ? 'No trips taken yet'
                      : 'No rides offered yet',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.w700,
                    color: c.ink,
                  ),
                ),
                const SizedBox(height: 6),
                Text(
                  failed
                      ? 'Pull down to try loading it again.'
                      : trips
                      ? 'Your passenger trips will appear here.'
                      : 'The rides you host will appear here.',
                  textAlign: TextAlign.center,
                  style: TextStyle(fontSize: 14, color: c.muted),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
