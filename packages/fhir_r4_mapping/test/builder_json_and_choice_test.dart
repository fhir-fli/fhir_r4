// The Builder mirror must keep the same spec rules as the core classes
// (each read on 2026-11-29 at the URL given):
// - https://hl7.org/fhir/R4B/datatypes.html#decimal, verbatim:
//   "Implementations SHALL handle decimal values in ways that preserve and
//   respect the precision of the value as represented for presentation
//   purposes".
// - https://hl7.org/fhir/R4B/formats.html#choice, verbatim: "the authoring
//   system must create a single element with a data type chosen from among
//   the list of permitted data types."
// - https://hl7.org/fhirpath/N1/, verbatim: "name will return an empty
//   collection (not null) if there are no name elements in the instance."
import 'package:fhir_r4_mapping/fhir_r4_mapping.dart';
import 'package:test/test.dart';

const _observation = '{"resourceType":"Observation","status":"final",'
    '"code":{"text":"weight"},"valueQuantity":{"value":0.010,"unit":"kg"}}';

void main() {
  test('builder fromJsonString -> toJsonString keeps 0.010', () {
    final o = ObservationBuilder.fromJsonString(_observation);
    expect(o.toJsonString(), _observation);
  });

  test('builder decimal built from a string writes that string', () {
    final q = QuantityBuilder(value: FhirDecimalBuilder('1.50'));
    expect(q.toJsonString(), '{"value":1.50}');
  });

  test('builder Element without id gives an empty list', () {
    expect(ElementBuilder().getChildrenByName('id'), isEmpty);
  });

  test('builder constructor: two shortcuts throw', () {
    expect(
      () => PatientBuilder(
        deceasedBoolean: FhirBooleanBuilder(true),
        deceasedDateTime: FhirDateTimeBuilder.fromString('2020-01-01'),
      ),
      throwsArgumentError,
    );
  });

  test('builder copyWith: two shortcuts throw', () {
    final p = PatientBuilder();
    expect(
      () => p.copyWith(
        deceasedBoolean: FhirBooleanBuilder(true),
        deceasedDateTime: FhirDateTimeBuilder.fromString('2020-01-01'),
      ),
      throwsArgumentError,
    );
  });

  test('builder copyWith: one shortcut replaces the old value', () {
    final p =
        PatientBuilder(deceasedBoolean: FhirBooleanBuilder(true)).copyWith(
      deceasedDateTime: FhirDateTimeBuilder.fromString('2020-01-01'),
    );
    expect(p.deceasedX, isA<FhirDateTimeBuilder>());
  });
}
