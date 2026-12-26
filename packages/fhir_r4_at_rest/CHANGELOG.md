# fhir_r4_at_rest

## [0.20.0]

- Requires fhir_r4 0.19.0: backbone fields use the class of their own path (see the fhir_r4 changelog).
- No code change.

## [0.19.0]

- Requires fhir_r4 0.18.0: resource `id` is `FhirId`, `Extension.url` is `FhirUri`.
- No code change.

## [0.18.0]

- Requires fhir_r4 0.17.0, whose `uuid` is FHIR's: `urn:uuid:` and
  lower-case hex; a bare UUID is refused. No code change.

## [0.17.0]

- Requires fhir_r4 0.16.0, which reads dates whole or refuses them and adds
  durations as HL7's Java model does. No code change.

## [0.16.0]

- **Breaking:** requires fhir_at_rest 0.15.0, where a request takes the resource as JSON text: `resource: patient.toJsonString()`, `bundle: bundle.toJsonString()`, `body: parameters.toJsonString()`. A map from `toJson()` cannot carry a decimal's exact text, so `1.50` was sent as `1.5`; responses were read as `1.5` the same way. Both now keep it. https://hl7.org/fhir/R4B/datatypes.html#decimal: "Implementations SHALL handle decimal values in ways that preserve and respect the precision of the value as represented for presentation purposes".
- The model reads and writes text with `Resource.fromJsonString` / `toJsonString`.
- Requires fhir_r4 0.15.0.

## [0.15.1]

- README: install with `dart pub add`, which picks the current version. The README pinned ^0.6.x.

## [0.15.0]

- On `fhir_at_rest` 0.14.0, checked against the RESTful API page of R4,
  R4B, R5 and R6. Breaking: query names and values are percent-encoded
  (`buildQuery()` gives `%7C` for `|`, `%2B` for `+`); POST search and POST
  operations send form data (or, for operations, a Parameters `body`)
  instead of a JSON object; `Summary.none` is gone; `PatchBody` takes `from`
  for move and copy. Added: compartment search, type history, conditional
  update/patch/delete, FHIRPath Patch, HEAD, paging (`bundleLink`,
  `FhirUrlRequest`), the conditional and `Prefer` headers, response headers
  (`FhirResponseHeaders`), asynchronous requests, and the R6 delete-history
  interactions. A non-error answer with no body (204, 304, 202) parses as
  success. See the `fhir_at_rest` CHANGELOG.
- The example's assertions now match what is sent: `birthdate=ge2010-01-01`
  (it expected `gebirthdate=`), `address=` (it expected `eqaddress=`).

## [0.14.0]

- No code changes; version aligned with the fhir_r4 0.14.0 family release

## [0.13.0]

- The request builders, `RestfulParameters`, `PatchBody`, the enums and the
  response parsing now live in `fhir_at_rest` 0.13.0, which serves every
  FHIR version and reads resources through `fhir_node`. This package
  re-exports it with the R4B model filled in (`r4Rest`) and keeps the
  generated per-resource search builders. `parseRequestResult`,
  `parseBundle`, `parseRequestResultForType`, `parseBundleForType`,
  `incorrectResultType` and `parseResponse` keep their signatures over
  `Resource`; `ReturnResults<T>` holds its OperationOutcomes as
  `List<Resource>` (cast to `OperationOutcome` to read issues).
  `FhirSearchRequest.search` is typed `RestfulParameters`, which every
  generated search builder extends.
- `parseResponse` answers a body whose `resourceType` this version does not
  know with one error OperationOutcome; it let the model's
  UnsupportedError through.
- `parseResponse` decodes a server's answer; `parseBundle` reads every
  bundle type (a searchset came back empty before).
## [0.12.0]

- No code changes; version aligned with the fhir_r4 0.12.0 family release

## [0.9.0]

- No code changes; version aligned with the fhir_r4 0.9.0 family release

## [0.8.0]

- No code changes; version aligned with the fhir_r4 0.8.0 family release

## [0.7.0]

- Generated request methods for reference search parameters
- Search wire-format conformance: parameter wire names now use the spec SearchParameter codes; exact spec wire values for number/quantity parameters; search prefixes only applied to ordered types
- Regression tests: repeated `_include` values are kept and comma values passed verbatim (GH fhir_r4#33; fix shipped in 0.6.x)
- README: fixed non-compiling examples found by the docs verification pass
- fhir_r4 ^0.7.0

## [0.6.0]

- Family lockstep 0.6.0 (fhir_r4 ^0.6.0)
- README rewritten and verified against the API; analyzer clean under very_good_analysis

## [0.5.1]

- Improved documentation and README files

## [0.5.0]

* Unified versioning across all fhir_r4 packages
* Fixed repeated query parameters (_include, _revinclude) - multiple values no longer overwrite each other
* Added token :in and :not-in search modifiers with ValueSet expansion
* Updated dependencies

## [0.4.2]

* Fixed search parameter generation issues
* Updated dependencies

## [0.4.1]

* Updated dependencies
* Added to Readme
* Fixed a small management around some edge cases in parse requests

## [0.4.0]

* just update to use the most recent fhir_r4 package

## [0.3.0]

* Hopefully ready for the real world.
* Extensive documentation at https://fhir-fli.github.io/fhir_fli_documentation/docs/at_rest/fhir_r4_at_rest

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