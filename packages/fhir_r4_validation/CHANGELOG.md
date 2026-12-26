# fhir_r4_validation

## [0.19.0]

- Requires fhir_r4 0.19.0: backbone fields use the class of their own path (see the fhir_r4 changelog).
- No code change.

## [0.18.0]

- Requires fhir_r4 0.18.0: resource `id` is `FhirId`, `Extension.url` is `FhirUri`.
- An `id` value is checked against the id rule (`FhirId.isValidId`).

## [0.17.0]

- Requires fhir_r4 0.17.0, whose `uuid` is FHIR's: `urn:uuid:` and
  lower-case hex; a bare UUID is refused. No code change.

## [0.16.0]

- Requires fhir_r4 0.16.0, which reads dates whole or refuses them and adds
  durations as HL7's Java model does. No code change.

## [0.15.1]

- Requires fhir_validation 0.13.4, which checks a resource by walking it
  against its definitions as HL7's validator does: on the 3,022 R4B
  examples, those with no error went from 511 to 2,687. An extension that
  is not an object is now reported in HL7's words, "This property must be
  an object, not a Primitive property".
- Tests: the extension test expects that wording; the structure test gives
  `HumanName.given`, which repeats, as an array, since a bare string is now
  reported as HL7 reports it ("must be a JSON Array").

## [0.15.0]

- Requires fhir_r4 0.15.0. No code change.

## [0.14.1]

- README: install with `dart pub add`, which picks the current version. The README pinned ^0.6.x.
- Requires `fhir_validation` 0.13.2 or later.

## [0.14.0]

- No code changes; version aligned with the fhir_r4 0.14.0 family release

## [0.13.0]

- The validator now lives in `fhir_validation` 0.13.0, which serves every
  FHIR version and reads definitions through `fhir_node`. This package
  re-exports it with the R4B model filled in (`r4Validation`):
  `FhirValidationEngine()` still takes no argument and validates a typed
  `Resource`; `validateStructure`, `validateCardinality`, `validateBindings`,
  `validateExtensions`, `validateInvariants` and
  `validateQuestionnaireResponse` keep their typed signatures;
  `ValidationResults.toOperationOutcome()` gives a typed OperationOutcome.
  `isValueAValidPrimitive` stays here (the model's primitive rules).
- `validateBindings` now checks bindings (it never reached a value before),
  an empty object no longer satisfies a required element, and the
  grapheme splitter copy is gone (see fhir_validation 0.13.0).

## [0.12.0]

- **The validator could not resolve anything, and now a caller can give it a store.** `FhirValidationEngine` built its own empty in-memory `CanonicalResourceCache` per call and offered no way to supply one, so `validateFhirMap` on any resource answered *"No StructureDefinition found for resourceType: X"*, and a resource with a coded element threw *"Resource not found at `<url>`"*. `validateFhirResource`, `validateFhirString` and `validateFhirMap` now take an optional `resourceCache`, which is used for every StructureDefinition, ValueSet and CodeSystem lookup. The package's own tests never caught this because they call the inner `validateStructure` with a test cache directly.
- **The base type is looked up by its canonical URL.** The engine asked its cache for the bare type name (`Patient`), which no cache keyed by `url` holds; a core type's definition is published at `http://hl7.org/fhir/StructureDefinition/<type>`. That URL is tried first and the bare name second.
- `client`, which the three entry points already accepted and silently ignored, is now passed to the default cache.

## [0.9.0]

- No code changes; version aligned with the fhir_r4 0.9.0 family release

## [0.8.0]

- Carries the `memberOf` behavior change from fhir_r4_path ^0.8.0 — an invariant or expression using `memberOf` against a value set that cannot be resolved now throws rather than silently answering no. See the fhir_r4_path 0.8.0 entry
- fhir_r4 ^0.8.0

## [0.7.0]

- Family release train: cores and companions released in lockstep at 0.7.0
- Web/WASM compatible transitively (fhir_r4_path 0.7.0 removed the last dart:io in the dependency chain)
- fhir_r4 ^0.7.0, fhir_r4_path ^0.7.0

## [0.6.0]

- Family lockstep 0.6.0
- Invariant evaluation migrated off the deprecated walkFhirPath to FHIRPathEngine
- Runnable example added; README rewritten and verified against the API; analyzer clean

## [0.5.1]

- Improved documentation and README files

## [0.5.0]

* Unified versioning across all fhir_r4 packages
* Updated dependencies

## [0.4.2]

* Updated dependencies

## [0.4.1]

* Updated dependencies
* Improved validation tests

## [0.4.0]

* First time publishing this.
* Performs basic validation for FHIR resources

## [0.3.0]

* Most of the details are here https://fhir-fli.github.io/fhir_fli_documentation/docs

## [0.3.0-2]

* split back up into smaller packages, that seems to be how most people use it

## [0.3.0-1]

* Lots and Lots of changes.
* Once I get Mapping working properly, I'll create some actual documentation

## [0.2.0]

* Getting ready for FlutterCon!
* Updated dependencies
* Added documentation

## [0.1.0+2]

* Added ability to store versionIds as DataTimes instead of just integers (useful for syncing)
* Added a "sync" box in the Hive db. When turned on, saves all resources when updated, to allow easily finding them for syncing.
* Updated to work with updated primitives package (that has a lot more functionality with FhirBase)
* Added a deprecated parser to fhirpath for traversing tests

## [0.1.0+1]

* Overhaul. The packages were getting too big, and most people don't use all of them at the same time. So now, one package, all the functionality.
* Addressed [this issue](https://github.com/fhir-fli/fhir_at_rest/issues/2) pointed out by [fokusfpa](https://github.com/fokusfpa) - by just returning the OperationOutcome
* All FHIR dependencies should now be within this package.
* All dependencies updated except for collection, http_parser, and meta because there are some issues with the flutter version