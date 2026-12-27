/// Hides names, amounts, dates, contacts, addresses and numbers in a contract, on this device.
///
/// The search works by patterns: it can miss a name and can hide an ordinary word. That is why [Redaction] keeps what
/// was hidden and what it was not sure about, and the user sees the text before it is sent.
library;

import 'contract_words.dart';

enum HiddenKind {
  name('NAME'),
  amount('AMOUNT'),
  date('DATE'),
  email('EMAIL'),
  phone('PHONE'),
  link('LINK'),
  address('ADDRESS'),
  number('NUMBER');

  const HiddenKind(this.label);

  final String label;
}

/// One thing that was hidden: every form it has in the contract stands for the same [placeholder].
class HiddenValue {
  HiddenValue(this.kind, this.value, this.placeholder);

  final HiddenKind kind;

  /// The first form found, as the contract writes it.
  final String value;
  final String placeholder;
}

class _Span {
  _Span(this.start, this.end, this.hidden);

  final int start;
  final int end;
  final HiddenValue hidden;
}

/// The contract with its hidden values. [keep] and [hide] are the user's corrections.
class Redaction {
  Redaction._(this.text, this._spans, this.hidden, this.unsure);

  final String text;
  final List<_Span> _spans;

  /// What is hidden, in the order of the text.
  final List<HiddenValue> hidden;

  /// Capitalized words that may be a name and were left visible.
  final List<String> unsure;

  /// Searches the whole [text], so that one name has one placeholder in every clause. Values in [keep] stay visible,
  /// phrases in [hide] are hidden as names wherever they stand, whatever their case.
  factory Redaction.of(String text, {Set<String> keep = const {}, Set<String> hide = const {}}) =>
      _Search(text, keep, hide).run();

  /// What leaves the device for the part [start]..[end]: a hidden value that only touches the part is hidden too.
  String outgoing(int start, int end) {
    final out = StringBuffer();
    var at = start;
    for (final span in _spans) {
      if (span.end <= start || span.start >= end) continue;
      if (span.start > at) out.write(text.substring(at, span.start));
      out.write(span.hidden.placeholder);
      at = span.end;
    }
    if (at < end) out.write(text.substring(at, end));
    return out.toString();
  }

  /// Puts the hidden values back into an answer that names the placeholders. For the screen only.
  String restore(String answer) => answer.replaceAllMapped(
      RegExp(r'\[[A-Z]+_\d+\]'), (m) => _byPlaceholder[m[0]] ?? m[0]!);

  late final Map<String, String> _byPlaceholder = {for (final h in hidden) h.placeholder: h.value};
}

// Between two words: spaces, or one line break inside a paragraph.
const _gap = r'(?: +| *\n *)';
const _opt = r'(?: *\n? *)';
const _before = r'(?<![\p{L}\p{M}\p{N}_])';
const _after = r'(?![\p{L}\p{M}\p{N}_])';
const _cap = r"(?:\p{Lu}[\p{L}\p{M}\p{N}'’\-]*)";

RegExp _re(String pattern, {bool caseSensitive = true}) =>
    RegExp(pattern, unicode: true, multiLine: true, caseSensitive: caseSensitive);

const _months = r'(?:jan(?:uary)?|feb(?:ruary)?|mar(?:ch)?|apr(?:il)?|may|june?|july?|aug(?:ust)?|sept?(?:ember)?|'
    r'oct(?:ober)?|nov(?:ember)?|dec(?:ember)?|enero|febrero|marzo|abril|mayo|junio|julio|agosto|sep?tiembre|octubre|'
    r'noviembre|diciembre|январ[ья]|феврал[ья]|марта?|апрел[ья]|ма[йя]|июн[ья]|июл[ья]|августа?|сентябр[ья]|'
    r'октябр[ья]|ноябр[ья]|декабр[ья]|januar|februar|märz|mai|juni|juli|oktober|dezember)';

const _currency = r'(?:US\$|C\$|A\$|[$€£¥₽₴₸₹]|(?:USD|EUR|GBP|CHF|RUB|RUR|CAD|AUD|JPY|CNY|UAH|KZT|PLN|SEK|NOK|DKK|CZK|USDT|USDC|BTC|ETH)'
    r'(?![\p{L}\p{N}])|(?:(?:US |U\.S\. )?dollars?|euros?|pounds? sterling|pounds?|francs?|руб(?:лей|лях|лями|ля|ль|\.)?|'
    r'доллар(?:ов|а|ы)?|евро|d[oó]lares|libras)(?![\p{L}\p{N}]))';
const _digits = r"(?:\d{1,3}(?:[ .,'’]\d{3})+(?:[.,]\d{1,2})?|\d+(?:[.,]\d+)?)";
const _scale = r'(?: ?(?:k|m|mln|bn|thousand|million|billion|тыс\.?|тысяч[аи]?|млн\.?|миллион(?:а|ов)?|mil|millones|millón)(?![\p{L}\p{N}]))?';
const _numberWord = r'(?:one|two|three|four|five|six|seven|eight|nine|ten|eleven|twelve|thirteen|fourteen|fifteen|sixteen|'
    r'seventeen|eighteen|nineteen|twenty|thirty|forty|fifty|sixty|seventy|eighty|ninety|hundred|thousand|million|'
    r'uno|una?|dos|tres|cuatro|cinco|seis|siete|ocho|nueve|diez|veinte|treinta|cuarenta|cincuenta|sesenta|setenta|ochenta|'
    r'noventa|cien(?:to)?|(?:dos|tres|cuatro|quin|seis|sete|ocho|nove)c?ient[oa]s|mil|'
    r'один|одна|два|две|три|четыре|пять|шесть|семь|восемь|девять|десять|[а-я]+надцать|двадцать|тридцать|сорок|'
    r'пятьдесят|шестьдесят|семьдесят|восемьдесят|девяносто|сто|двести|триста|четыреста|[а-я]+сот|тысяч[аи]?|миллион(?:а|ов)?)';

const _companyForm = r'(?:Incorporated|Inc|L\.?L\.?C|L\.?L\.?P|L\.?P|Ltd|Limited|PLC|Corporation|Corp|Co|GmbH|mbH|UG|AG|KG|OHG|e\.K|'
    r'S\.? ?L\.? ?U|S\.? ?L|S\.? ?A\.? ?S|S\.? ?A\.? ?R\.? ?L|S\.? ?A|S\.?r\.?l|S\.?p\.?A|B\.?V|N\.?V|Oy|AB|A/S|ApS|AS|Sp\. ?z ?o\.? ?o|'
    r's\.r\.o|d\.o\.o|OÜ|SIA|UAB|Pty\.? Ltd|Pte\.? Ltd|FZ-?LLC|FZE|INCORPORATED|INC|LTD|LIMITED|CORPORATION|CORP|GMBH)';

/// What has a fixed shape, in the order of trust: an earlier pattern keeps its place in the text.
final _shapes = <(HiddenKind, RegExp)>[
  (HiddenKind.email, _re(r'[\p{L}\p{N}._%+\-]+@[\p{L}\p{N}\-]+(?:\.[\p{L}\p{N}\-]+)+')),
  (HiddenKind.link, _re(r'(?:https?://|www\.)[^\s<>"”»)]+[^\s<>"”»).,;:]', caseSensitive: false)),
  (HiddenKind.link, _re('$_before(?:[\\p{L}\\p{N}\\-]+\\.)+(?:com|net|org|io|dev|co|app|ai|me|info|biz|agency|studio|design|eu|uk|de|es|fr|it|ru|рф|us|ca)$_after(?:/[^\\s<>")]*)?', caseSensitive: false)),
  (HiddenKind.link, _re(r'(?<![\p{L}\p{N}_.])@[A-Za-z][A-Za-z0-9_.]{2,}')),
  (HiddenKind.number, _re('$_before(?:0x[0-9a-fA-F]{40,64}|bc1[a-z0-9]{20,80}|[13T][1-9A-HJ-NP-Za-km-z]{25,34})$_after')),
  (HiddenKind.number, _re('$_before[A-Z]{2}\\d{2}(?: ?[A-Z0-9]{4}){2,7}(?: ?[A-Z0-9]{1,4})?$_after')),
  (HiddenKind.date, _re('$_before\\d{4}[-./]\\d{1,2}[-./]\\d{1,2}(?:T[\\d:.]+Z?)?$_after')),
  (HiddenKind.date, _re('$_before\\d{1,2}([-./])\\d{1,2}\\1(?:\\d{4}|\\d{2})$_after')),
  (HiddenKind.date, _re('$_before$_months\\.?$_gap\\d{1,2}(?:st|nd|rd|th)?(?:$_opt,?$_opt(?:19|20)\\d{2})?$_after', caseSensitive: false)),
  (HiddenKind.date, _re('$_before[«"“]?\\d{1,2}(?:st|nd|rd|th|º|\\.)?[»"”]?$_gap(?:day of |de |of )?$_months\\.?(?:$_opt,?$_opt(?:de |del )?(?:19|20)\\d{2}(?: ?г(?:ода|\\.)?)?)?$_after', caseSensitive: false)),
  (HiddenKind.date, _re('$_before$_months\\.?$_gap(?:de |del )?(?:19|20)\\d{2}$_after', caseSensitive: false)),
  (HiddenKind.amount, _re('(?<![\\p{L}\\p{N}])$_currency$_opt$_digits(?!x)$_scale', caseSensitive: false)),
  (HiddenKind.amount, _re('$_before$_digits(?= ?(?:/|per |an |в |за |por |pro |par ) ?(?:hour|hr|h|day|week|month|year|час|день|неделю|месяц|hora|día|mes|Stunde|Tag|heure|jour)$_after)', caseSensitive: false)),
  (HiddenKind.amount, _re('$_before$_digits$_scale(?:$_opt\\([^()\\n]{3,90}\\))?$_opt$_currency', caseSensitive: false)),
  (HiddenKind.amount, _re('$_before$_numberWord(?:(?:$_gap|-)(?:and |y |и )?$_numberWord)*$_gap(?:\\([^()\\n]{1,30}\\)$_opt)?$_currency', caseSensitive: false)),
  (HiddenKind.amount, _re('(?<=$_before(?:pays?|paid|fee|total|sum|price|deposit|amount|rate|retainer|budget|платит|сумма|цена|стоимость|аванс|precio|importe|tarifa|preis|honorar|prix)(?: of| is| de| von|:| =)? {1,2})(?:$_digits|$_numberWord(?:(?: |-)(?:and |y |и )?$_numberWord)*)$_after(?![.,]?\\d|$_opt(?:%|percent|per cent|процент|por ciento|days?|weeks?|months?|hours?|дн|недел|месяц|час|días|horas|meses|Tage))', caseSensitive: false)),
  (HiddenKind.number, _re('$_before(?:VAT|EIN|SSN|TIN|NIF|CIF|NIE|DNI|HRB|UTR|passport|паспорт|ИНН|КПП|ОГРНИП|ОГРН|БИК|СНИЛС|account|acct|contract no|reg(?:istration)? no|company no|№)(?:$_gap(?:no|number|id|nr|номер|серия|reg))?[.:# №]{0,4}(?=[\\p{L}\\p{N}\\-/]*\\d)[\\p{L}\\p{N}](?:[\\p{L}\\p{N}\\-/]| (?=\\d)){2,24}$_after', caseSensitive: false)),
  (HiddenKind.phone, _re('(?<![\\p{L}\\p{N}])(?:\\+\\d[\\d ()./\\-]{6,}\\d|\\(\\d{3}\\) ?\\d{3}[- ]\\d{4}|\\d{3}[-.]\\d{3}[-.]\\d{4}|8 ?\\(?\\d{3}\\)?[ -]?\\d{3}[ -]?\\d{2}[ -]?\\d{2})$_after')),
  (HiddenKind.number, _re('$_before\\d{2,3}-\\d{2}-\\d{4}$_after|$_before\\d{2}-\\d{7}$_after')),
];

/// Numbers without a label or a currency: searched after the addresses, or a postal code would pass for a sum.
final _bareNumbers = <(HiddenKind, RegExp)>[
  (HiddenKind.number, _re('$_before(?:[A-Z]{1,3})?\\d(?:[ \\-]?\\d){7,}[A-Z]?$_after')),
  (HiddenKind.amount, _re('(?<![\\p{L}\\p{N}_.,])\\d{1,3}(?:[ .,\'’]\\d{3})+(?:[.,]\\d{1,2})?(?![\\p{L}\\p{N}_])(?!%)')),
  (HiddenKind.number, _re('$_before\\d{6,}$_after')),
  // A bare number of four or five digits is a sum unless it is a year or the number of a law or a standard.
  (HiddenKind.amount, _re('(?<!(?:§|section|sec\\.|article|art\\.|code|act|law|iso|rfc|ст\\.|стать[а-яё]*|закон[а-я]*|№|artículo|ley) {0,2}(?:[-–] ?)?)(?<![\\p{L}\\p{N}_.,/\\-])(?!(?:19|20)\\d{2}(?!\\d))\\d{4,5}(?:[.,]\\d{1,2})?(?![\\p{L}\\p{N}_/\\-]|[.,]\\d| ?%)', caseSensitive: false)),
];

const _streetEn = r'(?:Street|St|Avenue|Ave|Road|Rd|Lane|Ln|Drive|Dr|Boulevard|Blvd|Court|Ct|Way|Square|Sq|Place|Pl|Terrace|Parkway|Pkwy|Highway|Hwy|Close|Row|Broadway)';
const _city = r"(?:\p{Lu}[\p{L}\p{M}'’\-]+)";
final _addresses = <RegExp>[
  _re('$_before\\d{1,5}(?:[-–/]\\d{1,5})?[A-Za-z]?$_gap(?:(?:[NSEW]\\.?|$_cap|\\d{1,3}(?:st|nd|rd|th))$_gap){0,4}$_streetEn$_after\\.?(?:,?$_opt(?:Suite|Ste|Apt|Apartment|Unit|Floor|Fl|Room|#)\\.?$_opt[\\p{L}\\p{N}\\-]+)?(?:,$_opt$_city(?: $_city){0,2}){0,2}(?:,?$_opt(?:[A-Z]{2} )?\\d{5}(?:-\\d{4})?|,?$_opt[A-Z]{1,2}\\d[A-Z\\d]? ?\\d[A-Z]{2})?'),
  _re('$_before[A-Z]{1,2}\\d[A-Z\\d]? \\d[A-Z]{2}$_after'),
  _re('$_before$_cap(?: $_cap){0,2}, [A-Z]{2} \\d{5}(?:-\\d{4})?$_after'),
  _re('$_before(?:P\\.? ?O\\.? Box)$_gap\\d+$_after', caseSensitive: false),
  _re('$_before(?:\\p{Lu}[\\p{L}\\-]*(?:straße|strasse|str\\.|platz|allee|gasse|weg)|\\p{Lu}[\\p{L}\\-]+$_gap(?:Straße|Strasse|Str\\.|Platz|Allee))$_gap\\d{1,4} ?[a-z]?$_after(?:,?$_opt\\d{4,5}$_gap$_cap(?: $_cap)?)?'),
  _re('$_before(?:\\d{1,4}(?: bis| ter)?,? +)?(?:Calle|C/|Avenida|Avda\\.?|Av\\.|Plaza|Paseo|Carrer|[Rr]ue|[Aa]venue|[Bb]oulevard|[Pp]lace|[Qq]uai|Via|Viale)$_opt(?:(?:de|del|la|las|los|el|di|du|des)$_gap)*$_cap(?:$_gap(?:(?:de|del|la|y)$_gap)*$_cap){0,3}(?:,?$_opt(?:n[.ºo°]{0,2} ?)?\\d{1,4}[ºª]?[A-Za-z]?$_after)?(?:,?$_opt\\d{5}$_gap$_cap(?: $_cap)?)?'),
  _re('$_before(?:\\d{6},?$_opt)?(?:(?:г\\.|город|гор\\.|ул\\.|улица|улице|проспект|просп\\.|пр-т|пр\\.|пер\\.|переулок|наб\\.|набережная|шоссе|ш\\.|бульвар|б-р|пл\\.|площадь|д\\.|дом|корп\\.|к\\.|стр\\.|строение|кв\\.|квартира|оф\\.|офис|пом\\.)$_opt(?:\\d+[\\p{L}/\\-\\d]*|[«"]?$_cap[»"]?(?:$_gap$_cap){0,2}))(?:,?$_opt(?:г\\.|город|гор\\.|ул\\.|улица|проспект|просп\\.|пр-т|пер\\.|переулок|наб\\.|набережная|шоссе|бульвар|пл\\.|площадь|д\\.|дом|корп\\.|к\\.|стр\\.|строение|кв\\.|квартира|оф\\.|офис|пом\\.)$_opt(?:\\d+[\\p{L}/\\-\\d]*|[«"]?$_cap[»"]?(?:$_gap$_cap){0,2}))*'),
];
final _addressLabel = _re(r'^ *(?:[\p{L}’\x27]+ ){0,3}(?:address|домашний адрес|адрес|dirección|domicilio|anschrift)[^:\n]{0,30}: *(\S[^\n]{3,160})$', caseSensitive: false);

// "Name: jane doe" hides the value in any case; "Client: ..." only when it starts like a name.
final _nameLabel = _re(r'^ *(?:[\p{L}’\x27]+ ){0,2}(?:name|print name|signature|signed|signed by|by|attn|attention|contact person|ф\.? ?и\.? ?о\.?|имя|подпись|nombre|firma|firmado por) *: *(?:/s/ *)?([^\n,;:_(]{2,80})', caseSensitive: false);
final _partyLabel = _re('^ *(?:the )?(?:client|customer|company|contractor|consultant|freelancer|designer|developer|supplier|provider|licensor|licensee|agency|employer|заказчик|исполнитель|подрядчик|клиент|лицензиар|лицензиат|cliente|contratista|proveedor|prestador|empresa|auftraggeber|auftragnehmer|prestataire) *: *([^\\n,;:_(]{2,80})', caseSensitive: false);
// between acme studio ("Client")
final _definedParty = _re('$_before(?:between|and|by|with|между|entre|con|y|и|с)$_gap([^,;()\\n]{2,80}?)$_opt,?$_opt\\((?:the |hereinafter |hereafter |collectively |"|“|«|\'|далее|en adelante|el |la )', caseSensitive: false);

final _partyRole = _re('[^\\p{L}]*(?:(?:the|el|la|далее|en adelante|hereinafter|as)[^\\p{L}]+)*(?:client|customer|company|contractor|consultant|freelancer|designer|developer|supplier|provider|licensor|licensee|agency|employer|buyer|seller|заказчик|исполнитель|подрядчик|клиент|cliente|contratista|proveedor|prestador)', caseSensitive: false);

final _companyTail = _re('$_gap?,?$_gap?$_companyForm$_after\\.?');
final _company = _re('$_before(?:[\\p{Lu}\\p{N}][\\p{L}\\p{M}\\p{N}&.\'’+\\-]*$_gap(?:(?:&|of|de|von|van|der)$_gap)?){0,5}[\\p{L}\\p{N}][\\p{L}\\p{M}\\p{N}&.\'’+\\-]*,?$_gap$_companyForm$_after\\.?');
final _russianCompany = _re('$_before(?:ООО|ОАО|ЗАО|ПАО|НАО|АО|АНО|НКО|ТОО|[Оо]бществ\\p{L}+ с ограниченной ответственностью|[Аа]кционерн\\p{L}+ обществ\\p{L}+)$_gap(?:[«"“][^»"”\\n]{1,80}[»"”]|$_cap(?:$_gap$_cap){0,3})');
final _russianTrader = _re('$_before(?:ИП|[Ии]ндивидуальн\\p{L}+ предпринимател\\p{L}+|самозанят\\p{L}+|гражданин\\p{L}*|гражданк\\p{L}+)$_gap((?:\\p{Lu}\\.|$_cap)(?:$_opt(?:\\p{Lu}\\.|$_cap)){0,3})');
final _titled = _re('$_before(?:Mr|Mrs|Ms|Miss|Mx|Dr|Prof|Sr|Sra|Don|Doña|D\\.ª|Herr|Frau|M\\.|Mme|г-н|г-жа|господин\\p{L}*|госпож\\p{L}+)\\.?$_gap($_cap(?:$_gap$_cap){0,2})');
final _quotedName = _re('[«“"]([^«»“”"\\n]{2,60})[»”"]');

const _joiner = '(?:de la|de los|de|del|la|da|dos|di|van der|van den|van|von|der|den|af|ter|bin|al|of|&|y)';
// A name does not run over a line break: a signature block is a list of lines.
final _capitalized = _re('$_before(?:(?:van der|van den|van|von) +(?=\\p{Lu}))?(?:\\p{Lu}\\.(?: ?\\p{Lu}\\.)* *(?=\\p{Lu})|$_cap +(?:(?:$_joiner) +)?)*(?:\\p{Lu}\\.(?: ?\\p{Lu}\\.)?|$_cap$_after)');
final _heading = _re(
    r'^ *(?:(?:section|article|clause|cláusula|artículo|статья|раздел) *)?\d{1,2}(?:\.\d{1,2})*[.)] +([^.:;,—\n]{2,70})(?:[.:—] +\S|$)',
    caseSensitive: false);
final _initialsAfter = _re(r' ?\p{Lu}\.(?: ?\p{Lu}\.){0,2}');
final _initialsBefore = _re(r'[\p{L}\p{N},(] ?((?:\p{Lu}\. ?){1,3})$');
final _word = _re(r"[\p{L}\p{M}\p{N}'’\-]+");
final _spaces = RegExp(r'\s+');
final _possessive = RegExp(r"['’]s$");
final _contraction = RegExp(r"'(?:s|ll|re|ve|d|m|t)?$");

// Russian names change their ending: Иванов, Иванова, Ивановым.
final _russianWord = RegExp(r'^[а-яё\-]{4,}$', caseSensitive: false);
final _russianEnding = RegExp(r'(?:[аяоеёуюыиьй]|ий|ая|ый|ой|ою|ым|ом|ем|им|ого|ому)$', caseSensitive: false);
String _stem(String word) => _russianWord.hasMatch(word) ? word.replaceFirst(_russianEnding, '') : word;

class _Search {
  _Search(this.text, this.keep, this.hide);

  final String text;
  final Set<String> keep;
  final Set<String> hide;

  final _spans = <_Span>[];
  final _values = <String, HiddenValue>{};
  final _counts = <HiddenKind, int>{};
  final _unsure = <String>{};

  /// Words the contract also writes in lower case, outside of what is hidden: "acme" in an e-mail is not a word.
  Set<String> _lower = const {};
  late final Set<String> _kept = keep.map(_key).toSet();

  Redaction run() {
    for (final phrase in hide) {
      final key = phrase.trim();
      if (key.isNotEmpty) _everywhere(key, _hiddenFor(HiddenKind.name, key), anyCase: true);
    }
    for (final (kind, pattern) in _shapes) {
      _all(pattern, kind);
    }
    for (final m in _addressLabel.allMatches(text)) {
      _mark(m.end - m[1]!.length, m.end, HiddenKind.address);
    }
    for (final pattern in _addresses) {
      _all(pattern, HiddenKind.address);
    }
    for (final (kind, pattern) in _bareNumbers) {
      _all(pattern, kind);
    }
    _names();
    _joinNeighbours();
    final hidden = <HiddenValue>[];
    for (final span in _spans) {
      if (!hidden.contains(span.hidden)) hidden.add(span.hidden);
    }
    return Redaction._(text, _spans, _renumbered(hidden), _unsure.where(_stillVisible).toList());
  }

  /// "[NAME_1] [NAME_1]" is one name written in two words.
  void _joinNeighbours() {
    _spans.sort((a, b) => a.start.compareTo(b.start));
    for (var i = _spans.length - 1; i > 0; i--) {
      final a = _spans[i - 1], b = _spans[i];
      if (identical(a.hidden, b.hidden) && RegExp(r'^[ ,.\-]*$').hasMatch(text.substring(a.end, b.start))) {
        _spans
          ..[i - 1] = _Span(a.start, b.end, a.hidden)
          ..removeAt(i);
      }
    }
  }

  void _names() {
    final found = <String>{};
    void name(int start, int end) {
      final trimmed = _trimWords(start, end);
      if (trimmed == null) return;
      final value = text.substring(trimmed.$1, trimmed.$2);
      if (_mark(trimmed.$1, trimmed.$2, HiddenKind.name)) found.add(value);
    }

    for (final m in _russianCompany.allMatches(text)) {
      if (_mark(m.start, m.end, HiddenKind.name)) found.add(m[0]!);
    }
    for (final m in _company.allMatches(text)) {
      // "The Company Limited"-like runs of ordinary words are not a name.
      final trimmed = _trimWords(m.start, m.end);
      if (trimmed == null) continue;
      final tail = _companyTail.allMatches(text.substring(trimmed.$1, m.end)).lastOrNull;
      if (tail != null && _isContractPhrase(text.substring(trimmed.$1, trimmed.$1 + tail.start))) continue;
      if (_mark(trimmed.$1, m.end, HiddenKind.name)) found.add(text.substring(trimmed.$1, m.end));
    }
    for (final pattern in [_russianTrader, _titled]) {
      for (final m in pattern.allMatches(text)) {
        name(m.end - m[1]!.length, m.end);
      }
    }
    for (final (pattern, anyCase) in [(_nameLabel, true), (_partyLabel, false)]) {
      for (final m in pattern.allMatches(text)) {
        // "Client: Acme" and "Name: jane doe", but not "Client: pays the invoice on time".
        final value = m[1]!.trim();
        final words = value.split(_spaces);
        final inLowerCase = words.length <= 3 && !words.any(_isContractWord);
        if (words.length > 5 || !anyCase && !_startsLikeName(value) && !inLowerCase) continue;
        name(m.end - m[1]!.length, m.end);
      }
    }
    for (final m in _definedParty.allMatches(text)) {
      final at = m.start + m[0]!.indexOf(m[1]!, m[0]!.indexOf(_spaces));
      // "and associated documentation files (the "Software")" defines a thing; "acme studio ("Client")" is a party.
      final party = _startsLikeName(m[1]!) || _partyRole.matchAsPrefix(text, m.end) != null;
      if (party && !_isContractPhrase(m[1]!)) name(at, at + m[1]!.length);
    }
    // Every other mention of the parties first, then the names nobody introduced.
    _repeat(found);
    _lower = {
      for (final m in _word.allMatches(text))
        if (m[0]!.toLowerCase() == m[0] && !_covered(m.start, m.end)) m[0]!,
    };
    found.clear();
    for (final m in _capitalized.allMatches(text)) {
      for (final (start, end) in _open(m.start, m.end)) {
        _capitalizedRun(start, end, name);
      }
    }
    for (final m in _quotedName.allMatches(text)) {
      // ("Client") defines a word; «Ромашка» is somebody.
      final value = m[1]!;
      if (value.split(_spaces).length <= 5 && _startsLikeName(value) && !_isOrdinary(value)) name(m.start + 1, m.end - 1);
    }
    _repeat(found);
  }

  /// A run of capitalized words: hidden when one of them is not a contract word, unless it is a heading.
  void _capitalizedRun(int start, int end, void Function(int, int) name) {
    for (final place in jurisdictions) {
      final at = text.substring(start, end).toLowerCase().replaceAll('\n', ' ').indexOf(place);
      if (at < 0) continue;
      if (at > 0) _capitalizedRun(start, start + at, name);
      if (start + at + place.length < end) _capitalizedRun(start + at + place.length, end, name);
      return;
    }
    final trimmed = _trimWords(start, end);
    if (trimmed == null) return;
    final (from, to) = trimmed;
    final value = text.substring(from, to);
    final words = _word.allMatches(value).map((m) => m[0]!).toList();
    final unknown = words.where((w) => !_isKnown(w)).toList();
    if (unknown.isEmpty) {
      if (words.length > 1 && words.any((w) => !_isContractWord(w))) _unsure.add(_oneLine(value));
      return;
    }
    final single = words.length == 1 && !value.contains('.');
    if (_inHeading(from) || single && (_startsSentence(from) || _isLabel(from, to) || _looksGerman || value.length < 2)) {
      // A disclaimer in capitals is not a list of names; a title may be.
      if (value == value.toUpperCase() && _lineLength(from) > 80) return;
      _unsure.addAll(unknown.map((w) => w.replaceFirst(_possessive, '')).where((w) => w.length > 1));
      return;
    }
    name(from, to);
  }

  /// The same person or company again: the full form, the company without its legal form, one word of the name.
  void _repeat(Set<String> found) {
    final names = found.toList()..sort((a, b) => b.length.compareTo(a.length));
    for (final value in names) {
      final hidden = _values[_key(value)];
      if (hidden == null) continue;
      // Written in lower case where it was introduced: look for it in lower case everywhere.
      final anyCase = !_startsLikeName(value);
      _everywhere(value, hidden, anyCase: anyCase);
      final core = value
          .replaceFirst(_re('^(?:ООО|ОАО|ЗАО|ПАО|НАО|АО|АНО|НКО|ТОО)$_gap', caseSensitive: false), '')
          .replaceAll(RegExp('[«»“”"]'), '')
          .replaceFirst(_re('$_gap?,?$_gap?$_companyForm\\.?\$'), '')
          .trim();
      if (core.length > 1 && core != value && !_isOrdinary(core)) _everywhere(core, hidden, anyCase: anyCase);
      for (final m in _word.allMatches(core)) {
        final word = m[0]!;
        for (final part in {word, ...word.split('-').where((p) => p.length > 3)}) {
          if (part.length > 2 && !_isKnown(part)) _everywhere(part, hidden, anyCase: anyCase);
        }
      }
    }
  }

  void _everywhere(String phrase, HiddenValue hidden, {bool anyCase = false}) {
    if (_kept.contains(_key(hidden.value))) return;
    final words = phrase.split(_spaces);
    final parts = [
      for (final w in words)
        if (_russianWord.hasMatch(w)) '${_escape(_stem(w))}\\p{L}{0,3}' else _escape(w),
    ];
    final edge = RegExp(r'[\p{L}\p{N}]$', unicode: true).hasMatch(words.last) ? _after : '';
    for (final m in _re('$_before${parts.join(_gap)}$edge', caseSensitive: false).allMatches(text)) {
      if (!anyCase && !_startsLikeName(m[0]!)) continue;
      _add(m.start, m.end, hidden);
    }
  }

  void _all(RegExp pattern, HiddenKind kind) {
    for (final m in pattern.allMatches(text)) {
      _mark(m.start, m.end, kind);
    }
  }

  bool _mark(int start, int end, HiddenKind kind) {
    while (end > start && ' \n,;'.contains(text[end - 1])) {
      end--;
    }
    if (kind == HiddenKind.name) end -= _possessive.firstMatch(text.substring(start, end))?.group(0)!.length ?? 0;
    if (start >= end || _covered(start, end)) return false;
    final value = text.substring(start, end);
    if (_kept.contains(_key(value))) return false;
    final known = kind == HiddenKind.name ? _knownAs(value) : null;
    _add(start, end, known ?? _hiddenFor(kind, value));
    return known == null;
  }

  /// The name already found that [value] is a part of: "Lucía Ferrer" after "Lucía Ferrer Montalbán".
  HiddenValue? _knownAs(String value) {
    Set<String> parts(String name) => {
          for (final m in _word.allMatches(name.toLowerCase()))
            for (final part in m[0]!.split('-'))
              if (part.length > 1 && !_isContractWord(part)) _stem(part),
        };
    final words = parts(value);
    if (words.isEmpty || _values.containsKey(_key(value))) return null;
    for (final hidden in _values.values) {
      if (hidden.kind == HiddenKind.name && parts(hidden.value).containsAll(words)) return hidden;
    }
    return null;
  }

  /// The parts of start..end that are not hidden yet, without the spaces around them.
  List<(int, int)> _open(int start, int end) {
    final inside = _spans.where((s) => s.end > start && s.start < end).toList()..sort((a, b) => a.start.compareTo(b.start));
    final open = <(int, int)>[];
    void part(int from, int to) {
      while (from < to && text[from].trim().isEmpty) {
        from++;
      }
      while (to > from && text[to - 1].trim().isEmpty) {
        to--;
      }
      if (from < to && RegExp(r'[\p{L}\p{N}]', unicode: true).hasMatch(text.substring(from, to))) open.add((from, to));
    }

    var at = start;
    for (final s in inside) {
      if (s.start > at) part(at, s.start);
      if (s.end > at) at = s.end;
    }
    if (at < end) part(at, end);
    return open;
  }

  void _add(int start, int end, HiddenValue hidden) {
    if (hidden.kind == HiddenKind.name) {
      // Initials go with the name: "Иванову П.С.", "J. Smith".
      end += _initialsAfter.matchAsPrefix(text, end)?.group(0)!.length ?? 0;
      final before = _initialsBefore.firstMatch(text.substring(start > 9 ? start - 9 : 0, start));
      if (before != null) start -= before[1]!.length;
    }
    // An address holds its own postal code; one placeholder is enough.
    if (hidden.kind == HiddenKind.address) _spans.removeWhere((s) => s.start >= start && s.end <= end);
    for (final (from, to) in _open(start, end)) {
      _spans.add(_Span(from, to, hidden));
    }
  }

  bool _covered(int start, int end) => _spans.any((s) => s.start <= start && s.end >= end);

  HiddenValue _hiddenFor(HiddenKind kind, String value) => _values.putIfAbsent(_key(value), () {
        final n = _counts[kind] = (_counts[kind] ?? 0) + 1;
        return HiddenValue(kind, _oneLine(value), '[${kind.label}_$n]');
      });

  /// Numbers the placeholders in the order of the text, so that the numbers say nothing about the search.
  List<HiddenValue> _renumbered(List<HiddenValue> hidden) {
    final counts = <HiddenKind, int>{};
    final fresh = {
      for (final h in hidden)
        h: HiddenValue(h.kind, h.value, '[${h.kind.label}_${counts[h.kind] = (counts[h.kind] ?? 0) + 1}]'),
    };
    for (var i = 0; i < _spans.length; i++) {
      _spans[i] = _Span(_spans[i].start, _spans[i].end, fresh[_spans[i].hidden]!);
    }
    return fresh.values.toList();
  }

  bool _stillVisible(String phrase) =>
      _re('$_before${_escape(phrase).replaceAll(' ', _gap)}$_after')
          .allMatches(text)
          .any((m) => !_covered(m.start, m.end));

  /// Drops contract words from both ends: "The Client Acme" is about Acme.
  (int, int)? _trimWords(int start, int end) {
    final words = _word.allMatches(text.substring(start, end)).toList();
    var first = 0, last = words.length - 1;
    // An initial is a part of the name even where the letter is a word: "Петровой М.И."
    bool drop(RegExpMatch w) =>
        _isContractWord(w[0]!) && !(w.end - w.start == 1 && text.startsWith('.', start + w.end) && _startsLikeName(w[0]!));
    while (first <= last && drop(words[first])) {
      first++;
    }
    while (last >= first && drop(words[last])) {
      last--;
    }
    if (first > last) return null;
    // Keep the dot of a final initial or a legal form.
    var to = start + words[last].end;
    if (last == words.length - 1) to = end;
    return (start + words[first].start, to);
  }

  bool _isContractWord(String word) {
    final w = word.toLowerCase().replaceAll('’', "'").replaceFirst(_contraction, '');
    if (contractWords.contains(w) || w.endsWith('s') && contractWords.contains(w.substring(0, w.length - 1))) return true;
    if (RegExp(r'^\d+(?:st|nd|rd|th)?$').hasMatch(w)) return true;
    if (!RegExp(r'^[а-яё\-]+$').hasMatch(w)) {
      return w.contains('-') && w.split('-').every((part) => part.isEmpty || contractWords.contains(part));
    }
    for (var n = w.length; n > 0; n--) {
      // A short stem must be the whole word: "и" is not the beginning of "Иванов".
      if (contractStems.contains(w.substring(0, n)) && (n == w.length || n >= 3 && w.length - n <= 5)) return true;
    }
    return false;
  }

  bool _isKnown(String word) => _isContractWord(word) || _lower.contains(word.toLowerCase());

  bool _isContractPhrase(String phrase) => _word.allMatches(phrase).every((m) => _isContractWord(m[0]!));

  bool _isOrdinary(String phrase) => _word.allMatches(phrase).every((m) => _isKnown(m[0]!));

  bool _startsLikeName(String phrase) => _re(r'^[^\p{L}\p{N}]*(?:\p{Lu}|\p{Lo}|\p{N})').hasMatch(phrase);

  /// The words between a clause number and its first stop, or a line written in capitals.
  bool _inHeading(int at) {
    final from = text.lastIndexOf('\n', at - 1 < 0 ? 0 : at - 1) + 1;
    final next = text.indexOf('\n', at);
    final line = text.substring(from > at ? 0 : from, next < 0 ? text.length : next);
    if (line.length > 3 && line == line.toUpperCase() && line.trim().contains(' ')) return true;
    // "3. Payment Terms. Client pays" and "3. Payment Terms", but not "3. Acme pays on delivery."
    final heading = _heading.firstMatch(line);
    return heading != null && at - from < heading.end && heading[1]!.split(' ').length <= 6;
  }

  int _lineLength(int at) {
    final next = text.indexOf('\n', at);
    return (next < 0 ? text.length : next) - text.lastIndexOf('\n', at == 0 ? 0 : at - 1);
  }

  /// "Address:" at the beginning of a line.
  bool _isLabel(int from, int to) =>
      text.substring(text.lastIndexOf('\n', from == 0 ? 0 : from - 1) + 1, from).trim().isEmpty &&
      RegExp(r'^\.? *:').hasMatch(text.substring(to, to + 4 > text.length ? text.length : to + 4));

  bool _startsSentence(int at) {
    final before = text.substring(at > 12 ? at - 12 : 0, at).trimRight();
    if (before.isEmpty || at == 0) return true;
    if (text.substring(before.length < at ? at - (at > 12 ? 12 : at) + before.length : at, at).contains('\n\n')) return true;
    return RegExp(r'(?:[.!?;•*–—]|^\d{1,2}[.)]|\n\d{1,2}(?:\.\d{1,2})*[.)]?|\([a-z\d]{1,3}\))$').hasMatch(before);
  }

  /// German writes every noun with a capital: a single capitalized word says nothing there.
  late final bool _looksGerman = () {
    final all = _word.allMatches(text).length;
    final german = _re('$_before(?:der|die|das|und|nicht|werden|auftraggeber|auftragnehmer|vertrag|für|ist|wird|durch)$_after', caseSensitive: false).allMatches(text).length;
    return all > 20 && german / all > 0.08;
  }();

  // In a Unicode pattern an escaped hyphen is an error.
  static String _escape(String value) => RegExp.escape(value).replaceAll(r'\-', '-');

  static String _oneLine(String value) => value.replaceAll(_spaces, ' ').trim();

  static String _key(String value) => _oneLine(value).toLowerCase();
}

/// What the user should know about this contract before trusting the search: a key of the app's texts, or null.
String? searchLimit(String text) {
  if (_uncased.hasMatch(text)) {
    return 'limitScript';
  }
  if (_Search(text, const {}, const {})._looksGerman) {
    return 'limitGerman';
  }
  return null;
}

final _uncased = _re(
    r'[\p{Script=Han}\p{Script=Hiragana}\p{Script=Katakana}\p{Script=Hangul}\p{Script=Arabic}\p{Script=Hebrew}\p{Script=Devanagari}\p{Script=Bengali}\p{Script=Tamil}\p{Script=Thai}\p{Script=Georgian}]');
