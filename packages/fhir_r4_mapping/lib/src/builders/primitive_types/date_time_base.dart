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

/// The fraction-of-a-second digits in the version's regexes. R4B
/// profiles-types.json 4.3.0, dateTime, instant and time: `[0-9]+`.
const String _fractionDigits = '[0-9]+';

/// Whether a dateTime with no time may carry an offset. No in R4B: in the
/// profiles-types.json 4.3.0 dateTime regex the offset sits inside the
/// time.
const bool _offsetWithoutTime = false;

/// [DateTime](https://www.hl7.org/fhir/datatypes.html#dateTime)
abstract class FhirDateTimeBaseBuilder extends PrimitiveTypeBuilder
    implements Comparable<FhirDateTimeBaseBuilder> {
  /// Private underscore constructor with the same parameters and logic,
  /// but no longer public. We pass [validatedValue] into `super._(value: ...)`
  /// and then run `_validateDateTimeComponents()`.
  FhirDateTimeBaseBuilder._({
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
    super.objectPath = 'DateTimeBase',
  }) : super._() {
    _validateDateTimeComponents();
  }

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

  /// Getters for value and formatting
  @override
  String get fhirType => 'dateTimeBase';

  /// Returns the value as a [DateTime] object.
  DateTime? get valueDateTime {
    if (year == null) {
      return null;
    }
    final offsetHours = timeZoneOffset;
    if (isUtc || offsetHours != null) {
      // A value with Z or an explicit offset names an instant: return it in
      // UTC, as DateTime.parse does. 10:00+02:00 is 08:00Z. This used to
      // build a LOCAL DateTime from the wall-clock components and discard
      // the offset.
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
      return wallClock.subtract(
        Duration(
          microseconds: (offsetHours * Duration.microsecondsPerHour).round(),
        ),
      );
    }
    // No offset: no instant of its own; the local zone is assumed.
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
        isDate: this is FhirDateBuilder,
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
    // Four digits, as the regexes require: year 1 is 0001.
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
    // A date has no offset. A dateTime with no time has one only where the
    // version allows it ([_offsetWithoutTime]), straight after the date.
    // This wrote `2025-03-07TZ`, which no FHIR version reads.
    final writeOffset =
        !isDate && (hour != null || (_offsetWithoutTime && month != null));
    if (writeOffset && isUtc) {
      buffer.write('Z');
    } else if (writeOffset && timeZoneOffset != null) {
      // Render fractional offsets too (+05:30, +05:45), as fhir_r4's
      // FhirDateTimeBase does; ':00' truncated half- and quarter-hour zones.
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
  int compareTo(FhirDateTimeBaseBuilder other) {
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
    final rhs = o is FhirDateTimeBaseBuilder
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
        constructor<FhirDateTimeBuilder>(input: o, allowPartialTime: true),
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
  static _Moment? _normalized(FhirDateTimeBaseBuilder value) {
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
  static FhirDateTimeBaseBuilder constructor<T>({
    dynamic input,
    ElementBuilder? element,
    FhirStringBuilder? id,
    List<FhirExtensionBuilder>? extension_,
    Map<String, dynamic>? userData,
    List<String>? formatCommentsPre,
    List<String>? formatCommentsPost,
    List<dynamic>? annotations,
    bool? disallowExtensions,
    String? objectPath,
    bool allowPartialTime = false,
  }) {
    // If input is null, return an instance with only the element
    if (input == null) {
      return _constructor<T>({}, null, true, element);
    }
    final Map<String, dynamic> dateTimeMap;

    if (input is String) {
      dateTimeMap = formatDateTimeString<T>(
        _cleanInput(input),
        allowPartialTime: allowPartialTime,
      );
    } else if (input is DateTime) {
      dateTimeMap = _mapFromDateTime<T>(input);
    } else if (input is FhirDateTimeBaseBuilder && input.valueString != null) {
      // An existing value keeps its precision.
      dateTimeMap = formatDateTimeString<T>(
        _cleanInput(input.valueString!),
        allowPartialTime: true,
      );
    } else {
      throw ArgumentError('Invalid input for FhirDateTimeBaseBuilder');
    }

    return _constructor<T>(
      dateTimeMap,
      null,
      true,
      element,
      id,
      extension_,
      userData,
      formatCommentsPre,
      formatCommentsPost,
      annotations,
      disallowExtensions,
      objectPath,
    );
  }

  static FhirDateTimeBaseBuilder _constructor<T>(
    Map<String, dynamic> map,
    String? exception,
    bool regexpValid, [
    ElementBuilder? element,
    FhirStringBuilder? id,
    List<FhirExtensionBuilder>? extension_,
    Map<String, dynamic>? userData,
    List<String>? formatCommentsPre,
    List<String>? formatCommentsPost,
    List<dynamic>? annotations,
    bool? disallowExtensions,
    String? objectPath,
  ]) {
    // A date has no offset, and a dateTime without a time has one only
    // where the version allows it ([_buildString]); kept in the fields but
    // not written, the value would not read back as it was.
    final canHoldOffset = T != FhirDateBuilder &&
        (map['hour'] != null || (_offsetWithoutTime && map['month'] != null));
    final dateTimeMap = canHoldOffset || map.isEmpty
        ? map
        : <String, dynamic>{...map, 'timeZoneOffset': null, 'isUtc': 1};

    /// Determine the type and construct the appropriate
    /// FhirDateTimeBaseBuilder object
    if (T == FhirDateTimeBuilder) {
      if (dateTimeMap.isEmpty) {
        return FhirDateTimeBuilder.fromBase(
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
          objectPath: objectPath ?? 'DateTime',
        );
      } else if (dateTimeMap['year'] == null) {
        throw ArgumentError('Year is required for FhirDateTime');
      }
      return FhirDateTimeBuilder.fromBase(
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
        objectPath: objectPath ?? 'DateTime',
      );
    } else if (T == FhirDateBuilder) {
      if (dateTimeMap.isEmpty) {
        return FhirDateBuilder.fromBase(
          valueString: null,
          year: null,
          month: null,
          day: null,
          isUtc: false,
          element: element,
          id: id,
          extension_: extension_,
          disallowExtensions: disallowExtensions,
          objectPath: objectPath ?? 'Date',
        );
      } else if (dateTimeMap['year'] == null) {
        throw ArgumentError('Year is required for FhirDate');
      }
      return FhirDateBuilder.fromBase(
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
        objectPath: objectPath ?? 'Date',
      );
    } else if (T == FhirInstantBuilder) {
      if (dateTimeMap.isEmpty) {
        return FhirInstantBuilder.fromBase(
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
          objectPath: objectPath ?? 'Instant',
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
      final instant = FhirInstantBuilder.fromBase(
        valueString: _formattedStringFromMap(dateTimeMap),
        year: dateTimeMap['year']! as int,
        month: dateTimeMap['month']! as int,
        day: dateTimeMap['day']! as int,
        hour: dateTimeMap['hour']! as int,
        minute: dateTimeMap['minute']! as int,
        second: dateTimeMap['second']! as int,
        millisecond: dateTimeMap['millisecond'] as int?,
        microsecond: dateTimeMap['microsecond'] as String?,
        // No offset stays none, as for a dateTime; 0 here made
        // valueDateTime UTC while the string had no offset.
        timeZoneOffset: dateTimeMap['timeZoneOffset'] as num?,
        isUtc: dateTimeMap['isUtc'] == 0,
        element: element,
        id: id,
        extension_: extension_,
        disallowExtensions: disallowExtensions,
        objectPath: objectPath ?? 'Instant',
      );
      return instant;
    } else {
      throw ArgumentError('Unsupported type $T');
    }
  }

  /// Math operations
  static FhirDateTimeBaseBuilder plus<T>(
    FhirDateTimeBaseBuilder base,
    ExtendedDuration o,
  ) {
    // As fhir_rN's FhirDateTimeBase.plus: HL7's Java model
    // (BaseDateTimeType.add). Years and months keep the day or clamp it to
    // the month's last day (FHIRPath N1 6.7); weeks and days keep the time
    // of day; hours and smaller move the moment. A value with an offset is
    // added on its own clock (Java uses the machine's zone even then; see
    // fhir_rN's FhirDateTimeBase.plus). A value with no offset is
    // added in the machine's zone, and a result with a time carries the
    // machine's offset, as Java writes it.
    final extra = base.microsecond;
    final micros =
        extra == null ? 0 : int.parse(extra.padRight(3, '0').substring(0, 3));
    final belowMicro =
        extra != null && extra.length > 3 ? extra.substring(3) : '';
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
    final stamp = !fixed && T != FhirDateBuilder && base.hour != null;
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
        'microsecond': extra != null
            ? _keepFractionLength(
                '${dt.microsecond.toString().padLeft(3, '0')}$belowMicro',
                extra.length,
              )
            : null,
        'timeZoneOffset': stamp ? offsetHours : base.timeZoneOffset,
        // A stamped offset is written as an offset, `+00:00` at UTC+0, as
        // the model and HL7's Java write it; a Builder writes `Z` only for
        // isUtc.
        'isUtc': (!stamp && base.isUtc) ? 0 : 1,
      },
      null,
      true,
    );
  }

  /// Subtracts an [ExtendedDuration] from a [FhirDateTimeBaseBuilder].
  /// Math operations
  static FhirDateTimeBaseBuilder minus<T>(
    FhirDateTimeBaseBuilder fhirDateTimeBase,
    ExtendedDuration o,
  ) =>
      plus<T>(
        fhirDateTimeBase,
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

  /// The parts of [input], read off its fields. This went through
  /// [DateTime.toIso8601String] plus an offset, which for a UTC value wrote
  /// `...Z` twice and relied on the regex stopping at the first.
  static Map<String, dynamic> _mapFromDateTime<T>(DateTime input) {
    if (T == FhirDateBuilder) {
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

  /// Converts a [DateTime] to a [FhirDateTimeBaseBuilder].
  static FhirDateTimeBaseBuilder fromMathUnits<T>(
    DateTime dateTime,
    FhirDateTimeBaseBuilder fhirDateTimeBase,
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

  /// Factory constructor to create a [FhirDateTimeBaseBuilder] from
  /// individual units.
  /// A time has hours and minutes, and seconds unless it has an offset, as
  /// fhir_rN's FhirDateTimeBase._checkWholeTime.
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

  static FhirDateTimeBaseBuilder fromUnits<T>({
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
    ElementBuilder? element,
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
      // The microseconds after the millisecond, 0-999: three digits, so 6
      // is .xxx006, not .xxx6 (= .xxx600).
      'microsecond': microsecond?.toString().padLeft(3, '0'),
      'timeZoneOffset': timeZoneOffset,
      'isUtc': isUtc ? 0 : 1,
    };

    return _constructor<T>(dateTimeMap, null, true, element);
  }

  /// Factory constructor to create a [FhirDateTimeBaseBuilder] from a [String].
  FhirDateTimeBaseBuilder fromJson<T>(String json) =>
      constructor<T>(input: json);

  /// Factory constructor to create a [FhirDateTimeBaseBuilder] from a
  /// [DateTime].
  InvalidTypes<FhirDateTimeBaseBuilder> comparisonError(
    Comparator comparator,
    Object o,
  ) =>
      InvalidTypes<FhirDateTimeBaseBuilder>(
        message: 'Two values were passed to the date time '
            '"$comparator" comparison operator, but there was an error '
            'comparing them.\n'
            'Argument 1: $valueString ($runtimeType)\n'
            'Argument 2: $o (${o.runtimeType})',
      );

  /// Validates the components of a date-time.
  void _validateDateTimeComponents() {
    // Validate year
    // A value with no year needs an element; a year is always 1-9999. The
    // range was skipped whenever an element was given, so year 0 was kept
    // and build() refused it.
    if ((year == null && element == null) ||
        (year != null && (year! < 1 || year! > 9999))) {
      throw ArgumentError('Invalid year: $year. Must be between 1 and 9999.');
    }

    // Validate month
    if (month != null && (month! < 1 || month! > 12)) {
      throw ArgumentError('Invalid month: $month. Must be between 1 and 12.');
    }

    // Validate day
    if (day != null) {
      if (month == null) {
        throw ArgumentError('Day cannot be provided without a month.');
      }
      final daysInMonth = _daysInMonth(year!, month!);
      if (day! < 1 || day! > daysInMonth) {
        throw ArgumentError(
          'Invalid day: $day. Must be between 1 and $daysInMonth for '
          'year $year and month $month.',
        );
      }
    }

    // Each part needs the one before it: an hour needs a day.
    for (final (part, before, message) in [
      (hour, day, 'Hour cannot be provided without a day.'),
      (minute, hour, 'Minute cannot be provided without an hour.'),
      (second, minute, 'Second cannot be provided without a minute.'),
      (millisecond, second, 'Millisecond cannot be provided without a second.'),
      (
        microsecond,
        millisecond,
        'Microsecond cannot be provided without a millisecond.',
      ),
    ]) {
      if (part != null && before == null) throw ArgumentError(message);
    }

    // Validate hour
    if (hour != null && (hour! < 0 || hour! > 23)) {
      throw ArgumentError('Invalid hour: $hour. Must be between 0 and 23.');
    }

    // Validate minute
    if (minute != null && (minute! < 0 || minute! > 59)) {
      throw ArgumentError('Invalid minute: $minute. Must be between 0 and 59.');
    }

    // Validate second. 60 is a leap second; the dateTime, instant and time
    // regexes allow it: `([0-5][0-9]|60)`.
    if (second != null && (second! < 0 || second! > 60)) {
      throw ArgumentError('Invalid second: $second. Must be between 0 and 60.');
    }

    // Validate millisecond
    if (millisecond != null && (millisecond! < 0 || millisecond! > 999)) {
      throw ArgumentError(
        'Invalid millisecond: $millisecond. Must be between 0 and 999.',
      );
    }

    // Validate microsecond
    // The digits after the first three of the fraction: any number in R4B
    // (`[0-9]+`), at most six in R5 and R6 (`[0-9]{1,9}`).
    if (microsecond != null && !RegExp(r'^[0-9]+$').hasMatch(microsecond!)) {
      throw ArgumentError(
        'Invalid microsecond: $microsecond. Must be the digits after the '
        'first three of the fraction of a second.',
      );
    }

    // Validate time zone offset
    if (timeZoneOffset != null && (timeZoneOffset!.abs() > 14)) {
      throw ArgumentError(
        'Invalid time zone offset: $timeZoneOffset. '
        'Must be between -14 and 14.',
      );
    }
  }

  /// Returns the number of days in a given month for a specific year.
  int _daysInMonth(int year, int month) {
    const daysPerMonth = <int>[
      31,
      28,
      31,
      30,
      31,
      30,
      31,
      31,
      30,
      31,
      30,
      31,
    ];
    if (month != 2) return daysPerMonth[month - 1];
    return _isLeapYear(year) ? 29 : 28;
  }

  /// Determines if a year is a leap year.
  bool _isLeapYear(int year) {
    if (year % 4 != 0) return false;
    if (year % 100 == 0 && year % 400 != 0) return false;
    return true;
  }

  /// Returns the difference between this and another FhirDateTimeBaseBuilder.
  Duration difference(dynamic other) {
    if (!(other is FhirDateTimeBaseBuilder || other is DateTime)) {
      throw ArgumentError(
        'The difference method can only be called with another '
        'FhirDateTimeBaseBuilder or a Dart DateTime',
      );
    }

    if (year == null) {
      throw ArgumentError('The year must be set to calculate the difference');
    }

    final dateTimeBase =
        other is DateTime ? null : other as FhirDateTimeBaseBuilder;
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
  bool equalsDeep(FhirBaseBuilder? other) =>
      other is FhirDateTimeBaseBuilder &&
      other.runtimeType == runtimeType &&
      _valuesEqual(other) &&
      _elementsEqual(element, other.element);

  /// Whether this and [other] hold the same value, or both hold none.
  bool _valuesEqual(FhirDateTimeBaseBuilder other) {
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
    if (other is FhirDateTimeBaseBuilder &&
        valueString == null &&
        other.valueString == null) {
      return _elementsEqual(element, other.element);
    }
    return _compare(Comparator.equal, other) ?? false;
  }

  /// Whether [a] and [b] hold the same id and extensions, two absent ones
  /// being equal.
  static bool _elementsEqual(ElementBuilder? a, ElementBuilder? b) =>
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
  bool? isBefore(FhirDateTimeBaseBuilder other) =>
      _compare(Comparator.lessThan, other);

  /// Subtracts an [ExtendedDuration] from a [FhirDateTimeBaseBuilder].
  bool? isAfter(FhirDateTimeBaseBuilder other) =>
      _compare(Comparator.greaterThan, other);

  /// Subtracts an [ExtendedDuration] from a [FhirDateTimeBaseBuilder].
  bool? isSameOrBefore(FhirDateTimeBaseBuilder other) =>
      _compare(Comparator.lessThanEqual, other);

  /// Subtracts an [ExtendedDuration] from a [FhirDateTimeBaseBuilder].
  bool? isSameOrAfter(FhirDateTimeBaseBuilder other) =>
      _compare(Comparator.greaterThanEqual, other);

  /// Subtracts an [ExtendedDuration] from a [FhirDateTimeBaseBuilder].
  bool? isAtSameMomentAs(FhirDateTimeBaseBuilder other) =>
      _compare(Comparator.equal, other);

  /// Checks if the date-time is equal to another object.
  bool? isEqual(Object other) => _compare(Comparator.equal, other);

  /// Checks if the date-time is equivalent to another object.
  bool? isEquivalent(Object other) => _compare(Comparator.equivalent, other);

  /// Adds an [ExtendedDuration] from a [FhirDateTimeBaseBuilder].
  FhirDateTimeBaseBuilder? operator +(ExtendedDuration other);

  /// Subtracts an [ExtendedDuration] from a [FhirDateTimeBaseBuilder].
  FhirDateTimeBaseBuilder? operator -(ExtendedDuration other);

  // The parts of the regexes in profiles-types.json (date, dateTime,
  // instant). The year excludes 0000.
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

  /// A whole dateTime: the version's dateTime, plus FHIRPath's partial
  /// times, a time with no offset, and a `T` with no time after it, as
  /// fhir_r4's FhirDateTime.fromString reads.
  static final RegExp dateTimeExp = RegExp(
    '^$_year(-$_month(-$_day)?)?'
    '(?<t>T($_hour(:$_minute(:$_second(\\.$_fraction)?)?)?)?)?'
    '($_offset)?\$',
  );

  /// Reads [dateTimeString], the whole of it, into a map of date-time parts.
  /// Throws [ArgumentError] when it is not a value of type [T]: a value is
  /// never cut short to the part that matched (this matched any prefix, so
  /// `2025-13-45` read as `2025`).
  static Map<String, dynamic> formatDateTimeString<T>(
    String dateTimeString, {
    bool allowPartialTime = false,
  }) {
    final match = (T == FhirDateBuilder ? dateExp : dateTimeExp)
        .firstMatch(dateTimeString);
    String? group(String name) =>
        match!.groupNames.contains(name) ? match.namedGroup(name) : null;
    if (match == null) {
      throw ArgumentError(
        'Invalid date-time string (no match): $dateTimeString',
      );
    } else if (T == FhirInstantBuilder) {
      if (group('second') == null) {
        throw ArgumentError(
          'Invalid date-time string (FhirInstant): $dateTimeString',
        );
      }
    } else if (group('timezone') != null &&
        group('hour') == null &&
        !(_offsetWithoutTime && group('month') != null && group('t') == null)) {
      throw ArgumentError(
        'Invalid date-time string (an offset with no time): $dateTimeString',
      );
    }
    // As fhir_rN's fromString and fromJson: a time has hours, minutes and
    // seconds, as the version's dateTime regex requires; no trailing `T`.
    // build() goes
    // through FhirDateTime.fromJson, which refused what this made.
    if (!allowPartialTime &&
        T != FhirDateBuilder &&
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
      'hour': int.tryParse(group('hour') ?? ''),
      'minute': int.tryParse(group('minute') ?? ''),
      'second': int.tryParse(group('second') ?? ''),
      'millisecond': millisecond,
      'microsecond': microsecond,
      'timeZoneOffset': group('timezone')?.stringToTimeZoneOffset,
      'isUtc': (group('timezone')?.contains('Z') ?? false) ? 0 : 1,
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

  /// Returns if the passed in [FhirDateTimeBaseBuilder] is equivalent to this
  /// in terms of precision
  bool isPrecisionEquivalentTo(FhirDateTimeBaseBuilder other) =>
      (yearsPrecision && other.yearsPrecision) ||
      (monthsPrecision && other.monthsPrecision) ||
      (daysPrecision && other.daysPrecision) ||
      (hoursPrecision && other.hoursPrecision) ||
      (minutesPrecision && other.minutesPrecision) ||
      (secondsPrecision && other.secondsPrecision);

  /// Adjusts the precision of the date-time to the passed-in precision.
  FhirDateTimeBaseBuilder adjustToPrecision(TemporalPrecisionEnum precision) {
    /// Helper to validate and provide default values for missing precision
    /// parts.
    int defaultOrError(String fieldName, int? value, int defaultValue) {
      if (value == null) {
        return defaultValue; // Fill missing precision with a default value.
      }
      return value;
    }

    // Handle different subclasses of FhirDateTimeBaseBuilder.
    if (this is FhirDateBuilder) {
      if (precision == TemporalPrecisionEnum.year) {
        return FhirDateBuilder.fromUnits(
          year: year!,
          isUtc: isUtc,
          element: element,
        );
      } else if (precision == TemporalPrecisionEnum.month) {
        return FhirDateBuilder.fromUnits(
          year: year!,
          month: defaultOrError('month', month, 1),
          isUtc: isUtc,
          element: element,
        );
      } else if (precision == TemporalPrecisionEnum.day) {
        return FhirDateBuilder.fromUnits(
          year: year!,
          month: defaultOrError('month', month, 1),
          day: defaultOrError('day', day, 1),
          isUtc: isUtc,
          element: element,
        );
      }
      throw ArgumentError('FhirDate cannot support precision beyond day.');
    }

    if (this is FhirInstantBuilder &&
        precision.index < TemporalPrecisionEnum.second.index) {
      throw ArgumentError('FhirInstant requires at least second precision.');
    }
    if (this is FhirDateTimeBuilder || this is FhirInstantBuilder) {
      bool keeps(TemporalPrecisionEnum p) => precision.index >= p.index;
      // Built from the parts so the offset and the digits below a
      // millisecond stay; through fromUnits 10:30:00+05:00 at second
      // precision became 10:30:00, read as local time.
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
      return this is FhirInstantBuilder
          ? _constructor<FhirInstantBuilder>(adjusted, null, true, element)
          : _constructor<FhirDateTimeBuilder>(adjusted, null, true, element);
    }

    throw UnsupportedError('Unknown FhirDateTimeBaseBuilder subclass.');
  }
}

/// [Date](https://www.hl7.org/fhir/datatypes.html#date)
extension TimeZoneOffsetDouble on double {
  /// Converts an offset in hours to `+hh:mm` / `-hh:mm`.
  ///
  /// In whole minutes, from the absolute value: `this % 1` is never
  /// negative in Dart, so -03:15 came back -03:45, and +01:01
  /// (1.0166... hours) truncated to +01:00. -0.0 writes -00:00.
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
