import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:nook/main.dart';
import 'package:nook/hostel_dashboard.dart';
import 'package:shared_preferences/shared_preferences.dart';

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

  testWidgets('Tenant can choose Discover or join an existing building', (tester) async {
    await tester.pumpWidget(const NookApp());
    await tester.ensureVisible(find.text('Tenant').first);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Tenant').first);
    await tester.pumpAndSettle();
    expect(find.text('What brings you to NOOK?'), findsOneWidget);
    expect(find.text('Find a place'), findsOneWidget);
    expect(find.text('I already have a place'), findsOneWidget);

    await tester.tap(find.text('I already have a place'));
    await tester.pumpAndSettle();
    expect(find.text('Tenant Registration'), findsOneWidget);
    expect(find.text('Building Joining Code'), findsOneWidget);
    expect(find.text('Full Name'), findsOneWidget);
    expect(find.text('Phone Number'), findsOneWidget);
  });

  testWidgets('Hostel owner has an independent room and bed workspace', (tester) async {
    SharedPreferences.setMockInitialValues({});
    await tester.pumpWidget(const MaterialApp(home: HostelOwnerDashboard()));
    await tester.pumpAndSettle();

    expect(find.text('NOOK HOSTEL'), findsOneWidget);
    expect(find.text('Rooms'), findsOneWidget);
    expect(find.text('Residents'), findsOneWidget);
    expect(find.text('Payments'), findsOneWidget);

    await tester.tap(find.text('Rooms').last);
    await tester.pumpAndSettle();
    expect(find.text('Rooms & beds'), findsOneWidget);
    expect(find.text('No rooms added'), findsOneWidget);

    await tester.tap(find.text('Add room').first);
    await tester.pumpAndSettle();
    expect(find.text('Create room'), findsOneWidget);
    expect(find.text('Number of beds'), findsOneWidget);
  });

  testWidgets('Tenant can open Discover without a building joining code', (tester) async {
    await tester.pumpWidget(const NookApp());
    await tester.ensureVisible(find.text('Tenant').first);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Tenant').first);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Find a place'));
    await tester.pumpAndSettle();
    expect(find.text('FIND YOUR NEXT ADDRESS'), findsOneWidget);
    expect(find.text('Explore'), findsOneWidget);
  });
}
