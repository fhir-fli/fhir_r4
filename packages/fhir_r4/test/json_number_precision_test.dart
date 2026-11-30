// Spec rules exercised here (each read on 2026-11-29 at the URL given):
// - https://hl7.org/fhir/R4B/datatypes.html#decimal, verbatim:
//   "Implementations SHALL handle decimal values in ways that preserve and
//   respect the precision of the value as represented for presentation
//   purposes" (0.010 is different from 0.01).
// - https://hl7.org/fhir/R4B/json.html, verbatim: "trailing 0s after a
//   decimal point will be lost e.g. 2.00 will be converted to 2" by a
//   JSON.parse-style decoder; "Implementations should consider using a
//   custom parser".
// - https://hl7.org/fhir/R4B/formats.html#choice, verbatim: "the authoring
//   system must create a single element with a data type chosen from among
//   the list of permitted data types."
// - https://hl7.org/fhirpath/N1/, verbatim: "name will return an empty
//   collection (not null) if there are no name elements in the instance."
import 'dart:io';

import 'package:fhir_r4/fhir_r4.dart';
import 'package:test/test.dart';

const _observation = '{"resourceType":"Observation","status":"final",'
    '"code":{"text":"weight"},"valueQuantity":{"value":VALUE,"unit":"kg"}}';

String _obs(String value) => _observation.replaceAll('VALUE', value);

final _number = RegExp(r'-?(0|[1-9][0-9]*)(\.[0-9]+)?([eE][+-]?[0-9]+)?');

/// Every JSON number with a fraction or exponent in [s], outside strings.
List<String> _decimalTokens(String s) {
  final out = <String>[];
  var i = 0;
  while (i < s.length) {
    final c = s.codeUnitAt(i);
    if (c == 0x22) {
      i++;
      while (i < s.length) {
        final d = s.codeUnitAt(i);
        i += d == 0x5C ? 2 : 1;
        if (d == 0x22) break;
      }
    } else if (c == 0x2D || (c >= 0x30 && c <= 0x39)) {
      final m = _number.matchAsPrefix(s, i)!;
      final t = m.group(0)!;
      if (t.contains('.') || t.contains('e') || t.contains('E')) out.add(t);
      i = m.end;
    } else {
      i++;
    }
  }
  return out;
}

void main() {
  test('every decimal in the published examples survives a round trip', () {
    // test/assets holds the publisher's examples. Each decimal's exact text
    // in the source must appear in toJsonString output (as a multiset).
    final losses = <String>[];
    var tokens = 0;
    for (final f in Directory('./test/assets').listSync().whereType<File>()) {
      if (!f.path.endsWith('.json')) continue;
      final source = f.readAsStringSync();
      final Resource resource;
      try {
        resource = Resource.fromJsonString(source);
      } on Object {
        continue; // parse failures are resources_test.dart's to report
      }
      final have = <String, int>{};
      for (final t in _decimalTokens(resource.toJsonString())) {
        have[t] = (have[t] ?? 0) + 1;
      }
      for (final t in _decimalTokens(source)) {
        tokens++;
        final n = have[t] ?? 0;
        if (n > 0) {
          have[t] = n - 1;
        } else {
          losses.add('${f.path}: $t');
        }
      }
    }
    expect(tokens, greaterThan(0), reason: 'no decimals found: wrong folder?');
    expect(losses, isEmpty, reason: '${losses.length} of $tokens lost');
  });

  group('decimal precision through JSON text', () {
    for (final lexeme in ['1.50', '0.010', '2.0', '100', '-0.5', '1.0e3']) {
      test('fromJsonString -> toJsonString keeps $lexeme', () {
        final o = Observation.fromJsonString(_obs(lexeme));
        expect(o.toJsonString(), _obs(lexeme));
      });
    }

    test('fromJsonString stores the exact text', () {
      final o = Observation.fromJsonString(_obs('1.50'));
      final q = o.valueX! as Quantity;
      expect(q.value!.valueString, '1.50');
    });

    test('a decimal built from a string writes that string', () {
      final q = Quantity(value: FhirDecimal('0.010'));
      expect(q.toJsonString(), '{"value":0.010}');
    });

    test('a decimal built from a double writes the double', () {
      final q = Quantity(value: FhirDecimal(1.5));
      expect(q.toJsonString(), '{"value":1.5}');
    });

    test('prettyPrint keeps the text and indents like JsonEncoder', () {
      final o = Observation.fromJsonString(_obs('1.50'));
      expect(
        o.prettyPrint(),
        '{\n'
        '    "resourceType": "Observation",\n'
        '    "status": "final",\n'
        '    "code": {\n'
        '        "text": "weight"\n'
        '    },\n'
        '    "valueQuantity": {\n'
        '        "value": 1.50,\n'
        '        "unit": "kg"\n'
        '    }\n'
        '}',
      );
    });

    test('toJson() still returns plain Dart numbers', () {
      final o = Observation.fromJsonString(_obs('1.50'));
      final value = (o.toJson()['valueQuantity'] as Map)['value'];
      expect(value, isA<num>());
      expect(value, 1.5);
    });

    test('numbers inside strings are left alone', () {
      const source = '{"resourceType":"Observation","status":"final",'
          r'"code":{"text":"dose 1.50 mg \"2.0\" e1.0"}}';
      final o = Observation.fromJsonString(source);
      expect(o.code.text!.valueString, 'dose 1.50 mg "2.0" e1.0');
      expect(o.toJsonString(), source);
    });

    test('integers stay integers', () {
      const source = '{"resourceType":"Patient","multipleBirthInteger":2}';
      final p = Patient.fromJsonString(source);
      expect(p.multipleBirthInteger!.valueInt, 2);
      expect(p.toJsonString(), source);
    });

    test('malformed numbers are still rejected', () {
      expect(
        () => Observation.fromJsonString(_obs('1.2.3')),
        throwsFormatException,
      );
    });

    test('fhirJsonDecode keeps decimal text and leaves other JSON alone', () {
      final json = fhirJsonDecode('{"a":1.50,"b":[0.010,3],"c":true,'
          '"d":null,"e":"1.50"}') as Map<String, dynamic>;
      expect(json, {
        'a': '1.50',
        'b': ['0.010', 3],
        'c': true,
        'd': null,
        'e': '1.50',
      });
    });
  });

  group('id child that is not present', () {
    test('primitive without id gives an empty list', () {
      expect(FhirBoolean(true).getChildrenByName('id'), isEmpty);
    });

    test('Element without id gives an empty list', () {
      expect(const Element().getChildrenByName('id'), isEmpty);
    });

    test('primitive with id gives that id', () {
      final b = FhirBoolean(true, id: 'x'.toFhirString);
      expect(b.getChildrenByName('id'), ['x'.toFhirString]);
    });

    test('Element with id gives that id', () {
      final e = Element(id: 'y'.toFhirString);
      expect(e.getChildrenByName('id'), ['y'.toFhirString]);
    });
  });

  group('choice element takes one value', () {
    test('two typed shortcuts throw instead of dropping one', () {
      expect(
        () => Patient(
          deceasedBoolean: FhirBoolean(true),
          deceasedDateTime: FhirDateTime.fromString('2020-01-01'),
        ),
        throwsArgumentError,
      );
    });

    test('the general argument plus a shortcut throws', () {
      expect(
        () => Patient(
          deceasedX: FhirBoolean(true),
          deceasedDateTime: FhirDateTime.fromString('2020-01-01'),
        ),
        throwsArgumentError,
      );
    });

    test('one shortcut sets the choice', () {
      final p = Patient(
        deceasedDateTime: FhirDateTime.fromString('2020-01-01'),
      );
      expect(p.deceasedX, isA<FhirDateTime>());
      expect(
        p.toJsonString(),
        '{"resourceType":"Patient","deceasedDateTime":"2020-01-01"}',
      );
    });

    test('the general argument alone sets the choice', () {
      final p = Patient(deceasedX: FhirBoolean(true));
      expect(p.deceasedBoolean?.valueBoolean, isTrue);
    });
  });
}
