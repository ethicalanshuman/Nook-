import 'package:flutter_test/flutter_test.dart';
import 'package:nook/main.dart';

void main() {
  testWidgets('NOOK opens on role selection screen', (WidgetTester tester) async {
    await tester.pumpWidget(const NookApp());

    expect(find.text('Every space. One place.'), findsOneWidget);
    expect(find.text('Owner'), findsOneWidget);
    expect(find.text('Tenant'), findsOneWidget);
  });
}
