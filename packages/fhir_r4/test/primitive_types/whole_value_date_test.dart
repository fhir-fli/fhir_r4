// A date, dateTime or instant string is read whole or refused: never cut
// short to the part that matched, never kept when it names no real day.
//
// R4B profiles-types.json 4.3.0 (read 2026-12-13):
//   date      ([0-9]([0-9]([0-9][1-9]|[1-9]0)|[1-9]00)|[1-9]000)
//             (-(0[1-9]|1[0-2])(-(0[1-9]|[1-2][0-9]|3[0-1]))?)?
//             "Dates SHALL be valid dates."
//   dateTime  ...(T([01][0-9]|2[0-3]):[0-5][0-9]:([0-5][0-9]|60)(\.[0-9]+)?
//             (Z|(\+|-)((0[0-9]|1[0-3]):[0-5][0-9]|14:00)))?)?)?
//   instant   the same, every part required.
//
// fhir_r4 0.15.3 read "2025-13-45" as "2025" and "2025-03-07T10:30:00+05"
// as 10:30Z, and kept "2025-02-30" whenever asserts were off (measured
// 2026-12-13).
import 'dart:io';

import 'package:fhir_r4/fhir_r4.dart';
import 'package:test/test.dart';

/// The SDK's `dart`, for the child processes. Under `flutter test` this
/// process is `flutter_tester`, which takes `run <file>` as its own
/// arguments and never exits: every child-process test here timed out on
/// CI at 5 minutes (fhir-fli/fhir_r4#73, 2026-12-15), as fhir_r4_db's zone
/// test did before it got the same fix. `flutter test` sets FLUTTER_ROOT;
/// the SDK's own `dart` is under it (not `bin/dart`, a wrapper that takes
/// Flutter's lock).
String _dartExecutable() {
  final self = Platform.resolvedExecutable;
  final name = self.split(Platform.pathSeparator).last;
  if (name == 'dart' || name == 'dart.exe') return self;
  final root = Platform.environment['FLUTTER_ROOT'];
  if (root == null) {
    throw StateError('running under $self with no FLUTTER_ROOT');
  }
  final exe = Platform.isWindows ? 'dart.exe' : 'dart';
  return [root, 'bin', 'cache', 'dart-sdk', 'bin', exe]
      .join(Platform.pathSeparator);
}

void main() {
  group('fromString refuses what is not a whole value', () {
    const notDates = [
      '2025-13-45', // month 13
      '2025-1-01', // one-digit month
      '2025-03-7', // one-digit day
      '2025-02-29', // not a leap year
      '2025-02-30',
      '2025-06-31',
      '2100-02-29', // a century, not a leap year
      '0000', // no year 0
      '2025-03-07T10:30:00Z', // a date has no time
      '2012-01-31T-05:00', // nor an offset
      '2025-03-07junk',
      'abcdefgh',
      '',
    ];
    for (final value in notDates) {
      test('date "$value"', () {
        expect(() => FhirDate.fromString(value), throwsArgumentError);
        expect(FhirDate.tryParse(value), isNull);
      });
    }

    const notDateTimes = [
      '2025-13-45',
      '2025-1-01',
      '2025-02-29',
      '2025-06-31T10:30:00Z',
      '2025-03-07T24:00:00Z', // hour 24
      '2025-03-07T10:60:00Z',
      '2025-03-07T10:30:61Z',
      '2025-03-07T10:30:00+05', // an offset needs its minutes
      '2025-03-07T10:30:00+15:00', // beyond +14:00
      '2025-03-07T10:30:00Zjunk',
      '2025-03-07 10:30:00Z', // a space for the T
      '2025-03-07TZ', // an offset with no time
      '2025-03-07Z', // not in R4B (the offset is inside the time)
      '2025T10', // an hour with no day
      '2020-Bla',
    ];
    for (final value in notDateTimes) {
      test('dateTime "$value"', () {
        expect(() => FhirDateTime.fromString(value), throwsArgumentError);
        expect(FhirDateTime.tryParse(value), isNull);
      });
    }

    const notInstants = [
      '2025-03-07T10:30Z', // an instant needs seconds
      '2025-02-30T10:30:00Z',
      '2025-03-07T10:30:00Zjunk',
    ];
    for (final value in notInstants) {
      test('instant "$value"', () {
        expect(() => FhirInstant.fromString(value), throwsArgumentError);
      });
    }
  });

  group('fromString keeps a whole value as written', () {
    const dates = ['2025', '2025-03', '2025-03-07', '2024-02-29', '2000-02-29'];
    for (final value in dates) {
      test('date "$value"', () {
        expect(FhirDate.fromString(value).valueString, value);
      });
    }
    // A time with seconds and no offset is read, as fromJson reads it.
    const dateTimes = [
      '2025',
      '2025-03-07',
      '2025-03-07T10:30:00',
      '2025-03-07T10:30:00Z',
      '2025-03-07T10:30:00+05:30',
      '2025-03-07T10:30:00-14:00',
      '2025-03-07T23:59:60Z', // a leap second
      '2025-03-07T10:30:00.1234567890Z', // R4B: any number of digits
    ];
    for (final value in dateTimes) {
      test('dateTime "$value"', () {
        expect(FhirDateTime.fromString(value).valueString, value);
      });
    }
    test('what fromJson refuses, fromString refuses', () {
      // Made here, such a value was written into a resource and then the
      // resource did not read back.
      for (final value in [
        '2025-03-07T',
        '2025-03-07T10',
        '2025-03-07T10:30',
      ]) {
        expect(
          () => FhirDateTime.fromString(value),
          throwsArgumentError,
          reason: value,
        );
        expect(FhirDateTime.tryParse(value), isNull, reason: value);
      }
    });
    test("FHIRPath's partial times come from fromFhirPath", () {
      // FHIRPath N1, DATETIME literal: '@' DATEFORMAT 'T' (TIMEFORMAT
      // TIMEZONEOFFSETFORMAT?)?
      expect(
        FhirDateTime.fromFhirPath('2025-03-07T10').valueString,
        '2025-03-07T10',
      );
      expect(
        FhirDateTime.fromFhirPath('2025-03-07T10:30').valueString,
        '2025-03-07T10:30',
      );
      expect(
        FhirDateTime.fromFhirPath('2025-03-07T').valueString,
        '2025-03-07',
      );
      expect(FhirDateTime.tryParseFhirPath('2025-13-45'), isNull);
      // Its own string kept through copyWith; a new one is checked.
      final partial = FhirDateTime.fromFhirPath('2025-03-07T10');
      expect(partial.copyWith().valueString, '2025-03-07T10');
      expect(
        () => partial.copyWith(newValue: '2025-03-07T11'),
        throwsArgumentError,
      );
    });
    test('adjustToPrecision refuses a time fromJson refuses', () {
      final value = FhirDateTime.fromString('2025-03-07T10:30:00');
      expect(
        () => value.adjustToPrecision(TemporalPrecisionEnum.hour),
        throwsArgumentError,
      );
      expect(
        () => value.adjustToPrecision(TemporalPrecisionEnum.minute),
        throwsArgumentError,
      );
      // With an offset too: the dateTime regex requires seconds.
      expect(
        () => FhirDateTime.fromString('2025-03-07T10:30:00Z')
            .adjustToPrecision(TemporalPrecisionEnum.minute),
        throwsArgumentError,
      );
    });
    test('quotes and spaces round a value are dropped', () {
      expect(FhirDate.fromString('"2025-03-07"').valueString, '2025-03-07');
      expect(FhirDate.fromString(' 2025-03-07 ').valueString, '2025-03-07');
    });
  });

  // fromJson reads what HL7's Java parser reads
  // (org.hl7.fhir.r4b.model.BaseDateTimeType.parse, read 2026-12-13): a
  // time with no offset when it has seconds (fhir_r4_db searches such
  // values, search 3.1.1.4.7), but not an hour alone, hours and minutes
  // (with or without an offset), or a trailing T.
  group('adding a duration', () {
    // Hours stay hours and days stay days (a day is not always 24 hours,
    // a month is not 4 weeks). Folded, 7 days became a week that plus
    // dropped, 28 days a month, and fromDuration counted a Duration's days
    // twice.
    test('days and weeks are added', () {
      final d = FhirDate.fromString('2025-01-01');
      expect((d + ExtendedDuration(days: 7)).toString(), '2025-01-08');
      expect((d + ExtendedDuration(days: 28)).toString(), '2025-01-29');
      expect((d + ExtendedDuration(weeks: 2)).toString(), '2025-01-15');
      expect((d - ExtendedDuration(days: 7)).toString(), '2024-12-25');
    });
    test('a Duration is its exact length', () {
      final e = ExtendedDuration.fromDuration(const Duration(hours: 25));
      expect([e.days, e.hours], [0, 25]);
      expect(
        (FhirDateTime.fromString('2025-01-01T00:00:00Z') + e).toString(),
        '2025-01-02T01:00:00Z',
      );
      final year = ExtendedDuration.fromDuration(const Duration(days: 365));
      expect(
        (FhirDateTime.fromString('2024-01-01T00:00:00Z') + year).toString(),
        '2024-12-31T00:00:00Z',
      );
    });
    test('a fraction keeps its own length', () {
      // .1234 + 1 ms was written .124400.
      expect(
        (FhirDateTime.fromString('2025-03-07T10:00:00.1234Z') +
                ExtendedDuration(milliseconds: 1))
            .toString(),
        '2025-03-07T10:00:00.1244Z',
      );
    });
  });

  group('fromJson refuses what is not a whole value', () {
    test('a time with seconds and no offset is read', () {
      expect(
        FhirDateTime.fromJson({'value': '2025-03-07T10:30:00'}).valueString,
        '2025-03-07T10:30:00',
      );
    });
    test('a cut-off or impossible value is refused', () {
      for (final value in [
        '2025-13-45',
        '2025-02-30',
        '2025-03-07T10:30:00+05',
        '2025-03-07T',
        '2025T',
        '2025-03-07T10',
        '2025-03-07T10:30',
        // Hours and minutes with an offset: the regex requires seconds, and
        // HL7's Java model refuses it ("datatype DateTimeType does not
        // support MINUTE precision", measured 2026-12-14). It was read.
        '2025-03-07T10:30+05:00',
        '2025-03-07T10:30Z',
      ]) {
        expect(
          () => FhirDateTime.fromJson({'value': value}),
          throwsArgumentError,
          reason: value,
        );
      }
    });
    test('quotes are not dropped', () {
      expect(
        () => FhirDate.fromJson({'value': '"2025-03-07"'}),
        throwsArgumentError,
      );
    });
    test('a resource with an impossible birthDate does not parse', () {
      for (final birthDate in ['2025-13-45', '2025-02-30']) {
        expect(
          () => Patient.fromJson({
            'resourceType': 'Patient',
            'birthDate': birthDate,
          }),
          throwsA(anything),
          reason: birthDate,
        );
      }
      expect(
        Patient.fromJson({'resourceType': 'Patient', 'birthDate': '2024-02-29'})
            .birthDate
            ?.valueString,
        '2024-02-29',
      );
    });
  });

  group('parts are checked in every build, not by assert', () {
    test('fromUnits refuses a day the month does not have', () {
      expect(
        () => FhirDate.fromUnits(year: 2025, month: 2, day: 29),
        throwsArgumentError,
      );
      expect(
        () => FhirDateTime.fromUnits(year: 2025, month: 4, day: 31),
        throwsArgumentError,
      );
      expect(
        () => FhirDateTime.fromUnits(year: 2025, month: 3, day: 7, hour: 24),
        throwsArgumentError,
      );
    });
  });

  group('values built from a DateTime', () {
    test('a UTC DateTime gives one Z', () {
      expect(
        FhirDateTime.fromDateTime(DateTime.utc(2025, 3, 7, 10, 30, 0, 5, 6))
            .valueString,
        '2025-03-07T10:30:00.005006Z',
      );
    });
    test('a date from a UTC DateTime has no offset', () {
      expect(
        FhirDate.fromDateTime(DateTime.utc(2025, 3, 7, 10)).valueString,
        '2025-03-07',
      );
      expect(
        FhirDate.fromUnits(year: 2025, month: 3, day: 7, isUtc: true)
            .valueString,
        '2025-03-07',
      );
    });
  });

  group('parts of a second below a millisecond', () {
    FhirDateTime at(String fraction) =>
        FhirDateTime.fromString('2025-03-07T10:30:00.${fraction}Z');
    test('compare by their value', () {
      // .005006 is 5 ms and 6 us; .011 is 11 ms. Read as six-digit
      // microseconds, 006 became 6000 us, so the two were equal.
      expect(at('005006') == at('011'), isFalse);
      expect(at('005006') == at('005006'), isTrue);
      expect(at('123456') > at('500'), isFalse);
      expect(at('123456') < at('500'), isTrue);
    });
    test('survive adding nothing', () {
      expect(
        (at('123456') + ExtendedDuration()).valueString,
        '2025-03-07T10:30:00.123456Z',
      );
      expect(
        (at('123456789') + ExtendedDuration(microseconds: 1)).valueString,
        '2025-03-07T10:30:00.123457789Z',
      );
    });
    test('fromUnits writes three digits and takes 0-999', () {
      expect(
        FhirDateTime.fromUnits(
          year: 2025,
          month: 3,
          day: 7,
          hour: 10,
          minute: 30,
          second: 0,
          millisecond: 5,
          microsecond: 6,
          isUtc: true,
        ).valueString,
        '2025-03-07T10:30:00.005006Z',
      );
      expect(
        () => FhirDateTime.fromUnits(
          year: 2025,
          month: 3,
          day: 7,
          hour: 10,
          minute: 30,
          second: 0,
          millisecond: 5,
          microsecond: 1000,
        ),
        throwsArgumentError,
      );
    });
  });

  group('an offset is kept only where it is written', () {
    test('a date read back is the same day at the same moment', () {
      final date =
          FhirDate.fromUnits(year: 2025, month: 3, day: 7, isUtc: true);
      final again = FhirDate.fromJson(date.toJson());
      expect(again.valueString, date.valueString);
      expect(again.valueDateTime, date.valueDateTime);
    });
    test('a dateTime with no time has no offset in R4B', () {
      final value = FhirDateTime.fromUnits(
        year: 2025,
        month: 3,
        day: 7,
        timeZoneOffset: 5,
        isUtc: false,
      );
      expect(value.valueString, '2025-03-07');
      expect(
        FhirDateTime.fromJson(value.toJson()).valueDateTime,
        value.valueDateTime,
      );
    });
  });

  test('== with a string that is not a date is false, not a throw', () {
    final date = FhirDate.fromString('2015-02-04');
    // The old parser read the date out of '@2015-02-04', so this was true.
    expect(date.equals('@2015-02-04'), isFalse);
    expect(date.equals('not a date'), isFalse);
    expect(date.equals('2015-02-04'), isTrue);
  });

  // Second review, 2026-12-13. The time-zone cases fail on the old code
  // only on a machine whose zone changes clocks that night (checked with
  // TZ=America/New_York); the rest fail on the old code anywhere.
  group('arithmetic and comparison', () {
    FhirDateTime t(String s) => FhirDateTime.fromString(s);
    test('a month that lacks the day ends on its last day', () {
      // FHIRPath N1 6.7, month: "the last day of the resulting calendar
      // month is used".
      expect(
        (FhirDate.fromString('2025-01-31') + ExtendedDuration(months: 1))
            .toString(),
        '2025-02-28',
      );
      expect(
        (FhirDate.fromString('2024-02-29') + ExtendedDuration(years: 1))
            .toString(),
        '2025-02-28',
      );
      expect(
        (FhirDate.fromString('2025-01-15') - ExtendedDuration(months: 13))
            .toString(),
        '2023-12-15',
      );
    });
    test('a value with an offset ignores the machine zone', () {
      expect(
        t('2025-03-09T11:30:00+09:00') < t('2025-03-09T03:00:00Z'),
        isTrue,
      );
      expect(
        t('2025-03-09T07:30:00+05:00') == t('2025-03-09T02:30:00Z'),
        isTrue,
      );
      expect(
        (t('2025-03-09T01:30:00-05:00') + ExtendedDuration(hours: 1))
            .toString(),
        '2025-03-09T02:30:00-05:00',
      );
    });
    test('a leap second is the same moment at any offset', () {
      expect(
        t('2016-12-31T23:59:60+01:00') == t('2016-12-31T22:59:60Z'),
        isTrue,
      );
    });
    test('sorting is by moment', () {
      final list = [t('2025-03-07T10:00:00+05:00'), t('2025-03-07T09:00:00Z')]
        ..sort();
      expect(list.first.toString(), '2025-03-07T10:00:00+05:00');
    });
    test('difference reads offsets and sub-millisecond digits', () {
      expect(
        t('2025-03-07T10:00:00.123456+05:00')
            .difference(t('2025-03-07T05:00:00Z')),
        const Duration(microseconds: 123456),
      );
    });
  });

  group('a value keeps what it was given', () {
    test('every offset the spec allows reads back unchanged', () {
      final changed = <String>[];
      for (final sign in ['+', '-']) {
        for (var h = 0; h <= 14; h++) {
          for (var m = 0; m < 60; m++) {
            if (h == 14 && m > 0) continue;
            final value = '2025-03-07T10:30:00$sign'
                '${'$h'.padLeft(2, '0')}:${'$m'.padLeft(2, '0')}';
            if (FhirDateTime.fromJson({'value': value}).toString() != value) {
              changed.add(value);
            }
          }
        }
      }
      expect(changed, isEmpty);
    });
    test('a negative offset that is not a half hour compares right', () {
      expect(
        FhirDateTime.fromString('2025-03-07T10:30:00-03:15') ==
            FhirDateTime.fromString('2025-03-07T13:45:00Z'),
        isTrue,
      );
    });
    test('adjustToPrecision keeps the offset and the fraction', () {
      final value = FhirDateTime.fromString('2025-03-07T10:30:00.123456+05:00');
      expect(
        value.adjustToPrecision(TemporalPrecisionEnum.second).toString(),
        '2025-03-07T10:30:00+05:00',
      );
      expect(
        value.adjustToPrecision(TemporalPrecisionEnum.millisecond).toString(),
        '2025-03-07T10:30:00.123456+05:00',
      );
    });
    test('an instant with no offset is not given one when read', () {
      final value = FhirInstant.fromString('2025-03-07T10:30:00');
      expect(value.timeZoneOffset, isNull);
      expect(value.isUtc, isFalse);
      expect(value.toString(), '2025-03-07T10:30:00');
      // Adding runs in the machine's zone and the result carries its
      // offset, as HL7's Java model writes it; the moment is unchanged.
      final added = value + ExtendedDuration();
      expect(
        added.valueDateTime!.isAtSameMomentAs(value.valueDateTime!),
        isTrue,
      );
      expect(added.isUtc || added.timeZoneOffset != null, isTrue);
    });
    test('copyWith keeps id and extensions', () {
      final value = FhirDateTime.fromString('2025-03-07T10:30:00Z').copyWith(
        id: 'd1'.toFhirString,
        extension_: [FhirExtension(url: 'http://example.org/x'.toFhirString)],
      );
      expect(value.id?.toString(), 'd1');
      expect(value.extension_, hasLength(1));
    });
  });
  for (final zone in [
    'America/New_York',
    'Pacific/Kwajalein',
    'Pacific/Apia',
  ]) {
    test(
      'offsets ignore the machine zone; no offset uses it ($zone)',
      () async {
        // In a CI runner's UTC the old code passed too; a child process with
        // TZ set is the only way to test this here.
        final result = await Process.run(
          _dartExecutable(),
          ['run', 'test/primitive_types/tz_probe.dart'],
          environment: {'TZ': zone},
        );
        expect(result.exitCode, 0, reason: '${result.stdout}${result.stderr}');
        expect(result.stdout.toString().trim(), 'ok');
      },
      // A child `dart run` compiles the package first; under a full
      // suite that took more than the 30 s default.
      timeout: const Timeout(Duration(minutes: 5)),
    );
  }

  group('comparing at the edges', () {
    FhirDateTime j(String s) => FhirDateTime.fromJson({'value': s});
    test('a value moved past year 9999 or before year 1 compares', () {
      // Moved to UTC these are in year 10000 and year 0; == and sort threw.
      final high = j('9999-12-31T23:59:59-05:00');
      final low = j('0001-01-01T00:00:00+05:30');
      expect(high.equals(j('9999-12-31T23:59:59Z')), isFalse);
      expect(high.hashCode, isA<int>());
      expect(([high, low]..sort()).first, low);
      expect(high > low, isTrue);
    });
    test('a fraction of a second compares as a decimal', () {
      // Joined into one integer, more digits counted for more, and 20
      // digits overflowed.
      expect(
        j('2025-03-07T10:30:00.1000000001Z') > j('2025-03-07T10:30:00.2Z'),
        isFalse,
      );
      final a = j('2025-03-07T10:30:00.1234567890Z');
      final b = j('2025-03-07T10:30:00.123456789Z');
      expect(a.equals(b), isTrue);
      expect(a.hashCode, b.hashCode);
      final long = j('2025-03-07T10:30:00.12345678901234567890Z');
      expect(long.hashCode, isA<int>());
      expect(long.compareTo(long.copyWith()), 0);
    });
  });
}
