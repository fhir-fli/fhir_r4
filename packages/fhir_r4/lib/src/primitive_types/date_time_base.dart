part of 'primitive_types.dart';

/// A value's parts moved to UTC, for comparing and hashing only. A plain
/// record, never a checked value: moved to UTC, 9999-12-31T23:59:59-05:00
/// is in year 10000, and building a checked value from it threw, so `==`,
/// `hashCode` and `sort` threw on a value fromJson had read.
typedef _Moment = ({
  int? year,
  int? month,
  int? day,
  int? hour,
  int? minute,
  int? second,
  int? millisecond,
  String? microsecond,
});

/// A wall clock with no offset as a moment in the machine's zone, read as
/// HL7's Java parser reads it (BaseDateTimeType.parse sets the fields on a
/// GregorianCalendar in the default zone). A time the clocks skip is read
/// later by the gap, as Dart reads it (02:30 on 2025-03-09 in New York is
/// 07:30Z in both). A time the clocks repeat is read as its second
/// occurrence, with the offset after the change (01:30 on 2025-11-02 is
/// 06:30Z in Java); Dart takes the first (05:30Z), so the later reading
/// that keeps the same wall clock is chosen here.
DateTime _localWallClock(
  int year,
  int month,
  int day,
  int hour,
  int minute,
  int second,
  int millisecond,
  int microsecond,
) {
  final first = DateTime(
    year,
    month,
    day,
    hour,
    minute,
    second,
    millisecond,
    microsecond,
  );
  final wall = DateTime.utc(
    year,
    month,
    day,
    hour,
    minute,
    second,
    millisecond,
    microsecond,
  );
  var chosen = first;
  // The offsets near the wall clock: a repeat lasts from minutes to a day
  // (Pacific/Kwajalein repeated 23 hours on 1969-09-30), so the offset
  // after it is looked for 3 and 26 hours either side.
  for (final hours in const [3, 26, -3, -26]) {
    final near = first.add(Duration(hours: hours));
    final candidate = DateTime.fromMicrosecondsSinceEpoch(
      wall.subtract(near.timeZoneOffset).microsecondsSinceEpoch,
    );
    // The same wall clock as Dart's reading (a leap second already rolled
    // into the next minute), at a later moment: the repeat's second time.
    final sameClock = candidate.year == first.year &&
        candidate.month == first.month &&
        candidate.day == first.day &&
        candidate.hour == first.hour &&
        candidate.minute == first.minute &&
        candidate.second == first.second &&
        candidate.millisecond == first.millisecond;
    if (sameClock && candidate.isAfter(chosen)) chosen = candidate;
  }
  return chosen;
}

/// [digits] (a fraction's digits after the millisecond) cut back to
/// [length], or to the last digit that is not zero if that is longer.
String _keepFractionLength(String digits, int length) {
  final trimmed = digits.replaceFirst(RegExp(r'0+$'), '');
  final keep = trimmed.length > length ? trimmed.length : length;
  return digits.length > keep ? digits.substring(0, keep) : digits;
}

/// [from] moved by [months], then by [days], as Java's
/// GregorianCalendar.add does it. With [fixed], [from]'s fields are a wall
/// clock at a fixed offset (UTC fields). Otherwise [from] is a local moment:
/// a month keeps the time of day and reads that wall clock as a value with
/// no offset is read ([_localWallClock]); a day keeps the time of day and
/// [from]'s offset, and takes the new moment's offset only when that keeps
/// the new date. Checked against HL7's Java at every offset change from
/// 2000 to 2030 in seven zones (Havana and Sao Paulo change at midnight).
DateTime _addToCalendar(
  DateTime from,
  int months,
  int days, {
  required bool fixed,
}) {
  var t = from;
  if (months != 0) {
    final monthIndex = t.year * 12 + t.month - 1 + months;
    final y = (monthIndex / 12).floor();
    final m = monthIndex - y * 12 + 1;
    final lastDay = DateTime.utc(y, m + 1, 0).day;
    final d = t.day > lastDay ? lastDay : t.day;
    t = fixed
        ? DateTime.utc(
            y,
            m,
            d,
            t.hour,
            t.minute,
            t.second,
            t.millisecond,
            t.microsecond,
          )
        : _localWallClock(
            y,
            m,
            d,
            t.hour,
            t.minute,
            t.second,
            t.millisecond,
            t.microsecond,
          );
  }
  if (days != 0) {
    final newDate = DateTime.utc(t.year, t.month, t.day + days);
    final timeOfDay = Duration(
      hours: t.hour,
      minutes: t.minute,
      seconds: t.second,
      milliseconds: t.millisecond,
      microseconds: t.microsecond,
    );
    if (fixed) return newDate.add(timeOfDay);
    final oldOffset = t.timeZoneOffset;
    final moment = DateTime.fromMicrosecondsSinceEpoch(
      newDate.add(timeOfDay).subtract(oldOffset).microsecondsSinceEpoch,
    );
    final change = oldOffset - moment.timeZoneOffset;
    if (change != Duration.zero) {
      final moved = moment.add(change);
      if (moved.year == newDate.year &&
          moved.month == newDate.month &&
          moved.day == newDate.day) {
        return moved;
      }
    }
    return moment;
  }
  return t;
}

/// The most digits a fraction of a second may have, or null for no limit.
/// R4B profiles-types.json 4.3.0, dateTime, instant and time: `[0-9]+`.
const int? _maxFractionDigits = null;

/// The fraction-of-a-second digits in the version's regexes.
const String _fractionDigits = '[0-9]+';

/// Whether a dateTime with no time may carry an offset. No in R4B: in the
/// profiles-types.json 4.3.0 dateTime regex the offset sits inside the
/// time.
const bool _offsetWithoutTime = false;

/// [DateTime](https://www.hl7.org/fhir/datatypes.html#dateTime)
abstract class FhirDateTimeBase extends PrimitiveType
    implements Comparable<FhirDateTimeBase> {
  /// Private underscore constructor with the same parameters and logic,
  /// but no longer public. We pass [validatedValue] into `super._(value: ...)`
  /// and then run `_validateDateTimeComponents()`.
  const FhirDateTimeBase._({
    /// The string representation of the date-time once it's validated.
    required super.valueString,
    required this.year,
    required this.isUtc,
    this.month,
    this.day,
    this.hour,
    this.minute,
    this.second,
    this.millisecond,
    this.microsecond,
    this.timeZoneOffset,
    super.element,
    super.id,
    super.extension_,
    super.disallowExtensions,
  })  : assert(
          year != null || element != null,
          'A date with no value needs an element.',
        ),
        super._();

  /// Year
  final int? year;

  /// Month
  final int? month;

  /// Day
  final int? day;

  /// Hour
  final int? hour;

  /// Minute
  final int? minute;

  /// Second
  final int? second;

  /// Millisecond
  final int? millisecond;

  /// Microsecond
  final String? microsecond;

  /// Time zone offset
  final num? timeZoneOffset;

  /// UTC
  final bool isUtc;

  /// Throws [ArgumentError] unless the parts name a real date and time.
  ///
  /// R4B profiles-types.json 4.3.0, date and dateTime: "Dates SHALL be
  /// valid dates." These were `assert`s, so a release build (asserts off)
  /// kept 2025-02-30 and 2025-06-31 (measured 2026-12-13); every factory
  /// now runs this, in every build.
  static void _checkUnits({
    required int? year,
    required int? month,
    required int? day,
    required int? hour,
    required int? minute,
    required int? second,
    required int? millisecond,
    required String? microsecond,
    required num? timeZoneOffset,
  }) {
    void need(Object? part, Object? before, String message) {
      if (part != null && before == null) throw ArgumentError(message);
    }

    need(month, year, 'Month cannot be provided without a year.');
    need(day, month, 'Day cannot be provided without a month.');
    need(hour, day, 'Hour cannot be provided without a day.');
    need(minute, hour, 'Minute cannot be provided without an hour.');
    need(second, minute, 'Second cannot be provided without a minute.');
    need(millisecond, second,
        'Millisecond cannot be provided without a second.');
    need(
      microsecond,
      millisecond,
      'Microsecond cannot be provided without a millisecond.',
    );
    need(timeZoneOffset, year, 'An offset cannot be provided without a year.');
    if (year != null && (year < 1 || year > 9999)) {
      throw ArgumentError('Invalid year: $year. Must be between 1 and 9999.');
    }
    if (month != null && (month < 1 || month > 12)) {
      throw ArgumentError('Invalid month: $month. Must be between 1 and 12.');
    }
    if (day != null && (day < 1 || day > _daysInMonth(year!, month!))) {
      throw ArgumentError(
        'Invalid day: $day for year $year and month $month.',
      );
    }
    if (hour != null && (hour < 0 || hour > 23)) {
      throw ArgumentError('Invalid hour: $hour. Must be between 0 and 23.');
    }
    if (minute != null && (minute < 0 || minute > 59)) {
      throw ArgumentError(
        'Invalid minute: $minute. Must be between 0 and 59.',
      );
    }
    // 60 is a leap second; the R4B dateTime, instant and time regexes allow
    // it: `([0-5][0-9]|60)`.
    if (second != null && (second < 0 || second > 60)) {
      throw ArgumentError(
        'Invalid second: $second. Must be between 0 and 60.',
      );
    }
    if (millisecond != null && (millisecond < 0 || millisecond > 999)) {
      throw ArgumentError(
        'Invalid millisecond: $millisecond. Must be between 0 and 999.',
      );
    }
    if (microsecond != null &&
        (!RegExp(r'^[0-9]+$').hasMatch(microsecond) ||
            (_maxFractionDigits != null &&
                microsecond.length > _maxFractionDigits! - 3))) {
      throw ArgumentError(
        'Invalid microsecond: $microsecond. Must be the digits after the '
        'first three of the fraction of a second'
        '${_maxFractionDigits == null ? '' : ', at most '
            '${_maxFractionDigits! - 3} of them'}.',
      );
    }
    if (timeZoneOffset != null &&
        (timeZoneOffset < -14 || timeZoneOffset > 14)) {
      throw ArgumentError(
        'Invalid time zone offset: $timeZoneOffset. '
        'Must be between -14 and 14.',
      );
    }
  }

  static int _daysInMonth(int year, int month) => switch (month) {
        2 => year % 4 == 0 && (year % 100 != 0 || year % 400 == 0) ? 29 : 28,
        4 || 6 || 9 || 11 => 30,
        _ => 31,
      };

  /// Getters for value and formatting
  @override
  String get fhirType => 'dateTimeBase';

  /// Returns the value as a [DateTime] object, at the instant the value
  /// denotes.
  ///
  /// A value with `Z` or an explicit offset names an instant; it is returned
  /// in UTC, as [DateTime.parse] does. `2013-01-14T10:00:00+02:00` is
  /// 08:00Z. This used to build a LOCAL DateTime from the wall-clock
  /// components and discard the offset, so that value was 10:00 in whatever
  /// zone the machine ran in — right only where the machine's zone happened
  /// to equal the offset. A value with no offset (every date, and a dateTime
  /// written without one) has no instant of its own and is returned in the
  /// machine's local zone, which is what R4B search §3.1.1.4.7 asks for:
  /// "Where both search parameters and resource element date times do not
  /// have time zones, the servers local time zone should be assumed."
  DateTime? get valueDateTime {
    if (year == null) {
      return null;
    }
    final offsetHours = timeZoneOffset;
    if (isUtc || offsetHours != null) {
      final wallClock = DateTime.utc(
        year!,
        month ?? 1,
        day ?? 1,
        hour ?? 0,
        minute ?? 0,
        second ?? 0,
        millisecond ?? 0,
        _convertMicrosecondToInt(microsecond),
      );
      if (offsetHours == null || offsetHours == 0) {
        return wallClock;
      }
      // +02:00 means the wall clock is two hours AHEAD of UTC.
      return wallClock.subtract(
        Duration(
            microseconds: (offsetHours * Duration.microsecondsPerHour).round()),
      );
    }
    return _localWallClock(
      year!,
      month ?? 1,
      day ?? 1,
      hour ?? 0,
      minute ?? 0,
      second ?? 0,
      millisecond ?? 0,
      _convertMicrosecondToInt(microsecond),
    );
  }

  @override
  String toString() => _formattedString.toString();

  /// Retrieves the primitive value of the object.
  @override
  String? get primitiveValue => valueString;

  /// Formatting functions
  String? get _formattedString => _buildString(
        year,
        month,
        day,
        hour,
        minute,
        second,
        millisecond,
        microsecond,
        timeZoneOffset,
        isUtc,
        isDate: this is FhirDate,
      );

  static String? _formattedStringFromMap(
    Map<String, dynamic> map, {
    bool isDate = false,
  }) =>
      _buildString(
        map['year'] as num?,
        map['month'] as num?,
        map['day'] as num?,
        map['hour'] as num?,
        map['minute'] as num?,
        map['second'] as num?,
        map['millisecond'] as num?,
        map['microsecond'] as String?,
        map['timeZoneOffset'] as num?,
        map['isUtc'] == 0,
        isDate: isDate,
      );

  static String? _buildString(
    num? year,
    num? month,
    num? day,
    num? hour,
    num? minute,
    num? second,
    num? millisecond,
    String? microsecond,
    num? timeZoneOffset,
    bool isUtc, {
    bool isDate = false,
  }) {
    if (year == null) {
      return null;
    }
    final buffer = StringBuffer(year.toString().padLeft(4, '0'));

    if (month != null) {
      buffer.write('-${month.toString().padLeft(2, '0')}');
    }
    if (day != null) {
      buffer.write('-${day.toString().padLeft(2, '0')}');
    }
    if (hour != null) {
      buffer.write('T${hour.toString().padLeft(2, '0')}');
      if (minute != null) {
        buffer.write(':${minute.toString().padLeft(2, '0')}');
        if (second != null) {
          buffer.write(':${second.toString().padLeft(2, '0')}');
          if (millisecond != null || microsecond != null) {
            buffer
              ..write('.')
              ..write(millisecond?.toString().padLeft(3, '0') ?? '000');
            if (microsecond != null) {
              buffer.write(microsecond);
            }
          }
        }
      }
    }
    // A date has no offset (R4B profiles-types.json 4.3.0, date:
    // "There is no time zone"). A dateTime with no time has one only where the
    // version allows it ([_offsetWithoutTime]), after a month or a day,
    // written straight after the date. This wrote `2025-03-07TZ`, which
    // no FHIR version reads.
    final writeOffset =
        !isDate && (hour != null || (_offsetWithoutTime && month != null));
    if (writeOffset && isUtc) {
      // Preserve original format: if timeZoneOffset is 0, use +00:00; if null,
      // use Z
      if (timeZoneOffset != null && timeZoneOffset == 0) {
        buffer.write(timeZoneOffset.isNegative ? '-00:00' : '+00:00');
      } else {
        buffer.write('Z');
      }
    } else if (writeOffset && timeZoneOffset != null) {
      // Render fractional offsets too (+05:30, +05:45); the previous
      // hardcoded ':00' truncated half- and quarter-hour zones.
      buffer.write(timeZoneOffset.toDouble().timeZoneOffsetToString);
    }

    return buffer.toString();
  }

  /// Serialization
  String? toIso8601String() => valueDateTime?.toIso8601String();

  /// Serializes the instance to JSON with standardized keys
  @override
  Map<String, dynamic> toJson() => {
        if (valueString?.isNotEmpty ?? false) 'value': valueString,
        if (element != null) '_value': element?.toJson(),
      };

  /// Map representation
  Map<String, dynamic> toMap() => <String, Object?>{
        'year': year,
        'month': month,
        'day': day,
        'hour': hour,
        'minute': minute,
        'second': second,
        'millisecond': millisecond,
        'microsecond': microsecond,
        'timeZoneOffset': timeZoneOffset,
        'isUtc': isUtc ? 0 : 1,
      };

  /// Comparison and Comparator logic
  @override
  int compareTo(FhirDateTimeBase other) {
    // On the moment: field by field, 10:00+05:00 sorted after 09:00Z.
    final a = _normalized(this);
    final b = _normalized(other);
    if (a == null || b == null) {
      return a == null ? (b == null ? 0 : -1) : 1;
    }
    for (final (x, y) in [
      (a.year, b.year),
      (a.month, b.month),
      (a.day, b.day),
      (a.hour, b.hour),
      (a.minute, b.minute),
      (a.second, b.second),
    ]) {
      if (x == y) continue;
      if (x == null) return -1;
      if (y == null) return 1;
      return x.compareTo(y);
    }
    if (a.millisecond == null && b.millisecond == null) return 0;
    return _compareFractions(_secondFraction(a), _secondFraction(b));
  }

  /// The fraction of a second as its digits, trailing zeros dropped: the
  /// millisecond's three, then any after them. `.5` and `.500000` are both
  /// `5`; seconds and their fraction compare as one decimal (FHIRPath N1
  /// 6.1, "decimal equality semantics").
  static String _secondFraction(_Moment m) {
    final digits =
        '${(m.millisecond ?? 0).toString().padLeft(3, '0')}${m.microsecond ?? ''}';
    return digits.replaceFirst(RegExp(r'0+$'), '');
  }

  /// Two [_secondFraction]s compared as decimals: padded to one length, digit
  /// by digit. Joined and parsed as an int, a fraction of more digits
  /// counted for more (.1000000001 > .2), and 20 digits overflowed.
  static int _compareFractions(String a, String b) {
    final length = a.length > b.length ? a.length : b.length;
    return a.padRight(length, '0').compareTo(b.padRight(length, '0'));
  }

  bool? _compare(Comparator comparator, Object o) {
    if (identical(this, o)) {
      return _comparatorResult(comparator, 0);
    }
    // A date with no value (only an id or extensions; R4B json.html
    // 2.6.2.3) has nothing to compare. FHIRPath N1 (hl7.org/fhirpath/N1,
    // read 2026-12-06), 6.2 Comparison: "If one or both of the arguments is
    // an empty collection, a comparison operator will return an empty
    // collection."
    final lhs = _normalized(this);
    final rhs = o is FhirDateTimeBase
        ? _normalized(o)
        : o is DateTime || o is String
            ? _normalizedOrNull(o)
            : null;
    if (lhs == null || rhs == null) {
      return null;
    }
    return _comparatorResult(comparator, _compareWithPrecision(lhs, rhs));
  }

  /// [o], a DateTime or a String, moved to UTC as [_normalized] moves a
  /// date; null when it is not a date or time. A String that is not one
  /// compares as unknown, as a date with no value does: `==` must not
  /// throw. The old parser read a date off the middle of a string, so
  /// `FhirDate('2015-02-04') == '@2015-02-04'` was true.
  static _Moment? _normalizedOrNull(Object o) {
    try {
      return _normalized(
        constructor<FhirDateTime>(input: o, allowPartialTime: true),
      );
    } on ArgumentError {
      return null;
    }
  }

  /// [value]'s parts moved to UTC at its own precision, or null when it
  /// has no value. Only a value with a time is moved: an offset on a date
  /// (R5 allows one) does not make it another day. A time with no offset is
  /// the machine's local time, as [valueDateTime] reads it (R4B search
  /// 3.1.1.4.7: "the servers local time zone should be assumed"). FHIRPath
  /// N1 (hl7.org/fhirpath/N1, read 2026-12-13), 6.1 Equality, verbatim:
  /// "For DateTime values that do not have a timezone offsets, whether or
  /// not to provide a default timezone offset is a policy decision. In the
  /// simplest case, no default timezone offset is provided, but some
  /// implementations may use the client's or the evaluating system's
  /// timezone offset." HL7's Java engine uses the evaluating system's
  /// (FHIRPathEngine.compareDateTimeElements), as fhir_path does. It
  /// was taken as UTC here and as local time in [difference], so the two
  /// disagreed. The local moment is DateTime(...).toUtc(), as
  /// [valueDateTime] reads it: a time in the hour skipped when clocks go
  /// forward is read an hour later (taking the zone's offset instead
  /// made 02:30 equal 01:30). A leap second (second 60) rolls into the
  /// next minute.
  static _Moment? _normalized(FhirDateTimeBase value) {
    final year = value.year;
    if (value.valueString == null || year == null) return null;
    final hour = value.hour;
    if (hour == null) {
      return (
        year: year,
        month: value.month,
        day: value.day,
        hour: null,
        minute: null,
        second: null,
        millisecond: null,
        microsecond: null,
      );
    }
    final extra = value.microsecond;
    final micros =
        extra == null ? 0 : int.parse(extra.padRight(3, '0').substring(0, 3));
    final belowMicro =
        extra != null && extra.length > 3 ? extra.substring(3) : '';
    final parts = [
      year,
      value.month ?? 1,
      value.day ?? 1,
      hour,
      value.minute ?? 0,
      value.second ?? 0,
      value.millisecond ?? 0,
      micros,
    ];
    final wall = DateTime.utc(
      parts[0],
      parts[1],
      parts[2],
      parts[3],
      parts[4],
      parts[5],
      parts[6],
      parts[7],
    );
    final offset = value.isUtc
        ? Duration.zero
        : value.timeZoneOffset != null
            ? Duration(minutes: (value.timeZoneOffset! * 60).round())
            : wall.difference(_localWallClock(
                parts[0],
                parts[1],
                parts[2],
                parts[3],
                parts[4],
                parts[5],
                parts[6],
                parts[7],
              ).toUtc());
    final utc = wall.subtract(offset);
    return (
      year: utc.year,
      month: value.month == null ? null : utc.month,
      day: value.day == null ? null : utc.day,
      hour: utc.hour,
      minute: value.minute == null ? null : utc.minute,
      second: value.second == null ? null : utc.second,
      millisecond: value.millisecond == null ? null : utc.millisecond,
      microsecond: extra == null
          ? null
          : '${utc.microsecond.toString().padLeft(3, '0')}$belowMicro',
    );
  }

  int? _compareWithPrecision(_Moment lhs, _Moment rhs) {
    if (lhs.year != null || rhs.year != null) {
      if (lhs.year == null || rhs.year == null) {
        return null;
      }
      if (lhs.year != rhs.year) {
        return lhs.year!.compareTo(rhs.year!);
      }
    }

    if (lhs.month != null || rhs.month != null) {
      if (lhs.month == null || rhs.month == null) {
        return null;
      }
      if (lhs.month != rhs.month) {
        return lhs.month!.compareTo(rhs.month!);
      }
    }

    if (lhs.day != null || rhs.day != null) {
      if (lhs.day == null || rhs.day == null) {
        return null;
      }
      if (lhs.day != rhs.day) {
        return lhs.day!.compareTo(rhs.day!);
      }
    }
    if (lhs.hour != null || rhs.hour != null) {
      if (lhs.hour == null || rhs.hour == null) {
        return null;
      }
      if (lhs.hour != rhs.hour) {
        return lhs.hour!.compareTo(rhs.hour!);
      }
    }

    if (lhs.minute != null || rhs.minute != null) {
      if (lhs.minute == null || rhs.minute == null) {
        return null;
      }
      if (lhs.minute != rhs.minute) {
        return lhs.minute!.compareTo(rhs.minute!);
      }
    }

    if (lhs.second != null || rhs.second != null) {
      if (lhs.second == null || rhs.second == null) {
        return null;
      }
      if (lhs.second != rhs.second) {
        return lhs.second!.compareTo(rhs.second!);
      }
    }

    if (lhs.millisecond != null || rhs.millisecond != null) {
      return _compareFractions(_secondFraction(lhs), _secondFraction(rhs));
    }

    return 0;
  }

  bool? _comparatorResult(Comparator comparator, int? comparisonResult) {
    if (comparisonResult == null) {
      return null;
    }
    switch (comparator) {
      case Comparator.equal:
        return comparisonResult == 0;
      case Comparator.equivalent:
        return comparisonResult == 0;
      case Comparator.greaterThan:
        return comparisonResult > 0;
      case Comparator.greaterThanEqual:
        return comparisonResult >= 0;
      case Comparator.lessThan:
        return comparisonResult < 0;
      case Comparator.lessThanEqual:
        return comparisonResult <= 0;
    }
  }

  /// Constructors and static methods
  ///
  /// A String [input] must be a whole value of type [T]; nothing is cut
  /// off it (see [formatDateTimeString]). [fromResource] is for a value
  /// read from a resource (fromJson).
  static FhirDateTimeBase constructor<T>({
    dynamic input,
    Element? element,
    FhirString? id,
    List<FhirExtension>? extension_,
    bool? disallowExtensions,
    bool fromResource = false,
    bool allowPartialTime = false,
  }) {
    // If input is null, return an instance with only the element
    if (input == null) {
      return _constructor<T>({}, null, true, element);
    }
    final Map<String, dynamic> dateTimeMap;

    if (input is String) {
      dateTimeMap = fromResource
          ? formatDateTimeString<T>(input.trim())
          : formatDateTimeString<T>(
              _cleanInput(input),
              allowPartialTime: allowPartialTime,
            );
    } else if (input is DateTime) {
      dateTimeMap = _mapFromDateTime<T>(input);
    } else if (input is FhirDateTimeBase && input.valueString != null) {
      // An existing value keeps its precision, a FHIRPath one included.
      dateTimeMap = formatDateTimeString<T>(
        _cleanInput(input.valueString!),
        allowPartialTime: true,
      );
    } else {
      throw ArgumentError('Invalid input for FhirDateTimeBase');
    }

    return _constructor<T>(
      dateTimeMap,
      null,
      true,
      element,
      id,
      extension_,
      disallowExtensions,
    );
  }

  static FhirDateTimeBase _constructor<T>(
    Map<String, dynamic> map,
    String? exception,
    bool regexpValid, [
    Element? element,
    FhirString? id,
    List<FhirExtension>? extension_,
    bool? disallowExtensions,
  ]) {
    // A date has no offset, and a dateTime without a time has one only
    // where the version allows it ([_buildString]). Kept in the fields but
    // not written, it made valueDateTime UTC midnight while the value read
    // back from JSON was local midnight.
    final canHoldOffset = T != FhirDate &&
        (map['hour'] != null || (_offsetWithoutTime && map['month'] != null));
    final dateTimeMap = canHoldOffset || map.isEmpty
        ? map
        : <String, dynamic>{...map, 'timeZoneOffset': null, 'isUtc': 1};

    /// Determine the type and construct the appropriate FhirDateTimeBase object
    if (T == FhirDateTime) {
      if (dateTimeMap.isEmpty) {
        return FhirDateTime.fromBase(
          valueString: null,
          year: null,
          month: null,
          day: null,
          hour: null,
          minute: null,
          second: null,
          millisecond: null,
          microsecond: null,
          timeZoneOffset: null,
          isUtc: false,
          element: element,
          id: id,
          extension_: extension_,
          disallowExtensions: disallowExtensions,
        );
      } else if (dateTimeMap['year'] == null) {
        throw ArgumentError('Year is required for FhirDateTime');
      }
      return FhirDateTime.fromBase(
        valueString: _formattedStringFromMap(dateTimeMap),
        year: dateTimeMap['year']! as int,
        month: dateTimeMap['month'] as int?,
        day: dateTimeMap['day'] as int?,
        hour: dateTimeMap['hour'] as int?,
        minute: dateTimeMap['minute'] as int?,
        second: dateTimeMap['second'] as int?,
        millisecond: dateTimeMap['millisecond'] as int?,
        microsecond: dateTimeMap['microsecond'] as String?,
        timeZoneOffset: dateTimeMap['timeZoneOffset'] as num?,
        isUtc: dateTimeMap['isUtc'] == 0,
        element: element,
        id: id,
        extension_: extension_,
        disallowExtensions: disallowExtensions,
      );
    } else if (T == FhirDate) {
      if (dateTimeMap.isEmpty) {
        return FhirDate.fromBase(
          valueString: null,
          year: null,
          month: null,
          day: null,
          isUtc: false,
          element: element,
          id: id,
          extension_: extension_,
          disallowExtensions: disallowExtensions,
        );
      } else if (dateTimeMap['year'] == null) {
        throw ArgumentError('Year is required for FhirDate');
      }
      return FhirDate.fromBase(
        valueString: _formattedStringFromMap(dateTimeMap, isDate: true),
        year: dateTimeMap['year'] as int?,
        month: dateTimeMap['month'] as int?,
        day: dateTimeMap['day'] as int?,
        timeZoneOffset: dateTimeMap['timeZoneOffset'] as num?,
        isUtc: dateTimeMap['isUtc'] == 0,
        element: element,
        id: id,
        extension_: extension_,
        disallowExtensions: disallowExtensions,
      );
    } else if (T == FhirInstant) {
      if (dateTimeMap.isEmpty) {
        return FhirInstant.fromBase(
          valueString: null,
          year: null,
          month: null,
          day: null,
          hour: null,
          minute: null,
          second: null,
          millisecond: null,
          microsecond: null,
          timeZoneOffset: null,
          isUtc: false,
          element: element,
          id: id,
          extension_: extension_,
          disallowExtensions: disallowExtensions,
        );
      } else if (dateTimeMap['year'] == null ||
          dateTimeMap['month'] == null ||
          dateTimeMap['day'] == null ||
          dateTimeMap['hour'] == null ||
          dateTimeMap['minute'] == null ||
          dateTimeMap['second'] == null) {
        throw ArgumentError(
          'Year, month, day, hour, minute, and second '
          'are required for FhirInstant',
        );
      }
      final instant = FhirInstant.fromBase(
        valueString: _formattedStringFromMap(dateTimeMap),
        year: dateTimeMap['year']! as int,
        month: dateTimeMap['month']! as int,
        day: dateTimeMap['day']! as int,
        hour: dateTimeMap['hour']! as int,
        minute: dateTimeMap['minute']! as int,
        second: dateTimeMap['second']! as int,
        millisecond: dateTimeMap['millisecond'] as int?,
        microsecond: dateTimeMap['microsecond'] as String?,
        // No offset stays none: 0 here made valueDateTime UTC while the
        // string had no offset, and plus() then wrote +00:00.
        timeZoneOffset: dateTimeMap['timeZoneOffset'] as num?,
        isUtc: dateTimeMap['isUtc'] == 0,
        element: element,
        id: id,
        extension_: extension_,
        disallowExtensions: disallowExtensions,
      );
      return instant;
    } else {
      throw ArgumentError('Unsupported type $T');
    }
  }

  /// Math operations
  ///
  /// Adds an [ExtendedDuration] to a [FhirDateTimeBase]
  /// and returns a new instance.
  static FhirDateTimeBase plus<T>(
    FhirDateTimeBase base,
    ExtendedDuration o,
  ) {
    // [microsecond] holds the fraction's digits after the first three: its
    // first three are microseconds (0-999), any more are below that.
    final extra = base.microsecond;
    final micros =
        extra == null ? 0 : int.parse(extra.padRight(3, '0').substring(0, 3));
    final belowMicro =
        extra != null && extra.length > 3 ? extra.substring(3) : '';

    // As HL7's Java model adds (BaseDateTimeType.add, a GregorianCalendar):
    // years and months move the month and keep the day, or the month's
    // last day when it lacks the day (FHIRPath N1 6.7, verbatim: "If the
    // resulting date is not a valid date in the resulting year, the last
    // day of the resulting calendar month is used."); weeks and days move
    // the date and keep the time of day; hours and smaller move the moment.
    // A value with an offset does this on its own clock, as N1 6.7 adds to
    // the day component; Java adds in the machine's zone even then (in New
    // York 2025-03-08T20:00:00Z + 1 day is 19:00:00Z in Java, a 23-hour day
    // for a UTC value; measured with validator_cli, core 7.0.2). A value
    // with no offset does it in the machine's zone, as Java reads it, and a result
    // with a time carries the machine's offset at that moment, as Java
    // writes it: in New York 2025-03-09T01:30:00 + 1 hour is
    // 2025-03-09T03:30:00-04:00 (it was 02:30, a time the clocks skip, and
    // + 24 hours was + 1 day).
    final months = o.years * 12 + o.months;
    final days = o.weeks * 7 + o.days;
    final time = Duration(
      hours: o.hours,
      minutes: o.minutes,
      seconds: o.seconds,
      milliseconds: o.milliseconds,
      microseconds: o.microseconds,
    );
    final fixed = base.isUtc || base.timeZoneOffset != null;
    final y = base.year ?? 0;
    final mo = base.month ?? 1;
    final d = base.day ?? 1;
    final h = base.hour ?? 0;
    final mi = base.minute ?? 0;
    final s = base.second ?? 0;
    final ms = base.millisecond ?? 0;
    final start = fixed
        ? DateTime.utc(y, mo, d, h, mi, s, ms, micros)
        : _localWallClock(y, mo, d, h, mi, s, ms, micros);
    final dt = _addToCalendar(start, months, days, fixed: fixed).add(time);
    final stamp = !fixed && T != FhirDate && base.hour != null;
    final offsetHours = dt.timeZoneOffset.inMinutes / Duration.minutesPerHour;

    return _constructor<T>(
      <String, Object?>{
        'year': dt.year,
        'month': base.month != null ? dt.month : null,
        'day': base.day != null ? dt.day : null,
        'hour': base.hour != null ? dt.hour : null,
        'minute': base.minute != null ? dt.minute : null,
        'second': base.second != null ? dt.second : null,
        'millisecond': base.millisecond != null ? dt.millisecond : null,
        // A duration has no part below a microsecond, so those digits stay,
        // and the fraction keeps its own length unless the sum needs more
        // (.1234 + 1 ms is .1244; it was written .124400).
        'microsecond': extra != null
            ? _keepFractionLength(
                '${dt.microsecond.toString().padLeft(3, '0')}$belowMicro',
                extra.length,
              )
            : null,
        'timeZoneOffset': stamp ? offsetHours : base.timeZoneOffset,
        'isUtc': (stamp ? offsetHours == 0 : base.isUtc) ? 0 : 1,
      },
      null,
      true,
    );
  }

  /// Subtracts an [ExtendedDuration] from a [FhirDateTimeBase]
  /// and returns a new instance.
  static FhirDateTimeBase minus<T>(
    FhirDateTimeBase base,
    ExtendedDuration o,
  ) =>
      plus<T>(
        base,
        ExtendedDuration(
          years: -o.years,
          months: -o.months,
          weeks: -o.weeks,
          days: -o.days,
          hours: -o.hours,
          minutes: -o.minutes,
          seconds: -o.seconds,
          milliseconds: -o.milliseconds,
          microseconds: -o.microseconds,
        ),
      );

  /// The parts of [input], read off its fields. This went through
  /// [DateTime.toIso8601String] plus an offset, which for a UTC value wrote
  /// `...Z` twice and relied on the regex stopping at the first.
  static Map<String, dynamic> _mapFromDateTime<T>(DateTime input) {
    if (T == FhirDate) {
      return <String, Object?>{
        'year': input.year,
        'month': input.month,
        'day': input.day,
        'isUtc': 1,
      };
    }
    final offset = input.timeZoneOffset;
    final utc = input.isUtc || offset == Duration.zero;
    return <String, Object?>{
      'year': input.year,
      'month': input.month,
      'day': input.day,
      'hour': input.hour,
      'minute': input.minute,
      'second': input.second,
      'millisecond': input.millisecond,
      'microsecond': input.microsecond == 0
          ? null
          : input.microsecond.toString().padLeft(3, '0'),
      'timeZoneOffset':
          input.isUtc ? null : offset.inMinutes / Duration.minutesPerHour,
      'isUtc': utc ? 0 : 1,
    };
  }

  /// Helper methods (cleanup, conversions, timezone formatting)
  static String _cleanInput(String input) {
    var newInValue = input.trim();
    if (newInValue.startsWith('"') ||
        newInValue.startsWith("'") ||
        newInValue.startsWith('`')) {
      newInValue = newInValue.substring(1);
    }
    if (newInValue.endsWith('"') ||
        newInValue.endsWith("'") ||
        newInValue.endsWith('`')) {
      newInValue = newInValue.substring(0, newInValue.length - 1);
    }
    return newInValue;
  }

  /// Converts a [DateTime] to a [FhirDateTimeBase].
  static FhirDateTimeBase fromMathUnits<T>(
    DateTime dateTime,
    FhirDateTimeBase fhirDateTimeBase,
  ) {
    return fromUnits<T>(
      year: dateTime.year,
      month: dateTime.month,
      day: dateTime.day,
      hour: dateTime.hour,
      minute: dateTime.minute,
      second: dateTime.second,
      millisecond: dateTime.millisecond,
      microsecond: dateTime.microsecond,
      timeZoneOffset: fhirDateTimeBase.timeZoneOffset,
      isUtc: fhirDateTimeBase.isUtc,
    );
  }

  /// Factory constructor to create a [FhirDateTimeBase] from individual units.
  /// A time has hours, minutes and seconds: the times fromJson reads, as
  /// the version's dateTime regex requires. FHIRPath's shorter times
  /// come only from [FhirDateTime.fromFhirPath]: built any other way, a
  /// value was written into a resource and then refused when read back.
  static void _checkWholeTime({
    required int? hour,
    required int? minute,
    required int? second,
  }) {
    if (hour == null) return;
    if (minute == null || second == null) {
      throw ArgumentError(
        'A time needs hours, minutes and seconds '
        '(hour $hour, minute $minute, second $second)',
      );
    }
  }

  static FhirDateTimeBase fromUnits<T>({
    required int year,
    required bool isUtc,
    int? month,
    int? day,
    int? hour,
    int? minute,
    int? second,
    int? millisecond,
    int? microsecond,
    num? timeZoneOffset,
    Element? element,
  }) {
    if (microsecond != null && (microsecond < 0 || microsecond > 999)) {
      throw ArgumentError(
        'Invalid microsecond: $microsecond. Must be between 0 and 999 '
        '(the microseconds after the millisecond).',
      );
    }
    _checkWholeTime(
      hour: hour,
      minute: minute,
      second: second,
    );
    final dateTimeMap = <String, Object?>{
      'year': year,
      'month': month,
      'day': day,
      'hour': hour,
      'minute': minute,
      'second': second,
      'millisecond': millisecond,
      // The microseconds after the millisecond, 0-999 (DateTime.microsecond):
      // three digits, so 6 is .xxx006, not .xxx6 (= .xxx600).
      'microsecond': microsecond?.toString().padLeft(3, '0'),
      'timeZoneOffset': timeZoneOffset,
      'isUtc': isUtc ? 0 : 1,
    };

    return _constructor<T>(dateTimeMap, null, true, element);
  }

  /// Factory constructor to create a [FhirDateTimeBase] from a [String].
  FhirDateTimeBase fromJson<T>(String json) => constructor<T>(input: json);

  /// Factory constructor to create a [FhirDateTimeBase] from a [DateTime].
  InvalidTypes<FhirDateTimeBase> comparisonError(
    Comparator comparator,
    Object o,
  ) =>
      InvalidTypes<FhirDateTimeBase>(
        message: 'Two values were passed to the date time '
            '"$comparator" comparison operator, but there was an error '
            'comparing them.\n'
            'Argument 1: $valueString ($runtimeType)\n'
            'Argument 2: $o (${o.runtimeType})',
      );

  /// Returns the difference between this and another FhirDateTimeBase.
  Duration difference(dynamic other) {
    if (!(other is FhirDateTimeBase || other is DateTime)) {
      throw ArgumentError(
        'The difference method can only be called with another '
        'FhirDateTimeBase or a Dart DateTime',
      );
    }

    if (year == null) {
      throw ArgumentError('The year must be set to calculate the difference');
    }

    final dateTimeBase = other is DateTime ? null : other as FhirDateTimeBase;
    if (dateTimeBase != null && dateTimeBase.year == null) {
      throw ArgumentError('The year must be set to calculate the difference');
    }
    // Through [valueDateTime], which reads the offset and the digits after
    // the millisecond. This built local DateTimes from the fields: offsets
    // were ignored, a missing month or day was 0 (the month or day before),
    // and .123456 added 456 ms.
    return valueDateTime!.difference(
      other is DateTime ? other : dateTimeBase!.valueDateTime!,
    );
  }

  @override
  // ignore: avoid_equals_and_hash_code_on_mutable_classes
  int get hashCode {
    // Equal under == means the same moment at the same precision (see
    // _compareWithPrecision), so the hash is taken from the same UTC parts,
    // an absent fraction of a second hashing as zero. Every date with no
    // value hashes alike.
    final utc = _normalized(this);
    if (utc == null) return valueString.hashCode;
    return Object.hash(
      utc.year,
      utc.month,
      utc.day,
      utc.hour,
      utc.minute,
      utc.second,
      utc.second == null ? null : _secondFraction(utc),
    );
  }

  /// HL7's Java model (org.hl7.fhir.r4b.model.PrimitiveType.equalsDeep,
  /// hapifhir/org.hl7.fhir.core master, read 2026-12-06): the same class,
  /// the same id and extensions (Element.equalsDeep), and equal values, two
  /// absent values being equal.
  @override
  bool equalsDeep(FhirBase? other) =>
      other is FhirDateTimeBase &&
      other.runtimeType == runtimeType &&
      _valuesEqual(other) &&
      _elementsEqual(element, other.element);

  /// Whether this and [other] hold the same value, or both hold none.
  bool _valuesEqual(FhirDateTimeBase other) {
    if (valueString == null || other.valueString == null) {
      return valueString == null && other.valueString == null;
    }
    return _compare(Comparator.equal, other) ?? false;
  }

  @override
  // ignore: avoid_equals_and_hash_code_on_mutable_classes
  bool operator ==(Object other) => equals(other);

  /// Two dates with no value are equal when their id and extensions are;
  /// otherwise the values are compared as moments in time.
  @override
  bool equals(Object other) {
    if (other is FhirDateTimeBase &&
        valueString == null &&
        other.valueString == null) {
      return _elementsEqual(element, other.element);
    }
    return _compare(Comparator.equal, other) ?? false;
  }

  /// Whether [a] and [b] hold the same id and extensions, two absent ones
  /// being equal.
  static bool _elementsEqual(Element? a, Element? b) =>
      a == null ? b == null : a.equalsDeep(b);

  /// Greater than operator.
  bool? operator >(Object other) => _compare(Comparator.greaterThan, other);

  /// Greater than or equal to operator.
  bool? operator >=(Object other) =>
      _compare(Comparator.greaterThanEqual, other);

  /// Less than operator.
  bool? operator <(Object other) => _compare(Comparator.lessThan, other);

  /// Less than or equal to operator.
  bool? operator <=(Object other) => _compare(Comparator.lessThanEqual, other);

  /// Arithmetic Operators
  bool? isBefore(FhirDateTimeBase other) =>
      _compare(Comparator.lessThan, other);

  /// Subtracts an [ExtendedDuration] from a [FhirDateTimeBase].
  bool? isAfter(FhirDateTimeBase other) =>
      _compare(Comparator.greaterThan, other);

  /// Subtracts an [ExtendedDuration] from a [FhirDateTimeBase].
  bool? isSameOrBefore(FhirDateTimeBase other) =>
      _compare(Comparator.lessThanEqual, other);

  /// Subtracts an [ExtendedDuration] from a [FhirDateTimeBase].
  bool? isSameOrAfter(FhirDateTimeBase other) =>
      _compare(Comparator.greaterThanEqual, other);

  /// Subtracts an [ExtendedDuration] from a [FhirDateTimeBase].
  bool? isAtSameMomentAs(FhirDateTimeBase other) =>
      _compare(Comparator.equal, other);

  /// Checks if the date-time is equal to another object.
  bool? isEqual(Object other) => _compare(Comparator.equal, other);

  /// Checks if the date-time is equivalent to another object.
  bool? isEquivalent(Object other) => _compare(Comparator.equivalent, other);

  /// Adds an [ExtendedDuration] from a [FhirDateTimeBase].
  FhirDateTimeBase? operator +(ExtendedDuration other);

  /// Subtracts an [ExtendedDuration] from a [FhirDateTimeBase].
  FhirDateTimeBase? operator -(ExtendedDuration other);

  // The parts of the R4B regexes (profiles-types.json 4.3.0, date,
  // dateTime and instant; read 2026-12-13). The year excludes 0000.
  static const String _year =
      '(?<year>[0-9]([0-9]([0-9][1-9]|[1-9]0)|[1-9]00)|[1-9]000)';
  static const String _month = '(?<month>0[1-9]|1[0-2])';
  static const String _day = '(?<day>0[1-9]|[1-2][0-9]|3[0-1])';
  static const String _hour = '(?<hour>[01][0-9]|2[0-3])';
  static const String _minute = '(?<minute>[0-5][0-9])';
  static const String _second = '(?<second>[0-5][0-9]|60)';
  static const String _fraction = '(?<fraction>$_fractionDigits)';
  static const String _offset =
      r'(?<timezone>Z|(\+|-)((0[0-9]|1[0-3]):[0-5][0-9]|14:00))';

  /// A whole `date`: YYYY, YYYY-MM or YYYY-MM-DD.
  static final RegExp dateExp = RegExp('^$_year(-$_month(-$_day)?)?\$');

  /// A whole dateTime or instant: the version's dateTime regex, plus a
  /// time with no offset or with no seconds, as HL7's Java parser reads
  /// (org.hl7.fhir.r4b.model.BaseDateTimeType.parse, hapifhir/
  /// org.hl7.fhir.core master, read 2026-12-13: "No offset - should this
  /// be an error?"), and FHIRPath's hour-only time and trailing `T`
  /// (FHIRPath N1, DATETIME: '@' DATEFORMAT 'T' (TIMEFORMAT
  /// TIMEZONEOFFSETFORMAT?)?), which fhir_r4_path builds values from.
  static final RegExp dateTimeExp = RegExp(
    '^$_year(-$_month(-$_day)?)?'
    '(?<t>T($_hour(:$_minute(:$_second(\\.$_fraction)?)?)?)?)?'
    '($_offset)?\$',
  );

  /// Reads [dateTimeString], the whole of it, into a map of date-time parts.
  /// Throws [ArgumentError] when it is not a value of type [T]. A value is
  /// never cut short to the part that matched: the regex matched any
  /// prefix, so `2025-13-45` read as `2025` and `10:30:00+05` as 10:30Z
  /// (measured 2026-12-13).
  ///
  /// A time has hours, minutes and seconds, as the version's dateTime regex
  /// requires (profiles-types.json) and HL7's Java model refuses less
  /// ("datatype DateTimeType does not support MINUTE precision", r4b
  /// DateTimeType, measured 2026-12-14); no trailing `T`. Only with
  /// [allowPartialTime] (FhirDateTime.fromFhirPath, and a value keeping its
  /// own string) are FHIRPath's shorter times and a trailing `T` read: made
  /// by fromString they were written into a resource and refused when read
  /// back.
  static Map<String, dynamic> formatDateTimeString<T>(
    String dateTimeString, {
    bool allowPartialTime = false,
  }) {
    final match =
        (T == FhirDate ? dateExp : dateTimeExp).firstMatch(dateTimeString);
    String? group(String name) =>
        match!.groupNames.contains(name) ? match.namedGroup(name) : null;
    if (match == null) {
      final kind = T == FhirDate ? 'date' : 'date-time';
      throw ArgumentError('Invalid $kind string: $dateTimeString');
    } else if (T == FhirInstant) {
      if (group('second') == null) {
        throw ArgumentError(
          'Invalid date-time string (FhirInstant needs seconds): '
          '$dateTimeString',
        );
      }
    } else if (T == FhirDateTime && group('timezone') != null) {
      // An offset follows a time, or, where the version allows it, a month
      // or a day with no `T`.
      final afterTime = group('hour') != null;
      final afterDate =
          _offsetWithoutTime && group('month') != null && group('t') == null;
      if (!afterTime && !afterDate) {
        throw ArgumentError(
          'Invalid date-time string (an offset with no time): '
          '$dateTimeString',
        );
      }
    }
    if (!allowPartialTime &&
        T != FhirDate &&
        ((group('t') != null && group('minute') == null) ||
            (group('second') == null && group('minute') != null))) {
      throw ArgumentError(
        'Invalid date-time string (a time needs hours, minutes and '
        'seconds): $dateTimeString',
      );
    }
    // Extract the fractional seconds part
    final fractionString = group('fraction');
    int? millisecond;
    String? microsecond;

    if (fractionString != null) {
      if (fractionString.length >= 3) {
        millisecond = int.tryParse(fractionString.substring(0, 3));
      } else {
        millisecond = int.tryParse(fractionString.padRight(3, '0'));
      }

      if (fractionString.length > 3) {
        microsecond = fractionString.substring(3, fractionString.length);
      }
    }

    return <String, Object?>{
      'year': int.tryParse(group('year') ?? ''),
      'month': int.tryParse(group('month') ?? ''),
      'day': int.tryParse(group('day') ?? ''),
      'hour': T == FhirDate ? null : int.tryParse(group('hour') ?? ''),
      'minute': T == FhirDate ? null : int.tryParse(group('minute') ?? ''),
      'second': T == FhirDate ? null : int.tryParse(group('second') ?? ''),
      'millisecond': T == FhirDate ? null : millisecond,
      'microsecond': T == FhirDate ? null : microsecond,
      'timeZoneOffset':
          T == FhirDate ? null : group('timezone')?.stringToTimeZoneOffset,
      'isUtc': (group('timezone')?.contains('Z') ?? false) ||
              (T != FhirDate &&
                  (group('timezone')?.stringToTimeZoneOffset ?? 0) == 0 &&
                  group('timezone') != null)
          ? 0
          : 1,
    };
  }

  // Helper function to normalize and convert microseconds
  int _convertMicrosecondToInt(String? microsecond) {
    if (microsecond == null) {
      return 0;
    }

    // Normalize to 6 digits
    var normalizedMicrosecond = microsecond.padRight(6, '0');
    if (normalizedMicrosecond.length > 6) {
      normalizedMicrosecond = normalizedMicrosecond.substring(0, 6);
    }

    // Convert to integer
    return (int.tryParse(normalizedMicrosecond) ?? 0) ~/ 1000;
  }

  /// Returns if the date-time is valid with instant precision.
  bool get isValidInstantPrecision =>
      year != null &&
      month != null &&
      day != null &&
      hour != null &&
      minute != null &&
      second != null &&
      timeZoneOffset != null;

  /// Returns if the date-time is valid with date precision (meaning it can
  /// only have a year, month, and day)
  bool get isValidDatePrecision =>
      hasYear &&
      hour == null &&
      minute == null &&
      second == null &&
      millisecond == null;

  /// Returns if the date-time is valid with time precision.
  bool get isValidFhirDateTimePrecision => hasYear;

  /// Returns if the date-time has values at least up to year
  bool get hasYear => year != null;

  /// Returns if the date-time has values at least up to month
  bool get hasMonth => hasYear && month != null;

  /// Returns if the date-time has values at least up to day
  bool get hasDay => hasMonth && day != null;

  /// Returns if the date-time has values at lesat up to hour
  bool get hasHours => hasDay && hour != null;

  /// Returns if the date-time has values at least up to minute
  bool get hasMinutes => hasHours && minute != null;

  /// Returns if the date-time has values at least up to second
  bool get hasSeconds => hasMinutes && second != null;

  /// Returns if the date-time has values at least up to millisecond
  bool get hasMilliseconds => hasSeconds && millisecond != null;

  /// Returns if the date-time has a time zone offset
  bool get hasTimezoneOffset => timeZoneOffset != null;

  /// Returns if the date-time only precise to years
  bool get yearsPrecision =>
      hasYear &&
      month == null &&
      day == null &&
      hour == null &&
      minute == null &&
      second == null &&
      millisecond == null;

  /// Returns if the date-time only precise to months
  bool get monthsPrecision =>
      hasMonth &&
      day == null &&
      hour == null &&
      minute == null &&
      second == null &&
      millisecond == null;

  /// Returns if the date-time only precise to days
  bool get daysPrecision =>
      hasDay &&
      hour == null &&
      minute == null &&
      second == null &&
      millisecond == null;

  /// Returns if the date-time only precise to hours
  bool get hoursPrecision =>
      hasHours && minute == null && second == null && millisecond == null;

  /// Returns if the date-time only precise to minutes
  bool get minutesPrecision =>
      hasMinutes && second == null && millisecond == null;

  /// Returns if the date-time only precise to seconds
  bool get secondsPrecision => hasSeconds && millisecond == null;

  /// Returns if the passed in [FhirDateTimeBase] is equivalent to this
  /// in terms of precision
  bool isPrecisionEquivalentTo(FhirDateTimeBase other) =>
      (yearsPrecision && other.yearsPrecision) ||
      (monthsPrecision && other.monthsPrecision) ||
      (daysPrecision && other.daysPrecision) ||
      (hoursPrecision && other.hoursPrecision) ||
      (minutesPrecision && other.minutesPrecision) ||
      (secondsPrecision && other.secondsPrecision);

  /// Adjusts the precision of the date-time to the passed-in precision.
  FhirDateTimeBase adjustToPrecision(TemporalPrecisionEnum precision) {
    /// Helper to validate and provide default values for missing precision
    /// parts.
    int defaultOrError(String fieldName, int? value, int defaultValue) {
      if (value == null) {
        return defaultValue; // Fill missing precision with a default value.
      }
      return value;
    }

    // Handle different subclasses of FhirDateTimeBase.
    if (this is FhirDate) {
      if (precision == TemporalPrecisionEnum.year) {
        return FhirDate.fromUnits(
          year: year!,
          isUtc: isUtc,
          element: element,
        );
      } else if (precision == TemporalPrecisionEnum.month) {
        return FhirDate.fromUnits(
          year: year!,
          month: defaultOrError('month', month, 1),
          isUtc: isUtc,
          element: element,
        );
      } else if (precision == TemporalPrecisionEnum.day) {
        return FhirDate.fromUnits(
          year: year!,
          month: defaultOrError('month', month, 1),
          day: defaultOrError('day', day, 1),
          isUtc: isUtc,
          element: element,
        );
      }
      throw ArgumentError('FhirDate cannot support precision beyond day.');
    }

    if (this is FhirInstant &&
        precision.index < TemporalPrecisionEnum.second.index) {
      throw ArgumentError('FhirInstant requires at least second precision.');
    }
    if (this is FhirDateTime || this is FhirInstant) {
      bool keeps(TemporalPrecisionEnum p) => precision.index >= p.index;
      // Built from the parts so the offset and the digits below a
      // millisecond stay: through fromUnits 10:30:00+05:00 at second
      // precision became 10:30:00, five hours off, read as local time.
      final adjusted = <String, Object?>{
        'year': year,
        'month': keeps(TemporalPrecisionEnum.month) ? month ?? 1 : null,
        'day': keeps(TemporalPrecisionEnum.day) ? day ?? 1 : null,
        'hour': keeps(TemporalPrecisionEnum.hour) ? hour ?? 0 : null,
        'minute': keeps(TemporalPrecisionEnum.minute) ? minute ?? 0 : null,
        'second': keeps(TemporalPrecisionEnum.second) ? second ?? 0 : null,
        'millisecond':
            keeps(TemporalPrecisionEnum.millisecond) ? millisecond ?? 0 : null,
        'microsecond':
            keeps(TemporalPrecisionEnum.millisecond) ? microsecond : null,
        'timeZoneOffset': timeZoneOffset,
        'isUtc': isUtc ? 0 : 1,
      };
      _checkWholeTime(
        hour: adjusted['hour'] as int?,
        minute: adjusted['minute'] as int?,
        second: adjusted['second'] as int?,
      );
      return this is FhirInstant
          ? _constructor<FhirInstant>(adjusted, null, true, element)
          : _constructor<FhirDateTime>(adjusted, null, true, element);
    }

    throw UnsupportedError('Unknown FhirDateTimeBase subclass.');
  }
}

/// [Date](https://www.hl7.org/fhir/datatypes.html#date)
extension TimeZoneOffsetDouble on double {
  /// Converts an offset in hours to `+hh:mm` / `-hh:mm`.
  ///
  /// In whole minutes, from the absolute value: `this % 1` is never
  /// negative in Dart, so -03:15 came back -03:45, and an offset of
  /// +01:01 (1.0166... hours) truncated to +01:00. -0.0 writes -00:00.
  String get timeZoneOffsetToString {
    final totalMinutes = (abs() * 60).round();
    final hours = (totalMinutes ~/ 60).toString().padLeft(2, '0');
    final minutes = (totalMinutes % 60).toString().padLeft(2, '0');
    return '${isNegative ? '-' : '+'}$hours:$minutes';
  }
}

/// [Date](https://www.hl7.org/fhir/datatypes.html#date)
extension TimeZoneOffsetString on String {
  /// Converts a string to a time zone offset double.
  double? get stringToTimeZoneOffset {
    final positive = !startsWith('-');
    final parts = substring(1).split(':');
    if (parts.length != 2) {
      return null;

      /// Return null if the format is not as expected
    }

    final hours = int.tryParse(parts[0]) ?? 0;
    final minutes = int.tryParse(parts[1]) ?? 0;
    final totalOffset = hours + minutes / 60.0;

    return positive ? totalOffset : -totalOffset;
  }
}

/// [Date](https://www.hl7.org/fhir/datatypes.html#date)
enum TemporalPrecisionEnum {
  /// Year
  year(CalendarField.year),

  /// Month
  month(CalendarField.month),

  /// Day
  day(CalendarField.day),

  /// Hour
  hour(CalendarField.hour),

  /// Minute
  minute(CalendarField.minute),

  /// Second
  second(CalendarField.second),

  /// Millisecond
  millisecond(CalendarField.millisecond);

  const TemporalPrecisionEnum(this.calendarConstant);

  /// Calendar constant
  final CalendarField calendarConstant;

  /// Add a specific amount of time based on the precision
  DateTime add(DateTime input, int amount) {
    switch (this) {
      case TemporalPrecisionEnum.year:
        return DateTime(
          input.year + amount,
          input.month,
          input.day,
          input.hour,
          input.minute,
          input.second,
          input.millisecond,
        );
      case TemporalPrecisionEnum.month:
        return DateTime(
          input.year,
          input.month + amount,
          input.day,
          input.hour,
          input.minute,
          input.second,
          input.millisecond,
        );
      case TemporalPrecisionEnum.day:
        return DateTime(
          input.year,
          input.month,
          input.day + amount,
          input.hour,
          input.minute,
          input.second,
          input.millisecond,
        );
      case TemporalPrecisionEnum.hour:
        return input.add(Duration(hours: amount));
      case TemporalPrecisionEnum.minute:
        return input.add(Duration(minutes: amount));
      case TemporalPrecisionEnum.second:
        return input.add(Duration(seconds: amount));
      case TemporalPrecisionEnum.millisecond:
        return input.add(Duration(milliseconds: amount));
    }
  }

  /// Subtract a specific amount of time based on the precision
  int getCalendarConstant() => calendarConstant.value;

  /// Given the standard string representation - YYYY-MM-DDTHH:NN:SS.SSS -
  /// how long is the string for the stated precision?
  int stringLength() {
    switch (this) {
      case TemporalPrecisionEnum.year:
        return 4;
      case TemporalPrecisionEnum.month:
        return 7;
      case TemporalPrecisionEnum.day:
        return 10;
      case TemporalPrecisionEnum.hour:
        return 13;
      case TemporalPrecisionEnum.minute:
        return 16;
      case TemporalPrecisionEnum.second:
        return 19;
      case TemporalPrecisionEnum.millisecond:
        return 23;
    }
  }
}

/// [Date](https://www.hl7.org/fhir/datatypes.html#date)
enum CalendarField {
  /// Year
  year(0),

  /// Month
  month(1),

  /// Day
  day(2),

  /// Hour
  hour(3),

  /// Minute
  minute(4),

  /// Second
  second(5),

  /// Millisecond
  millisecond(6);

  const CalendarField(this.value);

  /// Value
  final int value;
}
