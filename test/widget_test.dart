// This is a basic Flutter widget test.
//
// To perform an interaction with a widget in your test, use the WidgetTester
// utility in the flutter_test package. For example, you can send tap and scroll
// gestures. You can also use WidgetTester to find child widgets in the widget
// tree, read text, and verify that the values of widget properties are correct.

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:smart_budget/main.dart';
import 'package:smart_budget/screens/onboarding_screen.dart';

void main() {
  testWidgets('Onboarding screen renders branding text', (WidgetTester tester) async {
    await tester.pumpWidget(
      const MaterialApp(home: OnboardingScreen()),
    );

    expect(find.text('RichHabbits'), findsOneWidget);
    expect(find.text('Get started'), findsOneWidget);
  });
}
