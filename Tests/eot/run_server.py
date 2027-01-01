#!/usr/bin/env python3
"""Runs the probes of Escape 2.0 on a real Arma 3 Dedicated Server with a headless client.

  Tests/eot/run_server.py --server "C:/Arma3Server"                          without mods
  Tests/eot/run_server.py --server ... --mode LAMBS_ESCAPE --mods "@cba_a3;@lambs_danger"
  Tests/eot/run_server.py --server ... --version "RHS d" --mods "@cba_a3;@ace;@rhsafrf;@rhsusaf;@rhsgref;@rhssaf"
  Tests/eot/run_server.py --read-log some.rpt                                only judge a log
  Tests/eot/run_server.py --read-input some.rpt                              wheel and key use in a playtest

Uses a packed mission and profiles of its own, listens on this machine only, and writes a report next to
the log. The best result is the ENGINE-HEADLESS rung. It never stands in for a human at the screen.
"""
import argparse
import hashlib
import json
import re
import shutil
import subprocess
import sys
import time
from datetime import datetime, timezone
from pathlib import Path

REPOSITORY = Path(__file__).resolve().parents[2]
TESTS = Path(__file__).resolve().parent
sys.path.insert(0, str(REPOSITORY))
import build  # noqa: E402

TIME_LIMIT = 1080
SERVER_CONFIG = """hostname = "EscapeProbe";
password = "{password}";
maxPlayers = 4;
loopback = 1;
upnp = 0;
persistent = 1;
BattlEye = 0;
verifySignatures = 0;
headlessClients[] = {{"127.0.0.1"}};
localClient[] = {{"127.0.0.1"}};
class Missions {{ class Probe {{ template = "{template}"; difficulty = "Regular"; }}; }};
"""
# Lines that Arma itself writes at start-up. Everything else that looks like an error counts
BENIGN = [r"Error: Hitpoint .* not found", r"No speaker given for", r"Warning Message: No entry .*\.cfgWorlds"]
ERROR = re.compile(r"Error in expression|Error position|Error Undefined|Warning Message:|EOT_ERROR\|")


def build_probe(version):
    base_config, mods, islands, duo_config = build.load_configs()
    build.BUILD_FOLDER.mkdir(exist_ok=True)
    mission = dict(next(entry for entry in duo_config["Missions"] if entry["mod"] == version), name="EscapeProbe")
    folder = build.assemble_mission(mission, base_config, mods, islands, duo_config, True)
    shutil.copytree(TESTS, folder / "Tests" / "eot", ignore=shutil.ignore_patterns("*.py", "*.sh", "*.json", "*.md", "__pycache__", "reports"))
    with open(folder / "init.sqf", "a") as init_file:
        init_file.write('\ncall compile preprocessFileLineNumbers "Tests\\eot\\probes.sqf";\n')
    pbo = build.BUILD_FOLDER / (folder.name + ".pbo")
    build.pack_pbo(folder, pbo)
    shutil.rmtree(folder)
    return pbo


def judge(log, mode, pbo_hash=""):
    """Turns a server log into a report. A missing assertion counts as a failure."""
    manifest = json.loads((TESTS / "manifest.json").read_text())
    expected = [f"{probe}/{name}" for probe, names in manifest["probes"].items() for name in names]
    probes = re.findall(r"EOT_PROBE\|(PASS|FAIL)\|(\w+)\|(\w+)\|(.*)", log)
    rules = re.findall(r"EOT_RULE\|(PASS|FAIL)\|(\w+)", log)
    actual = [f"{probe}/{name}" for _, probe, name, _ in probes]
    allowed, errors = {}, []
    for line in log.splitlines():
        if ERROR.search(line):
            pattern = next((entry for entry in BENIGN if re.search(entry, line)), None)
            if pattern:
                allowed[pattern] = allowed.get(pattern, 0) + 1
            else:
                errors.append(line.strip()[:300])
    fps = re.search(r"EOT_FPS\|([\d.]+)\|([\d.]+)", log)
    fps = [float(value) for value in fps.groups()] if fps else None
    failed = [f"{probe}/{name} {details.strip()}" for state, probe, name, details in probes if state == "FAIL"]
    failed += [f"rules/{name}" for state, name in rules if state == "FAIL"]
    report = {
        "time": datetime.now(timezone.utc).isoformat(timespec="seconds"),
        "commit": build.current_commit(),
        "has_local_changes": bool(subprocess.run(["git", "status", "--porcelain"], cwd=REPOSITORY, capture_output=True, text=True).stdout.strip()),
        "mode": mode,
        "pbo_sha1": pbo_hash,
        "failed": failed,
        "missing": [name for name in expected if name not in actual] + [f"rules/{name}" for name in manifest["rules"] if name not in [rule for _, rule in rules]],
        "is_in_order": actual == expected,
        "errors": errors,
        "allowed_warnings": allowed,
        "fps": fps,
        "is_fps_low": bool(fps) and fps[0] < 30,
    }
    is_good = not failed and not report["missing"] and not errors and report["is_in_order"] and bool(fps) and fps[0] >= 20
    report["rung"] = "ENGINE-HEADLESS" if is_good else "OFFLINE"
    return report


def run(arguments):
    server = Path(arguments.server)
    names = ["arma3server_x64.exe", "arma3server_x64", "arma3server.exe", "arma3server"]
    program = next((server / name for name in names if (server / name).is_file()), None)
    if not program:
        sys.exit(f"No Arma 3 server in {server}")
    pbo = build_probe(arguments.version)
    installed = server / "mpmissions" / pbo.name
    installed.parent.mkdir(exist_ok=True)
    folder = TESTS / "reports" / f"{datetime.now():%Y%m%d-%H%M%S}-{arguments.mode}"
    folder.mkdir(parents=True)
    password = hashlib.sha1(str(time.time_ns()).encode()).hexdigest()
    (folder / "server.cfg").write_text(SERVER_CONFIG.format(password=password, template=pbo.stem))
    shutil.copy(pbo, installed)

    common = [str(program), "-port=2602", "-nosound", f"-mod={arguments.mods}"]
    processes, log = [], ""
    try:
        processes.append(subprocess.Popen(common + [f"-config={folder / 'server.cfg'}", f"-profiles={folder / 'server'}", "-name=probe", "-autoInit"], cwd=server))
        time.sleep(20)
        processes.append(subprocess.Popen(common + ["-client", "-connect=127.0.0.1", f"-password={password}", f"-profiles={folder / 'client'}", "-name=headless"], cwd=server))
        give_up_at = time.monotonic() + TIME_LIMIT
        while time.monotonic() < give_up_at and processes[0].poll() is None and "EOT_DONE|" not in log:
            time.sleep(2)
            logs = sorted((folder / "server").rglob("*.rpt"))
            # Only the log of this run: mixing several would blame one for the errors of another
            log = logs[-1].read_text(errors="replace") if logs else ""
    finally:
        for process in processes:
            process.terminate()
        installed.unlink(missing_ok=True)
    report = judge(log, arguments.mode, hashlib.sha1(pbo.read_bytes()).hexdigest())
    (folder / "report.json").write_text(json.dumps(report, indent=1))
    return report


def read_input(log):
    """A key press proves nothing about the action menu, so the two are counted apart."""
    counts = {}
    for source, verb in re.findall(r"EOT_INPUT source=(\w+) verb=(\w+)", log):
        counts.setdefault(verb, {"wheel": 0, "key": 0, "panel": 0, "hold": 0})[source] += 1
    for verb, used in sorted(counts.items()):
        is_proven = used["wheel"] or used["hold"] or used["panel"]
        print(f"{verb:12} " + "  ".join(f"{way} {count:3}" for way, count in used.items()) + ("" if is_proven else "   only the key is proven"))


def main():
    parser = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    parser.add_argument("--server")
    parser.add_argument("--mode", choices=["STANDALONE", "LAMBS_ESCAPE"], default="STANDALONE")
    parser.add_argument("--version", choices=["Vanilla", "RHS d"], default="Vanilla", help="RHS d also needs its mods in --mods")
    parser.add_argument("--mods", default="")
    parser.add_argument("--read-log", type=Path)
    parser.add_argument("--read-input", type=Path)
    arguments = parser.parse_args()
    if arguments.read_input:
        read_input(arguments.read_input.read_text(errors="replace"))
        return
    if arguments.read_log:
        report = judge(arguments.read_log.read_text(errors="replace"), arguments.mode)
    elif arguments.server:
        report = run(arguments)
    else:
        parser.error("--server or --read-log is needed")
    print(json.dumps(report, indent=1))
    sys.exit(report["rung"] != "ENGINE-HEADLESS")


if __name__ == "__main__":
    main()
