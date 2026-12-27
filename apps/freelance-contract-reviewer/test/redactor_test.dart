import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:archive/archive.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:freelance_contract_reviewer/src/contract_text.dart';
import 'package:freelance_contract_reviewer/src/redactor.dart';

String _file(String name) => normalizeContractText(File('test/contracts/$name.txt').readAsStringSync());

String _out(String text) => Redaction.of(text).outgoing(0, text.length);

Uint8List _docx(String body, {String entry = 'word/document.xml'}) {
  final xml = '<?xml version="1.0" encoding="UTF-8"?>'
      '<w:document xmlns:w="http://schemas.openxmlformats.org/wordprocessingml/2006/main"><w:body>$body</w:body></w:document>';
  final data = utf8.encode(xml);
  return Uint8List.fromList(ZipEncoder().encode(Archive()..addFile(ArchiveFile(entry, data.length, data))));
}

void main() {
  group('a whole contract', () {
    // Everything in the sample files that points to somebody or to the money.
    const secrets = {
      'en': [
        'Northwind', 'Marisol', 'Okafor', 'Reyes', 'Henrik', 'Vasquez', 'Contoso', 'Fabrikam', 'Bluebird', 'Castro', //
        'Mountain View', '94041', 'Birch', 'Portland', '97201', '8,000', 'eight thousand', '2,400', '5600', 'DE89', '0130',
        '555', '@', 'March 14', '03/14', '3456789', '078-05', 'northwindlabs',
      ],
      'ru': [
        'Север', 'Ветр', 'Ветер', 'Кузнецов', 'Анны', 'Павловн', 'Иванов', 'Пётр', 'Сергеевич', 'П.С.', 'Полярн', 'Сова', //
        'Екатеринбург', 'Малышева', '620014', '350', 'триста', '100 000', '01.04', '14 марта', '6671234567', '40702810',
        '555', '@', '17/2026',
      ],
      'es': [
        'Brisa', 'Marina', 'Talleres', 'Lucía', 'Ferrer', 'Montalbán', 'Valencia', 'Paz', '46003', 'B12345678', '12345678Z', //
        '4.500', 'cuatro mil', '612', '14 de marzo',
      ],
      'plain': ['acme', 'Acme', '900', 'Stripe', 'Zendesk', 'December', '3, 2026', '@', '.com'],
    };
    const kept = {
      'en': ['30 days', '1.5% per month', '12 months', 'State of California', 'Section 1542', '§ 3426', '"Client"', 'Payment Terms'],
      'ru': ['0,1% за каждый день', '10 рабочих дней', 'Российской Федерации', 'статьёй 1229', '«Заказчик»', 'Предмет договора'],
      'es': ['30 días', '2 años', 'ley de España', '"Cliente"', 'Propiedad intelectual'],
      'plain': ['6 months', '2% per week', '"Client"', 'half of it up front'],
    };
    for (final name in secrets.keys) {
      test('$name: names and money are gone, the terms stay', () {
        final text = _file(name);
        final out = _out(text);
        expect([for (final s in secrets[name]!) if (out.contains(s)) s], isEmpty, reason: out);
        expect([for (final s in kept[name]!) if (!out.contains(s)) s], isEmpty, reason: out);
      });
    }

    test('one party has one placeholder in every clause, and the values come back', () {
      final text = _file('en');
      final r = Redaction.of(text);
      final party = r.hidden.first.kind == HiddenKind.name ? r.hidden.first : r.hidden[1];
      expect(party.value, 'Northwind Labs Inc.');
      final clauses = splitClauses(text).map((c) => r.outgoing(c.start, c.end)).toList();
      expect(clauses.where((c) => c.contains(party.placeholder)).length, greaterThanOrEqualTo(5));
      expect(r.restore('${party.placeholder} may terminate. [NAME_99] is unknown.'),
          'Northwind Labs Inc. may terminate. [NAME_99] is unknown.');
    });
  });

  group('hidden', () {
    const cases = {
      'CONTRACT BETWEEN ACME CORP AND JANE DOE\n\nJane Doe will help Acme Corp.': ['ACME', 'JANE', 'Jane', 'Acme'],
      'client: bob smith\nname: alice jones\nEmail bob today.': ['bob', 'smith', 'alice', 'jones'],
      'Client is McDonald’s Restaurants Limited of 11-59 High Road, London N2 8AW.': ['McDonald', '11', 'High Road', 'London', 'N2'],
      'Kickoff with O’Brien and van der Berg at OpenAI.': ['Brien', 'van der', 'Berg', 'OpenAI'],
      'The parties: AcmeCo, foo Inc and Bar LLP. Signed by Client (Inês).': ['AcmeCo', 'foo', 'Bar', 'Inês'],
      'Der Auftraggeber Müller GmbH, Hauptstraße 5, 10115 Berlin, zahlt Jörg Weiß 3.000 Euro bis zum 5. März 2026.': [
        'Müller', 'Hauptstraße', '10115', 'Berlin', 'Jörg', 'Weiß', '3.000', 'März', //
      ],
      'Le client, Dupont SARL, 12 rue de la Paix, 75002 Paris, paie 1 500 € à Amélie Dubois.': [
        'Dupont', '12', 'Paix', '75002', 'Paris', '1 500', 'Amélie', 'Dubois', //
      ],
      'Заказчик Петрова Мария Ивановна платит 5000 рублей. Петровой М.И. отправлен счёт.': ['Петров', 'Мария', 'М.И.', '5000'],
      'Client: 北京创新科技有限公司 pays ¥50,000.': ['北京', '50,000'],
      'Pay 900 on signing. Fee: 750. Total of six hundred. Rate is 40 per hour.': ['900', '750', 'six hundred', '40'],
      'About 12k USD, 1,5 млн руб., five hundred dollars, 85\$ per hour.': ['12k', '1,5', 'five hundred', '85'],
      'Card 4111 1111 1111 1111, USDT to 0x52908400098527886E0F7030069857D2E4169EE7.': ['4111', '0x5290'],
      'Due by May 5, on the 5th of May, on 2026-03-14T10:00 and in June 2026.': ['May 5', '5th', '2026', 'June'],
      'Write to jane@acme.studio, @jane_acme or acme-studio.com/brief.': ['jane', 'acme', 'brief'],
      'North\u200Bwind Labs Inc. and North\u00ADwind.': ['North'],
    };
    cases.forEach((text, secrets) {
      test(text.split('\n').first, () {
        final out = _out(normalizeContractText(text));
        expect([for (final s in secrets) if (out.contains(s)) s], isEmpty, reason: out);
      });
    });
  });

  group('left as it is', () {
    for (final text in [
      'We’ll split revenue 60/40. Section 4.2 applies. ISO 27001 and Section 1542 stay. Version 2.0.1. Net 30.',
      'A fee of 2% applies. The deposit is due 30 days before the start. Work is 5 days a week.',
      'Client: pays the invoice on time.\nYou may not work in May.',
      'This software and associated documentation files (the "Software") are provided without warranty.',
      'The Client may terminate this Agreement. Contractor keeps the Portfolio Rights under the laws of New York.',
      'Исполнитель работает 40 часов в неделю. Стороны несут ответственность по статье 1229 ГК РФ.',
    ]) {
      test(text.split('\n').first, () => expect(_out(text), text));
    }
  });

  group('the user corrects', () {
    const text = 'Payment goes to Zorblax after review. Quill reviews the code in Figma.';

    test('a word that may be a name is reported, and hidden on request', () {
      expect(Redaction.of(text).unsure, ['Quill']);
      final r = Redaction.of(text, hide: {'quill'});
      expect(r.outgoing(0, text.length), isNot(contains('Quill')));
      expect(r.unsure, isEmpty);
    });

    test('a value can stay visible', () {
      final out = Redaction.of(text, keep: {'Figma'}).outgoing(0, text.length);
      expect(out, contains('Figma'));
      expect(out, isNot(contains('Zorblax')));
    });

    test('a phrase is hidden inside another value too', () {
      final r = Redaction.of('See the secret sauce recipe. Secret  sauce is ours.', hide: {'secret sauce'});
      expect(r.outgoing(0, r.text.length), 'See the [NAME_1] recipe. [NAME_1] is ours.');
    });
  });

  test('a value cut by the edge of a part is hidden whole', () {
    const text = 'Paid to Zorblax Labs Ltd today';
    final r = Redaction.of(text);
    expect(r.outgoing(0, text.indexOf('Labs')), 'Paid to [NAME_1]');
    expect(r.outgoing(text.indexOf('Labs'), text.length), '[NAME_1] today');
  });

  test('the limits of the search are said', () {
    expect(searchLimit(_file('en')), isNull);
    expect(searchLimit('甲方支付费用'), 'limitScript');
    expect(searchLimit('Der Vertrag wird durch die Parteien unterzeichnet und ist nicht übertragbar. ' * 3), 'limitGerman');
  });

  group('clauses', () {
    test('numbered terms are separate from the parties and the signatures', () {
      final text = _file('en');
      final clauses = splitClauses(text);
      expect(clauses.map((c) => c.isTerm), [false, ...List.filled(7, true), false]);
      expect(text.substring(clauses[2].start, clauses[2].end), startsWith('2. Payment Terms.'));
      expect(text.substring(clauses.last.start), startsWith('IN WITNESS'));
    });

    test('without numbers a paragraph is a part', () {
      expect(splitClauses(_file('plain')).map((c) => c.isTerm), List.filled(5, true));
    });

    test('sub-clauses after a blank line are still terms', () {
      const text = '1. Work.\n\n2. Pay.\n\n2.1. Fee.\n\nSigned: X';
      expect([for (final c in splitClauses(text)) (text.substring(c.start, c.end), c.isTerm)],
          [('1. Work.', true), ('2. Pay.\n\n2.1. Fee.', true), ('Signed: X', false)]);
    });

    test('sub-clauses stay in their clause', () {
      const text = '1. Work.\n1.1. Design.\n1.2. Code.\n2. Pay.\n2.1. Fee.';
      expect(splitClauses(text).map((c) => text.substring(c.start, c.end)), ['1. Work.\n1.1. Design.\n1.2. Code.', '2. Pay.\n2.1. Fee.']);
    });
  });

  group('files', () {
    test('docx: runs are joined, paragraphs and text boxes are kept apart', () {
      final bytes = _docx('<w:p><w:r><w:t>North</w:t></w:r><w:r><w:t xml:space="preserve">wind </w:t><w:tab/><w:t>Labs</w:t></w:r></w:p>'
          '<w:p><w:r><w:t>A &amp; B</w:t><w:br/><w:t>next</w:t></w:r>'
          '<w:r><w:txbxContent><w:p><w:r><w:t>box</w:t></w:r></w:p></w:txbxContent></w:r></w:p>');
      expect(readContract('Contract.DOCX', bytes), 'Northwind  Labs\n\nA & B\nnext\n\nbox');
    });

    test('docx: the second copy of a text box and deleted text are left out', () {
      final bytes = _docx('<w:p><w:r><w:t>kept</w:t></w:r><w:del><w:r><w:delText>deleted</w:delText></w:r></w:del>'
          '<x:Fallback xmlns:x="http://schemas.openxmlformats.org/markup-compatibility/2006"><w:txbxContent>'
          '<w:p><w:r><w:t>copy</w:t></w:r></w:p></w:txbxContent></x:Fallback></w:p>');
      expect(readContract('a.docx', bytes), 'kept');
    });

    test('docx with automatic numbers: every heading and its paragraph are a part', () {
      String p(String text) => '<w:p><w:pPr><w:numPr/></w:pPr><w:r><w:t>$text</w:t></w:r></w:p>';
      final text = readContract('a.docx', _docx(p('Payment terms') + p('Client pays in 30 days.') + p('Copyright') + p('It passes on payment.')));
      expect([for (final c in splitClauses(text)) text.substring(c.start, c.end)],
          ['Payment terms\n\nClient pays in 30 days.', 'Copyright\n\nIt passes on payment.']);
    });

    test('txt in UTF-8 and UTF-16', () {
      expect(readContract('a.txt', Uint8List.fromList([0xEF, 0xBB, 0xBF, ...utf8.encode('Договор\r\n№ 1')])), 'Договор\n№ 1');
      final utf16 = Uint8List.fromList([0xFF, 0xFE, for (final c in 'Договор'.codeUnits) ...[c & 0xFF, c >> 8]]);
      expect(readContract('a.txt', utf16), 'Договор');
    });

    test('what cannot be read says so', () {
      final latin1 = Uint8List.fromList([0x4D, 0xFC, 0x6C]);
      for (final (name, bytes, words) in [
        ('a.pdf', Uint8List.fromList(utf8.encode('%PDF-1.7')), 'readType'),
        ('a.doc', latin1, 'readType'),
        ('a.docx', latin1, 'readDocx'),
        ('a.docx', _docx('', entry: 'other.xml'), 'readDocx'),
        ('a.docx', _docx('<w:p/>'), 'readNoText'),
        ('a.txt', latin1, 'readEncoding'),
        ('a.txt', Uint8List(0), 'readEmpty'),
        ('a.txt', Uint8List(maxContractBytes + 1), 'readTooBig'),
        ('a.txt', Uint8List.fromList(utf8.encode('a b ' * 60000)), 'readTooLong'),
      ]) {
        expect(() => readContract(name, bytes),
            throwsA(isA<ContractReadException>().having((e) => e.textKey, 'textKey', words)), reason: '$name $words');
      }
    });
  });
}
