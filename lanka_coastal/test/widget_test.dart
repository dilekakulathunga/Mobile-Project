// This is a basic Flutter widget test.
//
// To perform an interaction with a widget in your test, use the WidgetTester
// utility in the flutter_test package. For example, you can send tap and scroll
// gestures. You can also use WidgetTester to find child widgets in the widget
// tree, read text, and verify that the values of widget properties are correct.

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:lanka_coastal/main.dart';

void main() {
  testWidgets('Splash screen smoke test', (WidgetTester tester) async {
    // Build our app and trigger a frame.
    await tester.pumpWidget(const PearlWayApp());

    // Verify that the splash screen background images are present.
    expect(find.byType(Image), findsNWidgets(3));

    // Let the timer finish to prevent pending timer assertions
    await tester.pumpAndSettle(const Duration(seconds: 4));
  });
}
