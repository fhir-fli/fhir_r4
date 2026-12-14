// Run by builder_whole_value_date_test.dart with TZ=America/New_York,
// where clocks go forward at 02:00 on 2025-03-09. Prints `ok`, or what went
// wrong.
import 'dart:io';

import 'package:fhir_r4_mapping/fhir_r4_mapping.dart';

void main() {
  final value = FhirDateTimeBuilder.fromString('2025-03-09T02:30:00Z');
  FhirDateTimeBuilder t(String s) => FhirDateTimeBuilder.fromString(s);
  final moved = (value + ExtendedDuration()).toString();
  final wrong = <String>[
    if (moved != '2025-03-09T02:30:00Z') 'Z + 0 gave $moved',
    // No offset is New York time here: 10:00 is 15:00Z, after 13:00Z.
    if (t('2025-01-01T10:00:00') > t('2025-01-01T12:00:00-01:00') != true)
      'a time with no offset is local',
    // 02:30 on 2025-03-09 does not exist in New York; it reads as 07:30Z.
    if (t('2025-03-09T02:30:00') != t('2025-03-09T07:30:00Z'))
      'a skipped hour is read an hour later',
  ];
  stdout.writeln(wrong.isEmpty ? 'ok' : wrong.join('; '));
}
