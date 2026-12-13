import 'package:fhir_r4/fhir_r4.dart';
import 'package:test/test.dart';

/// PrimitiveType.isEmpty as HL7's Java model has it: empty only with no
/// value, no id and no extension (PrimitiveType.isEmpty, Element.isEmpty;
/// hapifhir/org.hl7.fhir.core master, org.hl7.fhir.r4b.model).
void main() {
  const dar = 'http://hl7.org/fhir/StructureDefinition/data-absent-reason';

  test('a value given only by its extensions is not empty', () {
    final code = FhirCode.fromJson({
      '_value': {
        'extension': [
          {'url': dar, 'valueCode': 'unknown'},
        ],
      },
    });
    expect(code.valueString, isNull);
    expect(code.isEmpty(), isFalse);
  });

  test('nor one given only by its id', () {
    final code = FhirCode.fromJson({
      '_value': {'id': 'a'},
    });
    expect(code.isEmpty(), isFalse);
  });

  test('a value is not empty, no value and nothing else is', () {
    expect(FhirCode('a').isEmpty(), isFalse);
    final bare = FhirCode.fromJson({'_value': <String, dynamic>{}});
    expect(bare.isEmpty(), isTrue);
  });

  test('an empty string is still a value', () {
    // As before, and as HL7's validator reads one: "value cannot be
    // empty", not a missing element.
    expect(FhirString('').isEmpty(), isFalse);
  });

  test('an extension inside a primitive value of an extension', () {
    // Extension.value[x] given only by `_valueCode`: ext-1 sees a value.
    final ext = FhirExtension.fromJson({
      'url': 'name',
      '_valueCode': {
        'extension': [
          {'url': dar, 'valueCode': 'unknown'},
        ],
      },
    });
    expect(ext.getChildrenByName('value').single.isEmpty(), isFalse);
  });
}
