import 'package:aicom_desktop_core/aicom_desktop_core.dart';
import 'package:aicom_desktop_core/testing.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:interview_prep_coach/main.dart';
import 'package:interview_prep_coach/src/services/wallet_service.dart';

void main() {
  for (final language in AicomLocale.values) {
    testWidgets('the app opens in ${language.label}, and so do its settings', (tester) async {
      startIn(language.code, appId: 'interview-prep-coach', preferences: const {'onboarding_complete': true});
      tester.view.physicalSize = const Size(1440, 1600);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      // The language packs are read from the disk, which takes real time.
      await tester.runAsync(() async {
        final wallet = WalletService();
        await wallet.initialize();
        await tester.pumpWidget(InterviewPrepCoachApp(wallet: wallet));
        await tester.pump();
        await Future<void>.delayed(const Duration(milliseconds: 300));
      });
      await tester.pump(const Duration(seconds: 1));
      expect(tester.takeException(), isNull);

      await tester.tap(find.byType(AicomSettingsButton).first);
      await tester.pump();
      await tester.pump(const Duration(seconds: 1));
      expect(find.text('Français'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });
  }
}
