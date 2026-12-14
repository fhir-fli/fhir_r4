// A CqlDate becomes a FhirDate from its parts. A CqlDate built from a UTC
// DateTime writes its string as "2025-03-07TZ"; fhir_r4 no longer reads a
// date off the front of a longer string, so converting by the string threw.
import 'package:fhir_r4/fhir_r4.dart' as r4;
import 'package:fhir_r4_cql/fhir_r4_cql.dart';
import 'package:test/test.dart';

void main() {
  const mr = R4ModelResolver();

  test('a CqlDate from a UTC DateTime', () {
    final date = mr.fromCqlSystemType(
      CqlDate.fromDateTime(DateTime.utc(2025, 3, 7, 10)),
    );
    expect(date, isA<r4.FhirDate>());
    expect((date as r4.FhirDate).valueString, '2025-03-07');
  });

  test('a partial CqlDate keeps its precision', () {
    final date = mr.fromCqlSystemType(CqlDate.fromString('2025-03'));
    expect((date as r4.FhirDate).valueString, '2025-03');
  });

  test('a partial CqlDateTime keeps its precision', () {
    for (final value in ['2012-01-01T10', '2012-01-01T10:30']) {
      final dateTime = mr.fromCqlSystemType(CqlDateTime.fromString(value));
      expect((dateTime as r4.FhirDateTime).valueString, value);
    }
  });
}
