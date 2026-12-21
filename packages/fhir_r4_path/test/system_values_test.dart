// Values this binding makes for the engine.
//
// FHIRPath 3.0.0 (hl7.org/fhirpath/STU3, read 2026-12-20) types
// `today() : Date`, `now() : DateTime`, `timeOfDay() : Time` and
// `abs() : ... | Quantity` as System types. HL7 Java 7.0.10 marks today()
// (noExtensions) but returns an unmarked now() and a copied Quantity.
// fhir_validation evaluates on fhir_node's JsonNode; type(), abs() and the
// boundary functions crashed there on a cast to this package's classes.

import 'package:fhir_node/fhir_node.dart';
import 'package:fhir_r4/fhir_r4.dart';
import 'package:fhir_r4_path/fhir_r4_path.dart';
import 'package:test/test.dart';

const _patient = '''
{"resourceType":"Patient","id":"p1","birthDate":"2020-01-01"}''';

void main() {
  late FHIRPathEngine engine;

  setUpAll(() async => engine = await FHIRPathEngine.create(WorkerContext()));

  Future<List<String>> run(FhirNode on, String expression) async {
    final result = await engine.evaluate(on, engine.parse(expression));
    return [for (final x in result) x.primitiveValue ?? x.fhirType];
  }

  group('today(), now() and timeOfDay() are System values', () {
    final patient = Resource.fromJsonString(_patient);
    for (final (expression, expected) in const [
      ('today() is System.Date', 'true'),
      ('now() is System.DateTime', 'true'),
      ('timeOfDay() is System.Time', 'true'),
      ("today().type().namespace + '.' + today().type().name", 'System.Date'),
      ("(5 'mg').abs() is System.Quantity", 'true'),
      ('Patient.birthDate.type().namespace', 'FHIR'),
    ]) {
      test(expression, () async {
        expect(await run(patient, expression), [expected]);
      });
    }
  });

  group('a Quantity subtype gives a System.Quantity', () {
    final condition = Resource.fromJson(const {
      'resourceType': 'Condition',
      'clinicalStatus': {
        'coding': [
          {
            'system':
                'http://terminology.hl7.org/CodeSystem/condition-clinical',
            'code': 'active',
          },
        ],
      },
      'subject': {'reference': 'Patient/p1'},
      'onsetAge': {
        'value': 40.5,
        'unit': 'a',
        'system': 'http://unitsofmeasure.org',
        'code': 'a',
      },
    });
    for (final (expression, expected) in const [
      ('Condition.onset.sum() is System.Quantity', 'true'),
      ('Condition.onset.sum().type().name', 'Quantity'),
      ('Condition.onset.sum().value', '40.5'),
      ('Condition.onset is FHIR.Age', 'true'),
    ]) {
      test(expression, () async {
        expect(await run(condition, expression), [expected]);
      });
    }
  });

  group('JSON content (fhir_validation evaluates on JsonNode)', () {
    final observation = JsonNode.resource(const {
      'resourceType': 'Observation',
      'status': 'final',
      'code': {'text': 'x'},
      'valueQuantity': {
        'value': -5.5,
        'unit': 'mg',
        'system': 'http://unitsofmeasure.org',
        'code': 'mg',
      },
      'component': [
        {
          'code': {'text': 'n'},
          'valueInteger': -3,
        },
      ],
    });
    for (final (expression, expected) in const [
      ('Observation.type().name', 'Observation'),
      ('Observation.status.type().namespace', 'FHIR'),
      ('Observation.component.value.type().name', 'integer'),
      ('(Observation.value as Quantity).abs().value', '5.5'),
      ('(Observation.value as Quantity).abs().code', 'mg'),
      ('Observation.component.value.abs()', '3'),
      ('(Observation.value as Quantity).lowBoundary().code', 'mg'),
      // FHIRPath 3.0.0 signatures: each gives a new System Quantity.
      (
        '(Observation.value as Quantity).toQuantity() is System.Quantity',
        'true'
      ),
      ('(Observation.value as Quantity).toQuantity().value', '-5.5'),
      ('(Observation.value as Quantity).sum() is System.Quantity', 'true'),
      (
        '(Observation.value as Quantity).lowBoundary() is System.Quantity',
        'true'
      ),
      ('Observation.value is System.Quantity', 'false'),
    ]) {
      test(expression, () async {
        expect(await run(observation, expression), [expected]);
      });
    }
  });
}
