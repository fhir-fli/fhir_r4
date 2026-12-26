part of 'primitive_types.dart';

/// Extension methods on [String] to easily convert to [FhirId].
extension FhirIdExtension on String {
  /// Returns a new [FhirId] constructed from this string.
  FhirId get toFhirId => FhirId(this);
}

/// A subclass of [FhirUri] representing the FHIR primitive type `id`.
///
/// According to FHIR, an `id` is a string of length 1..64 matching
/// the pattern:
///
///   `[A-Za-z0-9\-\.]{1,64}`
///
/// Any text is accepted; [isValidId] checks the rule.
class FhirId extends FhirUri
    implements
        ValueXParametersParameter,
        DefaultValueXStructureMapSource,
        ValueXStructureMapParameter,
        ValueXTaskInput,
        ValueXTaskOutput,
        DefaultValueXElementDefinition,
        FixedXElementDefinition,
        PatternXElementDefinition,
        ValueXElementDefinitionExample,
        ValueXExtension {
  // --------------------------------------------------------------------------
  // Private Internal Constructor
  // --------------------------------------------------------------------------

  /// Private underscore constructor delegating to [FhirUri]'s
  /// internal constructor.
  const FhirId._({
    required super.valueString,
    super.element,
    super.id,
    super.extension_,
    super.disallowExtensions,
  }) : super._();

  // --------------------------------------------------------------------------
  // Public Factories
  // --------------------------------------------------------------------------

  /// Creates a [FhirId] by validating [rawValue] as a [String] or [Uri].
  ///
  /// - If [rawValue] is `null`, then [element] must be non-null (element-only).
  /// - If [rawValue] is a [String], any text is kept ([isValidId] checks
  ///   the FHIR `id` rule).
  /// - If [rawValue] is a [Uri], we convert it to a string and validate.
  /// - Any other value (a JSON number or boolean) is kept as its text.
  // ignore: sort_unnamed_constructors_first
  factory FhirId(
    dynamic rawValue, {
    Element? element,
    FhirString? id,
    List<FhirExtension>? extension_,
    bool? disallowExtensions,
  }) {
    String? parsedValue;
    if (rawValue == null && element == null) {
      throw ArgumentError('A value or element is required for FhirId.');
    } else if (rawValue is String) {
      parsedValue = _validateId(rawValue);
    } else if (rawValue is Uri) {
      parsedValue = _validateId(rawValue.toString());
    } else if (rawValue != null) {
      // A JSON number or boolean is kept as its text, as FhirString kept
      // it and HL7's Java parser stores it (reporting it when validating).
      parsedValue = _validateId(rawValue.toString());
    }

    return FhirId._(
      valueString: parsedValue,
      element: element,
      id: id,
      extension_: extension_,
      disallowExtensions: disallowExtensions,
    );
  }

  // --------------------------------------------------------------------------
  // JSON / YAML Constructors
  // --------------------------------------------------------------------------

  /// Constructs a [FhirId] from a JSON [Map].
  factory FhirId.fromJson(Map<String, dynamic> json) {
    final rawValue = json['value'];
    final elementJson = json['_value'] as Map<String, dynamic>?;
    final parsedElement =
        elementJson == null ? null : Element.fromJson(elementJson);

    return FhirId(rawValue, element: parsedElement);
  }

  /// Constructs a [FhirId] from a YAML input ([String] or [YamlMap]).
  static FhirId fromYaml(dynamic yaml) {
    if (yaml is String) {
      return FhirId.fromJson(
        jsonDecode(jsonEncode(loadYaml(yaml))) as Map<String, dynamic>,
      );
    } else if (yaml is YamlMap) {
      return FhirId.fromJson(
        jsonDecode(jsonEncode(yaml)) as Map<String, dynamic>,
      );
    } else {
      throw ArgumentError(
        'FhirId cannot be constructed from the provided input. '
        'It must be a YAML string or YAML map.',
      );
    }
  }

  /// Attempts to parse [input] as a [FhirId].
  /// Returns `null` if parsing fails.
  static FhirId? tryParse(dynamic input) {
    try {
      return FhirId(input);
    } catch (_) {
      return null;
    }
  }

  // --------------------------------------------------------------------------
  // Validation
  // --------------------------------------------------------------------------

  /// The FHIR `id` rule, `[A-Za-z0-9\-\.]{1,64}` (the regex extension on
  /// `id.value` in id.profile.json, the same in R4B, R5 and R6).
  static final RegExp idPattern = RegExp(r'^[A-Za-z0-9\-\.]{1,64}$');

  /// Whether [input] meets the FHIR `id` rule ([idPattern]).
  ///
  /// Reading does not enforce the rule. HL7's Java `IdType.setValue` accepts
  /// any text ("TODO: add validation"), and HL7 publishes ids that break it:
  /// a 67-character SearchParameter id in the R4B core package, mapping rule
  /// names with underscores.
  /// The validator reports an id that breaks it.
  static bool isValidId(String input) => idPattern.hasMatch(input);

  /// Returns [input] unchanged: see [isValidId].
  static String _validateId(String input) => input;

  // --------------------------------------------------------------------------
  // FHIR Overrides
  // --------------------------------------------------------------------------

  /// Returns `"id"` as the FHIR type.
  @override
  String get fhirType => 'id';

  /// Returns `true` if the Type is considered string-based, otherwise `false`
  @override
  bool get stringBased => true;

  // --------------------------------------------------------------------------
  // JSON Serialization
  // --------------------------------------------------------------------------

  /// Converts this [FhirId] into a JSON [Map].
  @override
  Map<String, dynamic> toJson() => {
        if (valueString != null) 'value': valueString,
        if (element != null) '_value': element!.toJson(),
      };

  /// Converts parallel lists of [values] and [elements]
  /// into a list of [FhirId].
  static List<FhirId> fromJsonList(
    List<dynamic> values,
    List<dynamic>? elements,
  ) {
    if (elements != null && elements.length != values.length) {
      throw const FormatException(
        'Values and elements must have the same length.',
      );
    }
    return List.generate(values.length, (i) {
      final val = values[i] as String?;
      final elem = elements?[i] != null
          ? Element.fromJson(elements![i] as Map<String, dynamic>)
          : null;
      return FhirId(val, element: elem);
    });
  }

  /// Converts a list of [FhirId] to a JSON map with `'value'`
  /// and `'_value'` arrays.
  static Map<String, dynamic> toJsonList(List<FhirId> values) => {
        'value': values.map((val) => val.valueString).toList(),
        '_value': values.map((val) => val.element?.toJson()).toList(),
      };

  // --------------------------------------------------------------------------
  // Overrides
  // --------------------------------------------------------------------------

  /// Provides a string representation of the instance.
  @override
  String toString() => valueString ?? '';

  /// The primitive value as a string.
  @override
  String? get primitiveValue => valueString;

  /// Deep equality check for [FhirId].
  @override
  bool equalsDeep(FhirBase? other) =>
      other is FhirId &&
      other.valueString == valueString &&
      ((element == null && other.element == null) ||
          (element != null && element!.equalsDeep(other.element)));

  /// Checks equality with [FhirId] or [String].
  @override
  bool equals(Object other) =>
      identical(this, other) ||
      (other is FhirId && other.valueString == valueString) ||
      (other is String && other == valueString);

  @override
  // ignore: avoid_equals_and_hash_code_on_mutable_classes
  bool operator ==(Object other) => equals(other);

  @override
  // ignore: avoid_equals_and_hash_code_on_mutable_classes
  int get hashCode => Object.hash(valueString, element);

  // --------------------------------------------------------------------------
  // Clone / Copy
  // --------------------------------------------------------------------------

  /// Creates a deep copy of this [FhirId].
  @override
  FhirId clone() => copyWith();

  /// Creates a new instance with the specified fields replaced.
  @override
  $FhirIdCopyWithImpl<FhirId> get copyWith =>
      $FhirIdCopyWithImpl<FhirId>(this, (value) => value as FhirId);
}

/// The generated implementation of the copyWith helper for Element.
/// The call method uses parameters of type Object? with a default value of
/// [fhirSentinel] so that omitted parameters retain the sentinel value while
/// explicit nulls do not.
class $FhirIdCopyWithImpl<T> extends $FhirUriCopyWithImpl<T> {
  /// Constructor for the copyWith implementation.
  $FhirIdCopyWithImpl(super._value, super._then);

  @override
  T call({
    Object? newValue = fhirSentinel,
    Object? element = fhirSentinel,
    Object? id = fhirSentinel,
    Object? extension_ = fhirSentinel,
    Object? disallowExtensions = fhirSentinel,
  }) {
    return _then(
      FhirId(
        identical(newValue, fhirSentinel) ? _value.valueString : newValue,
        element: identical(element, fhirSentinel)
            ? _value.element
            : element as Element?,
        id: identical(id, fhirSentinel) ? _value.id : id as FhirString?,
        extension_: identical(extension_, fhirSentinel)
            ? _value.extension_
            : extension_ as List<FhirExtension>?,
        disallowExtensions: identical(disallowExtensions, fhirSentinel)
            ? _value.disallowExtensions
            : disallowExtensions as bool?,
      ),
    );
  }
}
