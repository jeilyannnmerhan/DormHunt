import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:dormhunt/main.dart';
import 'package:dormhunt/screens/forgot_password_screen.dart';

void main() {
  // The login screen reads/writes local storage on start-up.
  setUp(() => SharedPreferences.setMockInitialValues({}));

  testWidgets('Login screen loads with both roles', (tester) async {
    await tester.pumpWidget(const DormHuntApp());
    await tester.pumpAndSettle();

    expect(find.text('Student'), findsWidgets);
    expect(find.text('Dorm Owner'), findsOneWidget);
    expect(find.text('Email'), findsOneWidget);
    expect(find.text('Password'), findsOneWidget);
  });

  testWidgets('Dorm Owner role tab switches the sign-in button', (tester) async {
    tester.view.physicalSize = const Size(400, 900);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await tester.pumpWidget(const DormHuntApp());
    await tester.pumpAndSettle();

    await tester.tap(find.text('Dorm Owner').first);
    await tester.pumpAndSettle();

    expect(find.text('Sign in as Owner'), findsOneWidget);
  });

  testWidgets('Forgot password opens its own page', (tester) async {
    tester.view.physicalSize = const Size(400, 900);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await tester.pumpWidget(const DormHuntApp());
    await tester.pumpAndSettle();

    await tester.tap(find.text('Forgot password?'));
    await tester.pumpAndSettle();

    expect(find.byType(ForgotPasswordScreen), findsOneWidget);
    expect(find.text('Forgot your password?'), findsOneWidget);
    expect(find.text('Back to sign in'), findsOneWidget);
  });

  testWidgets('Reset form checks that both passwords match', (tester) async {
    tester.view.physicalSize = const Size(400, 900);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await tester.pumpWidget(const MaterialApp(
      home: ForgotPasswordScreen(initialEmail: 'student@example.com'),
    ));
    await tester.pumpAndSettle();

    final fields = find.byType(TextField);
    await tester.enterText(fields.at(1), 'secret123');
    await tester.enterText(fields.at(2), 'secret124');
    await tester.tap(find.text('Reset password'));
    await tester.pumpAndSettle();

    expect(find.text('The passwords don\'t match'), findsOneWidget);
  });
}
