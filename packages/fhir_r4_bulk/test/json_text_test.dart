// A FHIR decimal keeps its exact text through this binding.
// https://hl7.org/fhir/R4B/datatypes.html#decimal (read 2026-11-29),
// verbatim: "Implementations SHALL handle decimal values in ways that
// preserve and respect the precision of the value as represented for
// presentation purposes".
import 'package:fhir_r4_bulk/fhir_r4_bulk.dart';
import 'package:test/test.dart';

const _a = '{"resourceType":"Observation","status":"final","code":{"text":"a"},'
    '"valueQuantity":{"value":1.50}}';
const _b = '{"resourceType":"Observation","status":"final","code":{"text":"b"},'
    '"valueQuantity":{"value":0.010}}';
const List<String> _lines = [_a, _b];

void main() {
  test('NDJSON in and out keeps 1.50 and 0.010', () {
    final ndjson = _lines.join('\n');
    expect(FhirBulk.toNdJson(FhirBulk.fromNdJson(ndjson)), ndjson);
  });

  test('NdjsonStream keeps them too', () async {
    final read =
        await NdjsonStream.resources(Stream.fromIterable(_lines)).toList();
    expect(
      await NdjsonStream.encode(Stream.fromIterable(read)).toList(),
      _lines,
    );
  });
}
