import 'package:eventpass/core/widgets/password_field.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  testWidgets('hidden by default; the eye shows it, then hides it again', (
    tester,
  ) async {
    final controller = TextEditingController(text: 'secret-123');
    addTearDown(controller.dispose);
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: PasswordField(controller: controller, labelText: 'Password'),
        ),
      ),
    );
    bool hidden() =>
        tester.widget<EditableText>(find.byType(EditableText)).obscureText;

    expect(hidden(), isTrue);
    expect(find.byTooltip('Show password'), findsOneWidget);

    await tester.tap(find.byTooltip('Show password'));
    await tester.pump();
    expect(hidden(), isFalse);
    expect(find.byTooltip('Hide password'), findsOneWidget);

    await tester.tap(find.byTooltip('Hide password'));
    await tester.pump();
    expect(hidden(), isTrue);
  });
}
