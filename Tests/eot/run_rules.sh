#!/bin/sh
# Runs rules.sqf in SQF-VM (https://github.com/SQFvm/runtime) and compares the results with manifest.json.
# Exit code 3 means that SQF-VM is missing and that nothing was tested.
cd "$(dirname "$0")/../.." || exit 2
if ! command -v sqfvm >/dev/null; then
	echo "NOT RUN: sqfvm is not installed."
	exit 3
fi
output=$(mktemp)
trap 'rm -f "$output"' EXIT
sqfvm --automated --no-load-execdir --virtual "$PWD/Code|" --input-sqf Tests/eot/rules.sqf >"$output" 2>&1
python3 - "$output" <<'PYTHON'
import json, re, sys
results = re.findall(r"EOT_RULE\|(PASS|FAIL)\|(\w+)", open(sys.argv[1]).read())
expected = json.load(open("Tests/eot/manifest.json"))["rules"]
failed = [name for state, name in results if state == "FAIL"]
if [name for _, name in results] != expected:
    sys.exit("The list of results differs from the manifest:\n" + open(sys.argv[1]).read()[-2000:])
print(f"OFFLINE rules: {len(results) - len(failed)} of {len(results)} passed", *failed, sep="\n  ")
sys.exit(bool(failed))
PYTHON
