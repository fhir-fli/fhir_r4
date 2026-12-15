// Run by builder_whole_value_date_test.dart with TZ=America/New_York,
// where clocks go forward at 02:00 on 2025-03-09. Prints `ok`, or what went
// wrong.
import 'dart:io';

import 'package:fhir_r4_mapping/fhir_r4_mapping.dart';

void main() {
  final value = FhirDateTimeBuilder.fromString('2025-03-09T02:30:00Z');
  FhirDateTimeBuilder t(String s) => FhirDateTimeBuilder.fromString(s);
  final moved = (value + ExtendedDuration()).toString();
  final zone = Platform.environment['TZ'];
  final wrong = <String>[
    if (zone == 'America/New_York') ...[
      if (moved != '2025-03-09T02:30:00Z') 'Z + 0 gave $moved',
      // Adding to a value with no offset runs in the machine's zone and the
      // result carries its offset, as HL7's Java model writes it. 01:30 +
      // 1 hour was 02:30, a time the clocks skip.
      if ((t('2025-03-09T01:30:00') + ExtendedDuration(hours: 1)).toString() !=
          '2025-03-09T03:30:00-04:00')
        'an hour across the skipped hour',
      if ((t('2025-03-08T12:00:00') + ExtendedDuration(hours: 24)).toString() !=
          '2025-03-09T13:00:00-04:00')
        '24 hours across the skipped hour',
      if ((t('2025-03-08T12:00:00') + ExtendedDuration(days: 1)).toString() !=
          '2025-03-09T12:00:00-04:00')
        'a day across the skipped hour',
      // A value with an offset adds on its own clock (N1 6.7 adds to the day
      // component). HL7's Java adds in the machine's zone even here and
      // gives 19:00:00Z.
      if ((t('2025-03-08T20:00:00Z') + ExtendedDuration(days: 1)).toString() !=
          '2025-03-09T20:00:00Z')
        'a day with a fixed offset',
      // No offset is New York time here: 10:00 is 15:00Z, after 13:00Z.
      if (t('2025-01-01T10:00:00') > t('2025-01-01T12:00:00-01:00') != true)
        'a time with no offset is local',
      // 02:30 on 2025-03-09 does not exist in New York; it reads as 07:30Z.
      if (t('2025-03-09T02:30:00') != t('2025-03-09T07:30:00Z'))
        'a skipped hour is read an hour later',
      // 01:30 on 2025-11-02 happens twice in New York. HL7's Java parser
      // (a GregorianCalendar in the default zone) reads the second,
      // standard-time one, 06:30Z; Dart's DateTime reads the first, 05:30Z.
      if (t('2025-11-02T01:30:00') != t('2025-11-02T06:30:00Z'))
        'a repeated hour is read as its second time',
      if (t('2025-11-02T01:30:00').valueDateTime!.toUtc() !=
          DateTime.utc(2025, 11, 2, 6, 30))
        'valueDateTime reads a repeated hour as its second time',
      // A leap second rolls 00:59:60 into the repeated 01:00, read as its
      // second time: 06:00Z, as Java reads it (the hour check missed it).
      if (t('2025-11-02T00:59:60') != t('2025-11-02T06:00:00Z'))
        'a leap second into a repeated hour',
    ],
    // Kwajalein repeated 23 hours on 1969-09-30. Java reads 12:00 that day
    // as its second time, 1969-10-01T00:00Z; looking 3 hours either side
    // found the first, 1969-09-30T01:00Z.
    if (zone == 'Pacific/Kwajalein' &&
        t('1969-09-30T12:00:00') != t('1969-10-01T00:00:00Z'))
      'a day-long repeat',
    // At UTC+0 a stamped offset is written +00:00, as the model and HL7's
    // Java write it; the Builder wrote Z.
    if (zone == 'UTC' &&
        (t('2025-01-01T10:00:00') + ExtendedDuration(hours: 1)).toString() !=
            '2025-01-01T11:00:00+00:00')
      'a stamped zero offset is +00:00',
  ];
  stdout.writeln(wrong.isEmpty ? 'ok' : wrong.join('; '));
}
