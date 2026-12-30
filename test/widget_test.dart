import 'package:flutter_test/flutter_test.dart';
import 'package:nook/main.dart';

void main() {
  testWidgets('NOOK opens on the unchanged role selection screen',
      (WidgetTester tester) async {
    await tester.pumpWidget(const NookApp());

    expect(find.text('Every space. One place.'), findsOneWidget);
    expect(find.text('Owner'), findsOneWidget);
    expect(find.text('Tenant'), findsOneWidget);
  });

  testWidgets('Owner role opens the registration form',
      (WidgetTester tester) async {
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
}
