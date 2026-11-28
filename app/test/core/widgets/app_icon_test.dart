import 'dart:io';

import 'package:eventpass/core/widgets/app_icon.dart';
import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('every icon has its official regular AND fill file', () {
    for (final icon in AppIcons.all) {
      expect(File(icon.regularAsset).existsSync(), isTrue, reason: icon.name);
      expect(File(icon.fillAsset).existsSync(), isTrue, reason: icon.name);
    }
  });

  test('the Phosphor licence ships with the icons', () {
    expect(File('assets/icons/LICENSE').readAsStringSync(), contains('MIT'));
  });

  Widget host(Widget child) => MaterialApp(
    home: Scaffold(
      body: IconTheme(
        data: const IconThemeData(size: 30, color: Colors.teal),
        child: Center(child: child),
      ),
    ),
  );

  testWidgets('size and colour come from the IconTheme', (tester) async {
    await tester.pumpWidget(host(const AppIcon(AppIcons.home)));

    final svg = tester.widget<SvgPicture>(find.byType(SvgPicture));
    expect(svg.width, 30);
    expect(
      svg.colorFilter,
      const ColorFilter.mode(Colors.teal, BlendMode.srcIn),
    );
  });

  testWidgets('filled + gradient: fill file under a gradient mask', (
    tester,
  ) async {
    await tester.pumpWidget(
      host(const AppIcon(AppIcons.home, filled: true, gradient: true)),
    );

    final svg = tester.widget<SvgPicture>(find.byType(SvgPicture));
    expect(
      (svg.bytesLoader as SvgAssetLoader).assetName,
      AppIcons.home.fillAsset,
    );
    expect(find.byType(ShaderMask), findsOneWidget);
  });

  testWidgets('a label is read by screen readers; none = decorative', (
    tester,
  ) async {
    await tester.pumpWidget(
      host(const AppIcon(AppIcons.ticket, semanticLabel: 'My tickets')),
    );
    expect(find.bySemanticsLabel('My tickets'), findsOneWidget);
  });
}
