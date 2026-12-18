// Runs HL7's mapping tests and writes one line per test, as it goes, to the
// TSV named on the command line: id, PASS/FAIL/NOT RUN, detail. Run from
// the package root: dart run tool/hl7_mapping_tests_report.dart <out.tsv>
import 'dart:io';

import '../test/hl7_mapping_tests/suite.dart';

Future<void> main(List<String> args) async {
  final out = File(args.isEmpty ? 'hl7_mapping_tests_results.tsv' : args[0])
      .openSync(mode: FileMode.write)
    ..writeStringSync('id\tresult\tdetail\n');
  final counts = <Hl7MapOutcome, int>{};
  for (final t in loadSuite()) {
    final r = await runTest(t);
    counts[r.outcome] = (counts[r.outcome] ?? 0) + 1;
    out
      ..writeStringSync('${t.id}\t${r.outcome.name}\t'
          '${r.detail.replaceAll('\t', ' ')}\n')
      ..flushSync();
  }
  out.closeSync();
  stdout.writeln(counts);
}
