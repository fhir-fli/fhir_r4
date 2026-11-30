/// Returns the one value given for a choice element (`deceased[x]`,
/// `value[x]`, ...), or null if none was given.
///
/// Generated constructors pass the general argument (`deceasedX`) and every
/// typed shortcut (`deceasedBoolean`, `deceasedDateTime`). Throws an
/// [ArgumentError] naming [element] when more than one is non-null, instead
/// of silently keeping the first.
///
/// https://hl7.org/fhir/R4B/formats.html#choice (read 2026-11-29),
/// verbatim: "the authoring system must create a single element with a data
/// type chosen from among the list of permitted data types."
T? singleChoice<T>(String element, List<T?> given) {
  T? found;
  for (final value in given) {
    if (value == null) continue;
    if (found != null) {
      throw ArgumentError(
        '$element takes one value, but more than one was given: '
        '${given.where((v) => v != null).map((v) => v.runtimeType).join(', ')}',
      );
    }
    found = value;
  }
  return found;
}
