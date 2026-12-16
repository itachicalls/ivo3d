"""Drive the exported game with external QA scripts; never put tests in the PCK."""
import argparse
from concurrent.futures import ThreadPoolExecutor
from pathlib import Path
import subprocess
from tempfile import TemporaryDirectory

ROOT = Path(__file__).resolve().parents[1]
SUITES = {
    "campaign": ("campaign", "CAMPAIGN PASS: Begin -> Spoken credits"),
    "shared": ("mercy", "MERCY PASS: Begin -> Shared credits"),
    "tended": ("mercy", "MERCY PASS: Begin -> Tended credits"),
    "crossing": ("crossing", "CROSSING PASS:"),
    "grove": ("grove", "GROVE PASS:"),
    "flood": ("flood", "FLOOD PASS:"),
    "ascent": ("ascent", "ASCENT PASS:"),
    "story": ("story", "STORY PASS:"),
    "menu": ("menu", "MENU PASS:"),
    "combat": ("combat", "COMBAT_OK"),
    "hold": ("hold", "HOLD_OK"),
    "rigs": ("rigs", "RIGS_OK"),
    "ways": ("ways", "WAYS_OK"),
    "spillways": ("spillways", "SPILLWAYS_OK"),
    "prologue": ("prologue", "PROLOGUE_OK"),
    "finds": ("finds", "FINDS_OK"),
    "summit": ("summit", "SUMMIT_OK"),
}


def run(game, drivers, case, editor):
    suite, marker = SUITES[case]
    proc = subprocess.run(
        [editor, "--headless", "--main-pack", str(game), "--fixed-fps", "60",
         "--quit-after", "65000", "--script", (drivers / (suite + ".gd")).as_posix(),
         "--", "--qa", "--" + case],
        cwd=game.parent, stdout=subprocess.PIPE, stderr=subprocess.STDOUT,
        encoding="utf-8", errors="replace", timeout=300,
    )
    lines = proc.stdout.splitlines()
    passes = [line for line in lines if marker in line]
    if proc.returncode or not passes or any(s in proc.stdout for s in ("ERROR:", "WARNING:", "FAIL:")):
        print(case, proc.stdout, flush=True)
        return False
    print("PCK", passes[-1], flush=True)
    return True


if __name__ == "__main__":
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--godot", default="Godot_v4.7-stable_win64_console.exe")
    parser.add_argument("--pack", type=Path, default=ROOT / "build/Ivo-3D-Spillways/IVO.pck")
    args = parser.parse_args()
    pack = args.pack.resolve(strict=True)
    with TemporaryDirectory(prefix="ivo-drivers-") as folder:
        drivers = Path(folder)
        for suite in {name for name, _ in SUITES.values()} | {"breath_driver", "way_driver"}:
            filename = suite + ".gd"
            script = (ROOT / "game/qa" / filename).read_text(encoding="utf-8")
            # Only QA-to-QA imports move. All production paths, including the
            # main scene, MUST resolve from the standalone pack.
            script = script.replace('"res://qa/', '"' + drivers.as_posix() + '/')
            (drivers / filename).write_text(script, encoding="utf-8")
        with ThreadPoolExecutor(max_workers=4) as pool:
            results = list(pool.map(lambda case: run(pack, drivers, case, args.godot), SUITES))
        if not all(results):
            raise SystemExit(1)
        print("PACK_ROUTES_OK", len(results))
