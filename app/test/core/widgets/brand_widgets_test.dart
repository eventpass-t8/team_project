import 'package:eventpass/core/brand/app_brand.dart';
import 'package:eventpass/core/widgets/app_logo.dart';
import 'package:eventpass/core/widgets/gradient_button.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  Widget host(Widget child) => MaterialApp(
    home: Scaffold(body: Center(child: child)),
  );

  group('AppLogo', () {
    testWidgets('shows the logo file and the name YorPass', (tester) async {
      await tester.pumpWidget(host(const AppLogo()));

      expect(find.byType(Image), findsOneWidget);
      expect(find.text('YorPass'), findsOneWidget);
      expect(find.bySemanticsLabel(AppBrand.name), findsOneWidget);
    });

    testWidgets('missing image file: the name alone (no broken icon)', (
      tester,
    ) async {
      await tester.pumpWidget(
        host(const AppLogo(asset: 'assets/brand/missing.png', showName: false)),
      );
      await tester.pumpAndSettle();

      expect(find.text('YorPass'), findsOneWidget);
    });
  });

  group('GradientButton', () {
    testWidgets('tap: calls onPressed; at least 52 px high', (tester) async {
      var taps = 0;
      await tester.pumpWidget(
        host(GradientButton(label: 'Register', onPressed: () => taps++)),
      );

      await tester.tap(find.text('Register'));

      expect(taps, 1);
      expect(
        tester.getSize(find.byType(GradientButton)).height,
        greaterThanOrEqualTo(52),
      );
    });

    testWidgets('disabled or loading: not tappable', (tester) async {
      var taps = 0;
      await tester.pumpWidget(
        host(
          Column(
            children: [
              const GradientButton(label: 'Disabled', onPressed: null),
              GradientButton(
                label: 'Loading',
                isLoading: true,
                onPressed: () => taps++,
              ),
            ],
          ),
        ),
      );

      await tester.tap(find.text('Disabled'));
      await tester.tap(find.text('Loading'));

      expect(taps, 0);
      expect(find.byType(CircularProgressIndicator), findsOneWidget);
    });
  });
}
