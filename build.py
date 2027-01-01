#!/usr/bin/env python3
"""Build Escape Duo missions into .pbo files on any OS (upstream's compile.py needs cpbo.exe).

  ./build.py                 build every mission in Configs/Duo.json
  ./build.py --only vanilla  build the ones whose name contains "vanilla"
  ./build.py --install       also copy the .pbo files into Arma 3's MPMissions folder
  ./build.py --dir           leave unpacked mission folders in Build/ as well
  ./build.py --test          add the automatic test scenario from Tests/ (never ship this)
"""
import argparse, hashlib, json, os, shutil, struct, subprocess, sys, time
from pathlib import Path

ROOT = Path(__file__).resolve().parent
GAME_DIRS = [
    Path.home() / "Library/Application Support/Steam/steamapps/common/Arma 3",
    Path("C:/Program Files (x86)/Steam/steamapps/common/Arma 3"),
]


def load_configs():
    base = json.loads((ROOT / "Configs/config.json").read_text())
    mods, islands = list(base["Mods"]), list(base["Islands"])
    for sub in base["Subconfigs"]:
        cfg = json.loads((ROOT / sub).read_text())
        mods += cfg["Mods"]
        islands += cfg["Islands"]
    duo = json.loads((ROOT / "Configs/Duo.json").read_text())
    return base, {m["name"]: m for m in mods}, {i["name"]: i for i in islands}, duo


def git_commit():
    try:
        return subprocess.run(["git", "rev-parse", "--short", "HEAD"], cwd=ROOT, check=True,
                              capture_output=True, text=True).stdout.strip()
    except (OSError, subprocess.CalledProcessError):
        return "unknown"


def assemble(mission, base, mods, islands, duo, out):
    mod, island = mods[mission["mod"]], islands[mission["island"]]
    target = out / f"{mission['name']}.{island['class']}"
    if target.exists():
        shutil.rmtree(target)
    skip = shutil.ignore_patterns(".git", ".gitignore", ".DS_Store", "*.md")
    shutil.copytree(ROOT / base["Code"], target, ignore=skip)
    shutil.copytree(ROOT / island["path"], target / "Island", ignore=skip)
    shutil.copytree(ROOT / mod["path"], target / "Units", ignore=skip)
    shutil.copy(ROOT / "Missions" / mission["sqm"] / "mission.sqm", target / "mission.sqm")
    values = {**base["replace"], **mod["replace"], **island["replace"], **duo["replace"],
              **mission.get("replace", {})}
    values["REQUIRE"] = "".join(f'"{r}",' for r in mod["require"] + mission.get("require", []))
    values["RELEASE"] = "Mission"
    values["COMMIT"] = git_commit()
    for path in target.rglob("*"):
        if path.name in base["ParsedFiles"]:
            text = path.read_text(encoding="utf-8", errors="surrogateescape")
            for key, value in values.items():
                text = text.replace("{* " + key + " *}", value)
            path.write_text(text, encoding="utf-8", errors="surrogateescape")
            if "{* " in text:
                sys.exit(f"Unfilled placeholder in {path.relative_to(out)}")
    return target


def pack(folder, pbo):
    files = sorted((p for p in folder.rglob("*") if p.is_file()), key=lambda p: str(p).lower())
    stamp = int(time.time())
    blob = bytearray(b"\0" + struct.pack("<5I", 0x56657273, 0, 0, 0, 0) + b"\0")
    for path in files:
        name = str(path.relative_to(folder)).replace(os.sep, "\\").encode()
        blob += name + b"\0" + struct.pack("<5I", 0, 0, 0, stamp, path.stat().st_size)
    blob += b"\0" + struct.pack("<5I", 0, 0, 0, 0, 0)
    for path in files:
        blob += path.read_bytes()
    pbo.write_bytes(bytes(blob) + b"\0" + hashlib.sha1(blob).digest())


def main():
    ap = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    ap.add_argument("--only", default="")
    ap.add_argument("--install", action="store_true")
    ap.add_argument("--dir", action="store_true")
    ap.add_argument("--test", nargs="?", const="all", choices=["all", "fight", "host"])
    args = ap.parse_args()
    base, mods, islands, duo = load_configs()
    out = ROOT / "Build"
    out.mkdir(exist_ok=True)
    chosen = [m for m in duo["Missions"] if args.only.lower() in m["name"].lower()]
    if not chosen:
        sys.exit("No mission matches " + args.only)
    for mission in chosen:
        folder = assemble(mission, base, mods, islands, duo, out)
        if args.test:
            shutil.copytree(ROOT / "Tests", folder / "Tests")
            with open(folder / "init.sqf", "a") as f:
                f.write(f'\nDUO_T_phase = "{args.test}";\ncall compile preprocessFileLineNumbers "Tests\\duo_test.sqf";\n')
            if args.test == "host":      # go straight from the host's lobby into the game
                with open(folder / "description.ext", "a") as f:
                    f.write("\nskipLobby = 1;\n")
        pbo = out / (folder.name + ".pbo")
        pack(folder, pbo)
        print(f"{pbo.name}  {pbo.stat().st_size / 1e6:.1f} MB")
        if not args.dir:
            shutil.rmtree(folder)
        if args.install:
            game = next((g for g in GAME_DIRS if g.is_dir()), None) or sys.exit("Arma 3 folder not found")
            shutil.copy(pbo, game / "MPMissions" / pbo.name)
            print("  installed to", game / "MPMissions")


if __name__ == "__main__":
    main()
