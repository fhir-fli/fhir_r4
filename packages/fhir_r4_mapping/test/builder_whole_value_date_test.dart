// The Builder mirror of fhir_r4's whole_value_date_test.dart: a date,
// dateTime or instant string is read whole or refused. The Builder matched
// any prefix of its regex, so "2025-13-45" read as "2025" (the parts were
// checked, but only the parts that matched).
import 'package:fhir_r4_mapping/fhir_r4_mapping.dart';
import 'package:test/test.dart';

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
      '2025-03-07T10:30Z',
      '2025-03-07T10:30:00',
      '2025-03-07T10:30:00+05:30',
      '2025-03-07T23:59:60Z',
    ]) {
      expect(FhirDateTimeBuilder.fromString(value).valueString, value);
      // build() reads it back as a FhirDateTime.
      expect(FhirDateTimeBuilder.fromString(value).build().valueString, value);
    }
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
}
