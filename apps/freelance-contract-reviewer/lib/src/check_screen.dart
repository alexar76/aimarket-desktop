/// Contract in, approved text out: reads the file here, hides names and sums, shows what will be sent, sends on a yes.
library;

import 'package:aicom_desktop_core/aicom_desktop_core.dart';
import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';

import 'contract_check.dart';
import 'contract_text.dart';
import 'redactor.dart';

class ContractFile {
  const ContractFile(this.name, this.bytes);

  final String name;
  final Uint8List bytes;
}

/// Asks for a file and reads it into memory.
Future<ContractFile?> pickContract() async {
  final picked = await FilePicker.platform.pickFiles(
    type: FileType.custom,
    allowedExtensions: contractExtensions,
    withData: true,
  );
  final file = picked?.files.singleOrNull;
  if (file == null) return null;
  return ContractFile(file.name, file.bytes ?? Uint8List(0));
}

class ContractCheckScreen extends StatefulWidget {
  const ContractCheckScreen({
    super.key,
    required this.checker,
    required this.hasWallet,
    this.pick = pickContract,
    this.sampleFindings,
  });

  final ContractChecker checker;
  final Future<bool> Function() hasWallet;
  final Future<ContractFile?> Function() pick;

  /// For screenshots: start with these findings of a sample contract.
  final List<String>? sampleFindings;

  @override
  State<ContractCheckScreen> createState() => _ContractCheckScreenState();
}

class _ContractCheckScreenState extends State<ContractCheckScreen> {
  final _paste = TextEditingController();
  final _hideMore = TextEditingController();

  String? _name;
  String? _text;
  List<ContractClause> _clauses = const [];
  Set<int> _chosen = {};
  final Set<String> _keep = {};
  final Set<String> _hide = {};
  Redaction? _redaction;
  String? _limit;

  ClauseLibrary? _library;
  bool _approved = false;
  bool _busy = false;
  String? _message;
  CheckResult? _result;

  @override
  void initState() {
    super.initState();
    if (widget.sampleFindings case final findings?) {
      _name = 'sample-contract.txt';
      _result = CheckResult(findings: findings);
    }
  }

  @override
  void dispose() {
    _paste.dispose();
    _hideMore.dispose();
    super.dispose();
  }

  void _open(String name, String text) {
    _name = name;
    _text = text;
    _clauses = splitClauses(text);
    _chosen = {
      for (var i = 0; i < _clauses.length; i++)
        if (_clauses[i].isTerm) i,
    };
    _keep.clear();
    _hide.clear();
    _limit = searchLimit(text);
    _library = null;
    _result = null;
    _message = null;
    _search();
  }

  void _search() {
    _redaction = Redaction.of(_text!, keep: _keep, hide: _hide);
    _approved = false;
  }

  void _reset() => setState(() {
        _name = _text = _redaction = _library = _result = _message = _limit = null;
        _clauses = const [];
        _approved = false;
        _paste.clear();
      });

  Future<void> _pick() async {
    try {
      final file = await widget.pick();
      if (file == null || !mounted) return;
      final text = readContract(file.name, file.bytes);
      setState(() => _open(file.name, text));
    } on ContractReadException catch (e) {
      if (mounted) setState(() => _message = context.t(e.textKey));
    } on Exception catch (e) {
      if (mounted) setState(() => _message = context.t('failed', params: {'reason': '$e'}));
    }
  }

  void _usePasted() {
    final text = normalizeContractText(_paste.text);
    if (text.isEmpty) return;
    try {
      checkLength(text);
      setState(() => _open(context.t('pastedText'), text));
    } on ContractReadException catch (e) {
      setState(() => _message = context.t(e.textKey));
    }
  }

  void _addHidden() {
    final phrase = _hideMore.text.trim();
    if (phrase.isEmpty) return;
    final found = normalizeContractText(_text!).toLowerCase().contains(phrase.toLowerCase());
    setState(() {
      if (found) {
        _hide.add(phrase);
        _keep.removeWhere((k) => k.toLowerCase() == phrase.toLowerCase());
        _hideMore.clear();
        _message = null;
        _search();
      } else {
        _message = context.t('notInContract', params: {'word': phrase});
      }
    });
  }

  List<String> get _outgoing => [
        for (var i = 0; i < _clauses.length; i++)
          if (_chosen.contains(i)) _redaction!.outgoing(_clauses[i].start, _clauses[i].end),
      ];

  void _say(String key, [String reason = '']) {
    if (mounted) _message = [if (_message != null) _message!, context.t(key, params: {'reason': reason})].join('\n');
  }

  Future<void> _work(Future<void> Function() step) async {
    setState(() {
      _busy = true;
      _message = null;
    });
    try {
      await step();
    } on NothingSent catch (e) {
      _say('nothingSent', '$e');
    } on CheckFailed catch (e) {
      _say('sendFailed', '$e');
      if (e.channelError case final reason?) _say('channelLeftOpen', reason);
    } catch (e) {
      _say('failed', '$e');
    }
    if (mounted) setState(() => _busy = false);
  }

  Future<void> _find() => _work(() async {
        if (!await widget.hasWallet()) {
          _say('needWallet');
          return;
        }
        _library = await widget.checker.find();
        if (_library == null) _say('noLibrary');
      });

  Future<void> _send() {
    final library = _library!, clauses = _outgoing;
    return _work(() async {
      _result = await widget.checker.check(library, clauses);
      _approved = false;
    });
  }

  @override
  Widget build(BuildContext context) {
    context.watch<AicomLocaleController>();
    final theme = Theme.of(context);
    if (_result != null) return _buildFindings(theme, _result!);
    if (_redaction != null) return _buildReview(theme, _redaction!);
    return _buildStart(theme);
  }

  Widget _buildStart(ThemeData theme) => Center(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(32),
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 640),
            child: Column(
              children: [
                Icon(Icons.description_outlined, size: 64, color: theme.colorScheme.primary),
                const SizedBox(height: 16),
                Text(context.t('uploadContract'), style: theme.textTheme.headlineMedium),
                const SizedBox(height: 8),
                Text(
                  context.t('checkIntro'),
                  textAlign: TextAlign.center,
                  style: theme.textTheme.bodyMedium?.copyWith(color: theme.colorScheme.onSurfaceVariant),
                ),
                const SizedBox(height: 24),
                FilledButton.icon(onPressed: _pick, icon: const Icon(Icons.folder_open), label: Text(context.t('chooseFile'))),
                const SizedBox(height: 32),
                TextField(
                  controller: _paste,
                  minLines: 4,
                  maxLines: 8,
                  decoration: InputDecoration(
                    labelText: context.t('pasteLabel'),
                    helperText: context.t('pasteHelp'),
                    alignLabelWithHint: true,
                    border: const OutlineInputBorder(),
                  ),
                ),
                const SizedBox(height: 12),
                OutlinedButton(onPressed: _usePasted, child: Text(context.t('useText'))),
                if (_message != null) _Notice(_message!),
              ],
            ),
          ),
        ),
      );

  Widget _buildReview(ThemeData theme, Redaction redaction) {
    final chosen = _outgoing;
    return ListView(
      padding: const EdgeInsets.all(24),
      children: [
        Row(
          children: [
            Expanded(child: Text(context.t('reviewTitle'), style: theme.textTheme.headlineSmall)),
            TextButton(onPressed: _busy ? null : _reset, child: Text(context.t('anotherContract'))),
          ],
        ),
        Text(
          context.t('reviewIntro', params: {'name': _name!}),
          style: theme.textTheme.bodyMedium?.copyWith(color: theme.colorScheme.onSurfaceVariant),
        ),
        if (_limit != null) _Notice(context.t(_limit!)),
        const SizedBox(height: 16),
        for (var i = 0; i < _clauses.length; i++)
          Card(
            margin: const EdgeInsets.only(bottom: 8),
            child: CheckboxListTile(
              controlAffinity: ListTileControlAffinity.leading,
              value: _chosen.contains(i),
              onChanged: _busy
                  ? null
                  : (on) => setState(() {
                        on! ? _chosen.add(i) : _chosen.remove(i);
                        _approved = false;
                      }),
              title: Opacity(
                opacity: _chosen.contains(i) ? 1 : 0.5,
                child: Text.rich(_marked(theme, redaction, redaction.outgoing(_clauses[i].start, _clauses[i].end))),
              ),
            ),
          ),
        const SizedBox(height: 16),
        Text(context.t('hiddenTitle'), style: theme.textTheme.titleMedium),
        const SizedBox(height: 4),
        Text(
          context.t(redaction.hidden.isEmpty ? 'hiddenNone' : 'hiddenHelp'),
          style: theme.textTheme.bodySmall,
        ),
        const SizedBox(height: 8),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [
            for (final h in redaction.hidden)
              InputChip(
                label: Text('${h.placeholder} ${h.value}'),
                deleteButtonTooltipMessage: context.t('leaveVisible'),
                onDeleted: _busy
                    ? null
                    : () => setState(() {
                          _keep.add(h.value);
                          _hide.removeWhere((p) => p.toLowerCase() == h.value.toLowerCase());
                          _search();
                        }),
              ),
          ],
        ),
        if (redaction.unsure.isNotEmpty) ...[
          const SizedBox(height: 16),
          Text(context.t('unsureTitle'), style: theme.textTheme.titleMedium),
          const SizedBox(height: 8),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              for (final word in redaction.unsure)
                ActionChip(
                  avatar: const Icon(Icons.visibility_off_outlined, size: 18),
                  label: Text(context.t('hideWord', params: {'word': word})),
                  onPressed: _busy
                      ? null
                      : () => setState(() {
                            _hide.add(word);
                            _search();
                          }),
                ),
            ],
          ),
        ],
        const SizedBox(height: 16),
        Row(
          children: [
            Expanded(
              child: TextField(
                controller: _hideMore,
                enabled: !_busy,
                onSubmitted: (_) => _addHidden(),
                decoration: InputDecoration(labelText: context.t('hideMore'), border: const OutlineInputBorder()),
              ),
            ),
            const SizedBox(width: 12),
            FilledButton.tonal(onPressed: _busy ? null : _addHidden, child: Text(context.t('hide'))),
          ],
        ),
        const SizedBox(height: 24),
        if (_library case final library?)
          Card(
            child: ListTile(
              leading: const Icon(Icons.gavel),
              title: Text(context.t('libraryOffer', params: {'name': library.name, 'price': _usd(library.priceUsd)})),
              subtitle: Text(
                '${library.description}\n${context.t('libraryReads', params: {
                      'hub': library.provider,
                      'deposit': _usd(ContractChecker.depositUsd),
                    })}',
              ),
            ),
          ),
        if (_library != null)
          CheckboxListTile(
            controlAffinity: ListTileControlAffinity.leading,
            value: _approved,
            onChanged: _busy || chosen.isEmpty ? null : (on) => setState(() => _approved = on!),
            title: Text(context.t('approve')),
          ),
        if (_message != null) _Notice(_message!),
        const SizedBox(height: 12),
        Wrap(
          spacing: 12,
          runSpacing: 12,
          children: [
            if (_library == null)
              FilledButton.icon(
                onPressed: _busy || chosen.isEmpty ? null : _find,
                icon: const Icon(Icons.search),
                label: Text(context.t(_busy ? 'looking' : 'findLibrary')),
              )
            else
              FilledButton.icon(
                onPressed: _busy || !_approved || chosen.isEmpty ? null : _send,
                icon: const Icon(Icons.send),
                label: Text(_busy
                    ? context.t('sending')
                    : context.t('send', params: {'count': '${chosen.length}', 'total': '${_clauses.length}'})),
              ),
            OutlinedButton.icon(
              onPressed: chosen.isEmpty
                  ? null
                  : () async {
                      await Clipboard.setData(ClipboardData(text: chosen.join('\n\n')));
                      if (mounted) setState(() => _message = context.t('copied'));
                    },
              icon: const Icon(Icons.copy),
              label: Text(context.t('copyText')),
            ),
          ],
        ),
      ],
    );
  }

  /// Placeholders in colour, words that may be names underlined.
  TextSpan _marked(ThemeData theme, Redaction redaction, String outgoing) {
    final hidden = TextStyle(
      color: theme.colorScheme.onPrimaryContainer,
      backgroundColor: theme.colorScheme.primaryContainer,
      fontWeight: FontWeight.w600,
    );
    final unsure = TextStyle(
      decoration: TextDecoration.underline,
      decorationColor: theme.colorScheme.error,
      decorationThickness: 2,
    );
    final placeholders = {for (final h in redaction.hidden) h.placeholder};
    final pattern = RegExp([
      r'\[[A-Z]+_\d+\]',
      for (final word in redaction.unsure) RegExp.escape(word).replaceAll(' ', r'\s+'),
    ].join('|'));
    final spans = <TextSpan>[];
    var at = 0;
    for (final m in pattern.allMatches(outgoing)) {
      spans
        ..add(TextSpan(text: outgoing.substring(at, m.start)))
        ..add(TextSpan(text: m[0], style: placeholders.contains(m[0]) ? hidden : unsure));
      at = m.end;
    }
    return TextSpan(style: theme.textTheme.bodyMedium, children: [...spans, TextSpan(text: outgoing.substring(at))]);
  }

  Widget _buildFindings(ThemeData theme, CheckResult result) => ListView(
        padding: const EdgeInsets.all(24),
        children: [
          Text(context.t('resultTitle', params: {'name': _name!}), style: theme.textTheme.headlineSmall),
          const SizedBox(height: 8),
          Text(
            [
              if (result.priceUsd case final price?) context.t('paid', params: {'price': _usd(price)}),
              context.t('restored'),
            ].join(' '),
            style: theme.textTheme.bodySmall?.copyWith(color: theme.colorScheme.onSurfaceVariant),
          ),
          const SizedBox(height: 16),
          if (result.findings.isEmpty) Text(context.t('noFindings')),
          for (final finding in result.findings)
            Card(
              margin: const EdgeInsets.only(bottom: 8),
              child: ListTile(
                leading: Icon(Icons.gavel, color: theme.colorScheme.primary),
                title: Text(_redaction?.restore(finding) ?? finding),
              ),
            ),
          if (result.channelError case final reason?) _Notice(context.t('channelLeftOpen', params: {'reason': reason})),
          const SizedBox(height: 16),
          Align(
            alignment: AlignmentDirectional.centerStart,
            child: FilledButton.icon(
              onPressed: _reset,
              icon: const Icon(Icons.upload_file),
              label: Text(context.t('anotherContract')),
            ),
          ),
        ],
      );
}

String _usd(double value) => '\$${value.toStringAsFixed(2)}';

class _Notice extends StatelessWidget {
  const _Notice(this.text);

  final String text;

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.only(top: 12),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Icon(Icons.info_outline, size: 20, color: Theme.of(context).colorScheme.tertiary),
            const SizedBox(width: 8),
            Expanded(child: Text(text)),
          ],
        ),
      );
}
