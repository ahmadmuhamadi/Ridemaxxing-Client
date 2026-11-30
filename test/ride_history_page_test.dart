import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:ridemaxxing_client/data/ride_history_api.dart';
import 'package:ridemaxxing_client/main.dart';
import 'package:ridemaxxing_client/models/ride_history.dart';
import 'package:ridemaxxing_client/pages/ride_history_page.dart';
import 'package:ridemaxxing_client/theme/app_theme.dart';

void main() {
  setUpAll(() => GoogleFonts.config.allowRuntimeFetching = false);

  Future<void> pumpHistory(WidgetTester tester) async {
    tester.view.physicalSize = const Size(1170, 2532);
    tester.view.devicePixelRatio = 3;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      MaterialApp(
        theme: appTheme(Brightness.light),
        home: RideHistoryPage(loadHistory: () async => _historyFixture),
      ),
    );
    await tester.pumpAndSettle();
  }

  testWidgets('shows passenger trips newest first and expands details', (
    tester,
  ) async {
    await pumpHistory(tester);

    expect(find.text('My Trips'), findsOneWidget);
    expect(find.text('Maadi'), findsOneWidget);
    expect(find.text('Vehicle details'), findsNothing);

    final newest = tester.getTopLeft(find.text('Maadi')).dy;
    final older = tester.getTopLeft(find.text('New Cairo')).dy;
    expect(newest, lessThan(older));

    await tester.tap(find.text('Omar Hassan'));
    await tester.pumpAndSettle();

    expect(find.text('Vehicle details'), findsOneWidget);
    expect(find.text('ABC 4821'), findsOneWidget);
    expect(find.text('Visa •••• 2048'), findsOneWidget);
    expect(find.text('RM-28491'), findsOneWidget);
  });

  testWidgets('switches in place to driver rides and expands passengers', (
    tester,
  ) async {
    await pumpHistory(tester);

    await tester.tap(find.text('My Drives'));
    await tester.pumpAndSettle();

    expect(find.text('6th of October'), findsOneWidget);
    expect(find.text('3/4 Passengers'), findsNWidgets(2));
    expect(find.text('Passengers'), findsNothing);

    await tester.tap(find.text('6th of October'));
    await tester.pumpAndSettle();

    expect(find.text('Passengers'), findsOneWidget);
    expect(find.text('Salma Tarek'), findsOneWidget);
    expect(find.text('Youssef Ali'), findsOneWidget);
    expect(find.text('EGP 160'), findsOneWidget);
    expect(find.text('24.6 km'), findsOneWidget);
  });

  testWidgets('opens history from the Rides bottom navigation item', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(1170, 2532);
    tester.view.devicePixelRatio = 3;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(const MyApp());
    await tester.pumpAndSettle();

    await tester.tap(find.text('Rides'));
    await tester.pumpAndSettle();

    expect(find.text('Ride history'), findsOneWidget);
    expect(find.text('My Trips'), findsOneWidget);
    expect(find.text('No trips taken yet'), findsOneWidget);
  });

  testWidgets('handles a server failure inside the screen', (tester) async {
    tester.view.physicalSize = const Size(1170, 2532);
    tester.view.devicePixelRatio = 3;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      MaterialApp(
        theme: appTheme(Brightness.light),
        home: RideHistoryPage(
          loadHistory: () => Future.error(Exception('Server unavailable')),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Ride history'), findsOneWidget);
    expect(find.text('Ride history unavailable'), findsOneWidget);
    expect(find.text('Pull down to try loading it again.'), findsOneWidget);
  });

  testWidgets('waits for the server before showing an empty state', (
    tester,
  ) async {
    final response = Completer<RideHistoryData>();
    await tester.pumpWidget(
      MaterialApp(
        theme: appTheme(Brightness.light),
        home: RideHistoryPage(loadHistory: () => response.future),
      ),
    );

    expect(find.byType(CircularProgressIndicator), findsOneWidget);
    expect(find.text('No trips taken yet'), findsNothing);

    response.complete(const RideHistoryData());
    await tester.pumpAndSettle();

    expect(find.byType(CircularProgressIndicator), findsNothing);
    expect(find.text('No trips taken yet'), findsOneWidget);
  });
}

const _corolla = VehicleInfo(
  make: 'Toyota',
  model: 'Corolla',
  year: 2022,
  color: 'Pearl white',
  licensePlate: 'ABC 4821',
);

const _civic = VehicleInfo(
  make: 'Honda',
  model: 'Civic',
  year: 2021,
  color: 'Midnight blue',
  licensePlate: 'JDX 7314',
);

final _historyFixture = RideHistoryData(
  passengerRides: [
    PassengerRide(
      id: 'RM-27834',
      from: 'New Cairo',
      to: 'Nasr City',
      pickupAddress: 'Gate 4, The American University in Cairo',
      dropoffAddress: 'City Stars Mall, Omar Ibn El Khattab Street',
      departureAt: DateTime(2026, 11, 9, 17, 30),
      arrivalAt: DateTime(2026, 11, 9, 18, 20),
      status: RideHistoryStatus.completed,
      vehicle: _civic,
      driverName: 'Nour Adel',
      driverRating: 4.8,
      farePaid: 145,
      paymentMethod: 'Cash',
    ),
    PassengerRide(
      id: 'RM-28491',
      from: 'Maadi',
      to: 'Downtown Cairo',
      pickupAddress: 'Street 9, beside Maadi Metro Station, Cairo',
      dropoffAddress: 'Talaat Harb Square, Downtown Cairo',
      departureAt: DateTime(2026, 11, 18, 8, 15),
      arrivalAt: DateTime(2026, 11, 18, 8, 55),
      status: RideHistoryStatus.completed,
      vehicle: _corolla,
      driverName: 'Omar Hassan',
      driverRating: 4.9,
      farePaid: 120,
      paymentMethod: 'Visa •••• 2048',
    ),
  ],
  driverRides: [
    DriverRide(
      id: 'RM-D-09821',
      from: 'Heliopolis',
      to: 'New Cairo',
      pickupAddress: 'Al Hegaz Square, Heliopolis',
      dropoffAddress: 'Point 90 Mall, Fifth Settlement, New Cairo',
      departureAt: DateTime(2026, 11, 4, 16, 10),
      arrivalAt: DateTime(2026, 11, 4, 17, 5),
      status: RideHistoryStatus.completed,
      vehicle: _corolla,
      passengers: const [
        RidePassenger(name: 'Laila Mostafa', seatCount: 3, fare: 285),
      ],
      seatCapacity: 4,
      pricePerSeat: 95,
      totalEarnings: 285,
      distanceKm: 31.2,
    ),
    DriverRide(
      id: 'RM-D-10482',
      from: '6th of October',
      to: 'Smart Village',
      pickupAddress: 'Mall of Arabia, Gate 3, 6th of October City',
      dropoffAddress: 'Smart Village, Building B7, Cairo–Alexandria Road',
      departureAt: DateTime(2026, 11, 20, 7, 45),
      arrivalAt: DateTime(2026, 11, 20, 8, 20),
      status: RideHistoryStatus.completed,
      vehicle: _civic,
      passengers: const [
        RidePassenger(name: 'Salma Tarek', seatCount: 1, fare: 80),
        RidePassenger(name: 'Youssef Ali', seatCount: 2, fare: 160),
      ],
      seatCapacity: 4,
      pricePerSeat: 80,
      totalEarnings: 240,
      distanceKm: 24.6,
    ),
  ],
);
