/// Reads a contract on this device: .txt and .docx to plain text, plain text to clauses.
library;

import 'dart:convert';
import 'dart:typed_data';

import 'package:archive/archive.dart';
import 'package:xml/xml.dart';

/// Why a file could not be read: a key of the app's texts.
class ContractReadException implements Exception {
  const ContractReadException(this.textKey);

  final String textKey;

  @override
  String toString() => textKey;
}

const contractExtensions = ['docx', 'txt'];
const maxContractBytes = 10 * 1024 * 1024;
const maxContractCharacters = 200000;
const _maxXmlBytes = 40 * 1024 * 1024;

/// The text of [bytes], read by the extension of [fileName]. Nothing is written to disk or sent.
String readContract(String fileName, Uint8List bytes) {
  if (bytes.isEmpty) throw const ContractReadException('readEmpty');
  if (bytes.length > maxContractBytes) {
    throw const ContractReadException('readTooBig');
  }
  final dot = fileName.lastIndexOf('.');
  final extension = dot < 0 ? '' : fileName.substring(dot + 1).toLowerCase();
  final text = switch (extension) {
    'docx' => _readDocx(bytes),
    'txt' => _decodeText(bytes),
    _ => throw const ContractReadException('readType'),
  };
  final clean = normalizeContractText(text);
  if (clean.isEmpty) throw const ContractReadException('readNoText');
  checkLength(clean);
  return clean;
}

/// About 60 pages: every correction searches the whole text again, and it has to stay quick.
void checkLength(String text) {
  if (text.length > maxContractCharacters) {
    throw const ContractReadException('readTooLong');
  }
}

/// One kind of space and line break, and none of the invisible characters that could hide a name from the search.
String normalizeContractText(String text) => text
    .replaceAll(RegExp(r'\r\n?|[\u2028\u2029\u0085\v\f]'), '\n')
    .replaceAll(RegExp(r'[\u00AD\u200B-\u200F\u202A-\u202E\u2060-\u2064\uFEFF]'), '')
    .replaceAll(RegExp(r'[\t\u00A0\u1680\u2000-\u200A\u202F\u205F\u3000]'), ' ')
    .replaceAll(RegExp(r' +\n'), '\n')
    .replaceAll(RegExp(r'\n{3,}'), '\n\n')
    .trim();

String _decodeText(Uint8List bytes) {
  if (bytes.length >= 2 && (bytes[0] == 0xFF && bytes[1] == 0xFE || bytes[0] == 0xFE && bytes[1] == 0xFF)) {
    final data = ByteData.sublistView(bytes);
    final endian = bytes[0] == 0xFF ? Endian.little : Endian.big;
    return String.fromCharCodes([for (var i = 2; i + 1 < bytes.length; i += 2) data.getUint16(i, endian)]);
  }
  try {
    return utf8.decode(bytes);
  } on FormatException {
    throw const ContractReadException('readEncoding');
  }
}

String _readDocx(Uint8List bytes) {
  const broken = ContractReadException('readDocx');
  final List<int> xml;
  try {
    final file = ZipDecoder().decodeBytes(bytes).findFile('word/document.xml');
    if (file == null) throw broken;
    if (file.size > _maxXmlBytes) throw const ContractReadException('readTooLong');
    xml = file.readBytes() ?? const [];
  } on ContractReadException {
    rethrow;
  } catch (_) {
    throw broken;
  }
  final XmlDocument document;
  try {
    document = XmlDocument.parse(utf8.decode(xml));
  } on Exception {
    throw broken;
  }
  final out = StringBuffer();
  for (final paragraph in document.descendantElements.where((e) => e.name.local == 'p' && _isWord(e))) {
    // Word keeps a second copy of a text box for old versions.
    if (paragraph.ancestorElements.any((e) => e.name.local == 'Fallback')) continue;
    for (final node in paragraph.descendantElements) {
      // A paragraph inside a text box is a paragraph of its own; its words are written once, there.
      if (!_isWord(node) || !identical(_paragraphOf(node), paragraph)) continue;
      switch (node.name.local) {
        case 't':
          out.write(node.innerText);
        case 'tab':
          if (node.parentElement?.name.local == 'r') out.write(' ');
        case 'br' || 'cr':
          out.write('\n');
        case 'noBreakHyphen':
          out.write('-');
      }
    }
    // A blank line, because Word's own clause numbers are not in the text: the paragraphs are the parts then.
    out.write('\n\n');
  }
  return out.toString();
}

const _wordNamespaces = {
  'http://schemas.openxmlformats.org/wordprocessingml/2006/main',
  'http://purl.oclc.org/ooxml/wordprocessingml/main',
};

bool _isWord(XmlElement e) => _wordNamespaces.contains(e.name.namespaceUri);

XmlElement? _paragraphOf(XmlElement e) {
  for (var up = e.parentElement; up != null; up = up.parentElement) {
    if (up.name.local == 'p' && _isWord(up)) return up;
  }
  return null;
}

/// A stretch of the contract the user can choose to send.
class ContractClause {
  const ContractClause(this.start, this.end, {required this.isTerm});

  final int start;
  final int end;

  /// False for the parts around the numbered terms: the parties at the top and the signatures at the end.
  final bool isTerm;
}

final _numbered = RegExp(
    r'^ *(?:(?:section|article|clause|cláusula|artículo|статья|раздел|пункт|§) *)?(?:\d{1,2}(?:\.\d{1,2})*[.)]|\d{1,2}(?:\.\d{1,2})+|[ivx]{1,5}[.)]) ',
    multiLine: true,
    caseSensitive: false);
final _topLevel = RegExp(r'^ *(?:[a-zа-яé§]+ *)?\d{1,2}[.)]? ', caseSensitive: false, unicode: true);

/// Splits at numbered headings (1., 2., Section 3.) when there are any, otherwise at blank lines; a heading stays with
/// the paragraph after it.
List<ContractClause> splitClauses(String text) {
  final heads = _numbered.allMatches(text).toList();
  final top = heads.where((m) => _topLevel.hasMatch(m[0]!)).toList();
  final terms = (top.length > 1 ? top : heads).map((m) => m.start).toList();
  if (terms.length < 2) {
    final starts = [0];
    for (final gap in RegExp(r'\n\n+').allMatches(text)) {
      if (!_isTitle(text.substring(starts.last, gap.start))) starts.add(gap.end);
    }
    return [
      for (var i = 0; i < starts.length; i++)
        ..._trimmed(text, starts[i], i + 1 < starts.length ? starts[i + 1] : text.length, isTerm: true),
    ];
  }
  // The last term ends at the first blank line after its last number: then come signatures and bank details.
  final blank = text.indexOf('\n\n', heads.last.start);
  final end = blank < 0 ? text.length : blank;
  return [
    ..._trimmed(text, 0, terms.first, isTerm: false),
    for (var i = 0; i < terms.length; i++)
      ..._trimmed(text, terms[i], i + 1 < terms.length ? terms[i + 1] : end, isTerm: true),
    ..._trimmed(text, end, text.length, isTerm: false),
  ];
}

/// "Payment terms": one short line without a full stop.
bool _isTitle(String part) {
  final line = part.trim();
  return line.isNotEmpty && line.length <= 60 && !line.contains('\n') && !RegExp(r'[.;:,!?。；：]$').hasMatch(line);
}

List<ContractClause> _trimmed(String text, int start, int end, {required bool isTerm}) {
  while (start < end && text[start].trim().isEmpty) {
    start++;
  }
  while (end > start && text[end - 1].trim().isEmpty) {
    end--;
  }
  return start < end ? [ContractClause(start, end, isTerm: isTerm)] : const [];
}
