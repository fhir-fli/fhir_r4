// Run by whole_value_date_test.dart with TZ=America/New_York, where clocks
// go forward at 02:00 on 2025-03-09. Prints `ok`, or what went wrong.
import 'dart:io';

import 'package:fhir_r4/fhir_r4.dart';

void main() {
  FhirDateTime t(String s) => FhirDateTime.fromString(s);
  final wrong = <String>[
    if (t('2025-03-09T11:30:00+09:00') < t('2025-03-09T03:00:00Z') != true)
      'compare across offsets',
    if (t('2025-03-09T07:30:00+05:00') != t('2025-03-09T02:30:00Z'))
      'equal across offsets',
    if ((t('2025-03-09T01:30:00-05:00') + ExtendedDuration(hours: 1))
            .toString() !=
        '2025-03-09T02:30:00-05:00')
      'add an hour',
    // No offset is New York time here (FHIRPath N1 6.1: the local
    // server's offset): 10:00 is 15:00Z, after 13:00Z. Taken as UTC, it was
    // 10:00Z, before.
    if (t('2025-01-01T10:00:00') > t('2025-01-01T12:00:00-01:00') != true)
      'a time with no offset is local',
    // 02:30 on 2025-03-09 does not exist in New York; it reads as 03:30
    // EDT (07:30Z), as valueDateTime reads it. Taking the zone's offset
    // made it 06:30Z, equal to 01:30.
    if (t('2025-03-09T02:30:00') != t('2025-03-09T07:30:00Z'))
      'a skipped hour is read an hour later',
    if (t('2025-03-09T02:30:00') == t('2025-03-09T01:30:00'))
      'a skipped hour equals the hour before',
  ];
  stdout.writeln(wrong.isEmpty ? 'ok' : wrong.join('; '));
}
