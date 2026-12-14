// Run by builder_whole_value_date_test.dart with `dart run`, so asserts
// are off as in a compiled app. Prints `ok`, or what went wrong.
import 'dart:io';

import 'package:fhir_r4_mapping/fhir_r4_mapping.dart';

void main() {
  final kept = <String>[];
  for (final year in [0, 10000]) {
    try {
      FhirDateTimeBuilder.fromUnits(year: year, element: ElementBuilder());
      kept.add('$year');
      // ignore: avoid_catching_errors
    } on ArgumentError {
      // Refused, as it should be.
    }
  }
  stdout.writeln(kept.isEmpty ? 'ok' : 'kept year ${kept.join(', ')}');
}
