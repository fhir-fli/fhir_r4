// The Builder mirror of fhir_r4's whole_value_date_test.dart: a date,
// dateTime or instant string is read whole or refused. The Builder matched
// any prefix of its regex, so "2025-13-45" read as "2025" (the parts were
// checked, but only the parts that matched).
import 'dart:io';

import 'package:fhir_r4_mapping/fhir_r4_mapping.dart';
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
  test('values that are not whole dates are refused', () {
    for (final value in [
      '2025-13-45',
      '2025-1-01',
      '2025-02-30',
      '0000',
      '2025-03-07T10:30:00Z',
    ]) {
      expect(
        () => FhirDateBuilder.fromString(value),
        throwsArgumentError,
        reason: value,
      );
    }
    for (final value in [
      '2025-13-45',
      '2025-03-07T24:00:00Z',
      '2025-03-07T10:30:00+05',
      '2025-03-07T10:30:00Zjunk',
      '2025-03-07TZ',
      '2025T10', // an hour with no day
      '2025-03T10:30',
      // Hours and minutes with an offset: the dateTime regex requires
      // seconds, and HL7's Java model refuses it. It was read.
      '2025-03-07T10:30Z',
      '2025-03-07T10:30+05:00',
    ]) {
      expect(
        () => FhirDateTimeBuilder.fromString(value),
        throwsArgumentError,
        reason: value,
      );
    }
  });

  test('whole values are kept as written', () {
    for (final value in ['2025', '2025-03', '2024-02-29']) {
      expect(FhirDateBuilder.fromString(value).valueString, value);
    }
    for (final value in [
      '2025-03-07T10:30:00',
      '2025-03-07T10:30:00+05:30',
      '2025-03-07T23:59:60Z',
    ]) {
      expect(FhirDateTimeBuilder.fromString(value).valueString, value);
      // build() reads it back as a FhirDateTime.
      expect(FhirDateTimeBuilder.fromString(value).build().valueString, value);
    }
  });

  test('adding a duration', () {
    // Hours stay hours, days stay days: 7 days became a week that plus
    // dropped, and 28 days a month.
    final d = FhirDateBuilder.fromString('2025-01-01');
    expect((d + ExtendedDuration(days: 7)).toString(), '2025-01-08');
    expect((d + ExtendedDuration(days: 28)).toString(), '2025-01-29');
    expect((d + ExtendedDuration(weeks: 2)).toString(), '2025-01-15');
    expect((d - ExtendedDuration(days: 7)).toString(), '2024-12-25');
    final e = ExtendedDuration.fromDuration(const Duration(hours: 25));
    expect([e.days, e.hours], [0, 25]);
    // .1234 + 1 ms was written .124400.
    expect(
      (FhirDateTimeBuilder.fromString('2025-03-07T10:00:00.1234Z') +
              ExtendedDuration(milliseconds: 1))
          .toString(),
      '2025-03-07T10:00:00.1244Z',
    );
  });

  test('a time fromJson refuses is refused when made', () {
    // build() goes through FhirDateTime.fromJson; a Builder made from
    // '2025-03-07T10:30' could not be built.
    for (final value in ['2025-03-07T', '2025-03-07T10', '2025-03-07T10:30']) {
      expect(
        () => FhirDateTimeBuilder.fromString(value),
        throwsArgumentError,
        reason: value,
      );
    }
    expect(
      () => FhirDateTimeBuilder.fromUnits(
        year: 2025,
        month: 3,
        day: 7,
        hour: 10,
      ),
      throwsArgumentError,
    );
  });

  test('a date from a UTC DateTime has no offset, and one Z otherwise', () {
    expect(
      FhirDateBuilder.fromDateTime(DateTime.utc(2025, 3, 7, 10)).valueString,
      '2025-03-07',
    );
    expect(
      FhirDateTimeBuilder.fromDateTime(DateTime.utc(2025, 3, 7, 10, 30))
          .valueString,
      '2025-03-07T10:30:00.000Z',
    );
  });

  test('microseconds: three digits, compared by value', () {
    expect(
      FhirDateTimeBuilder.fromUnits(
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
      FhirDateTimeBuilder.fromString('2025-03-07T10:30:00.005006Z') ==
          FhirDateTimeBuilder.fromString('2025-03-07T10:30:00.011Z'),
      isFalse,
    );
  });

  // Second review, 2026-12-13: the Builder's arithmetic matches the core's.
  test('day and month arithmetic', () {
    expect(
      (FhirDateBuilder.fromString('2025-01-15') - ExtendedDuration(months: 1))
          .toString(),
      '2024-12-15',
    );
    expect(
      (FhirDateBuilder.fromString('2025-03-01') - ExtendedDuration(days: 1))
          .toString(),
      '2025-02-28',
    );
    expect(
      (FhirDateBuilder.fromString('2025-01-31') + ExtendedDuration(months: 1))
          .toString(),
      '2025-02-28',
    );
  });

  test('offsets and the machine zone', () {
    // Fails on the old code only where clocks change that night (checked
    // with TZ=America/New_York).
    expect(
      (FhirDateTimeBuilder.fromString('2025-03-09T02:30:00Z') +
              ExtendedDuration())
          .toString(),
      '2025-03-09T02:30:00Z',
    );
    expect(
      FhirDateTimeBuilder.fromString('2025-03-07T10:30:00-03:15').toString(),
      '2025-03-07T10:30:00-03:15',
    );
    expect(
      FhirDateTimeBuilder.fromString('2025-03-07T10:30:00.123456+05:00')
          .adjustToPrecision(TemporalPrecisionEnum.second)
          .toString(),
      '2025-03-07T10:30:00+05:00',
    );
  });
  for (final zone in ['America/New_York', 'Pacific/Kwajalein', 'UTC']) {
    test(
      'offsets ignore the machine zone; no offset uses it ($zone)',
      () async {
        // In a CI runner's UTC the old code passed too; a child process with
        // TZ set is the only way to test this here.
        final result = await Process.run(
          _dartExecutable(),
          ['run', 'test/tz_probe.dart'],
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

  test(
    'the year is checked when an element is given too',
    () async {
      // The range was skipped whenever an element was given; only an assert
      // caught it, so a test run (asserts on) passed and an app kept year 0.
      final result = await Process.run(
        _dartExecutable(),
        ['run', 'test/year_probe.dart'],
      );
      expect(result.exitCode, 0, reason: '${result.stdout}${result.stderr}');
      expect(result.stdout.toString().trim(), 'ok');
    },
    // A child `dart run` compiles the package first; under a full
    // suite that took more than the 30 s default.
    timeout: const Timeout(Duration(minutes: 5)),
  );

  test('a value moved past year 9999 compares', () {
    final high = FhirDateTimeBuilder.fromString('9999-12-31T23:59:59-05:00');
    final low = FhirDateTimeBuilder.fromString('0001-01-01T00:00:00+05:30');
    expect(high.hashCode, isA<int>());
    expect(([high, low]..sort()).first, same(low));
  });
}
