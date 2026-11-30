// JSON text in and out without losing the precision of FHIR decimals.
//
// https://hl7.org/fhir/R4B/datatypes.html#decimal (read 2026-11-29),
// verbatim: "Implementations SHALL handle decimal values in ways that
// preserve and respect the precision of the value as represented for
// presentation purposes".
// https://hl7.org/fhir/R4B/json.html (read 2026-11-29), verbatim:
// "trailing 0s after a decimal point will be lost e.g. 2.00 will be
// converted to 2 ... Implementations should consider using a custom parser".
//
// dart:convert turns every JSON number with a fraction or exponent into a
// double, so `1.50` arrives as `1.5`, and it can only write a double the way
// Dart prints it. [fhirJsonDecode] hands such numbers to the model as their
// exact text; [fhirJsonEncode] writes a [FhirJsonNumber] back as that text.
import 'dart:async';
import 'dart:convert';

/// Matches a JSON number, which is also the FHIR decimal lexical form.
final RegExp _jsonNumber =
    RegExp(r'^-?(0|[1-9][0-9]*)(\.[0-9]+)?([eE][+-]?[0-9]+)?$');

/// Whether [text] is a valid JSON number.
bool isJsonNumberText(String text) => _jsonNumber.hasMatch(text);

/// Decodes JSON [source] like `jsonDecode`, except that every number with a
/// fraction or an exponent is returned as its exact source text (a
/// [String]) instead of a [double]. Integers stay [int]. Numbers inside
/// strings are not touched. Malformed numbers are left in place, so
/// `jsonDecode` still rejects them with a [FormatException].
dynamic fhirJsonDecode(String source) {
  final n = source.length;
  StringBuffer? out;
  var copiedTo = 0;
  var i = 0;
  while (i < n) {
    final c = source.codeUnitAt(i);
    if (c == 0x22) {
      // Skip a string, honouring backslash escapes.
      i++;
      while (i < n) {
        final d = source.codeUnitAt(i);
        if (d == 0x5C) {
          i += 2;
        } else {
          i++;
          if (d == 0x22) break;
        }
      }
      continue;
    }
    if (c == 0x2D || (c >= 0x30 && c <= 0x39)) {
      final start = i;
      var hasFractionOrExponent = false;
      i++;
      while (i < n) {
        final d = source.codeUnitAt(i);
        if ((d >= 0x30 && d <= 0x39) || d == 0x2D || d == 0x2B) {
          i++;
        } else if (d == 0x2E || d == 0x65 || d == 0x45) {
          hasFractionOrExponent = true;
          i++;
        } else {
          break;
        }
      }
      if (hasFractionOrExponent) {
        final text = source.substring(start, i);
        if (isJsonNumberText(text)) {
          (out ??= StringBuffer())
            ..write(source.substring(copiedTo, start))
            ..write('"')
            ..write(text)
            ..write('"');
          copiedTo = i;
        }
      }
      continue;
    }
    i++;
  }
  if (out == null) return jsonDecode(source);
  out.write(source.substring(copiedTo));
  return jsonDecode(out.toString());
}

/// A JSON number that must be written exactly as [text].
///
/// Only produced while [fhirJsonEncode] is running. Its [toJson] returns the
/// plain Dart number, so a stray one handed to `jsonEncode` still encodes.
class FhirJsonNumber {
  /// Wraps the exact number [text]; it must satisfy [isJsonNumberText].
  const FhirJsonNumber(this.text);

  /// The exact JSON text of the number.
  final String text;

  /// The value as a Dart number.
  num toJson() => num.parse(text);

  @override
  String toString() => text;
}

final Object _keepNumberTextKey = Object();

/// True while [fhirJsonEncode] is building JSON, so a FHIR decimal can hand
/// back a [FhirJsonNumber] instead of a [double]. Outside it, `toJson()`
/// keeps returning plain Dart numbers.
bool get fhirJsonKeepsNumberText => Zone.current[_keepNumberTextKey] == true;

/// Calls [buildJson] (normally a `toJson` method) and writes the result as
/// JSON text, keeping the exact text of every FHIR decimal. With [indent],
/// the layout matches `JsonEncoder.withIndent(indent)`.
String fhirJsonEncode(Object? Function() buildJson, {String? indent}) {
  final value = runZoned(buildJson, zoneValues: {_keepNumberTextKey: true});
  final out = StringBuffer();
  _write(out, value, indent, '');
  return out.toString();
}

void _write(StringBuffer out, Object? value, String? indent, String current) {
  if (value is FhirJsonNumber) {
    out.write(value.text);
  } else if (value is Map) {
    if (value.isEmpty) {
      out.write('{}');
      return;
    }
    final inner = indent == null ? '' : '$current$indent';
    out.write('{');
    var first = true;
    for (final entry in value.entries) {
      if (!first) out.write(',');
      first = false;
      if (indent != null) out.write('\n$inner');
      out
        ..write(jsonEncode(entry.key.toString()))
        ..write(indent == null ? ':' : ': ');
      _write(out, entry.value, indent, inner);
    }
    if (indent != null) out.write('\n$current');
    out.write('}');
  } else if (value is List) {
    if (value.isEmpty) {
      out.write('[]');
      return;
    }
    final inner = indent == null ? '' : '$current$indent';
    out.write('[');
    for (var k = 0; k < value.length; k++) {
      if (k > 0) out.write(',');
      if (indent != null) out.write('\n$inner');
      _write(out, value[k], indent, inner);
    }
    if (indent != null) out.write('\n$current');
    out.write(']');
  } else if (value == null ||
      value is bool ||
      value is num ||
      value is String) {
    out.write(jsonEncode(value));
  } else {
    // Same contract as jsonEncode: fall back to the object's toJson().
    _write(out, (value as dynamic).toJson(), indent, current);
  }
}
