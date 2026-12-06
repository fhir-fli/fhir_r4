// A FHIR decimal keeps its exact text through this binding.
// https://hl7.org/fhir/R4B/datatypes.html#decimal (read 2026-11-29),
// verbatim: "Implementations SHALL handle decimal values in ways that
// preserve and respect the precision of the value as represented for
// presentation purposes".
import 'package:fhir_r4/fhir_r4.dart';
import 'package:fhir_r4_at_rest/fhir_r4_at_rest.dart';
import 'package:http/http.dart' as http;
import 'package:test/test.dart';

const _observation = '{"resourceType":"Observation","status":"final",'
    '"code":{"text":"weight"},"valueQuantity":{"value":1.50,"unit":"kg"}}';

void main() {
  test('parseResponse keeps 1.50', () {
    final results = parseResponse(http.Response(_observation, 200));
    expect(results.resources.single.toJsonString(), _observation);
  });

  test('an error outcome keeps the decimals of the resource it contains', () {
    final results = parseResponse(http.Response(_observation, 404));
    expect(
      results.errorOperationOutcomes.single.toJsonString(),
      contains('"value":1.50'),
    );
  });

  test('a create request sends 1.50', () {
    final observation = Resource.fromJsonString(_observation);
    final request = FhirCreateRequest(
      base: Uri.parse('http://example.org/fhir'),
      resourceType: 'Observation',
      resource: observation.toJsonString(),
    );
    expect(request.buildBody(), _observation);
  });

  test('r4Rest reads and writes text without loss', () {
    expect(r4Rest.toJsonText(r4Rest.fromJsonText(_observation)), _observation);
  });
}
