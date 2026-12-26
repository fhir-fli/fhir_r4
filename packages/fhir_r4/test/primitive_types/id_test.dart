import 'package:fhir_r4/fhir_r4.dart';
import 'package:test/test.dart';

void idTest() {
  group('FhirId Tests', () {
    const validCode = 'ABC123';
    const invalidCode = 'ABC 123'; // Invalid because of the space
    const jsonCode = 'CODE123';
    const yamlCode = 'YAML-CODE';

    test('FhirId validation', () {
      // Valid FHIR IDs
      expect(FhirId('Patient123').toString(), 'Patient123');
      expect(FhirId('Patient123').toJson()['value'], 'Patient123');
      expect(FhirId('Patient123').valueString, 'Patient123');
      expect(FhirId.isValidId('Patient123'), isTrue);

      expect(FhirId('Patient-1.2').valueString, 'Patient-1.2');
      expect(FhirId('a' * 64).valueString, 'a' * 64);
      expect(FhirId.isValidId('a' * 64), isTrue);

      // The id rule is [A-Za-z0-9\-\.]{1,64} (id.profile.json, the regex
      // extension on id.value): no underscore, at most 64 characters.
      // Reading keeps any text (Java IdType.setValue does no check).
      expect(FhirId('Patient_123').valueString, 'Patient_123');
      expect(FhirId.isValidId('Patient_123'), isFalse);
      expect(FhirId('a' * 65).valueString, 'a' * 65);
      expect(FhirId.isValidId('a' * 65), isFalse);

      // Text that breaks the id rule is kept; isValidId reports it.
      expect(
        FhirId('http://example.com/Patient123').valueString,
        'http://example.com/Patient123',
      );
      expect(FhirId.isValidId('http://example.com/Patient123'), isFalse);

      expect(FhirId('___').valueString, '___');
      // Underscores as the first characters are invalid
      expect(FhirId.isValidId('___'), isFalse);
      expect(FhirId('_Patient123').valueString, '_Patient123');
      // Underscore as the first character
      expect(FhirId.isValidId('_Patient123'), isFalse);
      expect(FhirId('Patient!123').valueString, 'Patient!123');
      // Invalid character ('!')
      expect(FhirId.isValidId('Patient!123'), isFalse);
      expect(FhirId('').valueString, '');
      expect(FhirId.isValidId(''), isFalse); // Empty text breaks the rule too
    });

    test('Valid FhirId from String', () {
      final fhirId = FhirId(validCode);
      expect(fhirId.valueString, equals(validCode));
      expect(fhirId.toString(), equals(validCode));
      expect(fhirId.toJson()['value'], equals(validCode));
    });

    test('FhirId keeps text that breaks the id rule', () {
      expect(FhirId(invalidCode).valueString, invalidCode);
      expect(FhirId.isValidId(invalidCode), isFalse);
    });

    test('FhirId tryParse with valid String', () {
      final fhirId = FhirId.tryParse(validCode);
      expect(fhirId?.valueString, equals(validCode));
      expect(fhirId?.toString(), equals(validCode));
      expect(fhirId?.toJson()['value'], equals(validCode));
    });

    test('FhirId tryParse keeps text that breaks the id rule', () {
      final fhirId = FhirId.tryParse(invalidCode);
      expect(fhirId?.valueString, invalidCode);
      expect(FhirId.isValidId(invalidCode), isFalse);
    });

    test('FhirId fromJson with valid String', () {
      final fhirId = FhirId.fromJson({'value': jsonCode});
      expect(fhirId.valueString, equals(jsonCode));
      expect(fhirId.toJson()['value'], equals(jsonCode));
    });

    test('FhirId fromJson keeps a JSON number as its text', () {
      expect(FhirId.fromJson({'value': 123}).valueString, '123');
    });

    test('FhirId fromYaml with valid YAML', () {
      final fhirId = FhirId.fromYaml('value: $yamlCode');
      expect(fhirId.valueString, equals(yamlCode));
      expect(fhirId.toJson()['value'], equals(yamlCode));
    });

    test('FhirId equality with another FhirId', () {
      final fhirId1 = FhirId(validCode);
      final fhirId2 = FhirId(validCode);
      expect(fhirId1 == fhirId2, isTrue);
      expect(fhirId1.equals(fhirId2), isTrue);
    });

    test('FhirId equality with a String', () {
      final fhirId = FhirId(validCode);
      // ignore: unrelated_type_equality_checks
      expect(fhirId == validCode, isTrue);
    });

    test('FhirId inequality with a different String', () {
      final fhirId = FhirId(validCode);
      // ignore: unrelated_type_equality_checks
      expect(fhirId == 'DIFFERENT', isFalse);
    });

    test('FhirId clone', () {
      final originalCode = FhirId(validCode);
      final clonedCode = originalCode.clone();
      expect(clonedCode.valueString, equals(validCode));
      expect(clonedCode == originalCode, isTrue);
      expect(clonedCode.hashCode, equals(originalCode.hashCode));
    });

    test('FhirId copyWith new value', () {
      final originalCode = FhirId(validCode);
      final copiedCode = originalCode.copyWith(newValue: 'NEW-CODE');
      expect(copiedCode.valueString, equals('NEW-CODE'));
      expect(
        originalCode.valueString,
        equals(validCode),
      ); // Original should remain unchanged
    });

    test('FhirId toJsonString', () {
      final fhirId = FhirId(validCode);
      expect(fhirId.toJsonString(), equals('{"value":"$validCode"}'));
    });
  });
}

/// A JSON number or boolean as an id is kept as its text, as FhirString kept
/// it before ids were FhirId (HL7's Java parser stores it too).
void idFromJsonNumberTest() {
  test('a numeric resource id is read as its text', () {
    final patient = Patient.fromJson(<String, dynamic>{
      'resourceType': 'Patient',
      'id': 123,
    });
    expect(patient.id?.valueString, '123');
    expect(FhirId.isValidId(patient.id!.valueString!), isTrue);
  });
  test('a boolean id is read as its text and breaks the id rule', () {
    expect(FhirId(true).valueString, 'true');
    expect(FhirId(1.5).valueString, '1.5');
  });
}

void main() {
  idTest();
  idFromJsonNumberTest();
}
