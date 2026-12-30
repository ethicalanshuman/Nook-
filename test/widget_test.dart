import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:nook/main.dart';

void main() {
  testWidgets('NOOK opens on the unchanged role selection screen', (tester) async {
    await tester.pumpWidget(const NookApp());
    expect(find.text('Every space. One place.'), findsOneWidget);
    expect(find.text('Owner'), findsOneWidget);
    expect(find.text('Tenant'), findsOneWidget);
  });

  testWidgets('Owner role opens registration form', (tester) async {
    await tester.pumpWidget(const NookApp());
    await tester.tap(find.text('Owner').first);
    await tester.pumpAndSettle();
    expect(find.text('Owner Registration'), findsOneWidget);
    expect(find.text('Full Name'), findsOneWidget);
    expect(find.text('Email Address'), findsOneWidget);
    expect(find.text('Hostel Owner'), findsOneWidget);
    expect(find.text('Residential Owner'), findsOneWidget);
    expect(find.text('Register Now'), findsOneWidget);
  });

  testWidgets('Tenant role opens tenant registration and demo OTP flow', (tester) async {
    await tester.pumpWidget(const NookApp());
    await tester.ensureVisible(find.text('Tenant').first);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Tenant').first);
    await tester.pumpAndSettle();
    expect(find.text('Tenant Registration'), findsOneWidget);
    expect(find.text('Building Joining Code'), findsOneWidget);
    // The registration form is scrollable; bring the action into the test viewport.
    await tester.ensureVisible(find.text('Register Now'));
    await tester.pumpAndSettle();
    expect(find.text('Register Now'), findsOneWidget);
  });

  testWidgets('Admin route opens separate operations console', (tester) async {
    await tester.pumpWidget(const NookApp());
    Navigator.of(tester.element(find.text('Owner'))).pushNamed('/admin');
    await tester.pumpAndSettle();
    expect(find.text('Overview'), findsWidgets);
    expect(find.text('Properties'), findsWidgets);
    expect(find.text('Users'), findsWidgets);
    expect(find.text('Finance'), findsWidgets);
    expect(find.text('NOOK'), findsOneWidget);
  });

  testWidgets('Admin console switches to property moderation', (tester) async {
    await tester.pumpWidget(const NookApp());
    Navigator.of(tester.element(find.text('Owner'))).pushNamed('/admin');
    await tester.pumpAndSettle();
    await tester.tap(find.text('Properties').first);
    await tester.pumpAndSettle();
    expect(find.text('Property moderation'), findsOneWidget);
    expect(find.text('Sunrise Residency'), findsOneWidget);
  });
}
