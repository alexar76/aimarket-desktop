import 'package:aicom_desktop_core/aicom_desktop_core.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  // The built-in languages, and one that only a language pack brings.
  for (final (code, text) in [
    ('en', 'Connect wallet'), ('ru', 'Подключите кошелёк'), ('es', 'Conecta'), //
    ('fr', 'Connectez un portefeuille'), ('zh', '连接钱包'), ('de', 'Connect wallet'),
  ]) {
    testWidgets('the shared bar is drawn in $code', (tester) async {
      await tester.pumpWidget(MaterialApp(
        locale: Locale(code),
        supportedLocales: [for (final c in ['en', 'ru', 'es', 'fr', 'zh', 'de']) Locale(c)],
        localizationsDelegates: AicomLocalization.delegates,
        home: const Scaffold(body: MarketplaceEconomicsBar(hubLabel: 'hub', walletConfigured: false)),
      ));
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
      expect(find.textContaining(text), findsOneWidget);
    });
  }
}
