import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:ridemaxxing_client/pages/profile_page.dart';
import 'package:ridemaxxing_client/theme/app_theme.dart';

void main() {
  setUpAll(() => GoogleFonts.config.allowRuntimeFetching = false);
  Widget wrap(Widget child) {
    return MaterialApp(
      theme: appTheme(Brightness.light),
      home: child,
    );
  }

  testWidgets('ProfilePage renders all issue 20 sections and callbacks', (
    tester,
  ) async {
    var settingsTapped = false;
    var historyTapped = false;
    var drivingTapped = false;

    await tester.pumpWidget(
      wrap(
        ProfilePage(
          onOpenSettings: () => settingsTapped = true,
          onOpenRideHistory: () => historyTapped = true,
          onSwitchToDriving: () => drivingTapped = true,
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Profile'), findsOneWidget);
    expect(find.text('42'), findsOneWidget);
    expect(find.text('860'), findsOneWidget);
    expect(find.text('\$96'), findsOneWidget);
    expect(find.text('Switch to driving'), findsOneWidget);
    expect(find.text('Upcoming'), findsOneWidget);
    expect(find.text('Maple Ave to City Hall'), findsOneWidget);
    expect(find.text('Saved places'), findsOneWidget);
    expect(find.text('Home'), findsOneWidget);
    expect(find.text('Office'), findsOneWidget);
    expect(find.text('Add a place'), findsOneWidget);

    await tester.tap(find.byTooltip('Settings'));
    await tester.pump();
    expect(settingsTapped, isTrue);

    await tester.tap(find.text('Switch to driving'));
    await tester.pump();
    expect(drivingTapped, isTrue);

    await tester.scrollUntilVisible(find.text('Ride history'), 200);
    await tester.ensureVisible(find.text('Ride history'));
    await tester.pumpAndSettle();
    expect(find.text('Ride history'), findsOneWidget);
    expect(find.text('Payment methods'), findsOneWidget);
    expect(find.text('Help'), findsOneWidget);

    await tester.tap(find.text('Ride history'));
    await tester.runAsync(() => GoogleFonts.pendingFonts());
    await tester.pumpAndSettle();
    expect(historyTapped, isTrue);
  });

  testWidgets('Add a place sheet adds a new saved place', (tester) async {
    await tester.pumpWidget(wrap(ProfilePage(onOpenSettings: () {})));
    await tester.pumpAndSettle();

    await tester.drag(find.byType(ListView), const Offset(0, -300));
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.text('Add a place'));
    await tester.tap(find.text('Add a place'));
    await tester.pumpAndSettle();

    await tester.enterText(find.byType(TextField).at(0), 'Gym');
    await tester.enterText(find.byType(TextField).at(1), '120 Oak St');
    await tester.tap(find.text('Save place'));
    await tester.pumpAndSettle();

    expect(find.text('Gym'), findsOneWidget);
    expect(find.text('120 Oak St'), findsOneWidget);
  });
}
