// Any failure of a step is the test's result, whatever its type.
// ignore_for_file: avoid_catches_without_on_clauses

import 'dart:convert';
import 'dart:io';

import 'package:collection/collection.dart';
import 'package:fhir_r4/fhir_r4.dart';
import 'package:fhir_r4_mapping/fhir_r4_mapping.dart';
import 'package:xml/xml.dart';

/// HL7's FHIR Mapping Language tests (https://github.com/FHIR/fhir-test-cases,
/// folder `r4b/structure-mapping`), read straight from the published files
/// in `structure-mapping/` (commit in `structure-mapping/SOURCE`; refresh
/// with `tool/update_hl7_mapping_tests.sh`).
///
/// `manifest.xml` lists each test as a source, a map (`.map` FML text or a
/// `.json` StructureMap) and the expected output. As in HL7's own runner
/// (org.hl7.fhir.validation StructureMappingTests.java), the source is
/// transformed by the map into a new target of the map's own target type,
/// and a JSON output must equal the expected JSON (property order aside).
///
/// An XML output is a CDA document: HL7's runner loads the CDA logical
/// models for it (validator/cda). This package generates no CDA types, so
/// those tests are reported as not run rather than as engine failures.
const suiteDir = 'test/hl7_mapping_tests/structure-mapping';

class Hl7MapTest {
  Hl7MapTest({
    required this.name,
    required this.source,
    required this.map,
    required this.output,
  });

  final String name;
  final String source;
  final String map;
  final String output;

  /// The last segment of the test's URL name.
  String get id => name.split('/').last;
}

List<Hl7MapTest> loadSuite([String dir = suiteDir]) {
  final doc = XmlDocument.parse(File('$dir/manifest.xml').readAsStringSync());
  return [
    for (final t in doc.rootElement.findElements('test'))
      Hl7MapTest(
        name: t.getAttribute('name')!,
        source: t.getAttribute('source')!,
        map: t.getAttribute('map')!,
        output: t.getAttribute('output')!,
      ),
  ];
}

enum Hl7MapOutcome { pass, fail, notRun }

class Hl7MapResult {
  Hl7MapResult(this.test, this.outcome, this.detail);
  final Hl7MapTest test;
  final Hl7MapOutcome outcome;

  /// Why it failed or was not run; one line.
  final String detail;
}

String _oneLine(Object? o) {
  // A parser message carries its stack trace, with this machine's paths.
  final s = o
      .toString()
      .split('StackTrace:')
      .first
      .replaceAll(RegExp(r'\s+'), ' ')
      .trim();
  return s.length > 400 ? '${s.substring(0, 400)}…' : s;
}

Future<Hl7MapResult> runTest(
  Hl7MapTest t, {
  String dir = suiteDir,
}) async {
  Map<String, dynamic> readJson(String file) =>
      jsonDecode(File('$dir/$file').readAsStringSync()) as Map<String, dynamic>;
  // Each step reports its own failure: reading the map, reading the
  // source, transforming.
  final StructureMap map;
  try {
    if (t.map.endsWith('.map')) {
      final parser = await StructureMapParser.create();
      map = parser.parse(File('$dir/${t.map}').readAsStringSync(), t.id);
    } else {
      map = StructureMap.fromJson(readJson(t.map));
    }
  } catch (e) {
    return Hl7MapResult(t, Hl7MapOutcome.fail, 'map: ${_oneLine(e)}');
  }
  // The map is read for every test; only the transform and comparison of
  // an XML (CDA) output are not run.
  if (!t.output.endsWith('.json')) {
    return Hl7MapResult(
      t,
      Hl7MapOutcome.notRun,
      'XML output ${t.output}: needs the CDA logical models',
    );
  }
  // HL7's runner parses the source into its element model, which does not
  // check cardinality (StructureMappingTests.java); the builder reads it
  // the same way.
  final ResourceBuilder source;
  try {
    source = ResourceBuilder.fromJson(readJson(t.source));
  } catch (e) {
    return Hl7MapResult(
      t,
      Hl7MapOutcome.fail,
      'source ${t.source} does not load: ${_oneLine(e)}',
    );
  }
  try {
    final result = await fhirMappingEngine(
      source,
      map,
      CanonicalResourceCache(),
      null,
    );
    final actual = result?.toJson();
    final expected = readJson(t.output);
    if (const DeepCollectionEquality().equals(actual, expected)) {
      return Hl7MapResult(t, Hl7MapOutcome.pass, '');
    }
    return Hl7MapResult(
      t,
      Hl7MapOutcome.fail,
      'expected ${_oneLine(jsonEncode(expected))}, '
      'got ${_oneLine(jsonEncode(actual))}',
    );
  } catch (e) {
    return Hl7MapResult(t, Hl7MapOutcome.fail, 'transform: ${_oneLine(e)}');
  }
}
