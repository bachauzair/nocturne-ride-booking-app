import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:latlong2/latlong.dart';
import 'package:nocturne_ride/models/ride_session.dart';
import 'package:nocturne_ride/widgets/trip_panel.dart';

void main() {
  testWidgets(
    'Journey progresses, waits for pickup, issues receipt and resets',
    (tester) async {
      final session = RideSession();
      addTearDown(session.dispose);
      session.startTrip();
      expect(session.phase, RidePhase.choosing);
      session.book();
      await tester.pump(const Duration(seconds: 2));
      expect(session.phase, RidePhase.arriving);
      await tester.pump(const Duration(seconds: 4));
      expect(session.progress, closeTo(.5, .02));
      await tester.pump(const Duration(seconds: 4));
      expect(session.phase, RidePhase.pickup);
      await tester.pump(const Duration(seconds: 20));
      expect(session.phase, RidePhase.pickup);
      session.startTrip();
      session.cancel(); // Cannot cancel an already started trip.
      expect(session.phase, RidePhase.riding);
      await tester.pump(const Duration(seconds: 15));
      expect(session.phase, RidePhase.complete);
      session.rate(5);
      expect(session.rating, 5);
      session.reset();
      expect(session.phase, RidePhase.choosing);
      expect(session.rating, 0);
      session.book();
      expect(session.phase, RidePhase.matching);
      session.cancel();
    },
  );

  testWidgets('Cancellation prevents stale transitions and allows rebooking', (
    tester,
  ) async {
    final session = RideSession();
    addTearDown(session.dispose);
    session.book();
    session.book();
    await tester.pump(const Duration(seconds: 1));
    session.cancel();
    await tester.pump(const Duration(seconds: 20));
    expect(session.phase, RidePhase.choosing);
    session.book();
    await tester.pump(const Duration(seconds: 3));
    expect(session.phase, RidePhase.arriving);
    session.cancel();
    await tester.pump(const Duration(seconds: 20));
    expect(session.phase, RidePhase.choosing);
  });

  test('Driver interpolation follows distance, including route endpoints', () {
    const points = [LatLng(0, 0), LatLng(0, 1), LatLng(0, 4)];
    expect(pointAlongRoute(points, 0), points.first);
    expect(pointAlongRoute(points, 1), points.last);
    expect(pointAlongRoute(points, .5).longitude, closeTo(2, .001));
    expect(fareFor(0, 'Union Square'), lessThan(fareFor(0, 'Ferry Building')));
  });

  testWidgets('Driver panel and receipt work on a small phone', (tester) async {
    tester.view.physicalSize = const Size(375, 812);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    final session = RideSession();
    addTearDown(session.dispose);
    session.book();
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: Align(
            alignment: Alignment.bottomCenter,
            child: SizedBox(
              height: 490,
              child: ListenableBuilder(
                listenable: session,
                builder: (context, _) => TripPanel(
                  session: session,
                  destination: 'Ferry Building',
                  ride: 'Premium',
                  fare: 26.80,
                  onCancel: session.cancel,
                  onReset: session.reset,
                ),
              ),
            ),
          ),
        ),
      ),
    );
    expect(find.text('Finding your driver'), findsOneWidget);
    await tester.pump(const Duration(seconds: 10));
    expect(find.text('Your ride is here'), findsOneWidget);
    await tester.tap(find.text('I’m onboard · Start trip'));
    await tester.pump(const Duration(seconds: 15));
    expect(find.text('Beautifully arrived.'), findsOneWidget);
    expect(find.text('\$26.80'), findsOneWidget);
    await tester.tap(find.byTooltip('Rate 5 stars'));
    await tester.pump();
    expect(find.text('Thank you for the 5-star rating.'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}
