import 'package:fhir_r4/fhir_r4.dart';
import 'package:test/test.dart';
import 'package:uuid/uuid.dart';

void uuidTest() {
  group('FhirUuid Tests', () {
    // FHIR's uuid is a URI: "A UUID (aka GUID) represented as a URI
    // (RFC 4122); e.g. urn:uuid:c757873d-ec9a-4326-a141-556f43239520", with
    // the regex urn:uuid:[0-9a-f]{8}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{4}-
    // [0-9a-f]{12} (R4B datatypes.html and profiles-types.json uuid.value,
    // read 2026-12-17). HL7's validator: "UUIDs must start with urn:uuid:",
    // "UUIDs must be valid and lowercase" (org.hl7.fhir.core
    // Messages.properties, read 2026-12-17).
    const bareUuid = '550e8400-e29b-41d4-a716-446655440000';
    const validUuidString = 'urn:uuid:$bareUuid';
    const invalidUuidString = 'invalid-uuid';
    const anotherBareUuid = 'e7dd2a50-2b3e-4bcd-b2f0-31c65794eb84';
    const anotherValidUuid = 'urn:uuid:$anotherBareUuid';
    final validUuidValue = UuidValue.fromString(bareUuid);
    final fhirForm = RegExp(
      '^urn:uuid:[0-9a-f]{8}-[0-9a-f]{4}-[0-9a-f]{4}-'
      r'[0-9a-f]{4}-[0-9a-f]{12}$',
    );
    final element = Element(id: 'testElement'.toFhirString);

    // Basic FhirUuid creation and validation
    test('FhirUuid from String value', () {
      final fhirUuid = FhirUuid(validUuidString);
      expect(fhirUuid.valueUuid, equals(validUuidValue));
      expect(fhirUuid.toString(), equals(validUuidString));
      expect(fhirUuid.toJson()['value'], equals(validUuidString));
    });

    test('FhirUuid fromUuid with UuidValue', () {
      final fhirUuid = FhirUuid.fromUuid(validUuidValue);
      expect(fhirUuid.valueUuid, equals(validUuidValue));
      expect(fhirUuid.toString(), equals(validUuidString));
      expect(fhirUuid.toJson()['value'], equals(validUuidString));
    });

    test('FhirUuid tryParse with valid UUID', () {
      final fhirUuid = FhirUuid.tryParse(validUuidString);
      expect(fhirUuid?.valueUuid, equals(validUuidValue));
      expect(fhirUuid?.toString(), equals(validUuidString));
      expect(fhirUuid?.toJson()['value'], equals(validUuidString));
    });

    test('FhirUuid tryParse with invalid UUID', () {
      final fhirUuid = FhirUuid.tryParse(invalidUuidString);
      expect(fhirUuid, isNull);
    });

    test('FhirUuid fromJson with valid String', () {
      final fhirUuid = FhirUuid.fromJson({'value': validUuidString});
      expect(fhirUuid.valueUuid, equals(validUuidValue));
      expect(fhirUuid.toJson()['value'], equals(validUuidString));
    });

    test('FhirUuid fromJson with invalid input throws FormatException', () {
      expect(
        () => FhirUuid.fromJson({'value': 123}),
        throwsA(isA<ArgumentError>()),
      );
    });

    test('FhirUuid fromYaml with valid YAML', () {
      final fhirUuid = FhirUuid.fromYaml('value: $validUuidString');
      expect(fhirUuid.valueUuid, equals(validUuidValue));
      expect(fhirUuid.toJson()['value'], equals(validUuidString));
    });

    // UUID generation factories
    test('FhirUuid.v1 generates a valid UUID', () {
      final fhirUuid = FhirUuid.v1();
      expect(fhirUuid.toString(), matches(fhirForm));
      expect(
        Uuid.isValidUUID(fromString: fhirUuid.valueUuid.toString()),
        isTrue,
      );
    });

    test('FhirUuid.v4 generates a valid UUID', () {
      final fhirUuid = FhirUuid.v4();
      expect(fhirUuid.toString(), matches(fhirForm));
      expect(
        Uuid.isValidUUID(fromString: fhirUuid.valueUuid.toString()),
        isTrue,
      );
    });

    test('FhirUuid.v5 generates a valid UUID based on namespace and name', () {
      final fhirUuid = FhirUuid.v5(namespace: bareUuid, name: 'name');
      expect(fhirUuid.toString(), matches(fhirForm));
      expect(
        Uuid.isValidUUID(fromString: fhirUuid.valueUuid.toString()),
        isTrue,
      );
    });

    // Equality and comparison tests
    test('FhirUuid equality with another FhirUuid', () {
      final fhirUuid1 = FhirUuid(validUuidString);
      final fhirUuid2 = FhirUuid(validUuidString);
      expect(fhirUuid1 == fhirUuid2, isTrue);
      expect(fhirUuid1.equals(fhirUuid2), isTrue);
    });

    test('FhirUuid equality with a UuidValue', () {
      final fhirUuid = FhirUuid(validUuidString);
      expect(fhirUuid.valueUuid == validUuidValue, isTrue);
    });

    test('FhirUuid equality with a valid String UUID', () {
      final fhirUuid = FhirUuid(validUuidString);
      // ignore: unrelated_type_equality_checks
      expect(fhirUuid == validUuidString, isTrue);
    });

    test('FhirUuid inequality with a different UUID', () {
      final fhirUuid = FhirUuid(validUuidString);
      // ignore: unrelated_type_equality_checks
      expect(fhirUuid == anotherValidUuid, isFalse);
    });

    // Utility methods for UUID parsing and un-parsing
    test('FhirUuid isValidUuid returns true for valid UUID', () {
      expect(FhirUuid.isValidUuid(validUuidString), isTrue);
    });

    test('FhirUuid isValidUuid returns false for invalid UUID', () {
      expect(FhirUuid.isValidUuid(invalidUuidString), isFalse);
    });

    test('FhirUuid parseUuid parses a UUID into a list of bytes', () {
      final uuidBytes = FhirUuid.parseUuid(validUuidString);
      expect(uuidBytes, hasLength(16));
      expect(Uuid.unparse(uuidBytes), equals(bareUuid));
    });

    test(
      'FhirUuid unparseUuid unparses a list of bytes into a UUID string',
      () {
        final uuidBytes = FhirUuid.parseUuid(validUuidString);
        final uuidString = FhirUuid.unparseUuid(uuidBytes);
        expect(uuidString, equals(validUuidString));
      },
    );

    // FhirUuid-specific methods inherited from PrimitiveType
    test('FhirUuid clone', () {
      final originalUuid = FhirUuid(validUuidString);
      final clonedUuid = originalUuid.clone();
      expect(clonedUuid.valueUuid, equals(validUuidValue));
      expect(clonedUuid == originalUuid, isTrue);
      expect(clonedUuid.hashCode, equals(originalUuid.hashCode));
    });

    test('FhirUuid copyWith new value', () {
      final originalUuid = FhirUuid(validUuidString);
      final copiedUuid = originalUuid.copyWith(
        newValue: UuidValue.fromString(anotherBareUuid),
      );
      expect(copiedUuid.toString(), equals(anotherValidUuid));
      expect(
        copiedUuid.valueUuid,
        equals(UuidValue.fromString(anotherBareUuid)),
      );
      expect(
        originalUuid.valueUuid,
        equals(validUuidValue),
      ); // Original should remain unchanged
    });

    test('FhirUuid with Element', () {
      final fhirUuid = FhirUuid(validUuidString, element: element);
      expect(fhirUuid.element?.id, equals('testElement'.toFhirString));
    });

    test('a bare UUID is not a FHIR uuid', () {
      expect(() => FhirUuid(bareUuid), throwsFormatException);
      expect(FhirUuid.tryParse(bareUuid), isNull);
      expect(FhirUuid.isValidUuid(bareUuid), isFalse);
    });

    test('upper-case hex is not a FHIR uuid', () {
      expect(
        () => FhirUuid(
          validUuidString.toUpperCase().replaceFirst('URN:UUID:', 'urn:uuid:'),
        ),
        throwsFormatException,
      );
      expect(() => FhirUuid('URN:UUID:$bareUuid'), throwsFormatException);
    });

    test('a value past the 36 characters is not a FHIR uuid', () {
      expect(() => FhirUuid('${validUuidString}0'), throwsFormatException);
      expect(() => FhirUuid(' $validUuidString'), throwsFormatException);
    });

    test('a UuidValue in upper case becomes the lower-case FHIR form', () {
      // UuidValue.fromString lower-cases already; .raw keeps the case.
      final upper = UuidValue.raw(bareUuid.toUpperCase());
      expect(FhirUuid.fromUuid(upper).toString(), equals(validUuidString));
      expect(FhirUuid(upper).toString(), equals(validUuidString));
    });

    test('a UuidValue that is not a UUID is refused', () {
      // UuidValue.fromString does not check its input (uuid 4.x).
      final notUuid = UuidValue.fromString('xyz');
      final noDashes = UuidValue.fromString(bareUuid.replaceAll('-', ''));
      expect(() => FhirUuid.fromUuid(notUuid), throwsFormatException);
      expect(() => FhirUuid(notUuid), throwsFormatException);
      expect(() => FhirUuid.fromUuid(noDashes), throwsFormatException);
      expect(
        () => FhirUuid(validUuidString).copyWith(newValue: notUuid),
        throwsFormatException,
      );
    });

    test('fromUuid with no value keeps the element alone', () {
      final fhirUuid = FhirUuid.fromUuid(null, element: element);
      expect(fhirUuid.valueString, isNull);
      expect(fhirUuid.valueUuid, isNull);
      expect(fhirUuid.element?.id, equals('testElement'.toFhirString));
    });

    test('a Parameters valueUuid in the FHIR form loads and round-trips', () {
      final json = {
        'resourceType': 'Parameters',
        'parameter': [
          {'name': 'X', 'valueUuid': validUuidString},
        ],
      };
      final parameters = Parameters.fromJson(json);
      expect(
        parameters.parameter!.first.valueUuid?.toString(),
        validUuidString,
      );
      expect(parameters.toJson(), equals(json));
    });

    test('bitwise results are in the FHIR form', () {
      final a = FhirUuid(validUuidString);
      expect((a & anotherValidUuid).toString(), matches(fhirForm));
      expect((a | FhirUuid(anotherValidUuid)).toString(), matches(fhirForm));
      expect(
        (a ^ a).toString(),
        'urn:uuid:00000000-0000-0000-0000-000000000000',
      );
      expect(() => a & anotherBareUuid, throwsArgumentError);
    });

    test('equality with a UuidValue and a bare string', () {
      final fhirUuid = FhirUuid(validUuidString);
      expect(fhirUuid.equals(validUuidValue), isTrue);
      expect(fhirUuid.equals(bareUuid), isFalse);
    });

    test('FhirUuid toJsonString', () {
      final fhirUuid = FhirUuid(validUuidString);
      expect(fhirUuid.toJsonString(), equals('{"value":"$validUuidString"}'));
    });
  });
}

void main() {
  uuidTest();
}
