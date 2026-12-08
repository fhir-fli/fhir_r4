import 'package:fhir_r4/fhir_r4.dart';
import 'package:fhir_r4_path/fhir_r4_path.dart';
import 'package:test/test.dart';

/// What this binding is responsible for, as opposed to the engine.
///
/// The engine's semantics are tested in `fhir_path`, against this binding —
/// so a break in the engine surfaces there. What that cannot catch is this
/// package's own wiring: whether R4's model answers the FhirNode contract the
/// engine navigates, and whether the value factory hands back R4 types. Those
/// are what this file pins down, and they are the reason it is safe for the
/// engine suites not to be duplicated here.
Future<void> main() async {
  final engine = await FHIRPathEngine.create(WorkerContext());

  Future<List<FhirBase>> eval(FhirBase? context, String expr) async =>
      (await engine.evaluate(context, engine.parse(expr))).cast<FhirBase>();

  final patient = Patient(
    id: 'pat1'.toFhirString,
    active: true.toFhirBoolean,
    birthDate: '1974-12-25'.toFhirDate,
    name: [
      HumanName(
        use: NameUse.official,
        family: 'Faulkenberry'.toFhirString,
        given: ['Grey'.toFhirString, 'J'.toFhirString],
      ),
      HumanName(family: 'Other'.toFhirString),
    ],
  );

  final observation = Observation(
    status: ObservationStatus.final_,
    code: CodeableConcept(
      coding: [
        Coding(
          system: 'http://loinc.org'.toFhirUri,
          code: '29463-7'.toFhirCode,
        ),
      ],
    ),
    valueQuantity: Quantity(
      value: 72.5.toFhirDecimal,
      unit: 'kg'.toFhirString,
      system: 'http://unitsofmeasure.org'.toFhirUri,
      code: 'kg'.toFhirCode,
    ),
  );

  group('the R4 model answers the node contract the engine walks', () {
    test('a named child is reachable, and repeats are a collection', () async {
      expect(
        (await eval(patient, 'Patient.name.family'))
            .map((e) => (e as FhirString).valueString),
        ['Faulkenberry', 'Other'],
      );
    });

    test('nested repeats flatten in document order', () async {
      expect(
        (await eval(patient, 'Patient.name.given'))
            .map((e) => (e as FhirString).valueString),
        ['Grey', 'J'],
      );
    });

    test('indexing into a repeat picks that element', () async {
      expect(
        (await eval(patient, 'Patient.name[1].family'))
            .map((e) => (e as FhirString).valueString),
        ['Other'],
      );
    });

    test('a resource reports its own type', () async {
      expect(
        (await eval(patient, 'Patient.type().name'))
            .map((e) => (e as FhirString).valueString),
        ['Patient'],
      );
    });

    test('an absent child is empty, not an error', () async {
      expect(await eval(patient, 'Patient.deceased'), isEmpty);
    });

    test('a coded child compares as its code', () async {
      expect(
        await eval(patient, "Patient.name.use = 'official'"),
        [true.toFhirBoolean],
      );
    });
  });

  group('polymorphic value[x]', () {
    test('value resolves through the [x] suffix', () async {
      final result = await eval(observation, 'Observation.value');
      expect(result.single, isA<Quantity>());
    });

    test('ofType narrows to the concrete type', () async {
      expect(
        (await eval(observation, 'Observation.value.ofType(Quantity).unit'))
            .map((e) => (e as FhirString).valueString),
        ['kg'],
      );
    });

    test('ofType on the wrong type is empty', () async {
      expect(
        await eval(observation, 'Observation.value.ofType(string)'),
        isEmpty,
      );
    });
  });

  group('the value factory hands back R4 types', () {
    test('a boolean result is a FhirBoolean', () async {
      expect((await eval(patient, 'true')).single, isA<FhirBoolean>());
    });

    test('a string result is a FhirString', () async {
      expect((await eval(patient, "'x'")).single, isA<FhirString>());
    });

    test('an integer result is a FhirInteger', () async {
      expect((await eval(patient, '1 + 1')).single, isA<FhirInteger>());
    });

    test('a decimal keeps its exact written form', () async {
      expect(
        ((await eval(patient, '1.50')).single as FhirDecimal).valueString,
        '1.50',
      );
    });

    test('a quantity literal becomes a Quantity', () async {
      expect((await eval(patient, "4.5 'mg'")).single, isA<Quantity>());
    });

    test('a date result is a FhirDate carrying its precision', () async {
      final result = (await eval(patient, 'Patient.birthDate')).single;
      expect(result, isA<FhirDate>());
      expect((result as FhirDate).valueString, '1974-12-25');
    });
  });

  // R4B Narrative.div txt-1 and txt-2 are both `htmlChecks()`; the engine
  // asks this binding, which answers with fhir_r4's own check.
  group('narrative checks', () {
    const ns = 'xmlns="http://www.w3.org/1999/xhtml"';
    Patient withDiv(String div) => Patient(
          text: Narrative(
            status: NarrativeStatus.generated,
            div: FhirXhtml.fromValidatedXhtml(div),
          ),
        );
    Future<bool> check(FhirBase context, String expr) async =>
        ((await eval(context, expr)).single as FhirBoolean).valueBoolean!;

    test('a legal narrative passes htmlChecks() and htmlChecks2()', () async {
      final p = withDiv('<div $ns><p>H<sub>2</sub>O</p></div>');
      expect(await check(p, 'text.div.htmlChecks()'), isTrue);
      expect(await check(p, 'text.div.htmlChecks2()'), isTrue);
    });

    test('markup fhir_r4 refuses fails htmlChecks()', () async {
      for (final inner in const [
        '<script>x</script>',
        '<a href="javascript:alert(1)">x</a>',
        '<span href="#x">x</span>',
      ]) {
        expect(
          await check(
            withDiv('<div $ns>$inner</div>'),
            'text.div.htmlChecks()',
          ),
          isFalse,
          reason: inner,
        );
      }
    });

    test('an empty narrative passes htmlChecks() but not htmlChecks2()',
        () async {
      final p = withDiv('<div $ns> </div>');
      expect(await check(p, 'text.div.htmlChecks()'), isTrue);
      expect(await check(p, 'text.div.htmlChecks2()'), isFalse);
    });
  });

  // A primitive's id and extensions are its children, as an Element's are
  // (HL7 Java org.hl7.fhir.r4b.model Element.listChildren, which
  // PrimitiveType does not override; hapifhir/org.hl7.fhir.core 89a4df6d,
  // read 2026-12-08). JSON puts them in `_birthDate`.
  group("a primitive's id and extensions", () {
    const birthTime =
        'http://hl7.org/fhir/StructureDefinition/patient-birthTime';
    final born = Patient.fromJson({
      'resourceType': 'Patient',
      'birthDate': '1974-12-25',
      '_birthDate': {
        'id': 'b1',
        'extension': [
          {'url': birthTime, 'valueDateTime': '1974-12-25T14:35:45-05:00'},
        ],
      },
    });
    Future<List<String?>> values(String expr) async =>
        [for (final n in await eval(born, expr)) n.primitiveValue];

    test('are found by name', () async {
      expect(
        await values("birthDate.extension('$birthTime').exists()"),
        ['true'],
      );
      expect(await values('birthDate.extension.count()'), ['1']);
      expect(await values('birthDate.id'), ['b1']);
    });

    test('are its children', () async {
      expect(await values('birthDate.children().count()'), ['2']);
      // id, the extension, and the extension's url and value.
      expect(await values('birthDate.descendants().count()'), ['4']);
      expect(
        await values('Patient.descendants().ofType(Extension).count()'),
        ['1'],
      );
    });

    test(
        'a value with only extensions has children; with only an id, the '
        'id', () async {
      final absent = Patient.fromJson({
        'resourceType': 'Patient',
        '_birthDate': {
          'extension': [
            {
              'url':
                  'http://hl7.org/fhir/StructureDefinition/data-absent-reason',
              'valueCode': 'unknown',
            },
          ],
        },
      });
      final idOnly = Patient.fromJson({
        'resourceType': 'Patient',
        '_birthDate': {'id': 'b1'},
      });
      // ele-1: hasValue() or (children().count() > id.count())
      const ele1 = 'birthDate.all(hasValue() or '
          '(children().count() > id.count()))';
      expect(
        [for (final n in await eval(absent, ele1)) n.primitiveValue],
        ['true'],
      );
      expect(
        [for (final n in await eval(idOnly, ele1)) n.primitiveValue],
        ['false'],
      );
    });
  });
}
