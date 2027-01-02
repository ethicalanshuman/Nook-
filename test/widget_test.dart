import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:nook/main.dart';
import 'package:nook/hostel_dashboard.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

void main() {
  setUpAll(() async {
    TestWidgetsFlutterBinding.ensureInitialized();
    SharedPreferences.setMockInitialValues({});
    await Supabase.initialize(
      url: 'http://127.0.0.1:54321',
      publishableKey: 'test-publishable-key',
    );
  });
  testWidgets('NOOK opens on the unchanged role selection screen', (tester) async {
    await tester.pumpWidget(const NookApp());
    await tester.pumpAndSettle();
    expect(find.text('Every space. One place.'), findsOneWidget);
    expect(find.text('Owner'), findsOneWidget);
    expect(find.text('Tenant'), findsOneWidget);
  });

  testWidgets('Owner role opens registration form', (tester) async {
    await tester.pumpWidget(const NookApp());
    await tester.pumpAndSettle();
    await tester.tap(find.text('Owner').first);
    await tester.pumpAndSettle();
    expect(find.text('Owner Registration'), findsOneWidget);
    expect(find.text('Full Name'), findsOneWidget);
    expect(find.text('Email Address'), findsOneWidget);
    expect(find.text('Hostel Owner'), findsOneWidget);
    expect(find.text('Residential Owner'), findsOneWidget);
    expect(find.text('Create Account'), findsOneWidget);
  });

  testWidgets('Tenant can choose Discover or join an existing building', (tester) async {
    await tester.pumpWidget(const NookApp());
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.text('Tenant').first);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Tenant').first);
    await tester.pumpAndSettle();
    expect(find.text('What brings you to NOOK?'), findsOneWidget);
    expect(find.text('Find a place'), findsOneWidget);
    expect(find.text('I already have a place'), findsOneWidget);

    await tester.tap(find.text('I already have a place'));
    await tester.pumpAndSettle();
    expect(find.text('Tenant registration'), findsOneWidget);
    expect(find.text('10-character building joining code'), findsOneWidget);
    expect(find.text('Full name'), findsOneWidget);
    expect(find.text('Mobile number'), findsOneWidget);
    expect(find.text('Create password'), findsOneWidget);
  });

  testWidgets('Hostel owner has an independent room and bed workspace', (tester) async {
    SharedPreferences.setMockInitialValues({});
    await tester.pumpWidget(const MaterialApp(home: HostelOwnerDashboard()));
    await tester.pumpAndSettle();

    expect(find.text('NOOK HOSTEL'), findsOneWidget);
    expect(find.text('Rooms'), findsWidgets);
    expect(find.text('Residents'), findsOneWidget);
    expect(find.text('Payments'), findsOneWidget);

    await tester.tap(find.text('Rooms').last);
    await tester.pumpAndSettle();
    expect(find.text('Rooms & beds'), findsOneWidget);
    expect(find.text('No rooms added'), findsOneWidget);

    await tester.tap(find.text('Add room').first);
    await tester.pumpAndSettle();
    expect(find.text('Create your hostel property'), findsOneWidget);
    expect(find.text('Number of rooms'), findsOneWidget);
    expect(find.text('Total beds'), findsOneWidget);
  });

  testWidgets('Tenant can open Discover without a building joining code', (tester) async {
    await tester.pumpWidget(const NookApp());
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.text('Tenant').first);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Tenant').first);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Find a place'));
    await tester.pumpAndSettle();
    expect(find.text('FIND YOUR NEXT ADDRESS'), findsOneWidget);
    expect(find.text('Explore NOOK Discover'), findsOneWidget);
  });
}
