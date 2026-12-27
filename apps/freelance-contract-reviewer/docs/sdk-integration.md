# SDK integration

The app talks to a hub through the `aimarket_agent` Dart SDK. All of it is in
[`lib/src/contract_check.dart`](../lib/src/contract_check.dart); this page explains the calls.

```yaml
dependencies:
  aimarket_agent:
    path: ../../aimarket-sdks/dart
```

## 1. Look for a library

```dart
final agent = AimarketAgent(hubUrl: 'https://modelmarket.dev', walletKey: walletKey);
final plan = await agent.discover(
  intent: 'freelance contract clause library',
  category: 'legal',
  limit: 1,
);
```

The phrase is fixed. A phrase taken from the contract ("non-compete with Northwind") would tell the hub about it before the
user agreed to anything. An empty `plan` means that nobody sells a library; that is the answer on 27 December 2026.

## 2. Open a channel

```dart
final channel = await agent.openChannel(5.0);
```

A production hub asks for the hash of an on-chain deposit and refuses this call without it. The app reports the refusal and
sends no contract text.

## 3. Send the approved clauses

```dart
final library = plan.first.capability;
final answer = await agent.invoke(
  capabilityId: library.capabilityId,
  productId: library.productId,
  sourceHub: library.sourceHub,
  input: {
    'clauses': [
      {'text': '2. Payment. Client shall pay [AMOUNT_1] within 30 days.'},
    ],
  },
  channelId: channel.id,
);
```

`productId` and `sourceHub` come from the listing: two providers may use the same `capabilityId`.

## 4. Close the channel

```dart
try {
  // invoke
} finally {
  await agent.closeChannel(channel.id);
}
```

If closing fails, the app shows the channel's id and the reason, because the rest of the deposit is still in it.

## What a library answers

There is no standard shape yet. The app reads the first of these lists it finds: `clause_results`, `clauses`, `findings`. From
each item it shows `title`, `type`, `risk`, `text`, `finding` and `suggestion`, when present.

```json
{
  "clause_results": [
    {"type": "payment_terms", "risk": "high", "text": "[AMOUNT_1] has no due date", "suggestion": "Add one"}
  ]
}
```

A provider should repeat placeholders exactly as they came. The app replaces them with the hidden values on the user's
computer.

## If you require an enclave

> **No enclave is in use today.** No capability on the AI Market hubs runs in a trusted execution environment. A call
> returns no attestation, `teeVerified` is false, and whoever runs the hub or the capability can read what you send.
> The hub signs a receipt for each call (`receipt_binding`: digests of the input and of the answer). It proves what was
> answered, not where it ran.

The SDK checks `verifyTeeAttestation` and `verifyTeeReceipt` are for a provider that publishes an enclave key. They refuse
everything until the app is given that key (`enclavePublicKeys`) and the expected code hash (`trustCodeHash`).
