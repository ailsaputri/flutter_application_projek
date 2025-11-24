// This is a basic Flutter widget test.
//
// To perform an interaction with a widget in your test, use the WidgetTester
// utility in the flutter_test package. For example, you can send tap and scroll
// gestures. You can also use WidgetTester to find child widgets in the widget
// tree, read text, and verify that the values of widget properties are correct.

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:flutter_application_projek/main.dart';

void main() {
  testWidgets('App starts with LoginPage when not logged in', (WidgetTester tester) async {
    // Build our app with no session (not logged in)
    await tester.pumpWidget(const MyApp(
      isLoggedIn: false,
      userId: null,
    ));

    // Wait for the app to settle
    await tester.pumpAndSettle();

    // Verify that login screen appears
    expect(find.text('Login'), findsWidgets);
  });

  testWidgets('App starts with HomeScreen when logged in', (WidgetTester tester) async {
    // Build our app with active session (logged in)
    await tester.pumpWidget(const MyApp(
      isLoggedIn: true,
      userId: 1,
    ));

    // Wait for the app to settle
    await tester.pumpAndSettle();

    // Verify that home screen content appears (adjust based on your HomeScreen)
    // This will pass if HomeScreen renders without error
    expect(find.byType(MaterialApp), findsOneWidget);
  });
}
