/// The paid part of a check: finds a clause library on the hub and sends it the approved text.
library;

import 'package:aimarket_agent/aimarket_agent.dart';

class ClauseLibrary {
  const ClauseLibrary({required this.name, required this.description, required this.priceUsd, required this.provider, this.capability});

  final String name;
  final String description;
  final double priceUsd;

  /// The hub that lists the library.
  final String provider;
  final Capability? capability;
}

class CheckResult {
  const CheckResult({required this.findings, this.priceUsd, this.channelError});

  final List<String> findings;
  final double? priceUsd;

  /// Why the payment channel stayed open, if it did.
  final String? channelError;
}

/// The hub opened no payment channel, so the contract's text did not leave this computer.
class NothingSent implements Exception {
  const NothingSent(this.reason);

  final String reason;

  @override
  String toString() => reason;
}

/// The check failed after a channel was open: the text may have reached the hub and the provider.
class CheckFailed implements Exception {
  const CheckFailed(this.reason, {this.channelError});

  final String reason;

  /// Why the payment channel stayed open, if it did.
  final String? channelError;

  @override
  String toString() => reason;
}

class ContractChecker {
  const ContractChecker(this._agent);

  static const depositUsd = 5.0;

  final Future<AimarketAgent> Function() _agent;

  /// Sends the hub a fixed search phrase and nothing from the contract. Null when nobody sells a library.
  Future<ClauseLibrary?> find() async {
    final agent = await _agent();
    final plan = await agent.discover(intent: 'freelance contract clause library', category: 'legal', limit: 1);
    if (plan.isEmpty) return null;
    final found = plan.first.capability;
    return ClauseLibrary(
      name: found.name,
      description: found.description,
      priceUsd: found.pricePerCallUsd,
      provider: found.sourceHubName ?? found.sourceHub,
      capability: found,
    );
  }

  /// Sends [clauses], and nothing else about the contract, to [library]. The channel is closed whatever happens.
  Future<CheckResult> check(ClauseLibrary library, List<String> clauses) async {
    final agent = await _agent();
    final Channel channel;
    try {
      channel = await agent.openChannel(depositUsd);
    } on Exception catch (e) {
      throw NothingSent('$e');
    }
    InvokeResult? answer;
    String? failure, channelError;
    try {
      answer = await agent.invoke(
        capabilityId: library.capability!.capabilityId,
        productId: library.capability!.productId,
        sourceHub: library.capability!.sourceHub,
        input: {
          'clauses': [for (final text in clauses) {'text': text}],
        },
        channelId: channel.id,
      );
    } catch (e) {
      failure = '$e';
    }
    try {
      await agent.closeChannel(channel.id);
    } catch (e) {
      channelError = '${channel.id}: $e';
    }
    if (answer == null || !answer.success) {
      throw CheckFailed(failure ?? answer?.error ?? answer?.safetyReason ?? '?', channelError: channelError);
    }
    final output = answer.result ?? const <String, dynamic>{};
    final list = output['clause_results'] ?? output['clauses'] ?? output['findings'];
    return CheckResult(
      findings: [if (list is List) for (final item in list) _finding(item)],
      priceUsd: answer.priceUsd,
      channelError: channelError,
    );
  }

  static String _finding(Object? item) {
    if (item is! Map) return '$item';
    final parts = [
      for (final key in const ['title', 'type', 'risk', 'text', 'finding', 'suggestion'])
        if (item[key] case final Object value) '$value',
    ];
    return parts.isEmpty ? '$item' : parts.join(' — ');
  }
}
