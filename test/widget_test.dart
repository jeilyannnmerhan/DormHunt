import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:dormhunt/main.dart';

void main() {
  testWidgets('Login screen loads with both roles', (tester) async {
    await tester.pumpWidget(const DormHuntApp());
    await tester.pumpAndSettle();

    expect(find.text('Student'), findsWidgets);
    expect(find.text('Dorm Owner'), findsOneWidget);
    expect(find.text('Email'), findsOneWidget);
    expect(find.text('Password'), findsOneWidget);
  });

  testWidgets('Dorm Owner role tab updates active account', (tester) async {
    tester.view.physicalSize = const Size(400, 900);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await tester.pumpWidget(const DormHuntApp());
    await tester.pumpAndSettle();

    await tester.tap(find.text('Dorm Owner').first);
    await tester.pumpAndSettle();

    expect(find.text('Owner'), findsOneWidget);
    expect(find.text('Sign in as Owner'), findsOneWidget);
  });
}
