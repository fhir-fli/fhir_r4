import 'dart:convert';

import 'package:fhir_r4/fhir_r4.dart';
import 'package:test/test.dart';

/// Each backbone element is read with its own class. Two backbones of one
/// resource can share a short name (ClaimResponse.item.detail and
/// ClaimResponse.addItem.detail); the second is generated as
/// ClaimResponseDetail1, and its field must use it. Before 0.19.0 the field
/// used the first class, which requires detailSequence, so a valid
/// addItem.detail failed to load.
void main() {
  test('ClaimResponse.addItem.detail is ClaimResponseDetail1 and round-trips',
      () {
    final input = <String, dynamic>{
      'resourceType': 'ClaimResponse',
      'status': 'active',
      'type': {'text': 'oral'},
      'use': 'claim',
      'patient': {'reference': 'Patient/1'},
      'created': '2014-08-16',
      'insurer': {'reference': 'Organization/2'},
      'outcome': 'complete',
      'addItem': [
        {
          'productOrService': {'text': 'exam'},
          'adjudication': [
            {
              'category': {'text': 'eligible'},
            },
          ],
          'detail': [
            {
              'productOrService': {'text': 'detail exam'},
              'net': {'value': 10, 'currency': 'USD'},
              'adjudication': [
                {
                  'category': {'text': 'eligible'},
                },
              ],
            },
          ],
        },
      ],
    };
    final cr = ClaimResponse.fromJson(input);
    expect(cr.addItem!.first.detail!.first, isA<ClaimResponseDetail1>());
    expect(jsonEncode(cr.toJson()), jsonEncode(input));
  });

  test('CapabilityStatement.rest.interaction uses the system-level class', () {
    final cs = CapabilityStatement.fromJson(<String, dynamic>{
      'resourceType': 'CapabilityStatement',
      'status': 'active',
      'date': '2024-01-01',
      'kind': 'instance',
      'fhirVersion': '4.3.0',
      'format': ['json'],
      'rest': [
        {
          'mode': 'server',
          'interaction': [
            {'code': 'transaction'},
          ],
        },
      ],
    });
    final interaction = cs.rest!.first.interaction!.first;
    expect(interaction, isA<CapabilityStatementInteraction1>());
    expect(interaction.code, isA<SystemRestfulInteraction>());
  });
}
