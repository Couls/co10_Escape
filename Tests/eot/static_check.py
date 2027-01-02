#!/usr/bin/env python3
"""Rules about Escape 2.0 that can be checked by reading the code. Needs Python 3 and git.

  Tests/eot/static_check.py

Proves nothing about how the mission plays: this is the OFFLINE rung.
"""
import json
import re
import subprocess
import sys
from pathlib import Path

REPOSITORY = Path(__file__).resolve().parents[2]
TESTS = Path(__file__).resolve().parent
EOT = REPOSITORY / "Code" / "EOT"
# The duo branch as it was merged. Limits on changes to existing files count from here
BASE_COMMIT = "6f8e596"
MAXIMUM_FILES, MINIMUM_LINES, MAXIMUM_TEST_FILES, MAXIMUM_CHANGED_LINES = 80, 15, 20, 25
# Values that every machine may know. None of them is a position
PUBLIC_VARIABLES = {"EOT_custody", "EOT_isCovered", "EOT_isChallenged", "EOT_escaped", "EOT_service", "EOT_ride", "EOT_isSearched", "ace_refuel_capacity", "ace_medical_statemachine_AIUnconsciousness", "lambs_danger_disableGroupAI",
                    "A3E_isTerminal", "A3E_Terminal_Hacked", "AT_Revive_isUnconscious",
                    "A3E_Task_Exfil_Complete", "a3e_var_Escape_MissionComplete"}
MAGIC = {"_this", "_x", "_y", "_forEachIndex", "_thisScript", "_thisEventHandler", "_target"}
problems = []


def report(file, message):
    problems.append(f"{file.relative_to(REPOSITORY) if isinstance(file, Path) else file}: {message}")


def without_comments_and_strings(text, keep_strings=False):
    pattern = re.compile(r'//[^\n]*|/\*.*?\*/|"(?:[^"]|"")*"|\'(?:[^\']|\'\')*\'', re.DOTALL)

    def replace(match):
        token = match.group()
        if token.startswith(("//", "/*")):
            return re.sub(r"[^\n]", " ", token)
        return token if keep_strings else '""'
    return pattern.sub(replace, text)


def block_at(text, opening):
    """The code between the brace at this index and the one that closes it."""
    depth = 0
    for index in range(opening, len(text)):
        depth += {"{": 1, "}": -1}.get(text[index], 0)
        if depth == 0:
            return text[opening + 1:index]
    return text[opening + 1:]


def functions_of(text):
    for match in re.finditer(r"^(EOT_fnc_\w+) = \{", text, re.MULTILINE):
        yield match.group(1), block_at(text, match.end() - 1)


def undefined_locals(code):
    """Names that are used but never declared. Code that is spawned or stored starts without the caller's names."""
    found = set()
    while True:
        match = re.search(r'\bspawn \{|"on(?:Sent|Cancelled)", \{|addEventHandler \["\w+", \{|addMissionEventHandler \["\w+", \{', code)
        if not match:
            break
        inner = block_at(code, match.end() - 1)
        found |= undefined_locals(inner)
        code = code[:match.end() - 1] + code[match.end() + len(inner) + 1:]
    declared = set(re.findall(r"\bprivate (_\w+)", code)) | set(re.findall(r'for "(_\w+)"', code))
    for match in re.finditer(r"\bparams \[", code):
        depth, index = 1, match.end()
        while depth and index < len(code):
            depth += {"[": 1, "]": -1}.get(code[index], 0)
            index += 1
        declared |= set(re.findall(r'"(_\w+)"', code[match.end():index]))
    used = set(re.findall(r"(?<![\w\"'])(_\w+)", re.sub(r'"(?:[^"]|"")*"|\'[^\']*\'', '""', code)))
    return found | (used - declared - MAGIC)


def check_sizes(files):
    if len(files) > MAXIMUM_FILES:
        report(EOT, f"{len(files)} production files, {MAXIMUM_FILES} allowed")
    for file in files:
        if len(file.read_text().splitlines()) <= MINIMUM_LINES:
            report(file, "too small to be a file of its own")
    tests = [file for file in TESTS.iterdir() if file.is_file()]
    if len(tests) > MAXIMUM_TEST_FILES:
        report(TESTS, f"{len(tests)} verification files, {MAXIMUM_TEST_FILES} allowed")
    production_bytes = sum(file.stat().st_size for file in files)
    test_bytes = sum(file.stat().st_size for file in tests)
    if test_bytes > production_bytes:
        report(TESTS, f"{test_bytes} bytes of tests for {production_bytes} bytes of production code")
    return len(files), len(tests), test_bytes / production_bytes


def check_changed_lines():
    result = subprocess.run(["git", "diff", "--numstat", BASE_COMMIT, "--", "Code/functions", "Code/Scripts"],
                            cwd=REPOSITORY, capture_output=True, text=True, check=True)
    for line in result.stdout.splitlines():
        added, removed, file = line.split("\t")
        if max(int(added), int(removed)) > MAXIMUM_CHANGED_LINES:
            report(file, f"{added} lines added and {removed} removed, {MAXIMUM_CHANGED_LINES} allowed")


def check_code(files):
    defined, used = set(), set()
    registered = set(re.findall(r"class ((?:core|radio|combat|memory|ops|custody|economy|papers|ui)[A-Z]\w+)", (REPOSITORY / "Code/include/functions.hpp").read_text()))
    for file in [*(REPOSITORY / "Code").rglob("*.sqf"), *EOT.glob("*.hpp")]:
        text = without_comments_and_strings(file.read_text(errors="replace"), keep_strings=True)
        used |= set(re.findall(r"EOT_fnc_\w+", re.sub(r"^EOT_fnc_\w+ =", "", text, flags=re.MULTILINE)))
    for file in files:
        if file.suffix != ".sqf":
            continue
        raw = file.read_text()
        text = without_comments_and_strings(raw, keep_strings=True)
        if file.name.startswith("fn_"):
            module = file.stem[3:]
            defined.add("EOT_fnc_" + module)
            if module not in registered:
                report(file, "missing in functions.hpp")
        for name, body in functions_of(text):
            if name in defined:
                report(file, f"{name} is defined twice")
            defined.add(name)
            for variable in sorted(undefined_locals(body)):
                report(file, f"{name} uses {variable}, which is not defined there")
            # The server trusts nobody: every request checks its sender before anything else
            if name.startswith("EOT_fnc_request") and name != "EOT_fnc_requestShift":
                if not re.match(r"\s*params \[[^;]*\];\s*if !\(\[_player, \"\w+\"[^]]*\] call EOT_fnc_acceptRequest\) exitWith", body):
                    report(file, f"{name} does not check its sender first")
        for target in re.findall(r'remoteExec(?:Call)? \["(\w+)", 2\]', text):
            if not target.startswith("EOT_fnc_request"):
                report(file, f"clients call {target} on the server, which is not a request")
        if re.search(r"\bpublicVariable", text):
            report(file, "publicVariable is not allowed here")
        for variable in re.findall(r'setVariable \["(\w+)",(?:[^][]|\[[^][]*\])*, true\]', text):
            if variable not in PUBLIC_VARIABLES:
                report(file, f"{variable} goes to every machine and is not on the list")
        for handler in re.findall(r'"EntityDeleted", \{(.*?)\}', text, re.DOTALL):
            if "EOT_fnc_payloadEntity" not in handler:
                report(file, "EntityDeleted has to accept an object and an array")
    for name in sorted(used - defined):
        report("Code", f"{name} is called but does not exist")
    for name in sorted(defined - used - {f"EOT_fnc_{module}" for module in registered}):
        report("Code", f"{name} is never used")


def check_calls():
    """A call that nobody makes, or one without words, would go unnoticed in the game."""
    chatter = EOT / "Radio" / "fn_radioChatter.sqf"
    text = without_comments_and_strings(chatter.read_text(), keep_strings=True)
    table = text[text.index("EOT_combatCalls ="):text.index("EOT_fightCalls =")]
    defined = set(re.findall(r'^\t\["(\w+)", \[\d', table, re.MULTILINE))
    other = text.replace(table, "")
    start = other.index("EOT_fightCalls =")
    fight_calls = other[start:other.index("];", start)]
    for name in set(re.findall(r'"(\w+)"', fight_calls)) - defined:
        report(chatter, f"EOT_fightCalls names {name}, which does not exist")
    other = other.replace(fight_calls, "")
    for file in (REPOSITORY / "Code").rglob("*.sqf"):
        if file != chatter:
            other += without_comments_and_strings(file.read_text(errors="replace"), keep_strings=True)
    for name in sorted(defined):
        if f'"{name}"' not in other:
            report(chatter, f"nobody makes the call {name}")
    for name in sorted(set(re.findall(r'"([A-Z_]+)"[^;\n]*\] call EOT_fnc_callOut(?:Seen|Lambs)?;', other)) - defined - {"IN_VEHICLE"}):
        report(chatter, f"the call {name} has no words")


def check_start():
    for file in (REPOSITORY / "Code/functions").rglob("*.sqf"):
        if "prison" in file.name.lower() and "poloshirt" in file.read_text(errors="replace").lower():
            report(file, "hands out civilian clothes in the prison")


def check_manifest():
    """Every assertion of the engine probes, in order. Leaving one out is a failure and not a detail."""
    manifest = json.loads((TESTS / "manifest.json").read_text())
    text = (TESTS / "probes.sqf").read_text()
    written = re.findall(r'^\s*\["(\w+)", "(\w+)", .*\] call _assert;', text, re.MULTILINE)
    expected = [(group, name) for group, names in manifest["probes"].items() for name in names]
    if written != expected:
        report(TESTS / "probes.sqf", "assertions differ from manifest.json")
    rules = re.findall(r'^\s*\["(\w+)", .*\] call _check;', (TESTS / "rules.sqf").read_text(), re.MULTILINE)
    if rules != manifest["rules"]:
        report(TESTS / "rules.sqf", "assertions differ from manifest.json")


def main():
    files = sorted(file for file in EOT.rglob("*") if file.is_file())
    production, tests, ratio = check_sizes(files)
    check_changed_lines()
    check_code(files)
    check_calls()
    check_start()
    check_manifest()
    print("\n".join(problems) or "No problems.")
    print(f"OFFLINE: {production} production files, {tests} verification files, test ratio {ratio:.2f}, {len(problems)} problems")
    sys.exit(bool(problems))


if __name__ == "__main__":
    main()
