// The Builder mirror of fhir_r4's date_time_extension_only_test.dart, where
// the same rules are cited; here, before the fix, == threw
// "Unsupported type FhirDateTime" on every pair of valued dates.
//
// A date, dateTime or instant may carry only an id or extensions and no
// value: R4B json.html 2.6.2.3, "a JSON property with _ prepended to the
// name of the element, which, if present, contains the value's id and/or
// extensions". Comparing one used to throw "Invalid input for
// FhirDateTimeBase", and so did equalsDeep on any resource holding one.
//
// equalsDeep follows HL7's Java model (org.hl7.fhir.r4b.model,
// PrimitiveType.equalsDeep, hapifhir/org.hl7.fhir.core master, read
// 2026-12-06): the same class, Element.equalsDeep (id and extensions), and
// equal values, two absent values being equal. An ordering with no value on
// either side has no answer: FHIRPath N1 (hl7.org/fhirpath/N1, read
// 2026-12-06), section 6.2 Comparison,
// "If one or both of the arguments is an empty collection, a comparison
// operator will return an empty collection."
import 'package:fhir_r4_mapping/fhir_r4_mapping.dart';
import 'package:test/test.dart';

const _dar = 'http://hl7.org/fhir/StructureDefinition/data-absent-reason';

Map<String, dynamic> _ext(String code) => {
      'extension': [
        {'url': _dar, 'valueCode': code},
      ],
    };

FhirDateTimeBaseBuilder _make(
  String kind,
  String? value,
  String? absentReason,
) {
  final json = <String, dynamic>{
    if (value != null) 'value': value,
    if (absentReason != null) '_value': _ext(absentReason),
  };
  return switch (kind) {
    'date' => FhirDateBuilder.fromJson(json),
    'dateTime' => FhirDateTimeBuilder.fromJson(json),
    _ => FhirInstantBuilder.fromJson(json),
  };
}

void main() {
  const values = {
    'date': '2020-01-01',
    'dateTime': '2020-01-01T10:00:00Z',
    'instant': '2020-01-01T10:00:00Z',
  };

  for (final MapEntry(key: kind, :value) in values.entries) {
    group('$kind with only an extension', () {
      final unknown = _make(kind, null, 'unknown');
      final unknown2 = _make(kind, null, 'unknown');
      final masked = _make(kind, null, 'masked');
      final valued = _make(kind, value, null);
      final valuedUnknown = _make(kind, value, 'unknown');

      test('equalsDeep: same extension is equal', () {
        expect(unknown.equalsDeep(unknown2), isTrue);
      });
      test('equalsDeep: different extension is not equal', () {
        expect(unknown.equalsDeep(masked), isFalse);
      });
      test('equalsDeep: no value against a value is not equal, both ways', () {
        expect(unknown.equalsDeep(valued), isFalse);
        expect(valued.equalsDeep(unknown), isFalse);
      });
      test('equalsDeep: same value, extension on one only, is not equal', () {
        expect(valued.equalsDeep(valuedUnknown), isFalse);
        expect(valuedUnknown.equalsDeep(_make(kind, value, 'unknown')), isTrue);
      });
      test('==: same extension is equal, no value against a value is not', () {
        expect(unknown == unknown2, isTrue);
        expect(unknown == masked, isFalse);
        expect(unknown == valued, isFalse);
        expect(valued == unknown, isFalse);
      });
      test('equal ones hash alike', () {
        expect(unknown.hashCode, unknown2.hashCode);
      });
      test('an ordering with no value has no answer', () {
        expect(unknown < valued, isNull);
        expect(unknown > valued, isNull);
        expect(valued > unknown, isNull);
        expect(valued <= unknown, isNull);
        expect(unknown.isBefore(valued), isNull);
        expect(valued.isAfter(unknown), isNull);
      });
    });
  }

  test('a resource holding an extension-only date compares', () {
    PatientBuilder patient() => PatientBuilder.fromJson({
          'resourceType': 'Patient',
          '_birthDate': _ext('unknown'),
        });
    expect(patient().equalsDeep(patient()), isTrue);
    // A resource builder is mutable and keeps identity ==; deep equality is
    // what compares content.
    expect(
      patient().equalsDeep(
        PatientBuilder.fromJson(
          {'resourceType': 'Patient', 'birthDate': '1970'},
        ),
      ),
      isFalse,
    );
  });

  test('a date and a dateTime of the same day are not deep-equal', () {
    // PrimitiveType.equalsDeep: "if (!(obj.getClass() == getClass()))
    // return false".
    expect(
      FhirDateBuilder.fromString('2020-01-01')
          .equalsDeep(FhirDateTimeBuilder.fromString('2020-01-01')),
      isFalse,
    );
  });

  group('values equal under == hash alike', () {
    const pairs = [
      ['2020-01-01T00:00:00Z', '2019-12-31T19:00:00-05:00'],
      ['2020-01-01T00:00:00Z', '2020-01-01T00:00:00.000Z'],
      ['2020-01-01T05:30:00+05:30', '2020-01-01T00:00:00.000+00:00'],
      ['2020-01-01T00:00:00-03:30', '2020-01-01T03:30:00Z'],
      ['2020-01-01T00:00:00-09:30', '2020-01-01T09:30:00Z'],
    ];
    for (final [a, b] in pairs) {
      test('$a and $b', () {
        final x = FhirDateTimeBuilder.fromString(a);
        final y = FhirDateTimeBuilder.fromString(b);
        expect(x == y, isTrue);
        expect(x.hashCode, y.hashCode);
        expect({x, y}, hasLength(1));
      });
    }
  });

  test('a copy keeps a half-hour offset', () {
    // Built from another builder, the text used to end ':00' whatever the
    // offset (fhir_r4's FhirDateTimeBase already rendered it in full).
    final copy = FhirDateTimeBaseBuilder.constructor<FhirDateTimeBuilder>(
      input: FhirDateTimeBuilder.fromString('2020-01-01T05:30:00+05:30'),
    );
    expect(copy.valueString, '2020-01-01T05:30:00+05:30');
  });
}
