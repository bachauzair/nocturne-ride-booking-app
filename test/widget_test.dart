import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:nocturne_ride/widgets/draggable_bottom_sheet.dart';

void main() {
  testWidgets('Ride selection and sheet expansion work on a small phone', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(375, 812);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    var selected = 0;
    var booked = false;
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: StatefulBuilder(
            builder: (context, setState) => DraggableBottomSheet(
              selected: selected,
              booking: false,
              destination: 'Ferry Building',
              onSelected: (index) => setState(() => selected = index),
              onBook: () => booked = true,
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text('Premium'));
    await tester.pumpAndSettle();
    expect(selected, 1);
    await tester.drag(find.text('Your next move.'), const Offset(0, -280));
    await tester.pumpAndSettle();
    expect(find.text('Let’s go · Premium'), findsOneWidget);
    await tester.drag(find.text('Your next move.'), const Offset(0, 520));
    await tester.pumpAndSettle();
    expect(find.text('Let’s go · Premium').hitTestable(), findsOneWidget);
    await tester.tap(find.text('Let’s go · Premium'));
    expect(booked, isTrue);
    expect(tester.takeException(), isNull);
  });
}
