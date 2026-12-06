// imports
import 'dart:convert';
import 'dart:typed_data';
import 'package:fhir_r4/fhir_r4.dart'
    show
        FhirBase64Binary,
        FhirBoolean,
        FhirCanonical,
        FhirCode,
        FhirDate,
        FhirDateTime,
        FhirDecimal,
        FhirId,
        FhirInstant,
        FhirInteger,
        FhirInteger64,
        FhirMarkdown,
        FhirOid,
        FhirPositiveInt,
        FhirString,
        FhirTime,
        FhirUnsignedInt,
        FhirUri,
        FhirUrl,
        FhirUuid,
        FhirXhtml,
        FhirJsonNumber,
        InvalidTypes,
        fhirJsonKeepsNumberText,
        isJsonNumberText;
import 'package:fhir_r4_mapping/fhir_r4_mapping.dart';
import 'package:uuid/uuid.dart';
import 'package:xml/xml.dart';
import 'package:yaml/yaml.dart';

// primitive types
part 'base64binary.dart';
part 'boolean.dart';
part 'canonical.dart';
part 'code_enum.dart';
part 'code.dart';
part 'comparator.dart';
part 'date.dart';
part 'date_time.dart';
part 'date_time_base.dart';
part 'decimal.dart';
part 'extended_duration.dart';
part 'id.dart';
part 'instant.dart';
part 'integer.dart';
part 'integer64.dart';
part 'markdown.dart';
part 'number.dart';
part 'oid.dart';
part 'positive_int.dart';
part 'primitive_type.dart';
part 'string.dart';
part 'time.dart';
part 'unsigned_int.dart';
part 'uri.dart';
part 'url.dart';
part 'uuid.dart';
part 'xhtml.dart';

// enums
part 'enums/account_status.dart';
part 'enums/action_cardinality_behavior.dart';
part 'enums/action_condition_kind.dart';
part 'enums/action_grouping_behavior.dart';
part 'enums/action_participant_type.dart';
part 'enums/action_precheck_behavior.dart';
part 'enums/action_relationship_type.dart';
part 'enums/action_required_behavior.dart';
part 'enums/action_selection_behavior.dart';
part 'enums/address_type.dart';
part 'enums/address_use.dart';
part 'enums/administrative_gender.dart';
part 'enums/adverse_event_actuality.dart';
part 'enums/aggregation_mode.dart';
part 'enums/allergy_intolerance_category.dart';
part 'enums/allergy_intolerance_criticality.dart';
part 'enums/allergy_intolerance_severity.dart';
part 'enums/allergy_intolerance_type.dart';
part 'enums/appointment_status.dart';
part 'enums/assertion_direction_type.dart';
part 'enums/assertion_operator_type.dart';
part 'enums/assertion_response_types.dart';
part 'enums/audit_event_action.dart';
part 'enums/audit_event_agent_network_type.dart';
part 'enums/audit_event_outcome.dart';
part 'enums/binding_strength.dart';
part 'enums/biologically_derived_product_category.dart';
part 'enums/biologically_derived_product_status.dart';
part 'enums/biologically_derived_product_storage_scale.dart';
part 'enums/bundle_type.dart';
part 'enums/capability_statement_kind.dart';
part 'enums/care_plan_activity_kind.dart';
part 'enums/care_plan_activity_status.dart';
part 'enums/care_plan_intent.dart';
part 'enums/care_team_status.dart';
part 'enums/catalog_entry_relation_type.dart';
part 'enums/characteristic_combination.dart';
part 'enums/charge_item_status.dart';
part 'enums/clinical_impression_status.dart';
part 'enums/clinical_use_definition_type.dart';
part 'enums/code_search_support.dart';
part 'enums/code_system_content_mode.dart';
part 'enums/code_system_hierarchy_meaning.dart';
part 'enums/common_languages.dart';
part 'enums/compartment_type.dart';
part 'enums/composition_attestation_mode.dart';
part 'enums/composition_status.dart';
part 'enums/concept_map_equivalence.dart';
part 'enums/concept_map_group_unmapped_mode.dart';
part 'enums/conditional_delete_status.dart';
part 'enums/conditional_read_status.dart';
part 'enums/consent_data_meaning.dart';
part 'enums/consent_provision_type.dart';
part 'enums/consent_state.dart';
part 'enums/constraint_severity.dart';
part 'enums/contact_point_system.dart';
part 'enums/contact_point_use.dart';
part 'enums/contract_resource_publication_status_codes.dart';
part 'enums/contract_resource_status_codes.dart';
part 'enums/contributor_type.dart';
part 'enums/criteria_not_exists_behavior.dart';
part 'enums/days_of_week.dart';
part 'enums/deprecated_enum_aliases.dart';
part 'enums/detected_issue_severity.dart';
part 'enums/device_metric_calibration_state.dart';
part 'enums/device_metric_calibration_type.dart';
part 'enums/device_metric_category.dart';
part 'enums/device_metric_color.dart';
part 'enums/device_metric_operational_status.dart';
part 'enums/device_name_type.dart';
part 'enums/device_use_statement_status.dart';
part 'enums/diagnostic_report_status.dart';
part 'enums/discriminator_type.dart';
part 'enums/document_mode.dart';
part 'enums/document_reference_status.dart';
part 'enums/document_relationship_type.dart';
part 'enums/eligibility_request_purpose.dart';
part 'enums/eligibility_response_purpose.dart';
part 'enums/enable_when_behavior.dart';
part 'enums/encounter_location_status.dart';
part 'enums/encounter_status.dart';
part 'enums/endpoint_status.dart';
part 'enums/episode_of_care_status.dart';
part 'enums/event_capability_mode.dart';
part 'enums/event_status.dart';
part 'enums/event_timing.dart';
part 'enums/evidence_variable_handling.dart';
part 'enums/example_scenario_actor_type.dart';
part 'enums/explanation_of_benefit_status.dart';
part 'enums/expression_language.dart';
part 'enums/extension_context_type.dart';
part 'enums/family_history_status.dart';
part 'enums/fhirall_types.dart';
part 'enums/fhirdevice_status.dart';
part 'enums/fhirsubstance_status.dart';
part 'enums/fhirversion.dart';
part 'enums/filter_operator.dart';
part 'enums/financial_resource_status_codes.dart';
part 'enums/flag_status.dart';
part 'enums/goal_lifecycle_status.dart';
part 'enums/graph_compartment_rule.dart';
part 'enums/graph_compartment_use.dart';
part 'enums/group_measure.dart';
part 'enums/group_type.dart';
part 'enums/guidance_response_status.dart';
part 'enums/guide_page_generation.dart';
part 'enums/guide_parameter_code.dart';
part 'enums/httpverb.dart';
part 'enums/identifier_use.dart';
part 'enums/identity_assurance_level.dart';
part 'enums/imaging_study_status.dart';
part 'enums/immunization_evaluation_status_codes.dart';
part 'enums/immunization_status_codes.dart';
part 'enums/ingredient_manufacturer_role.dart';
part 'enums/interaction_trigger.dart';
part 'enums/invoice_price_component_type.dart';
part 'enums/invoice_status.dart';
part 'enums/issue_severity.dart';
part 'enums/issue_type.dart';
part 'enums/link_type.dart';
part 'enums/linkage_type.dart';
part 'enums/list_mode.dart';
part 'enums/list_status.dart';
part 'enums/location_mode.dart';
part 'enums/location_status.dart';
part 'enums/measure_report_status.dart';
part 'enums/measure_report_type.dart';
part 'enums/medication_administration_status_codes.dart';
part 'enums/medication_dispense_status_codes.dart';
part 'enums/medication_knowledge_status_codes.dart';
part 'enums/medication_request_intent.dart';
part 'enums/medication_request_status.dart';
part 'enums/medication_statement_status_codes.dart';
part 'enums/medication_status_codes.dart';
part 'enums/message_header_response_request.dart';
part 'enums/message_significance_category.dart';
part 'enums/name_use.dart';
part 'enums/naming_system_identifier_type.dart';
part 'enums/naming_system_type.dart';
part 'enums/narrative_status.dart';
part 'enums/note_type.dart';
part 'enums/nutrition_product_status.dart';
part 'enums/observation_data_type.dart';
part 'enums/observation_range_category.dart';
part 'enums/observation_status.dart';
part 'enums/operation_kind.dart';
part 'enums/operation_parameter_use.dart';
part 'enums/orientation_type.dart';
part 'enums/participant_required.dart';
part 'enums/participation_status.dart';
part 'enums/property_representation.dart';
part 'enums/property_type_enum.dart';
part 'enums/provenance_entity_role.dart';
part 'enums/publication_status.dart';
part 'enums/quality_type.dart';
part 'enums/quantity_comparator.dart';
part 'enums/questionnaire_item_operator.dart';
part 'enums/questionnaire_item_type.dart';
part 'enums/questionnaire_response_status.dart';
part 'enums/reference_handling_policy.dart';
part 'enums/reference_version_rules.dart';
part 'enums/related_artifact_type.dart';
part 'enums/remittance_outcome.dart';
part 'enums/report_relationship_type.dart';
part 'enums/repository_type.dart';
part 'enums/request_intent.dart';
part 'enums/request_priority.dart';
part 'enums/request_resource_type.dart';
part 'enums/request_status.dart';
part 'enums/research_element_type.dart';
part 'enums/research_study_status.dart';
part 'enums/research_subject_status.dart';
part 'enums/resource_version_policy.dart';
part 'enums/response_type.dart';
part 'enums/restful_capability_mode.dart';
part 'enums/search_comparator.dart';
part 'enums/search_entry_mode.dart';
part 'enums/search_modifier_code.dart';
part 'enums/search_param_type.dart';
part 'enums/sequence_type.dart';
part 'enums/slicing_rules.dart';
part 'enums/slot_status.dart';
part 'enums/sort_direction.dart';
part 'enums/spdxlicense.dart';
part 'enums/specimen_contained_preference.dart';
part 'enums/specimen_status.dart';
part 'enums/status.dart';
part 'enums/strand_type.dart';
part 'enums/structure_definition_kind.dart';
part 'enums/structure_map_context_type.dart';
part 'enums/structure_map_group_type_mode.dart';
part 'enums/structure_map_input_mode.dart';
part 'enums/structure_map_model_mode.dart';
part 'enums/structure_map_source_list_mode.dart';
part 'enums/structure_map_target_list_mode.dart';
part 'enums/structure_map_transform.dart';
part 'enums/subscription_channel_type.dart';
part 'enums/subscription_notification_type.dart';
part 'enums/subscription_search_modifier.dart';
part 'enums/subscription_status_codes.dart';
part 'enums/supply_delivery_status.dart';
part 'enums/supply_request_status.dart';
part 'enums/system_restful_interaction.dart';
part 'enums/task_intent.dart';
part 'enums/task_status.dart';
part 'enums/test_report_action_result.dart';
part 'enums/test_report_participant_type.dart';
part 'enums/test_report_result.dart';
part 'enums/test_report_status.dart';
part 'enums/test_script_request_method_code.dart';
part 'enums/trigger_type.dart';
part 'enums/type_derivation_rule.dart';
part 'enums/type_restful_interaction.dart';
part 'enums/udientry_type.dart';
part 'enums/units_of_time.dart';
part 'enums/use.dart';
part 'enums/variable_type.dart';
part 'enums/vision_base.dart';
part 'enums/vision_eyes.dart';
part 'enums/xpath_usage_type.dart';
