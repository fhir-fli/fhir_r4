// The Builder mirror of fhir_r4_path's binding test "a primitive's id and
// extensions": a primitive's children are an Element's, its id and its
// extensions (HL7 Java Element.listChildren, which PrimitiveType does not
// override; hapifhir/org.hl7.fhir.core 89a4df6d, read 2026-12-08). The map
// engine walks a source builder by these names.
import 'package:fhir_r4_mapping/fhir_r4_mapping.dart';
import 'package:test/test.dart';

void main() {
  final born = FhirDateBuilder.fromJson({
    'value': '1974-12-25',
    '_value': {
      'id': 'b1',
      'extension': [
        {
          'url': 'http://hl7.org/fhir/StructureDefinition/patient-birthTime',
          'valueDateTime': '1974-12-25T14:35:45-05:00',
        },
      ],
    },
  });

  test('a primitive builder lists id and extension as its children', () {
    expect(born.listChildrenNames(), ['id', 'extension']);
  });

  test('its id and extensions are found by name', () {
    expect(
      [for (final c in born.getChildrenByName('id')) c.primitiveValue],
      ['b1'],
    );
    expect(born.getChildrenByName('extension'), hasLength(1));
  });
}
