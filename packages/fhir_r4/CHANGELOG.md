# fhir_r4

## [0.19.1]

- The narrative check (`FhirXhtml.narrativeProblems`) now reads a link's scheme the way a browser
  does, as HL7's validator has since release 7.0.7: leading spaces and
  control characters are dropped and tabs and newlines are removed before
  the scheme is read, so `java&#9;script:` and `java&#10;script:` are
  refused like `javascript:`. It also checks `area href`, not only
  `a href`, as HL7's validator has since release 7.0.10. Every narrative
  in the publisher's examples still passes.

## [0.19.0]

Breaking: backbone fields that share a name with another backbone of the
same resource now use the class generated for their own path.

- The generator built each backbone field's type from the resource name and
  the element name, so a second backbone with the same short name (each
  gets a numbered class, `ClaimResponseDetail1`) was typed with the first
  one's class. Reading a valid resource could throw: a `ClaimResponse` with
  `addItem.detail` failed with "Null check operator used on a null value",
  because `item.detail`'s class requires `detailSequence`; and
  `CapabilityStatement.rest.interaction` read its `code` with the
  type-level value set instead of `SystemRestfulInteraction`.

- Fields that change type: CapabilityStatement.rest.interaction;
  Citation.citedArtifact classification, relatesTo, statusDate and
  contributorship.summary; ClaimResponse.addItem.detail and .detail.subDetail;
  ExplanationOfBenefit.addItem.detail and .detail.subDetail;
  InsurancePlan.plan.specificCost.benefit; MeasureReport.group.stratifier
  .stratum.population; TestReport.test.action and .teardown.action;
  TestScript.test.action and .teardown.action.
- Choice interfaces shared by two elements are named by the full path:
  `TargetXCitationRelatesTo1` is `TargetXCitationCitedArtifactRelatesTo`;
  `ExampleXImplementationGuideResource`/`...Resource1` are
  `ExampleXImplementationGuideDefinitionResource`/`...ManifestResource`.
- `Evidence`, `EvidenceReport` and `EvidenceVariable` extend
  `DomainResource` in R4B; their `copyWith` no longer takes the
  CanonicalResource parameters they ignored (`jurisdiction`; for
  EvidenceReport also `date`, `description`, `experimental`, `version`).
- `NamingSystem.usage` is read as `FhirString`, its R4B type.

## [0.18.0]

Breaking: every resource's own `id` is a `FhirId`, and `Extension.url` a
`FhirUri`, as the R4B definitions type them.

- The definitions give these elements the FHIRPath type `System.String` and
  name the FHIR type in the `structuredefinition-fhir-type` extension: `id`
  for each resource's `id` and `uri` for `Extension.url`. The generator read
  only the FHIRPath type, so they were `FhirString`. Element ids (`Element.id`
  and the like) stay `FhirString`: the definitions tag most of them `string`.
- `FhirId` keeps any text when read, as HL7's Java `IdType` does, because HL7
  publishes ids that break the id rule (a 67-character SearchParameter id
  in the R4B core package; mapping rule names with underscores). A JSON
  number or boolean is kept as its text, as `FhirString` kept it.
  `FhirId.isValidId` checks the rule, `[A-Za-z0-9\-\.]{1,64}`; underscores
  are no longer accepted by it.
- `Extension.url` is read as `FhirUri`, which refuses text Dart's
  `Uri.tryParse` cannot parse (e.g. `http://[bad`); `FhirString` took it.
  Of 1,809,516 extension urls in 139 HL7 and IG packages, none is refused.
- `generateNewUuidFhirId()` added; `newId` and `newIdIfNoId` use it.
- Migration: build ids with `FhirId('x')` or `'x'.toFhirId`, and extension
  urls with `FhirUri('x')` or `'x'.toFhirUri`.

## [0.17.0]

Breaking: a `uuid` value must be `urn:uuid:` and lower-case hex, and is
generated in that form. A bare UUID is refused.

- FHIR's uuid is "A UUID (aka GUID) represented as a URI (RFC 4122); e.g.
  urn:uuid:c757873d-ec9a-4326-a141-556f43239520", its value matching
  `urn:uuid:[0-9a-f]{8}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{12}`
  (R4B profiles-types.json uuid.value; R4B datatypes.html, read 2026-12-17).
  HL7's validator refuses anything else ("UUIDs must start with urn:uuid:",
  "UUIDs must be valid and lowercase"). `FhirUuid` accepted only the bare
  form, so a valid `valueUuid` failed to load (`Parameters.fromJson`
  threw "Invalid UUID"), and `v1`, `v4`, `v5` and `fromUuid` produced
  values no FHIR server accepts.
- `FhirUuid(String)`, `fromJson`, `tryParse` and `isValidUuid` take only
  the FHIR form; a `UuidValue` is checked and written in it.
  `parseUuid` takes and `unparseUuid` gives the FHIR form; `valueUuid`
  still gives the 16 bytes. `v5`'s namespace stays a bare UUID, as the
  `uuid` package takes it.

## [0.16.0]

Breaking: `fromString`, `tryParse`, `fromUnits` and `adjustToPrecision` now
refuse values they used to accept (a cut-off date, a time without
seconds), adding a duration follows HL7's Java model, and
`ExtendedDuration` no longer folds hours into days or weeks into months.
Use fhir_r4_path, fhir_r4_cql and fhir_r4_mapping 0.16.0 or later; their
0.15 releases build FHIRPath's shorter times with `fromString`.

- `date`, `dateTime` and `instant` strings are read whole or refused. The
  old pattern matched any start of the string: `2025-13-45` was read as
  `2025`, `2025-1-01` as `2025`, `2025-03-07T10:30:00+05` as `10:30Z`. A
  day the month lacks (`2025-02-30`) was refused only by an assert, so a
  compiled app kept it; the parts are now checked in every build.
- A time needs hours, minutes and seconds, as the dateTime regex in
  profiles-types.json requires, and HL7's Java model also refuses a time
  without seconds ("datatype DateTimeType does not support MINUTE
  precision"). `fromJson`
  read hours and minutes with an offset (`2025-03-07T10:30Z`).
  `fromString`, `tryParse`, `fromUnits` and `adjustToPrecision` refuse the
  same times, so a value can no longer be
  made, written into a resource and then fail to read back. FHIRPath's
  shorter times (`2025-03-07T10`, `2025-03-07T10:30`, a trailing `T`) come
  from the new `FhirDateTime.fromFhirPath` / `tryParseFhirPath`.
- Adding months or years ends on the month's last day when it lacks the
  day (FHIRPath N1 6.7): 2025-01-31 + 1 month is 2025-02-28 (was
  2025-03-03). Adding follows HL7's Java model (BaseDateTimeType.add):
  weeks and days keep the time of day, hours and smaller move the moment.
  A value with an offset adds on its own clock; Java adds even these in
  the machine's zone (in New York `2025-03-08T20:00:00Z` + 1 day is
  `19:00:00Z` there and `20:00:00Z` here; FHIRPath N1 6.7 adds to the day
  component). A value with no offset adds in the machine's zone, and a
  result with a time carries the machine's offset, as Java writes it: in
  New York `2025-03-09T01:30:00` + 1 hour is `2025-03-09T03:30:00-04:00`
  (it was `03:30:00` with no offset; `==` still finds them equal), and
  + 24 hours is `2025-03-09T13:00:00-04:00` (it was `12:00:00`, a day). In
  Apia, 2011-12-29 + 1 day is still 2011-12-31 (Apia skipped the 30th).
  FHIRPath's `+` (fhir_path 0.15.15) adds a value with no offset on its
  own clock instead, as FHIRPath N1 6.7 says, so there
  `@2025-03-08T12:00:00 + 24 hours` is `2025-03-09T12:00:00`.
- `ExtendedDuration` keeps hours, days and weeks as given. It folded 24
  hours into a day, 7 days into a week that adding then dropped
  (2025-01-01 + 7 days gave 2025-01-01) and 4 weeks into a month (+ 28
  days gave 2025-02-01). `ExtendedDuration.fromDuration` keeps a
  Duration's exact length in hours and smaller; it counted the days twice
  (25 hours became 2 days and 1 hour) and 365 days as a year.
- Adding to a fraction of a second longer than milliseconds adds to the
  right digits and keeps its length: `.1234` + 1 ms is `.1244` (it was
  `.5240`: the digits after the millisecond were read as microseconds
  padded to six).
- Comparison and `compareTo` go by the moment: offsets, leap seconds and
  digits below a millisecond (`.005006` was equal to `.011`).
- `==`, `hashCode` and sorting no longer throw on a value whose moment in
  UTC falls outside years 1-9999 (`9999-12-31T23:59:59-05:00`). A
  fraction of a second compares as a decimal at any length
  (past nine digits, reading failed an assertion; with assertions off,
  `.12345678901234567890` came out after `.1234567890123456789`). A time with no
  offset compares in the machine's zone, as `difference` and
  `valueDateTime` read it, and as HL7's Java FHIRPath engine does
  (FHIRPath N1 6.1 leaves the default offset to the implementation); it
  was taken as UTC. A time that
  the clocks skip reads later by the gap (an hour in most zones), and a
  time they repeat reads as its second occurrence, with the offset after
  the change, as HL7's Java parser reads both;
  `valueDateTime` reads them the same way (it took the first).
  FHIRPath's comparisons (fhir_path 0.15.15) read a time with no offset
  at one offset instead, the machine's when the evaluation starts (N1
  6.1, "a common timezone offset"), so its order does not jump an hour
  across a clock change.
- Offsets are written in whole minutes with their sign (`-03:15` came back
  `-03:45`, `+01:01` as `+01:00`); `-00:00` is kept.
- A date is never written with an offset; an offset that cannot be
  written is not kept in the fields.
- `adjustToPrecision` keeps the offset and the fraction; an `instant` with
  no offset is not given 0; `copyWith` keeps `id` and extensions;
  `difference` reads offsets; `==` with a string that is not a date is
  false, not an error.
## [0.15.3]

- A primitive with no value but an id or extensions is not empty
  (`PrimitiveType.isEmpty`), as in HL7's Java model (PrimitiveType and
  Element.isEmpty). FHIRPath's `exists()` now sees a value given only by
  its `_name` part, so ext-1 holds for an extension whose value is only
  extensions. An empty string still counts as a value.

## [0.15.2]

- A primitive's id and extensions are its children, as an Element's are
  (HL7's Java model lists `id` and `extension` in Element.listChildren,
  which PrimitiveType does not override). `listChildrenNames()` on a
  primitive was empty, so FHIRPath's `children()` and `descendants()`
  skipped them: `Patient.birthDate.children()` was empty, and
  `Patient.descendants()` missed every extension on a primitive. ele-1
  (`hasValue() or (children().count() > id.count())`) failed on a value
  given only by its extensions.
- `getChildrenByName('id')` on a primitive finds the id that JSON puts in
  `_name`: `Patient.birthDate.id` was empty.

## [0.15.1]

- A date, dateTime or instant that has only an id or extensions (the
  `_birthDate` half of the JSON, no value) no longer throws from `==`, `<`,
  `>` or `equalsDeep`. `equalsDeep` threw on any resource holding one, such
  as a Patient with only `_birthDate`. Equality follows HL7's Java
  `PrimitiveType.equalsDeep`: same type, same id and extensions, equal
  values, two missing values equal.
- Comparing (`<`, `>`, `<=`, `>=`) where either side has no value gives
  null, as FHIRPath does (N1 section 6.2). A date with a value compared as
  greater than one without.
- `hashCode` agrees with `==`: the same moment written with different
  offsets hashes alike, so a Set no longer keeps both.
- A half-hour offset is applied in whole minutes: `-03:30` was moved by
  four and a half hours.

## [0.15.0]

- **Decimals keep their exact text in JSON.** `fromJsonString`, `toJsonString` and `prettyPrint` keep `1.50` as `1.50` and `0.010` as `0.010`; they used to give `1.5` and `0.01`. https://hl7.org/fhir/R4B/datatypes.html#decimal: "Implementations SHALL handle decimal values in ways that preserve and respect the precision of the value as represented for presentation purposes". Round-tripping every published example of this version changed about 200 decimals before and none after. `toJson()` still returns a Dart number, so code reading `json['value'] as num` is unchanged; only text keeps the exact digits. The codec (`fhirJsonDecode`, `fhirJsonEncode`, `FhirJsonNumber`) is fhir_node 0.6.2's, re-exported here.
- **Breaking: a choice element takes one value.** Passing two values for one choice element (`deceasedBoolean` and `deceasedDateTime`, or `deceasedX` and a shortcut) throws an `ArgumentError` naming the element; it used to keep the first silently. https://hl7.org/fhir/R4B/formats.html#choice: "the authoring system must create a single element with a data type chosen from among the list of permitted data types". A constructor that takes choice shortcuts is therefore no longer `const` (a `const` constructor cannot throw): `const Patient()` becomes `Patient()`.
- `getChildrenByName('id')` on an element or primitive with no id returns an empty list; it threw.

## [0.14.2]

- README: install with `dart pub add`, which picks the current version. The README pinned ^0.6.x.
- `// ignore:` comments for a lint the package no longer runs are removed. No code change.

## [0.14.1]

- **A narrative is checked as HL7's validator checks it.** `FhirXhtml` (Narrative.div) now applies txt-1 and txt-2 with the element and attribute lists of HL7's Java validator (hapifhir/org.hl7.fhir.core `XhtmlValidator`), and `FhirXhtml.narrativeProblems(xhtml)` says why a value is refused. Newly accepted: `<sub>`, `<address>`, `<kbd>`, `<bdo>`, `<map>`, `<area>`, and table and link attributes HL7 allows (`headers`, `scope`, `rel`, `hreflang`, `xml:space`, ...). Newly refused, with a `FormatException` at parse: an `a href` with a `javascript:` or `vbscript:` scheme; a root element other than `<div>`; a narrative with no text and no image (txt-2; a narrative with status `empty` still carries "No human-readable text provided" or the like); an attribute HL7 allows only on another element (`href` on a `<span>`, `src` on a `<p>`, `border` on a `<td>`); a DOCTYPE. All 4,540 narratives in the R4B examples parse.

## [0.14.0]

- No code changes; version aligned with the fhir_r4 0.14.0 family release

## [0.13.0]

- **A bound `code` carries its CodeSystem.** Every enum constant's `system` is the CodeSystem the code is defined in (`http://hl7.org/fhir/observation-status`), with that CodeSystem's `version`; it used to be the ValueSet's url, which is not a code system. A value parsed from JSON, or built from a string, now carries the `system`, `version` and `display` of the constant it matches; it used to carry none, so `fhir_r4_db` indexed every `code` element (`status`, `gender`, ...) with no system and `status=<system>|final`, `:in` and `:not-in` could never match one (fhirant REVIEW-2026-09-17 Q8). `withElement` keeps them too. `toJson` is unchanged. Stores indexed before this need a reindex.
- **`FhirDateTimeBase.valueDateTime` is the instant the value denotes.** A value with `Z` or an explicit offset is returned in UTC, as `DateTime.parse` does: `2013-01-14T10:00:00+02:00` is 08:00Z. It used to build a local `DateTime` from the wall-clock components and discard the offset, so that value read 10:00 in whatever zone the machine ran in, and was right only where the machine's zone happened to equal the offset. Every date, and a dateTime written without an offset, has no instant of its own and is still returned in the local zone, which is what R4B search §3.1.1.4.7 asks for ("Where both search parameters and resource element date times do not have time zones, the servers local time zone should be assumed"). Found through `fhir_r4_db`, which indexes every date parameter from this value.

## [0.12.0]

- No code changes; version aligned with the fhir_r4 0.12.0 family release

## [0.9.0]

- No code changes; version aligned with the fhir_r4 0.9.0 family release

## [0.8.0]

- No code changes; version aligned with the fhir_r4 0.8.0 family release

## [0.7.0]

- BREAKING: `MedicationrequestStatus` -> `MedicationRequestStatus` and `MessageheaderResponseRequest` -> `MessageHeaderResponseRequest` (with their `...Enum` and `...CopyWithImpl` companions) — these ValueSet-derived enum names came from miscased tokens in HL7's own spec data (GH fhir_r4#34). The old names remain available as deprecated typedef aliases and will be removed in a future release. Verified against the full spec input that these two were the only miscased generated names
- The generator now restores canonical type-name casing for all ValueSet-derived enum names, so this class of bug cannot recur
- README: fixed non-compiling examples found by the docs verification pass

## [0.6.1]

- Fix: fractional timezone offsets (+05:30 India, +05:45 Nepal, -03:30 Newfoundland, ...) were truncated to whole hours when rendering the value string (the object held the correct offset; serialization hardcoded ':00' minutes). Round-trips now preserve them; regression tests added
- Tests are now machine-timezone-independent (verified under UTC, Eastern, +05:30 and +05:45)

## [0.6.0]

- Family release train: all fhir-fli packages released in lockstep at 0.6.0
- BREAKING: FhirBase.equalsDeepWithNull and FhirBase.listEquals are now static (they are two-argument null-safe predicates and never used the receiver; matches the reference implementation's static Base.compareDeep). Call them as FhirBase.equalsDeepWithNull(a, b) / FhirBase.listEquals(l1, l2); instance-style calls no longer compile. Restores use outside FhirBase (GH fhir_r4#30)
- FhirBase implements the FhirNode reflection contract (fhir_node ^0.6.0) — the seam the model-independent fhirpath and cql engines build on
- Generated fhirTypeHierarchy table so subtype checks work without a populated canonical-resource cache
- xml constraint widened to '>=6.6.1 <8.0.0'
- README rewritten and verified against the API; analyzer clean under very_good_analysis

## [0.5.1]

- Improved documentation and README files

## [0.5.0]

* Unified versioning across all fhir_r4 packages
* Updated dependencies

## [0.4.4]

* Fixed getChildrenByName null checks for polymorphic fields
* Added id to xhtml _allowedAttributes

## [0.4.3]

* Fixed issue about DateTimes not setting isUtc when timezone +00:00
* Fixed issue about DateTime equalsDeep with different timezones [Issue 26](https://github.com/fhir-fli/fhir_r4/issues/26)
* Added more flexible fromJson to primitives. NOTE, the OUTPUT is still what is required by FHIR to make it compliant with servers. Refernce [PR 22](https://github.com/fhir-fli/fhir_r4/pull/22) by [bartekwk2](https://github.com/bartekwk2)
* Fixed copyWith generation error described in this [PR 28](https://github.com/fhir-fli/fhir_r4/pull/28) by [bartekwk2](https://github.com/bartekwk2)
* Added ability to define type of Polymorphics for most fields (but not for required ones)
* Changed some of the equality functions, moved from Utils into FhirBase
* Changed some of the quality functions IN FhirBase to non-static
* Fixed addition and subtraction fo ExtendedDuration to FhirDateTimeBase
* Fixed construction of String for FhirDateTimeBase where year is less than 4 digits
* Fixed plus and subtract for FhirTime
* Fixed deepEquals in Primitives

## [0.4.2]

* Fixed bug not allowing DateTime to be passed to FhirDate

## [0.4.1]

* added back getChildrenByType to PrimitiveType

## [0.4.0]

* Sigh, immediately decided to change some things
* copyWith now accepts a null value to clear a field
* removed clear, empty, setChildByName, typeByElement, createProperty

## [0.3.1]

* forgot to add example

## [0.3.0]

* Ready for actual release
* Documentation here: https://fhir-fli.github.io/fhir_fli_documentation/docs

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