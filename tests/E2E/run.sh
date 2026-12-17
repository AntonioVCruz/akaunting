#!/usr/bin/env bash
set -euo pipefail
umask 077

variables="$RUNNER_TEMP/akaunting-e2e-variables.json"
configuration="$RUNNER_TEMP/akaunting-e2e-run.json"
raw_report="$RUNNER_TEMP/akaunting-e2e-raw.xml"
report="$RUNNER_TEMP/akaunting-e2e-report.xml"
trap 'rm -f -- "$variables" "$configuration" "$raw_report"' EXIT

node --input-type=module - "$variables" "$configuration" <<'JS'
import { readFileSync, writeFileSync } from 'node:fs';

const { SUITE, TESTRIGOR_API_KEY } = process.env;
const response = await fetch(`https://app.testrigor.com/api/v1/apps/${SUITE}/status`, {
  headers: { 'auth-token': TESTRIGOR_API_KEY, accept: 'application/json' },
  redirect: 'error',
  signal: AbortSignal.timeout(15000),
});
if (!response.ok || (await response.json()).status !== 'Finished') {
  throw new Error('The configured testRigor suite must be accessible and idle.');
}

const variables = JSON.parse(readFileSync(process.argv[2], 'utf8'));
console.log(`::add-mask::${variables.password}`);
writeFileSync(process.argv[3], JSON.stringify({ forceCancelPreviousTesting: false }));
JS

status=0
testrigor test-suite run "$SUITE" \
  --localhost --url "$FIXTURE_URL/" \
  --test-cases-path 'tests/E2E/test-cases/TC-05-catalog-prices-edit-independently.yaml' \
  --rules-path 'tests/E2E/rules/*.txt' \
  --labels akaunting-ci-catalog-prices \
  --variables-path "$variables" \
  --settings-path tests/E2E/sequential-settings.yaml \
  --local-test-nodes-path "$configuration" \
  --junit-report-save-path "$raw_report" || status=$?

python3 - "$variables" "$raw_report" "$report" "$status" <<'PY'
import json
import sys
import xml.etree.ElementTree as ET
from pathlib import Path

variables, raw, report = map(Path, sys.argv[1:4])
status = int(sys.argv[4])
if not raw.is_file():
    sys.exit(status or 'testRigor returned no JUnit report.')

password = json.loads(variables.read_text())['password']
result = raw.read_text().replace(password, '[redacted]')
cases = ET.fromstring(result).findall('.//testcase')
report.write_text(result)
if status:
    sys.exit(status)
if len(cases) != 1 or any(cases[0].find(tag) is not None for tag in ('failure', 'error', 'skipped')):
    sys.exit('Expected one completed, passing catalog test.')
PY
