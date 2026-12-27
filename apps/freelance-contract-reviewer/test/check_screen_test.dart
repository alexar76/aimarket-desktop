import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:aicom_desktop_core/aicom_desktop_core.dart';
import 'package:aimarket_agent/aimarket_agent.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:freelance_contract_reviewer/l10n/app_strings.dart';
import 'package:freelance_contract_reviewer/src/check_screen.dart';
import 'package:freelance_contract_reviewer/src/contract_check.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

/// A hub that writes down every request.
class _Hub {
  _Hub({this.listed = true, this.openStatus = 200, this.invokeStatus = 200, this.closeStatus = 200});

  final bool listed;
  final int openStatus;
  final int invokeStatus;
  final int closeStatus;
  final requests = <http.Request>[];

  List<String> get paths => [for (final r in requests) r.url.path.split('/v2/').last];

  Map<String, dynamic> body(String path) =>
      jsonDecode(requests.singleWhere((r) => r.url.path.endsWith(path)).body) as Map<String, dynamic>;

  late final _agent = AimarketAgent(
    hubUrl: 'https://hub.test',
    walletKey: '11' * 32,
    maxRetries: 1,
    httpClient: MockClient((request) async {
      requests.add(request);
      final (status, answer) = switch (request.url.path.split('/v2/').last) {
        'search' => (200, {
            'matches': [
              if (listed)
                {
                  'capability_id': 'legal.clauses@v1', 'product_id': 'prod-1', 'name': 'Freelance clauses', 'version': '1', //
                  'description': 'Checks payment and IP terms.', 'price_per_call_usd': 0.12, 'source_hub': 'https://lib.test',
                },
            ],
          }),
        'channel/open' => (openStatus, {
            'channel': {'channel_id': 'ch-1', 'original_deposit_usd': 5.0, 'balance_usd': 5.0, 'channel_secret': 's'},
          }),
        'channel/close' => (closeStatus, {'settlement': {'used_usd': 0.12, 'refund_usd': 4.88}}),
        _ => (invokeStatus, {
            'success': true,
            'price_usd': 0.12,
            'result': {
              'clause_results': [
                {'type': 'payment', 'risk': 'low', 'text': '[NAME_1] pays late'},
              ],
            },
          }),
      };
      return http.Response(jsonEncode(answer), status, headers: {'content-type': 'application/json'});
    }),
  );

  ContractChecker get checker => ContractChecker(() async => _agent);
}

void main() {
  final contract = Uint8List.fromList(File('test/contracts/en.txt').readAsBytesSync());

  Future<void> open(WidgetTester tester, _Hub hub, {bool wallet = true, String name = 'Northwind contract.txt'}) async {
    tester.view.physicalSize = const Size(1200, 4000);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(AicomLocalizedApp(
      appId: 'test',
      appStrings: AppStrings.catalog,
      collectBackupData: () async => {},
      restoreBackupData: (_) async {},
      builder: (context, _) => MaterialApp(
        home: Scaffold(
          body: ContractCheckScreen(
            checker: hub.checker,
            hasWallet: () async => wallet,
            pick: () async => ContractFile(name, contract),
          ),
        ),
      ),
    ));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Choose file'));
    await tester.pumpAndSettle();
  }

  Finder button(String text) => find.ancestor(of: find.textContaining(text), matching: find.bySubtype<ButtonStyleButton>());
  bool enabled(WidgetTester tester, String text) => tester.widget<ButtonStyleButton>(button(text)).onPressed != null;
  final approval = find.textContaining('I have read the ticked text');

  testWidgets('nothing leaves before the yes, and then only what was shown', (tester) async {
    final hub = _Hub();
    await open(tester, hub);
    expect(find.text('What will be sent'), findsOneWidget);
    expect(hub.requests, isEmpty);

    await tester.tap(find.text('Find a clause library'));
    await tester.pumpAndSettle();
    expect(hub.paths, ['search']);
    expect(hub.requests.single.url.queryParameters.values, isNot(contains(contains('Northwind'))));
    expect(find.textContaining(r'Freelance clauses, $0.12'), findsOneWidget);
    expect(enabled(tester, 'Send 7 of 9 parts'), isFalse);

    // Agree, then change the text: the yes is about the text that was read.
    await tester.tap(approval);
    await tester.pumpAndSettle();
    expect(enabled(tester, 'Send 7 of 9 parts'), isTrue);
    await tester.enterText(find.widgetWithText(TextField, 'Hide another word or phrase'), 'checkout');
    await tester.tap(find.text('Hide'));
    await tester.pumpAndSettle();
    expect(enabled(tester, 'Send 7 of 9 parts'), isFalse);

    // Leave out the clause on confidentiality.
    await tester.tap(find.textContaining('5. Confidentiality'));
    await tester.pumpAndSettle();
    final shown = [
      for (final tile in tester.widgetList<CheckboxListTile>(find.byType(CheckboxListTile)))
        if (tile.value == true)
          ((tile.title! as Opacity).child! as Text).textSpan!.toPlainText(),
    ];
    await tester.tap(approval);
    await tester.pumpAndSettle();
    expect(hub.paths, ['search']);
    await tester.tap(find.text('Send 6 of 9 parts'));
    await tester.pumpAndSettle();

    expect(hub.paths, ['search', 'channel/open', 'invoke', 'channel/close']);
    final sent = hub.body('/invoke');
    expect(sent.keys, unorderedEquals(['capability_id', 'product_id', 'source_hub', 'input']));
    expect(sent['input'], {'clauses': [for (final text in shown) {'text': text}]});
    final everything = hub.requests.map((r) => '${r.url} ${r.body} ${r.headers}').join('\n');
    for (final secret in ['Northwind', 'Okafor', 'Reyes', 'Vasquez', '8,000', '5600', 'Bluebird', 'checkout', 'contract.txt', 'DE89']) {
      expect(everything, isNot(contains(secret)));
    }

    // The answer names the placeholder; the screen names the party.
    expect(find.text('payment — low — Northwind Labs Inc. pays late'), findsOneWidget);
    expect(find.textContaining(r'Paid $0.12.'), findsOneWidget);
  });

  testWidgets('no library on the hub: no channel, no contract text', (tester) async {
    final hub = _Hub(listed: false);
    await open(tester, hub);
    await tester.tap(find.text('Find a clause library'));
    await tester.pumpAndSettle();
    expect(hub.paths, ['search']);
    expect(find.textContaining('Nobody sells a clause library'), findsOneWidget);
    expect(approval, findsNothing);
  });

  testWidgets('without a wallet nothing is asked of the hub', (tester) async {
    final hub = _Hub();
    await open(tester, hub, wallet: false);
    await tester.tap(find.text('Find a clause library'));
    await tester.pumpAndSettle();
    expect(hub.requests, isEmpty);
    expect(find.textContaining('Add a wallet key'), findsOneWidget);
  });

  testWidgets('a hub that wants a deposit first gets no contract text', (tester) async {
    final hub = _Hub(openStatus: 400);
    await open(tester, hub);
    await tester.tap(find.text('Find a clause library'));
    await tester.pumpAndSettle();
    await tester.tap(approval);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Send 7 of 9 parts'));
    await tester.pumpAndSettle();
    expect(hub.paths, ['search', 'channel/open']);
    expect(find.textContaining('Nothing from the contract was sent. The hub did not open'), findsOneWidget);
  });

  testWidgets('a check that fails after sending says so, and names a channel left open', (tester) async {
    final hub = _Hub(invokeStatus: 500, closeStatus: 500);
    await open(tester, hub);
    await tester.tap(find.text('Find a clause library'));
    await tester.pumpAndSettle();
    await tester.tap(approval);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Send 7 of 9 parts'));
    await tester.pumpAndSettle();
    expect(hub.paths.last, 'channel/close');
    expect(find.textContaining('The ticked text may already have been sent.\nThe payment channel was not closed: ch-1'), findsOneWidget);
    expect(find.text('What will be sent'), findsOneWidget);
  });

  testWidgets('a value left visible is shown and can be hidden again', (tester) async {
    await open(tester, _Hub());
    expect(find.textContaining('Figma', findRichText: true), findsOneWidget); // the chip only
    await tester.tap(find.descendant(of: find.widgetWithText(InputChip, '[NAME_3] Figma'), matching: find.byIcon(Icons.clear)));
    await tester.pumpAndSettle();
    expect(find.textContaining('source files in Figma', findRichText: true), findsOneWidget);
    await tester.enterText(find.widgetWithText(TextField, 'Hide another word or phrase'), 'figma');
    await tester.tap(find.text('Hide'));
    await tester.pumpAndSettle();
    expect(find.textContaining('source files in Figma', findRichText: true), findsNothing);
  });

  testWidgets('a PDF is refused with the way out', (tester) async {
    await open(tester, _Hub(), name: 'contract.pdf');
    expect(find.textContaining('Only .docx and .txt can be read here'), findsOneWidget);
    await tester.enterText(find.widgetWithText(TextField, 'Or paste the text'), 'Zorblax Ltd pays 900 euros.');
    await tester.tap(find.text('Use this text'));
    await tester.pumpAndSettle();
    expect(find.textContaining('[NAME_1] pays [AMOUNT_1].', findRichText: true), findsOneWidget);
  });
}
