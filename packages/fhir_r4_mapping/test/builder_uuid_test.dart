import 'package:fhir_r4/fhir_r4.dart';
import 'package:fhir_r4_mapping/fhir_r4_mapping.dart';
import 'package:test/test.dart';
import 'package:uuid/uuid.dart';

// FHIR's uuid: "A UUID (aka GUID) represented as a URI (RFC 4122); e.g.
// urn:uuid:c757873d-ec9a-4326-a141-556f43239520", regex
// urn:uuid:[0-9a-f]{8}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{12}
// (R4B datatypes.html and profiles-types.json uuid.value, read 2026-12-17).
void main() {
  const bare = 'c757873d-ec9a-4326-a141-556f43239520';
  const fhir = 'urn:uuid:$bare';
  final fhirForm = RegExp(
    '^urn:uuid:[0-9a-f]{8}-[0-9a-f]{4}-[0-9a-f]{4}-'
    r'[0-9a-f]{4}-[0-9a-f]{12}$',
  );

  test('the builder takes the FHIR form and builds the same FhirUuid', () {
    final builder = FhirUuidBuilder(fhir);
    expect(builder.toString(), fhir);
    expect(builder.build(), FhirUuid(fhir));
    expect(builder.valueUuid.toString(), bare);
  });

  test('the builder refuses a bare UUID and upper-case hex', () {
    expect(() => FhirUuidBuilder(bare), throwsFormatException);
    expect(
      () => FhirUuidBuilder('urn:uuid:${bare.toUpperCase()}'),
      throwsFormatException,
    );
  });

  test('the builder generates the FHIR form', () {
    expect(FhirUuidBuilder.v1().toString(), matches(fhirForm));
    expect(FhirUuidBuilder.v4().toString(), matches(fhirForm));
    expect(
      FhirUuidBuilder.v5(namespace: bare, name: 'n').toString(),
      matches(fhirForm),
    );
    expect(FhirUuidBuilder.v4().build().toString(), matches(fhirForm));
  });

  test('the builder checks a UuidValue and lower-cases it', () {
    expect(
      () => FhirUuidBuilder.fromUuid(UuidValue.fromString('xyz')),
      throwsFormatException,
    );
    expect(
      () => FhirUuidBuilder(UuidValue.fromString('xyz')),
      throwsFormatException,
    );
    expect(
      FhirUuidBuilder.fromUuid(UuidValue.raw(bare.toUpperCase())).toString(),
      fhir,
    );
  });

  test('the builder reads JSON, compares, copies and does bitwise ops', () {
    final builder = FhirUuidBuilder.fromJson({'value': fhir});
    expect(builder.toString(), fhir);
    expect(builder.equals(FhirUuidBuilder(fhir)), isTrue);
    expect(builder.equals(fhir), isTrue);
    expect(builder.equals(bare), isFalse);
    expect(builder.clone().toString(), fhir);
    expect(
      (builder ^ builder).toString(),
      'urn:uuid:00000000-0000-0000-0000-000000000000',
    );
    expect(FhirUuidBuilder.unparseUuid(FhirUuidBuilder.parseUuid(fhir)), fhir);
    expect(
      () => FhirUuidBuilder.fromJson({'value': bare}),
      throwsFormatException,
    );
  });
}
