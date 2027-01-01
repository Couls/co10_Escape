#!/usr/bin/env python3
"""Checks the assembled Vanilla mission with HEMTT: every script has to parse, and the configuration has to be valid.

  Tests/eot/hemtt_check.py                 compare with the baseline
  Tests/eot/hemtt_check.py --write         store the current findings outside Code/EOT as the baseline

The baseline may only shrink. Findings in Code/EOT are never accepted. The mission is wrapped into a
temporary addon, because HEMTT does not read missions; nothing is written into the repository.
"""
import argparse
import json
import re
import shutil
import subprocess
import sys
import tempfile
from pathlib import Path

REPOSITORY = Path(__file__).resolve().parents[2]
BASELINE = Path(__file__).with_name("hemtt_baseline.json")
sys.path.insert(0, str(REPOSITORY))
import build  # noqa: E402

PROJECT = 'name = "Escape check"\nprefix = "escape"\nauthor = "check"\n[version]\nmajor = 2\nminor = 0\npatch = 0\nbuild = 0\ngit_hash = 0\n'
# Arma's own file, which the revive submodule includes. Only the names matter here
KEY_CODES = "ESCAPE 1,N 49,SPACE 57,LEFT 203,RIGHT 205,UP 200,DOWN 208,W 17,A 30,S 31,D 32,LSHIFT 42,LCONTROL 29,M 50,V 47,H 35,F 33,TAB 15,RETURN 28"


def wrap_mission(folder):
    base_config, mods, islands, duo_config = build.load_configs()
    build.BUILD_FOLDER = folder / "build"
    build.BUILD_FOLDER.mkdir()
    mission = next(entry for entry in duo_config["Missions"] if entry["mod"] == "Vanilla")
    mission_folder = build.assemble_mission(mission, base_config, mods, islands, duo_config, False)
    addon = folder / "project" / "addons" / "main"
    shutil.copytree(mission_folder, addon)
    (addon / "mission.sqm").unlink()
    (addon / "config.cpp").write_text(
        'class CfgPatches { class escape_main { units[] = {}; weapons[] = {}; requiredVersion = 2.20; requiredAddons[] = {}; }; };\n#include "description.ext"\n'
    )
    (addon / "$PBOPREFIX$").write_text("z\\escape\\addons\\main\n")
    (folder / "project" / ".hemtt").mkdir()
    (folder / "project" / ".hemtt" / "project.toml").write_text(PROJECT)
    include = folder / "project" / "include" / "a3" / "ui_f" / "hpp"
    include.mkdir(parents=True)
    keys = (pair.split() for pair in KEY_CODES.split(","))
    (include / "defineDIKCodes.inc").write_text("".join(f"#define DIK_{name} {code}\n" for name, code in keys))
    return folder / "project"


def find_problems(output):
    """Each finding is a headline such as 'error[L-S05]: text', then the place on the line below."""
    plain = re.sub(r"\x1b\[[0-9;]*m", "", output)
    pattern = re.compile(r"^(error|warning|help)\[([^\]]+)\]: (.*)\n\s*┌─ (?:.*?addons/main/)?([^:\n]+):(\d+)", re.MULTILINE)
    return [
        {"level": level, "code": code, "message": message.strip(), "file": file, "line": int(line)}
        for level, code, message, file, line in pattern.findall(plain)
    ]


def run_hemtt(hemtt, project):
    result = subprocess.run([hemtt, "check", "--no-color"], cwd=project, capture_output=True, text=True)
    output = result.stdout + result.stderr
    problems = [problem for problem in find_problems(output) if problem["level"] != "help"]
    has_errors = any(problem["level"] == "error" for problem in problems)
    if "panicked" in output or (result.returncode != 0 and not has_errors):
        sys.exit("HEMTT failed without a readable error:\n" + output[-3000:])
    return problems


def main():
    parser = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    parser.add_argument("--write", action="store_true")
    arguments = parser.parse_args()
    hemtt = shutil.which("hemtt")
    if not hemtt:
        sys.exit("hemtt is not installed: https://hemtt.dev")

    with tempfile.TemporaryDirectory() as temporary:
        project = wrap_mission(Path(temporary))
        problems = run_hemtt(hemtt, project)
        # An error in the configuration keeps HEMTT from reading the scripts, so they get a run of their own
        addon = project / "addons" / "main"
        (addon / "description.ext").unlink()
        (addon / "config.cpp").write_text((addon / "config.cpp").read_text().replace('#include "description.ext"\n', ""))
        problems += run_hemtt(hemtt, project)
    unique = {json.dumps(problem, sort_keys=True): problem for problem in problems}
    problems = sorted(unique.values(), key=lambda problem: (problem["file"], problem["line"], problem["code"]))
    errors = [problem for problem in problems if problem["level"] == "error"]

    own = [problem for problem in problems if problem["file"].startswith("EOT/")]
    inherited = [problem for problem in errors if not problem["file"].startswith("EOT/")]
    if arguments.write:
        BASELINE.write_text(json.dumps(inherited, indent=1) + "\n")
    baseline = json.loads(BASELINE.read_text())
    key = ("code", "file", "line", "message")
    known = {tuple(problem[name] for name in key) for problem in baseline}
    new = [problem for problem in inherited if tuple(problem[name] for name in key) not in known]
    for problem in own + new:
        print("{level}[{code}] {file}:{line} {message}".format(**problem))
    print(f"HEMTT: {len(own)} in Code/EOT, {len(new)} new elsewhere, {len(inherited)} inherited of {len(baseline)} in the baseline")
    if own or new or len(inherited) < len(baseline):
        sys.exit("Fix the findings. If inherited ones are gone, run with --write to shrink the baseline.")


if __name__ == "__main__":
    main()
