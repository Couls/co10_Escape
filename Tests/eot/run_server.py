#!/usr/bin/env python3
"""Runs the probes of Escape 2.0 on a real Arma 3 Dedicated Server with a headless client.

  Tests/eot/run_server.py --server "C:/Arma3Server"                          without mods
  Tests/eot/run_server.py --server ... --mode LAMBS_ESCAPE --mods "@cba_a3;@lambs_danger"
  Tests/eot/run_server.py --server ... --version "RHS d" --mods "@cba_a3;@ace;@rhsafrf;@rhsusaf;@rhsgref;@rhssaf"
  Tests/eot/run_server.py --read-log server.rpt --hc-log hc.rpt              judge both roles
  Tests/eot/run_server.py --read-input some.rpt                              wheel and key use in a playtest

Uses a packed mission and profiles of its own, listens on this machine only, and writes a report next to
the log. The best result is the ENGINE-HEADLESS rung. It never stands in for a human at the screen.
"""
import argparse
from contextlib import ExitStack
import hashlib
import os
import secrets
import tempfile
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
maxPlayers = 12;
voteMissionPlayers = 99;
disableVoN = 1;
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
ERROR = re.compile(r"Error in expression|Error position|Error Undefined|Warning Message:|EOT_ERROR\||ScriptError|Undefined variable|Missing addons|File .* not found|Cannot load|Cannot open|Error compiling|Error Missing", re.I)


HC = b'''
    class Item5 {
        side="LOGIC";
        class Vehicles {
            items=1;
            class Item0 {
                position[]={12944,28,18904};
                id=30;
                side="LOGIC";
                vehicle="HeadlessClient_F";
                player="PLAY CDG";
                leader=1;
                skill=0.6;
                text="EOT_ProbeHC";
                forceHeadlessClient=1;
            };
        };
    };
'''


def add_headless_slot(sqm):
    if (sqm.count(b"items=5;") != 1 or sqm.count(b"class Markers") != 1
            or b"HeadlessClient_F" in sqm or b"id=30;" in sqm):
        raise ValueError("Unexpected Altis group list. Check the headless slot before running probes.")
    end = sqm.rindex(b"};", 0, sqm.index(b"class Markers"))
    return sqm[:end].replace(b"items=5;", b"items=6;") + HC + sqm[end:]


def build_probe(version, run_id, root, presence=False, interactions=False):
    base_config, mods, islands, duo_config = build.load_configs()
    mission = dict(next(entry for entry in duo_config["Missions"] if entry["mod"] == version), name="EscapeProbe")
    mission["require"] = [*mission.get("require", []), "A3_Characters_F"]
    previous = build.BUILD_FOLDER
    try:
        build.BUILD_FOLDER = root
        folder = build.assemble_mission(mission, base_config, mods, islands, duo_config, True)
    finally:
        build.BUILD_FOLDER = previous
    sqm = folder / "mission.sqm"
    sqm.write_bytes(add_headless_slot(sqm.read_bytes()))
    description = folder / "description.ext"
    data = description.read_bytes().replace(b"maxPlayers = 10;", b"maxPlayers = 11;")
    # The probe supplies a server-local soldier via A3E_fnc_GetPlayers.
    # Compiling the test copy as final prevents it from leaving the empty lobby.
    if b"allowFunctionsRecompile = 1;" not in data:
        raise ValueError("Probe needs the mission's recompile setting for its test player")
    description.write_bytes(data + f'\nskipLobby = 1;\nEOT_probeId = "{run_id}";\n'.encode("ascii"))
    destination = folder / "Tests" / "eot"
    destination.mkdir(parents=True)
    for name in ("probes.sqf", "rules.sqf"):
        shutil.copyfile(TESTS / name, destination / name)
    if presence or interactions:
        probes = destination / "probes.sqf"
        flags = b"#define EOT_PRESENCE_ONLY\n"
        if interactions:
            flags += b"#define EOT_INTERACTIONS_ONLY\n"
        probes.write_bytes(flags + probes.read_bytes())
    with open(folder / "init.sqf", "a", encoding="utf-8") as init_file:
        init_file.write('\ncall compile preprocessFileLineNumbers "Tests\\eot\\probes.sqf";\n')
    pbo = root / (folder.name + ".pbo")
    build.pack_pbo(folder, pbo)
    return pbo


def measure_fps(log):
    """Use the server's timestamped frame samples, including all complete rolling ten-second windows."""
    samples = re.findall(r"EOT_FPS\|([\d.]+)\|([\d.]+)\|([\d.]+)\|", log)
    if not samples or len(samples) != log.count("EOT_FPS|"):
        return None
    try:
        readings = [tuple(map(float, sample)) for sample in samples]
    except ValueError:
        return None
    if readings[-1][0] - readings[0][0] < 10:
        return None
    seconds = total = window = 0.0
    lowest = float("inf")
    start = 1
    for index in range(1, len(readings)):
        elapsed, rate, _ = readings[index]
        interval = elapsed - readings[index - 1][0]
        if not 0 < interval <= 1:
            return None
        seconds += interval
        total += interval * rate
        window += interval * rate
        if seconds >= 10:
            while readings[start][0] <= elapsed - 10:
                window -= (readings[start][0] - readings[start - 1][0]) * readings[start][1]
                start += 1
            excess = elapsed - 10 - readings[start - 1][0]
            lowest = min(lowest, (window - excess * readings[start][1]) / 10)
    return {"seconds": seconds, "samples": len(readings), "mean": total / seconds,
            "lowest_10s": lowest, "minimum": min(sample[2] for sample in readings)}


def judge(log, mode, pbo_hash="", *, peer="", version="Vanilla", run_id="", presence=False, interactions=False, manifest=None):
    """Require a matching HC and dedicated server from exactly one completed packed run."""
    if manifest is None:
        manifest = json.loads((TESTS / "manifest.json").read_text())
    if presence or interactions:
        groups = ("core_boot", "mp_hc_locality")
        if presence:
            groups += ("world_guards", "reported_pursuit")
        manifest = dict(manifest, probes={key: manifest["probes"][key] for key in groups})
    expected = [f"{probe}/{name}" for probe, names in manifest["probes"].items() for name in names]
    probes = re.findall(r"EOT_PROBE\|(PASS|FAIL)\|(\w+)\|(\w+)\|(.*)", log)
    rules = re.findall(r"EOT_RULE\|(PASS|FAIL)\|(\w+)", log)
    actual = [f"{probe}/{name}" for _, probe, name, _ in probes]
    actual_rules = [name for _, name in rules]
    failed = [f"{probe}/{name} {details.strip()}" for state, probe, name, details in probes if state == "FAIL"]
    failed += [f"rules/{name}" for state, name in rules if state == "FAIL"]
    allowed, errors = {}, []
    role_pattern = r"EOT_ROLE\|(\w+)\|(\w+)\|([\w ]+)\|([a-f0-9]+)\|"
    for role, content in (("SERVER", log), ("HC", peer)):
        receipts = re.findall(role_pattern, content)
        if not run_id and receipts:
            run_id = receipts[0][3]
        if receipts != [(role, mode, version, run_id)] or content.count("EOT_ROLE|") != 1:
            failed.append(f"{role} absent, duplicated, or wrong mode, version or run")
        if content.count("Starting mission:") > 1:
            failed.append(f"{role} loaded more than one mission")
        for line in content.splitlines():
            if ERROR.search(line):
                pattern = next((entry for entry in BENIGN if re.search(entry, line)), None)
                if pattern:
                    allowed[pattern] = allowed.get(pattern, 0) + 1
                else:
                    errors.append(f"{role}: {line.strip()[:300]}")
    if log.count("EOT_DONE|") != 1 or log.count("EOT_RULE|DONE|") != 1:
        failed.append("incomplete run")
    in_order = (actual == expected and actual_rules == manifest["rules"]
                and len(actual) == log.count("EOT_PROBE|") and len(actual_rules) + 1 == log.count("EOT_RULE|")
                and log.rfind("EOT_RULE|DONE|") < log.find("EOT_PROBE|")
                and max(log.rfind("EOT_PROBE|"), log.rfind("EOT_FPS|")) < log.find("EOT_DONE|"))
    fps = measure_fps(log)
    low = fps is None or fps["mean"] < 30 or fps["lowest_10s"] < 30 or fps["minimum"] < 20
    if low:
        failed.append("missing or insufficient FPS evidence")
    report = {
        "time": datetime.now(timezone.utc).isoformat(timespec="seconds"),
        "mode": mode, "version": version, "run_id": run_id, "pbo_sha1": pbo_hash,
        "failed": failed,
        "missing": [name for name in expected if name not in actual] +
                   [f"rules/{name}" for name in manifest["rules"] if name not in actual_rules],
        "is_in_order": in_order,
        "errors": errors,
        "allowed_warnings": allowed,
        "fps": fps,
        "is_fps_low": low,
    }
    report["scope"] = "interactions" if interactions else ("presence" if presence else "full")
    report["passed"] = not failed and not errors and in_order
    report["rung"] = "ENGINE-HEADLESS" if report["passed"] and report["scope"] == "full" else "OFFLINE"
    return report


def read_role(folder):
    logs = list(folder.glob("*.rpt"))
    if len(logs) != 1:
        return ""
    return logs[0].read_bytes().decode("utf-8", "replace")


def mirror_game(server, folder, program, cleanup):
    """Expose only game data. No link points to installed missions, profiles or configuration."""
    parts = ("Addons", "Dta", "Argo", "Curator", "Enoch", "Expansion", "Heli", "Jets",
             "Kart", "Mark", "Orange", "Tacops", "Tank", "AoW", "Dll", "Keys")
    for name in parts:
        source = server / name
        if not source.is_dir():
            source = server / name.lower()
        if not source.is_dir():
            continue
        target = folder / source.name
        if os.name == "nt":
            import _winapi
            _winapi.CreateJunction(str(source), str(target))
            cleanup.callback(target.rmdir)
        else:
            target.symlink_to(source, target_is_directory=True)
            cleanup.callback(target.unlink)
    for source in [program, server / "steam_appid.txt", *server.glob("*.dll"), *server.glob("*.so")]:
        if source.is_file():
            copy = Path(shutil.copy2(source, folder / source.name))
            cleanup.callback(copy.unlink)


def stop(process):
    if process.poll() is None:
        process.terminate()
        try:
            process.wait(timeout=10)
        except subprocess.TimeoutExpired:
            process.kill()
            process.wait()


def run(arguments):
    server = Path(arguments.server).resolve()
    names = ["arma3server_x64.exe", "arma3server_x64", "arma3server.exe", "arma3server"]
    program = next((server / name for name in names if (server / name).is_file()), None)
    if not program:
        sys.exit(f"No Arma 3 server in {server}")
    mods = [(server / path.strip()).resolve() for path in arguments.mods.split(";") if path.strip()]
    for mod in mods:
        if not mod.is_dir():
            sys.exit(f"Missing mod directory: {mod}")
    if not (REPOSITORY / "Code/Revive/functions").is_dir():
        sys.exit("The pinned Revive submodule is required for a packed gate")
    run_id = secrets.token_hex(12)
    profiles = REPOSITORY.parent / "test-profiles"
    profiles.mkdir(exist_ok=True)
    if profiles.resolve() != profiles:
        sys.exit(f"Refusing redirected test profile directory: {profiles}")
    with tempfile.TemporaryDirectory(dir=profiles) as temp:
        manifest = json.loads((TESTS / "manifest.json").read_text())
        pbo = build_probe(arguments.version, run_id, Path(temp), arguments.presence, arguments.interactions)
        blob = pbo.read_bytes()
    digest = hashlib.sha1(blob).hexdigest()
    folder = profiles / f"{datetime.now(timezone.utc):%Y%m%dT%H%M%SZ}-eot-{arguments.mode}-{digest[:12]}"
    folder.mkdir()
    (folder / "manifest.json").write_text(json.dumps(manifest, indent=1))
    missions = folder / "mpmissions"
    missions.mkdir()
    installed = missions / pbo.name
    installed.write_bytes(blob)
    if installed.read_bytes() != blob:
        raise RuntimeError("Probe PBO changed during copy")
    password = secrets.token_hex(16)
    config = folder / "server.cfg"
    config.write_text(SERVER_CONFIG.format(password=password, template=pbo.stem), encoding="ascii")
    common = [str(folder / program.name), "-port=2602", "-noSound", "-noSplash", "-world=empty",
              "-loopback=1", "-noLauncher", "-skipIntro", "-ip=127.0.0.1", "-noPause"]
    if mods:
        common.append("-mod=" + ";".join(map(str, mods)))
    status = subprocess.run(["git", "status", "--porcelain"], cwd=REPOSITORY, capture_output=True, text=True)
    commit = build.current_commit()
    print(f"Probe profiles: {folder}", flush=True)
    with ExitStack() as cleanup:
        mirror_game(server, folder, program, cleanup)

        def launch(role, args):
            home = folder / role
            home.mkdir()
            cores = min(4 if role == "server" else 2, max(1, (os.cpu_count() or 2) // 2))
            command = [*common, f"-profiles={home}", f"-name=EOT_{role}", f"-cpuCount={cores}", *args]
            process = subprocess.Popen(command, cwd=folder, stdin=subprocess.DEVNULL, stdout=subprocess.DEVNULL,
                                       stderr=subprocess.DEVNULL, creationflags=getattr(subprocess, "CREATE_NO_WINDOW", 0))
            cleanup.callback(stop, process)
            return process

        dedicated = launch("server", ["-config=server.cfg", "-autoInit", "-limitFPS=60"])
        time.sleep(2)
        client = launch("hc", ["-client", "-connect=127.0.0.1", f"-password={password}"])
        deadline = time.monotonic() + TIME_LIMIT
        reason = "timeout"
        while time.monotonic() < deadline:
            if dedicated.poll() is not None or client.poll() is not None:
                reason = "premature process exit"
                break
            log = read_role(folder / "server")
            if "EOT_DONE|" in log:
                reason = "complete"
                break
            time.sleep(2)
    log = read_role(folder / "server")
    peer = read_role(folder / "hc")
    report = judge(log, arguments.mode, digest, peer=peer, version=arguments.version, run_id=run_id,
                   presence=arguments.presence, interactions=arguments.interactions, manifest=manifest)
    report.update(commit=commit, has_local_changes=bool(status.stdout) if status.returncode == 0 else None,
                  profile=str(folder), stop=reason)
    if reason != "complete":
        report["failed"].append(reason)
        report["passed"] = False
        report["rung"] = "OFFLINE"
    (folder / "report.json").write_text(json.dumps(report, indent=1), encoding="utf-8")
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
    scope = parser.add_mutually_exclusive_group()
    scope.add_argument("--presence", action="store_true", help="Run only boot, HC, world and pursuit probes. Never grants full sign-off.")
    scope.add_argument("--interactions", action="store_true", help="Run boot, custody interactions, shop and HC checks without the long world scenarios.")
    parser.add_argument("--mode", choices=["STANDALONE", "LAMBS_ESCAPE"], default="STANDALONE")
    parser.add_argument("--version", choices=["Vanilla", "RHS d"], default="Vanilla", help="RHS d also needs its mods in --mods")
    parser.add_argument("--mods", default="")
    parser.add_argument("--read-log", type=Path)
    parser.add_argument("--hc-log", type=Path)
    parser.add_argument("--read-input", type=Path)
    arguments = parser.parse_args()
    if arguments.read_input:
        read_input(arguments.read_input.read_text(errors="replace"))
        return
    if arguments.read_log:
        peer = arguments.hc_log.read_text(errors="replace") if arguments.hc_log else ""
        report = judge(arguments.read_log.read_text(errors="replace"), arguments.mode,
                       peer=peer, version=arguments.version, presence=arguments.presence, interactions=arguments.interactions)
    elif arguments.server:
        report = run(arguments)
    else:
        parser.error("--server or --read-log is needed")
    print(json.dumps(report, indent=1))
    sys.exit(not report["passed"])


if __name__ == "__main__":
    main()
