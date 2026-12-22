import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:snapseek/app/app.dart';

void main() {
  testWidgets('SnapSeekApp renders empty home screen', (tester) async {
    await tester.pumpWidget(const ProviderScope(child: SnapSeekApp()));

    expect(find.text('SnapSeek'), findsOneWidget);
    expect(find.text('No screenshots yet'), findsOneWidget);
    expect(find.byIcon(Icons.photo_library_outlined), findsOneWidget);
  });

  testWidgets('SnapSeekApp configures Material 3 light and dark themes', (
    tester,
  ) async {
    await tester.pumpWidget(const ProviderScope(child: SnapSeekApp()));

    final materialApp = tester.widget<MaterialApp>(find.byType(MaterialApp));

    expect(materialApp.themeMode, ThemeMode.system);
    expect(materialApp.theme?.useMaterial3, isTrue);
    expect(materialApp.theme?.brightness, Brightness.light);
    expect(materialApp.darkTheme?.useMaterial3, isTrue);
    expect(materialApp.darkTheme?.brightness, Brightness.dark);
  });
}
