#!/usr/bin/env bash
# Replaces test/hl7_mapping_tests/structure-mapping with HL7's
# r4b/structure-mapping tests (FHIR/fhir-test-cases) at the given commit or
# branch (default master), unchanged, and records it in SOURCE. Run from the
# package root; then run tool/hl7_mapping_tests_report.dart and update
# known_failures.tsv from what changed.
set -euo pipefail
ref="${1:-master}"
folder="r4b/structure-mapping"
dest="test/hl7_mapping_tests/structure-mapping"
work="$(mktemp -d "${TMPDIR:-.}/fhir-test-cases.XXXXXX")"
trap 'rm -rf "$work"' EXIT
git clone -q --filter=blob:none --sparse https://github.com/FHIR/fhir-test-cases "$work/repo"
git -C "$work/repo" sparse-checkout set "$folder" >/dev/null
git -C "$work/repo" checkout -q "$ref"
sha="$(git -C "$work/repo" rev-parse HEAD)"
date="$(git -C "$work/repo" log -1 --format=%ad --date=short)"
rm -rf "$dest"
mkdir -p "$dest"
cp "$work/repo/$folder"/* "$work/repo/LICENSE.txt" "$dest/"
printf 'https://github.com/FHIR/fhir-test-cases\ncommit %s (%s)\nfiles: %s/*, LICENSE.txt, copied unchanged\n' \
  "$sha" "$date" "$folder" > "$dest/SOURCE"
echo "fhir-test-cases at $sha ($date)"
