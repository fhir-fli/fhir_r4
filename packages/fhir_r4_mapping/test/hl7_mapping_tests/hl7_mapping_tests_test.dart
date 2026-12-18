import 'dart:io';

import 'package:test/test.dart';

import 'suite.dart';

/// Runs HL7's mapping tests (see suite.dart).
///
/// `known_failures.tsv` lists the tests this engine failed when the runner
/// was added (2026-12-18), with the failure seen then; none is fixed yet or
/// adjudicated one by one. A listed test must still fail, the same way,
/// and every other test must pass, so a fix, a regression, a change in how
/// a test fails or a new upstream test turns this red until the list is
/// updated (`dart run tool/hl7_mapping_tests_report.dart out.tsv` writes
/// the current results). Tests with an XML (CDA) output are skipped.
void main() {
  final known = <String, String>{
    for (final line in File('test/hl7_mapping_tests/known_failures.tsv')
        .readAsLinesSync()
        .where((l) => l.trim().isNotEmpty))
      line.split('\t').first: line.split('\t').skip(1).join('\t'),
  };
  final tests = loadSuite();

  test('the manifest and the known-failure list agree on test names', () {
    final ids = {for (final t in tests) t.id};
    expect(ids, hasLength(tests.length), reason: 'test ids are unique');
    expect(known.keys.where((k) => !ids.contains(k)), isEmpty);
  });

  for (final t in tests) {
    test(t.id, () async {
      final r = await runTest(t);
      if (r.outcome == Hl7MapOutcome.notRun) {
        markTestSkipped(r.detail);
        return;
      }
      if (known.containsKey(t.id)) {
        expect(
          r.outcome,
          Hl7MapOutcome.fail,
          reason: '${t.id} now passes: take it out of known_failures.tsv',
        );
        // The same failure as recorded, so a change in how it fails shows.
        expect(r.detail, known[t.id], reason: '${t.id} fails differently');
      } else {
        expect(r.outcome, Hl7MapOutcome.pass, reason: r.detail);
      }
    });
  }
}
