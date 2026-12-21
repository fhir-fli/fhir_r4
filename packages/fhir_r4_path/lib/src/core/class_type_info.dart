// ignore_for_file: public_member_api_docs

import 'package:fhir_r4/fhir_r4.dart';
import 'package:fhir_r4_path/fhir_r4_path.dart';

/// The value `type()` returns: a System.ClassInfo with a name and a
/// namespace (FHIRPath 3.0.0, Reflection; Java ClassTypeInfo).
class ClassTypeInfo extends FhirBase {
  /// The type of [instance], decided as Java's ClassTypeInfo does: a
  /// resource is FHIR; a value that is not an Element, or that is marked as
  /// a System value (disallowExtensions), is System; any other Element is
  /// FHIR.
  ClassTypeInfo(FhirBase this.instance)
      : _name = _isSystem(instance)
            ? instance.fhirType.capitalize()!
            : instance.fhirType,
        _namespace = _isSystem(instance) ? 'System' : 'FHIR';

  /// A type the engine has already named; [instance] is kept when known.
  ClassTypeInfo.named({
    required String name,
    required String namespace,
    this.instance,
  })  : _name = name,
        _namespace = namespace;

  /// The value typed; null when the engine named the type for content held
  /// in another node class (fhir_node's JsonNode).
  final FhirBase? instance;

  static bool _isSystem(FhirBase instance) =>
      instance is! Resource &&
      (instance is! Element || (instance.disallowExtensions ?? false));
  final String _name;
  final String _namespace;
  final String? idBase = null;

  @override
  String get fhirType => 'ClassInfo';

  List<FhirBase> getProperty(String name, bool checkValid) {
    if (name == 'name') {
      return [FhirString(getName())];
    } else if (name == 'namespace') {
      return [FhirString(getNamespace())];
    } else {
      throw PathEngineException('Unknown property $name');
    }
  }

  String getNamespace() => _namespace;

  String getName() => _name;

  @override
  FhirBase clone() => ClassTypeInfo.named(
        name: _name,
        namespace: _namespace,
        instance: instance,
      );

  @override
  List<FhirBase> getChildrenByName(String name, [bool checkValid = false]) {
    if (name == 'name') {
      return [FhirString(getName())];
    } else if (name == 'namespace') {
      return [FhirString(getNamespace())];
    }
    return [];
  }

  @override
  Map<String, dynamic> toJson() {
    return {
      'name': getName(),
      'namespace': getNamespace(),
    };
  }

  @override
  $FhirBaseCopyWith<FhirBase> get copyWith => throw UnimplementedError();
}
