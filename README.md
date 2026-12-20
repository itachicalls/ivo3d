# Ivo and the Glass Orchard · 3D

Standalone third-person Windows playtest. This directory is a separate Git repository. The project, assets and saves do not depend on the 2D project.

## Play

Run `build\Ivo-3D-Spillways\IVO.exe` or extract `build\Ivo-3D-Spillways.zip` before launching. Keep all files together. See `PLAY.txt` for controls. Begin at the Conservatory, listen to Maren, follow the moths and use E at the east arch. Return to the hearth after each country; the mural and the Loom-Moth change with the story.

The public site is the same game in a browser. Vercel builds the Web preset into `web/` on each deploy; that folder is not committed. The page needs the cross-origin isolation headers in `vercel.json`. Browser play uses the compatibility renderer, so lighting is simpler than the Windows build, and a desktop browser is the intended client. The pack is about 250 MB.

Spillways adds a crossing in each of the seven countries. The new sequences start beyond the old landings in Descent, Cage Loft, Ink, Ribs, Salt, Nursery and Canopy. Try both sides of the Sapworks, stand over the Tidemill rosette and watch the iron bells before crossing. The flower's walking path continues to the eye. Old return doors and the three endings still work. Still pages skips the long fall and holds the exploration camera during seal and encounter close-ups.

Rainkeeper adds a left-hand grip to all vines and golden rings. Space catches, a second Space queues release. Still pages disables the tracking arc and hit kick. Listen at the far end of the Descent bell rail with the scale. Watch for the Quillback at the Ink desk: leap the line, move aside or interrupt with light.

The Other Sleeve adds a field journal to the pause book. Look for a brass flower on the right as you enter the Descent. Turn objects over, and revisit their earlier rooms for traces. Progress is optional. For a quick evade press Q + Shift; catch an attack on a freshly raised cloak for a stronger immediate counter.

Cutscenes play in real time. E advances, Tab skips and Esc pauses. Conversations wait for input. All 3D editions share one save. Exit the earlier build before using Continue. Back up that save before choosing Begin again or returning to an older edition. The previews in `review/` are local recordings, not runtime assets.

Windows saves: `%APPDATA%\IVO-3D\orchard-v1.json` plus previous `.bak` and `options.cfg`. Continue resumes at a fruit or a room entrance. New fruit indices are appended; older executables cannot locate those new checkpoints. Begin again keeps ending history, not the previous route. No 2D save conversion. Use `-- --qa` when running tests; each test gets process-local scratch saves.

## Source and build

Open `game/project.godot` in Godot 4.7 stable (Forward+). The repository includes all required GLBs and original art and recordings. Build products, review images and the import cache are local, not committed.

```powershell
Godot_v4.7-stable_win64_console.exe --headless --path game --import
Godot_v4.7-stable_win64_console.exe --path game
.\tools\package.ps1
python -m zipfile -c build/Ivo-3D-Spillways.zip build/Ivo-3D-Spillways
python -m zipfile -t build/Ivo-3D-Spillways.zip
```

Windows export requires 4.7 stable Windows x86_64 release templates. Close any running build before replacing or archiving it. The included preset exports all runtime resources (including chapters loaded by name) and excludes `qa/*` and the old story panels. The Windows EXE is unsigned. Build on a local machine; no hosted service is required. `licenses/` and `game/assets/audio/credits.json` travel with the build.

For art changes, use desktop Python with NumPy and Pillow. `python -B tools/cast_build.py --proof` generates cast GLBs, shader brush and a review image. Run Blender 5 with `--background --factory-startup --python-exit-code 1 --python tools/keeper.py -- --proof` for the keeper. Use the checked-in GLBs for routine development; reimport after regeneration. `game/atelier/` builds dimensional objects, terrain and memory surfaces. `game/scenery/` composes the atmosphere, plant geometry, wings and horizon. `game/run/` owns room lifecycle, attention, speech and profiles, separate from `player/`, `combat/`, `cast/`, `book/` and `chapters/`.

## Reproduce checks

Run from the repository root in PowerShell. Expect explicit PASS markers, not just an exit code from a frame cap. The exported pack runner requires all 17 suite markers and rejects engine warnings and errors. It copies only QA drivers to a temporary folder; production code must resolve from the PCK.

```powershell
$godot = 'Godot_v4.7-stable_win64_console.exe'
foreach ($case in 'campaign','shared','tended','story','menu','crossing','grove','flood','ascent','combat','finds','summit','hold','ways','spillways','prologue') {
    $suite = if ($case -in 'shared','tended') { 'mercy' } else { $case }
    & $godot --headless --path game --fixed-fps 60 --quit-after 65000 --script "res://qa/$suite.gd" -- --qa "--$case"
    if ($LASTEXITCODE -ne 0) { throw "$case failed" }
}
& $godot --path game --fixed-fps 60 --disable-vsync --resolution 1280x720 --quit-after 1850 -- --qa --tour
& $godot --headless --path game --script res://qa/rigs.gd -- --qa
& $godot --path game --fixed-fps 60 --quit-after 1500 --script res://qa/combat.gd -- --qa
& $godot --path game --fixed-fps 30 --disable-vsync --quit-after 10000 --script res://qa/cinema.gd -- --qa --cinema
& $godot --path game --fixed-fps 30 --write-movie "$PWD/review/Opening.avi" --script res://qa/prologue.gd -- --qa
foreach ($test in 'atelier_check','landscape_check','scenery_smoke') {
    & $godot --headless --path game --quit-after 270 --script "$PWD/tools/$test.gd" -- --qa
}
& $godot --path game --fixed-fps 60 --disable-vsync --quit-after 3000 --script res://qa/hold.gd -- --qa
& $godot --path game --fixed-fps 60 --disable-vsync --quit-after 22000 --script res://qa/ways.gd -- --qa --ways
& $godot --path game --fixed-fps 60 --disable-vsync --quit-after 6700 --script res://qa/spillways.gd -- --qa --spillways
& $godot --headless --main-pack "$PWD/build/Ivo-3D-Spillways/IVO.pck" --fixed-fps 60 --quit-after 1800 --script "$PWD/tools/pack_check.gd" -- --qa
python -B tools/pack_routes.py
```

The two rendered route checks write stills under `review/spillways/`. To record, set `--write-movie "$PWD/review/spillways/Cuts.avi"` before `--script` and append `--cues` after `--qa`. The resulting `FRAME` lines match named stills to the engine recording. Keep `--fixed-fps 60` for these input drivers. `ways` also accepts individual room names such as `--loft --salt` after `--qa`.

## Production records

* `docs/RECONSTRUCTION.md` — original archaeology, preservation, adaptations and gaps. Includes spoilers.
* `docs/inventory.csv` — original file inventory, dimensions and hashes.
* `docs/PRODUCTION.md` — art, engineering, roadmap and acceptance criteria.
* `docs/EXPANSION.md` — region audit, item and boss design, costs and compatibility risks. Spoilers.
* `docs/ROOM_API.md` — contracts between chapter authors and the runtime.
* `docs/CINEMA.md` — shot list, playback and performance API.
* `docs/LOG.md` — current evidence, deviations and next work.
