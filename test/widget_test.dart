import 'package:flutter_test/flutter_test.dart';
import 'package:dormhunt/main.dart';

void main() {
  testWidgets('App smoke test - verifies login screen loads', (tester) async {
    await tester.pumpWidget(const DormHuntApp());
    expect(find.text('Student'), findsWidgets);
    expect(find.text('Dorm Owner'), findsOneWidget);
  });
}
