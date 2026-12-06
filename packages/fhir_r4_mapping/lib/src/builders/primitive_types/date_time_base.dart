part of 'primitive_types.dart';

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
    return DateTime(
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
      );

  static String? _formattedStringFromMap(Map<String, dynamic> map) =>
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
    bool isUtc,
  ) {
    if (year == null) {
      return null;
    }
    final buffer = StringBuffer('$year');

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
    if (isUtc) {
      if (hour == null &&
          minute == null &&
          second == null &&
          millisecond == null) {
        buffer.write('T');
      }
      buffer.write('Z');
    } else if (timeZoneOffset != null) {
      if (hour == null &&
          minute == null &&
          second == null &&
          millisecond == null) {
        buffer.write('T');
      }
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
    var result = _compareParts(year, other.year);
    if (result != 0) return result;

    result = _compareParts(month, other.month);
    if (result != 0) return result;

    result = _compareParts(day, other.day);
    if (result != 0) return result;

    result = _compareParts(hour, other.hour);
    if (result != 0) return result;

    result = _compareParts(minute, other.minute);
    if (result != 0) return result;

    result = _compareParts(second, other.second);
    if (result != 0) return result;

    result = _compareParts(millisecond, other.millisecond);
    if (result != 0) return result;

    return _compareMicroseconds(microsecond, other.microsecond);
  }

  int _compareParts(num? part1, num? part2) {
    if (part1 == null && part2 == null) return 0; // Both unspecified
    if (part1 == null) return -1; // Only part1 unspecified
    if (part2 == null) return 1; // Only part2 unspecified
    return part1.compareTo(part2); // Compare specified parts
  }

  int _compareMicroseconds(String? micro1, String? micro2) {
    if (micro1 == null && micro2 == null) return 0; // Both unspecified
    if (micro1 == null) return -1; // Only micro1 unspecified
    if (micro2 == null) return 1; // Only micro2 unspecified

    // Normalize both strings to 6 characters for comparison
    final paddedMicro1 = micro1.trim().padRight(6, '0');
    final paddedMicro2 = micro2.trim().padRight(6, '0');

    return paddedMicro1.compareTo(paddedMicro2);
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
            ? _normalized(constructor<FhirDateTimeBuilder>(input: o))
            : null;
    if (lhs == null || rhs == null) {
      return null;
    }
    return _comparatorResult(comparator, _compareWithPrecision(lhs, rhs));
  }

  /// [value] moved to UTC (no offset counts as UTC) at its own precision,
  /// or null when it has no value.
  static FhirDateTimeBuilder? _normalized(FhirDateTimeBaseBuilder value) {
    if (value.valueString == null || value.year == null) {
      return null;
    }
    var dateTime =
        constructor<FhirDateTimeBuilder>(input: value) as FhirDateTimeBuilder;
    // The offset in whole minutes. Splitting it into hours and `% 1` took
    // -03:30 back by 4:30, since Dart's % is never negative.
    final offset = dateTime.timeZoneOffset ?? 0;
    dateTime = dateTime + ExtendedDuration(minutes: -(offset * 60).round());
    return FhirDateTimeBuilder.fromUnits(
      year: dateTime.year!,
      month: dateTime.month,
      day: dateTime.day,
      hour: dateTime.hour,
      minute: dateTime.minute,
      second: dateTime.second,
      millisecond: dateTime.millisecond,
      microsecond: dateTime.microsecond == null
          ? null
          : int.tryParse(dateTime.microsecond!),
    );
  }

  int? _compareWithPrecision(
    FhirDateTimeBaseBuilder lhs,
    FhirDateTimeBaseBuilder rhs,
  ) {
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
      final lhsMilliseconds = lhs.millisecond == null || lhs.millisecond == 0
          ? '000'
          : lhs.millisecond!.toString().padLeft(3, '0');
      final rhsMilliseconds = rhs.millisecond == null || rhs.millisecond == 0
          ? '000'
          : rhs.millisecond!.toString().padLeft(3, '0');
      final lhsMicroseconds = lhs.microsecond?.padRight(6, '0') ?? '000000';
      final rhsMicroseconds = rhs.microsecond?.padRight(6, '0') ?? '000000';
      final lhsPartialSeconds = int.parse('$lhsMilliseconds$lhsMicroseconds');
      final rhsPartialSeconds = int.parse('$rhsMilliseconds$rhsMicroseconds');
      return lhsPartialSeconds.compareTo(rhsPartialSeconds);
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
  }) {
    // If input is null, return an instance with only the element
    if (input == null) {
      return _constructor<T>({}, null, true, element);
    }
    Map<String, dynamic>? dateTimeMap;
    String? value;

    if (input is String) {
      value = _cleanInput(input);
    } else if (input is DateTime) {
      value = input.toIso8601String();
      value += input.isUtc ? 'Z' : _formatTimezone(input.timeZoneOffset);
    } else if (input is FhirDateTimeBaseBuilder && input.valueString != null) {
      value = _cleanInput(input.valueString!);
    } else {
      throw ArgumentError('Invalid input for FhirDateTimeBaseBuilder');
    }

    dateTimeMap = formatDateTimeString<T>(value);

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
    Map<String, dynamic> dateTimeMap,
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
          disallowExtensions: disallowExtensions,
          objectPath: objectPath ?? 'Date',
        );
      } else if (dateTimeMap['year'] == null) {
        throw ArgumentError('Year is required for FhirDate');
      }
      return FhirDateBuilder.fromBase(
        valueString: _formattedStringFromMap(dateTimeMap),
        year: dateTimeMap['year'] as int?,
        month: dateTimeMap['month'] as int?,
        day: dateTimeMap['day'] as int?,
        timeZoneOffset: dateTimeMap['timeZoneOffset'] as num?,
        isUtc: dateTimeMap['isUtc'] == 0,
        element: element,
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
        timeZoneOffset: dateTimeMap['timeZoneOffset'] as num? ?? 0,
        isUtc: dateTimeMap['isUtc'] == 0,
        element: element,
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
    FhirDateTimeBaseBuilder fhirDateTimeBase,
    ExtendedDuration o,
  ) {
    final normalizedMicrosecond =
        int.tryParse(fhirDateTimeBase.microsecond?.padRight(6, '0') ?? '0') ??
            0;

    // Construct a Dart DateTime to handle overflow corrections
    final dateTime = DateTime(
      (fhirDateTimeBase.year ?? 0) + o.years,
      (fhirDateTimeBase.month ?? 0) + o.months == 0
          ? 1
          : (fhirDateTimeBase.month ?? 0) + o.months,
      (fhirDateTimeBase.day ?? 0) + o.days == 0
          ? 1
          : (fhirDateTimeBase.day ?? 0) + o.days,
      (fhirDateTimeBase.hour ?? 0) + o.hours,
      (fhirDateTimeBase.minute ?? 0) + o.minutes,
      (fhirDateTimeBase.second ?? 0) + o.seconds,
      (fhirDateTimeBase.millisecond ?? 0) + o.milliseconds,
      normalizedMicrosecond + o.microseconds,
    );

    // Map the adjusted values back to a FhirDateTimeBaseBuilder,
    // respecting original precision
    return fromUnits<T>(
      year: dateTime.year,
      month: fhirDateTimeBase.month != null ? dateTime.month : null,
      day: fhirDateTimeBase.day != null ? dateTime.day : null,
      hour: fhirDateTimeBase.hour != null ? dateTime.hour : null,
      minute: fhirDateTimeBase.minute != null ? dateTime.minute : null,
      second: fhirDateTimeBase.second != null ? dateTime.second : null,
      millisecond:
          fhirDateTimeBase.millisecond != null ? dateTime.millisecond : null,
      microsecond:
          fhirDateTimeBase.microsecond != null ? dateTime.microsecond : null,
      timeZoneOffset: fhirDateTimeBase.timeZoneOffset,
      isUtc: fhirDateTimeBase.isUtc,
    );
  }

  /// Subtracts an [ExtendedDuration] from a [FhirDateTimeBaseBuilder].
  /// Math operations
  static FhirDateTimeBaseBuilder minus<T>(
    FhirDateTimeBaseBuilder fhirDateTimeBase,
    ExtendedDuration o,
  ) {
    final normalizedMicrosecond =
        int.tryParse(fhirDateTimeBase.microsecond?.padRight(6, '0') ?? '0') ??
            0;

    // Construct a Dart DateTime to handle overflow corrections
    final dateTime = DateTime(
      (fhirDateTimeBase.year ?? 0) - o.years,
      (fhirDateTimeBase.month ?? 0) - o.months == 0
          ? 1
          : (fhirDateTimeBase.month ?? 0) - o.months,
      (fhirDateTimeBase.day ?? 0) - o.days == 0
          ? 1
          : (fhirDateTimeBase.day ?? 0) - o.days,
      (fhirDateTimeBase.hour ?? 0) - o.hours,
      (fhirDateTimeBase.minute ?? 0) - o.minutes,
      (fhirDateTimeBase.second ?? 0) - o.seconds,
      (fhirDateTimeBase.millisecond ?? 0) - o.milliseconds,
      normalizedMicrosecond - o.microseconds,
    );

    // Map the adjusted values back to a FhirDateTimeBaseBuilder,
    // respecting original precision
    return fromUnits<T>(
      year: dateTime.year,
      month: fhirDateTimeBase.month != null ? dateTime.month : null,
      day: fhirDateTimeBase.day != null ? dateTime.day : null,
      hour: fhirDateTimeBase.hour != null ? dateTime.hour : null,
      minute: fhirDateTimeBase.minute != null ? dateTime.minute : null,
      second: fhirDateTimeBase.second != null ? dateTime.second : null,
      millisecond:
          fhirDateTimeBase.millisecond != null ? dateTime.millisecond : null,
      microsecond:
          fhirDateTimeBase.microsecond != null ? dateTime.microsecond : null,
      timeZoneOffset: fhirDateTimeBase.timeZoneOffset,
      isUtc: fhirDateTimeBase.isUtc,
    );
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

  static String _formatTimezone(Duration offset) {
    final hours = offset.inHours.abs().toString().padLeft(2, '0');
    final minutes = (offset.inMinutes.abs() % 60).toString().padLeft(2, '0');
    final sign = offset.isNegative ? '-' : '+';
    return '$sign$hours:$minutes';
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
    final dateTimeMap = <String, Object?>{
      'year': year,
      'month': month,
      'day': day,
      'hour': hour,
      'minute': minute,
      'second': second,
      'millisecond': millisecond,
      'microsecond': microsecond?.toString(),
      'timeZoneOffset': timeZoneOffset,
      'isUtc': isUtc ? 0 : 1,
    };

    return _constructor<T>(dateTimeMap, null, true);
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
    if ((year == null || year! < 1 || year! > 9999) && element == null) {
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

    // Validate hour
    if (hour != null && (hour! < 0 || hour! > 23)) {
      throw ArgumentError('Invalid hour: $hour. Must be between 0 and 23.');
    }

    // Validate minute
    if (minute != null && (minute! < 0 || minute! > 59)) {
      throw ArgumentError('Invalid minute: $minute. Must be between 0 and 59.');
    }

    // Validate second
    if (second != null && (second! < 0 || second! > 59)) {
      throw ArgumentError('Invalid second: $second. Must be between 0 and 59.');
    }

    // Validate millisecond
    if (millisecond != null && (millisecond! < 0 || millisecond! > 999)) {
      throw ArgumentError(
        'Invalid millisecond: $millisecond. Must be between 0 and 999.',
      );
    }

    // Validate microsecond
    if (microsecond != null &&
        (microsecond!.length > 6 || int.tryParse(microsecond!) == null)) {
      throw ArgumentError(
        'Invalid microsecond: $microsecond. Must be a valid integer string '
        'with at most 6 digits.',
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

    final thisDateTime = DateTime(
      year!,
      month ?? 0,
      day ?? 0,
      hour ?? 0,
      minute ?? 0,
      second ?? 0,
      millisecond ?? 0,
      microsecond == null
          ? 0
          : ((num.tryParse(microsecond!) ?? 0) / 1000).toInt(),
    );
    final dateTimeBase = other is DateTime
        ? FhirDateTimeBuilder.fromDateTime(other)
        : other as FhirDateTimeBaseBuilder;

    if (dateTimeBase.year == null) {
      throw ArgumentError('The year must be set to calculate the difference');
    }
    final otherDateTime = DateTime(
      dateTimeBase.year!,
      dateTimeBase.month ?? 0,
      dateTimeBase.day ?? 0,
      dateTimeBase.hour ?? 0,
      dateTimeBase.minute ?? 0,
      dateTimeBase.second ?? 0,
      dateTimeBase.millisecond ?? 0,
      dateTimeBase.microsecond == null
          ? 0
          : ((num.tryParse(dateTimeBase.microsecond!) ?? 0) / 1000).toInt(),
    );
    return thisDateTime.difference(otherDateTime);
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
    final fraction = utc.second == null
        ? null
        : '${utc.millisecond ?? 0}'.padLeft(3, '0') +
            (utc.microsecond ?? '').padRight(6, '0');
    return Object.hash(
      utc.year,
      utc.month,
      utc.day,
      utc.hour,
      utc.minute,
      utc.second,
      fraction == null ? null : int.parse(fraction),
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

  /// [DateTime](https://build.fhir.org/datatypes.html#dateTime)
  static final RegExp dateTimeExp = RegExp(
    r'(?<year>[0-9]{4})(-(?<month>0[1-9]|1[0-2])(-(?<day>0[1-9]|[1-2][0-9]|3[0-1])(T((?<hour>[01][0-9]|2[0-3])(:(?<minute>[0-5][0-9])(:(?<second>[0-5][0-9]|60)(\.(?<fraction>[0-9]+))?)?)?)?(?<timezone>Z|(\+|-)([0-1][0-9]|2[0-3])(:[0-5][0-9])?)?)?)?)?',
  );

  /// Formats a date-time string into a map of date-time parts.
  static Map<String, dynamic> formatDateTimeString<T>(String dateTimeString) {
    // Match the input string against the regex
    final match = dateTimeExp.firstMatch(dateTimeString);
    if (match == null) {
      throw ArgumentError(
        'Invalid date-time string (no match): $dateTimeString',
      );
    } else if (T == FhirDate) {
      if (match.namedGroup('hour') != null ||
          match.namedGroup('minute') != null ||
          match.namedGroup('second') != null ||
          match.namedGroup('fraction') != null) {
        throw ArgumentError(
          'Invalid date-time string (FhirDate): $dateTimeString',
        );
      }
    } else if (T == FhirInstant) {
      if (match.namedGroup('year') == null ||
          match.namedGroup('month') == null ||
          match.namedGroup('day') == null ||
          match.namedGroup('hour') == null ||
          match.namedGroup('minute') == null ||
          match.namedGroup('second') == null) {
        throw ArgumentError(
          'Invalid date-time string (FhirInstant): $dateTimeString',
        );
      }
    }

    // Extract the fractional seconds part
    final fractionString = match.namedGroup('fraction');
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
      'year': int.tryParse(match.namedGroup('year') ?? ''),
      'month': int.tryParse(match.namedGroup('month') ?? ''),
      'day': int.tryParse(match.namedGroup('day') ?? ''),
      'hour': int.tryParse(match.namedGroup('hour') ?? ''),
      'minute': int.tryParse(match.namedGroup('minute') ?? ''),
      'second': int.tryParse(match.namedGroup('second') ?? ''),
      'millisecond': millisecond,
      'microsecond': microsecond,
      'timeZoneOffset': match.namedGroup('timezone')?.stringToTimeZoneOffset,
      'isUtc': (match.namedGroup('timezone')?.contains('Z') ?? false) ? 0 : 1,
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

    if (this is FhirDateTimeBuilder) {
      return FhirDateTimeBuilder.fromUnits(
        year: year!,
        month: precision.index >= TemporalPrecisionEnum.month.index
            ? defaultOrError('month', month, 1)
            : null,
        day: precision.index >= TemporalPrecisionEnum.day.index
            ? defaultOrError('day', day, 1)
            : null,
        hour: precision.index >= TemporalPrecisionEnum.hour.index
            ? defaultOrError('hour', hour, 0)
            : null,
        minute: precision.index >= TemporalPrecisionEnum.minute.index
            ? defaultOrError('minute', minute, 0)
            : null,
        second: precision.index >= TemporalPrecisionEnum.second.index
            ? defaultOrError('second', second, 0)
            : null,
        millisecond: precision == TemporalPrecisionEnum.millisecond
            ? defaultOrError('millisecond', millisecond, 0)
            : null,
        isUtc: isUtc,
        element: element,
      );
    }

    if (this is FhirInstantBuilder) {
      if (precision.index < TemporalPrecisionEnum.second.index) {
        throw ArgumentError('FhirInstant requires at least second precision.');
      }
      return FhirInstantBuilder.fromUnits(
        year: year!,
        month: defaultOrError('month', month, 1),
        day: defaultOrError('day', day, 1),
        hour: defaultOrError('hour', hour, 0),
        minute: defaultOrError('minute', minute, 0),
        second: defaultOrError('second', second, 0),
        millisecond: precision == TemporalPrecisionEnum.millisecond
            ? defaultOrError('millisecond', millisecond, 0)
            : null,
        isUtc: isUtc,
        element: element,
        timeZoneOffset: timeZoneOffset ?? 0,
      );
    }

    throw UnsupportedError('Unknown FhirDateTimeBaseBuilder subclass.');
  }
}

/// [Date](https://www.hl7.org/fhir/datatypes.html#date)
extension TimeZoneOffsetDouble on double {
  /// Converts a double to a time zone offset string.
  String get timeZoneOffsetToString {
    final offsetHours = toInt();

    /// Extract hours from offset
    final offsetMinutes = this % 1 * 60;

    /// Extract remaining minutes from offset

    final hoursString = offsetHours.abs().toString().padLeft(2, '0');
    final minutesString =
        offsetMinutes.abs().toInt().toString().padLeft(2, '0');

    return '${this < 0 ? '-' : '+'}$hoursString:$minutesString';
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
