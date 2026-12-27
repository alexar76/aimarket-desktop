import 'package:aicom_desktop_core/aicom_desktop_core.dart';
import 'package:aicom_desktop_core/testing.dart';
import 'package:flutter/material.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:freelance_contract_reviewer/l10n/app_strings.dart';
import 'package:freelance_contract_reviewer/main.dart';

void main() {
  test('every language has every text with the same parameters', () {
    final parameter = RegExp(r'\{\w+\}');
    final english = AppStrings.catalog['en']!;
    expect(AppStrings.catalog.keys, AicomLocale.values.map((l) => l.code));
    for (final MapEntry(key: language, value: texts) in AppStrings.catalog.entries) {
      expect(texts.keys.toSet(), english.keys.toSet(), reason: language);
      for (final key in english.keys) {
        expect(parameter.allMatches(texts[key]!).map((m) => m[0]).toSet(), parameter.allMatches(english[key]!).map((m) => m[0]).toSet(),
            reason: '$language $key');
      }
    }
  });

  for (final language in AicomLocale.values) {
    testWidgets('the app opens in ${language.label}, and the settings switch back', (tester) async {
      startIn(language.code, appId: 'freelance-contract-reviewer');
      FlutterSecureStorage.setMockInitialValues({});
      tester.view.physicalSize = const Size(1200, 1600);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      // The language packs are read from the disk, which takes real time.
      await tester.runAsync(() async {
        await tester.pumpWidget(const ContractorApp());
        await Future<void>.delayed(const Duration(milliseconds: 300));
      });
      await tester.pumpAndSettle();
      final texts = AppStrings.catalog[language.code]!;
      await tester.tap(find.text(texts['navUpload']!));
      await tester.pumpAndSettle();
      expect(find.text(texts['checkIntro']!), findsOneWidget);

      await tester.tap(find.byType(AicomSettingsButton));
      await tester.pumpAndSettle();
      await tester.tap(find.text('English'));
      await tester.pumpAndSettle();
      await tester.tapAt(const Offset(600, 20));
      await tester.pumpAndSettle();
      expect(find.text(AppStrings.catalog['en']!['checkIntro']!), findsOneWidget);
      expect(tester.takeException(), isNull);
    });
  }
}
