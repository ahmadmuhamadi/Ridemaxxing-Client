import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:ridemaxxing_client/models/ride.dart';
import 'package:ridemaxxing_client/pages/results_page.dart';
import 'package:ridemaxxing_client/widgets/ride_card_skeleton.dart';
import 'package:ridemaxxing_client/theme/app_theme.dart';

void main() {
  setUpAll(() => GoogleFonts.config.allowRuntimeFetching = false);

  Future<List<Ride>> fakeSearch({
    required String from,
    required String to,
    required TimeOfDay time,
    required int seats,
  }) async => _rides;

  Future<void> pump(WidgetTester tester) async {
    tester.view.physicalSize = const Size(1170, 2532);
    tester.view.devicePixelRatio = 3;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      MaterialApp(
        theme: appTheme(Brightness.light),
        home: ResultsPage(
          from: 'Maple Ave',
          to: 'Downtown',
          time: const TimeOfDay(hour: 8, minute: 0),
          seats: 1,
          search: fakeSearch,
        ),
      ),
    );
    await tester.pumpAndSettle();
  }

  Future<void> tapChip(WidgetTester tester, String label) async {
    await tester.ensureVisible(find.text(label));
    await tester.pumpAndSettle();
    await tester.tap(find.text(label));
    await tester.pumpAndSettle();
  }

  testWidgets('shows skeleton cards while loading', (tester) async {
    final pending = Completer<List<Ride>>();
    await tester.pumpWidget(
      MaterialApp(
        theme: appTheme(Brightness.light),
        home: ResultsPage(
          from: 'Maple Ave',
          to: 'Downtown',
          time: const TimeOfDay(hour: 8, minute: 0),
          seats: 1,
          search:
              ({required from, required to, required time, required seats}) =>
                  pending.future,
        ),
      ),
    );
    await tester.pump();
    expect(find.byType(RideCardSkeleton), findsWidgets);

    pending.complete(_rides);
    await tester.pumpAndSettle();
    expect(find.byType(RideCardSkeleton), findsNothing);
    expect(find.text('5 rides heading your way'), findsOneWidget);
  });

  testWidgets('shows retry when the search fails', (tester) async {
    await tester.pumpWidget(
      MaterialApp(
        theme: appTheme(Brightness.light),
        home: ResultsPage(
          from: 'Maple Ave',
          to: 'Downtown',
          time: const TimeOfDay(hour: 8, minute: 0),
          seats: 1,
          search:
              ({required from, required to, required time, required seats}) =>
                  Future.error(Exception('offline')),
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text("Couldn't load rides"), findsOneWidget);
  });

  testWidgets('shows header and ride count', (tester) async {
    await pump(tester);
    expect(find.text('Maple Ave to Downtown'), findsOneWidget);
    expect(find.text('5 rides heading your way'), findsOneWidget);
  });

  testWidgets('filters combine, empty state clears them', (tester) async {
    await pump(tester);
    await tapChip(tester, 'Pets OK');
    expect(find.text('2 rides heading your way'), findsOneWidget);

    await tapChip(tester, 'Women drivers');
    expect(find.text('No rides match'), findsOneWidget);

    await tester.tap(find.text('Clear filters'));
    await tester.pumpAndSettle();
    expect(find.text('5 rides heading your way'), findsOneWidget);
  });

  testWidgets('cheapest sort puts the lowest price first', (tester) async {
    await pump(tester);
    await tapChip(tester, 'Cheapest');
    final first = tester.getTopLeft(find.text('\$4')).dy;
    final other = tester.getTopLeft(find.text('\$6')).dy;
    expect(first, lessThan(other));
  });

  testWidgets('tapping a card opens ride details', (tester) async {
    await pump(tester);
    await tester.tap(find.text('Maple Ave and 5th to City Hall'));
    await tester.pumpAndSettle();
    expect(find.text('Ride details'), findsOneWidget);
  });
}

const _rides = [
  Ride(
    id: 'r1',
    departure: TimeOfDay(hour: 7, minute: 45),
    arrival: TimeOfDay(hour: 8, minute: 20),
    pickup: 'Maple Ave and 5th',
    dropoff: 'City Hall',
    driverName: 'Sara K.',
    rating: 4.9,
    car: 'Toyota Corolla',
    seatsLeft: 2,
    price: 6,
    instantBook: true,
    womanDriver: true,
  ),
  Ride(
    id: 'r2',
    departure: TimeOfDay(hour: 7, minute: 55),
    arrival: TimeOfDay(hour: 8, minute: 35),
    pickup: 'Oak St station',
    dropoff: 'Market Square',
    driverName: 'Omar M.',
    rating: 4.7,
    car: 'Hyundai Elantra',
    seatsLeft: 1,
    price: 5,
    instantBook: true,
    petsOk: true,
  ),
  Ride(
    id: 'r3',
    departure: TimeOfDay(hour: 8, minute: 0),
    arrival: TimeOfDay(hour: 8, minute: 40),
    pickup: 'Maple Ave library',
    dropoff: 'City Hall',
    driverName: 'Jesse B.',
    rating: 4.8,
    car: 'Ford Ranger',
    seatsLeft: 3,
    price: 5,
    petsOk: true,
  ),
  Ride(
    id: 'r4',
    departure: TimeOfDay(hour: 8, minute: 15),
    arrival: TimeOfDay(hour: 8, minute: 45),
    pickup: 'Your door',
    dropoff: 'Downtown office',
    driverName: 'Lina R.',
    rating: 5.0,
    car: 'Honda Civic',
    seatsLeft: 1,
    price: 9,
    instantBook: true,
    womanDriver: true,
  ),
  Ride(
    id: 'r5',
    departure: TimeOfDay(hour: 8, minute: 30),
    arrival: TimeOfDay(hour: 9, minute: 5),
    pickup: 'Pine St and 2nd',
    dropoff: 'Central Station',
    driverName: 'Marco D.',
    rating: 4.6,
    car: 'Kia Niro',
    seatsLeft: 2,
    price: 4,
  ),
];
