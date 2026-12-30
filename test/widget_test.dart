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

  testWidgets('Admin route opens separate operations console', (tester) async {
    await tester.pumpWidget(const NookApp());
    Navigator.of(tester.element(find.text('Owner'))).pushNamed('/admin');
    await tester.pumpAndSettle();
    expect(find.text('Overview'), findsOneWidget);
    expect(find.text('Properties'), findsOneWidget);
    expect(find.text('Users'), findsOneWidget);
    expect(find.text('Finance'), findsOneWidget);
    expect(find.text('Platform Admin'), findsOneWidget);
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
