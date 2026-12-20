# Production record · Windows cinematic edition

## Spillways · longer crossings and encounter performances

2026-12-16 · Separate Windows x64 playtest `build/Ivo-3D-Spillways/`, based on Rainkeeper `1d68766`. The seven countries, 15 room IDs, story gates, ending predicates and v1 profile remain. The old package is untouched. The read-only archive check matched all 970 original 2D files.

### Implemented

* The six outward arches and the eye move a combined 422 m farther along the travel axis. This is layout distance, not a playtime estimate. The Sapworks offers a high series of jumps or a low route past nests, a lamp-driven span and a moving rake. The Tidemill has a weight-driven ferry, breakers and a moving transfer. The Counterprint turns Sentence across the path, then asks the player to read the hanging drops. The Listening Stacks reward Quiet or a timed crossing between bells. The Last Footlight asks for a pair of returns at each mark. The Night Mobile carries a keeper who has lent her leap. The High Exhale reverses the wind over drifting roots; the walking path still reaches the eye.
* New fruit append after existing anchors. The boss retry remains Canopy index 5. Mechanisms persist as `sap_sluice`, `counterprint`, `footlight_0`, `footlight_1` and `night_mobile`. A wrong press resets the local sequence. A returned call persists individually. Old arrival points and the near routes home remain available. Close other 3D versions before playing; do not rely on older executables to resolve new checkpoint indices.
* The Registrar unbinds into pages and a closing ledger. The Chorister lifts off and sheds feathers. The Rehearsal leaves a whole or split mask. The Draft offers a hand or disperses. The Prompter is lifted by the fly lines. Movement can relinquish the camera; loading restores the aftermath, not the performance or a second reward. Falls now follow the reaching portrait into water or loose pages. Fatal hits and Still pages keep the quick retry.
* New carved furniture and props, wider scenery bays, supported landing silhouettes, sleeker memory strands, breathing lamps, candle runs, bell rain, ice drips, ink, root-wheel sluices and the unfolding Pear. The opening follows sap from a cracked fruit into a petalled catchment. Lamp heat lowers the cabinet seal into a puddle with embedded gilding; striking leaves chips. A detached bead keeps falling when heat is withdrawn.

### Tested

* `PACK_ROUTES_OK 17` with the released PCK, external drivers and disposable saves. Three fresh input campaigns reached credits with zero revisions: Spoken 37,812 ticks, Shared 38,667, Tended 31,176. These drivers know the routes and advance speech quickly. The first two used the walking path. Assisted story checks: 1,020 assertions, 107 reads, both Choir outcomes and three endings. Also passed 150 discovery checks, 31 combat checks, 223 moving joints, 484 loaded grip frames, menus, legacy saves, summit death, retry, Continue and victory.
* `WAYS_OK` starts at the new landings, then steers by input. Coverage includes the low fork, ferry pause, intentional fall and recall, incorrect press, unguarded bell contact, the double-bell backswing, a missed call, Continue with one answer, mid-crossing saves, single-jump mobile and unassisted High Exhale. `SPILLWAYS_OK` stages interactions and samples real game time: 81 headless checks; 135 with 27 captures on Vulkan. Inspected the fall HUD, Registrar framing, occluding grass, amber surface seam, seal deformation and puddle topology, then retested after corrections.
* `CINEMA_OK`: 28 moving beats across six passages, accessible replay and title return. `TOUR_OK 15`: staged approaches on an RTX 5070 at 1280×720, 111–482 draws and 409,700–1,085,534 primitives per gameplay sample. Ink had the highest draw count. These fixed-step captures are not frame-rate measurements. Landscape: 6–7 surfaces, peak 154,068 triangles under the 170,000 limit. Atelier: 40 carvings, including native grip sockets. Scenery smoke: zero failures.
* `PACK_OK` via Godot 4.7 against the exported PCK, both headless and Vulkan: 15 rooms and 15 film sets. The separate Windows EXE loaded its main scene and title assets under Vulkan and exited with code 0. Verbose startup reported an optional Vulkan layer lookup and RGB8 → RGBA8 texture conversions. Only the external pack checks are counted as gameplay coverage. ZIP integrity verified, SHA-256 `94262C96165A630B4D71C9DAA1BCAEDCE76E7A44D605D36DC7B3FED82E1BDD6F`.
* Local `review/IVO-Spillways.mp4`: 30 seconds of in-engine footage cut from the two rendered drivers, including the ferry, both falls, wax, ledger, mask and flight. These are staged tests with live simulation, not a continuous playthrough or a real-time performance benchmark. Verified 1,800 decoded frames at 1280×720, 60 fps and 48 kHz stereo. The video and test code are separate from the download.
* Browser export `Web` produced `index.html`, a 39 MB wasm and a 250 MB pack. Served locally with the cross-origin isolation headers, it passed the engine splash and reached the title, with Begin, Settings, Controls, Credits and Quit visible. That is a boot check, not a campaign. Vercel builds this preset; the pack is not in Git.

### Open release work

Human difficulty, comfort and audio feedback; uninterrupted no-silk and all-object runs; profiling on lower-end hardware; clean-machine testing, rights review and signing. The local Windows playtest is unsigned and has not been published.

## Rainkeeper · traversal and response

2026-12-16 · Separate Windows package `build/Ivo-3D-Rainkeeper/`, based on `5845a8e`. The earlier build remains available. Same 3D profile schema; no new required flags or changes to the 2D project.

* Rebuilt the left glove with a closed shape fitted to the 23.6 mm bar. During a catch the hand reaches up before the fingers close. The hand sockets drive the hinged brass handle and lamp; the angled tether spans the remaining distance to the branch. The shoulder, knees, cloak and lantern follow travel and unwind into the normal jump pose. The controller keeps its original arc, waiting state, queued release and landing velocities.
* Damage now has an initial directional recoil, catching step and lowered brace, then recovers over 0.76 s. The mask margin points toward the source, and the rim of the costume warms briefly. Feedback is triggered by accepted damage, not by loading a lower saved HP value. Still pages skips the tracking arc, impact kick and rapid flinch, retaining the margin, a gentler brace and a steady costume tint.
* Rainkeeper uses the small moth rig. Listen beyond the Descent bells after finding the scale to hear the three notes; the player must still strike the bells. After tuning, meet her again at the Glade clasp. Bell eyes stay pinned and memory platforms use a silver and amber weave instead of mesh edges. The desk Quillback uses the Ink Blot rig with moving nib fans and a low line attack. It retains `ink_blot_desk` and its existing kept flag. The desk prompt no longer covers the windup meter, and foreground furniture fades when it blocks Ivo.
* QA: `qa/hold.gd` drives both directions on a vine and ring, checks bar centre and axis, closed fingers and right-hand lamp contact on 484 loaded frames, then checks the landing. It also covers an interrupted crossing, a live projectile, immunity, guard, reduced motion, the three demonstration notes, the desk warning and occlusion, jumping a line without immunity and calming the Quillback. Source tests passed; 223 moving joints checked across the keeper and cast entries. The video is a staged gameplay test, not a continuous campaign or a performance benchmark.

* Final export: `PACK_ROUTES_OK 13`, including Begin → Spoken, Shared and Tended with no revisions, 150 discovery checks and the summit retry/Continue test. `PACK_OK` loaded all 15 rooms and 15 film sets. Repeated the hold test with Vulkan on the exported PCK and inspected the grip, regular camera, damage, Rainkeeper and Quillback. ZIP passed integrity testing. Tests used installed Godot with the shipped pack and disposable saves, not a fresh-machine run of the unsigned Windows launcher. Controller comfort, human pacing and release gates below remain open.

## The Other Sleeve · expanded playtest

2026-12-16 · Built separately in `build/Ivo-3D-Other-Sleeve/` from the 1.1 checkpoint `4f51dfb`. See `EXPANSION.md` for the region survey and pre-production proposal. Same seven regions, 15 rooms, original film sets, Tended action and Spoken/Shared predicate. No changes in the 2D tree. All test runs used disposable profiles.

* Implemented: 14 named finds with reverse-side inspections, seven associations, seven return-visit traces, a clasp memory and a complete-collection swing scene. Objects are not consumed. Two associations raise unlit soot recovery from 0.12 to 0.17/s. Four change the glint interval from five to four. Old v1 profiles default to an empty sleeve and a full mask when health is absent. Saved flags include `found_*`, `trace_*`, `mask_health`, mechanism outcomes and `breath_phase`. Begin again clears run discoveries; Continue restores them. Short timing sequences restart on room load.
* Implemented: the bell fork, ferry, linked press, listening archive, Prompter, counterweight and chime limb. The Erratum shares the Ink Moth skeleton but shields itself behind wax, fires a converging triplet and descends to let the player calm or strike it. The Prompter is a mechanism, not an extra mercy credit. Evade and a short counter window extend the existing attack chain.
* Summit: the Held Breath alternates vulnerable bindings under pressure waves, demands three actual returned shots and then tests sustained light under marks, rings and crosswind. The new fruit appends after the old five; death restores the current phase at rest until the player asks again. The original ending callbacks run after the last release. A late sound/lighting pass added a changing score and dimming sky; the summit fruit is hidden during combat to keep it out of frame.
* Verified: `PACK_OK` 15 rooms and 15 sets; `PACK_ROUTES_OK 12`, three automated Begin-to-credits runs with zero deaths, 1,020 story assertions and 107 reads. The new pause row initially invalidated the controller driver's old row count; it now enters and backs out of the journal explicitly. A subsequent focused combat run passed 31 checks including the single-use riposte. Rig checks sampled 209 moving joints. No new engine executable code: both 1.1 and expanded EXEs have SHA-256 `C42EB5D17F683EB8BCD52C19A9F36EBF811B1788623878D5276A7D9FFC09F95C`.
* `FINDS_OK 150` uses staged starting positions and removes pre-existing wandering enemies. It tests inputs and physics within the new paths, including the first vine gap without Burst, ferry dismount, press stair, Quiet Step, booth entry, single-leap cradle ride and chime crossing. It is not a continuous all-items run. `SUMMIT_OK` includes a v1 fixture, pause, real lethal volley, retry, Continue and victory. Both also passed against the pack on Vulkan (RTX 5070). Real-time title startup and shutdown passed via the installed Godot runtime. A forced frame-cap exit with dummy audio reported two Ogg streams still retiring; the full drivers drain the mixer before exit.
* Delivery: verified ZIP SHA-256 `D0A8E4BCA58C7C1F92D65D9EF25EC503EB82321A384071059092CA36EDCB088C`. Unsigned. Direct launch of this copy of the EXE was not authorized by the environment. Remaining: manual Windows launch and controller/listening pass, unaided all-objects pacing, lower-end GPU profiling and balance feedback. No claim of retail certification.

## Cinematic 1.1 · combat feedback

2026-12-16 · Separate export `build/Ivo-3D-Cinematic-1.1/`. Prior build and source revision `fa6da22` preserved. No save migration; exit the running version before continuing in the new one.

* Calmed allies carry an articulated lamp-moth in a gilded oval. The wings open, settle and respond when the ally engages. Reduced motion holds the emblem steady. The first close-up was too large for a Wickling; the final silhouette scales down on smaller allies.
* Damage is directional. The keeper braces with delayed lantern and cloak movement. Creature poses layer impacts over existing actions; a final blow retires the gameplay target immediately, then the remaining porcelain dissolves. Salt and Nursery duets keep their own endings. No extra control locks or camera shake.
* Gold, garnet and mint distinguish thrown, incoming and returned glass. Flight histories trace actual movement. Ground attacks use curved briars; the Pear's falling glass resets its trail per drop. Choir gusts use a separate wind stroke. Shared geometry replaces the per-fragment burst nodes.
* Tested on the Windows pack: `PACK_ROUTES_OK 10`, including all three Begin-to-credits routes with zero deaths, 1,018 story checks, 107 save reads and `COMBAT_OK 27`. The latter also passed on Vulkan with rendered close-ups. `PACK_OK` loaded 15 rooms and 15 sets. Standalone startup and shutdown passed. The separate `review/IVO-Combat-1.1.mp4` is a staged slow-motion detail reel, not a campaign recording.

## Cinematic 1.0

2026-12-16 · Local, unsigned Windows x64 build. Prior 3D checkpoint `4c9014c`, original `61f481e`, original archive and previous Windows package kept separate. Verified 970 original files against the independent archive. Both Windows editions read the same 3D profile; QA uses process-specific files.

## Implemented — cinematic pass

* Real-time performances, 15 sets and 28 beats across the orchard prologue, true verse, chapel and three endings. Each uses 3D actors or animated geometry, timed light, lenses and sound, not the panel images. The run owns pause, manual advance, skip, auto playback and return. Ordinary dialogue retains manual pacing and adds gestures. The old panel directory and all QA scripts are excluded from export.
* Blender keeper, articulated grip, fingers, gait, mask, fabric and lantern. Maren’s close-up hands went through a second pass: one continuous skin surface per hand, with nail detail. New cast geometry, shoulder/elbow/wrist pivots and creature locomotion, attack anticipation, follow-through, recovery and calm. Jointed procedural animation, not motion capture.
* Finer terrain silhouettes, wood, soil and stone maps, revised props, moving foliage, local shafts, water reflections and 4× MSAA plus SMAA at high quality. Corrected overhanging branches and the Tombs bell rim after eight scenery clearance failures. Tour teardown now releases active audio streams before the mixer exits.

## Tested — cinematic pass

* `PACK_ROUTES_OK 9`: ran the nine drivers in README against exported `IVO.pck` with the matching Godot console, with tests external to the build. Three input-only completions matched the original tick counts below, zero deaths. Both Choir outcomes, 1,018 story assertions and 107 save reads passed. Pause, controller skip, keyboard advance, return to Maren and Continue passed. The standalone Windows executable separately started on Vulkan and exited cleanly.
* `CINEMA_OK` on both project and packed assets: automatic playback of all six passages with control restoration, sampled image differences excluding captions, long reading time, fixed lens, lower quality and return to title. Staged lines, not a second narrative route test. `PACK_OK`: 15 rooms and 15 sets. `TOUR_OK`: all 15 rooms, no shutdown leaks. Reviewed close-ups and captured the actual opening to a separate 22.4 s, 720p30 stereo preview. The capture reported 8.37 ms mean GPU render time on this RTX 5070; not a gameplay frame-rate guarantee. Gameplay tour snapshots ranged from 94 to 436 draws.
* `RIGS_OK`: keeper, 12 enemies, 13 supporting performers, 206 moving joints. 28 cast GLBs decoded and checked (740,030 vertices). Scenery smoke: zero failures. Terrain check: 15 regions. Atelier: 15 palettes and 32 carvings.

## Limits

The result is stylized cinematic fantasy, not photographic realism. Some scenery is still modular, with reliefs and painted horizons. No second-machine or physical-controller certification, independent human playthrough, rights clearance or signing. The open release gates at the end of this log still apply.

# Previous build · Windows campaign playtest 01

2026-12-15 · Godot 4.7 stable, Forward+, Windows x64, RTX 5070. Local build, not a commercial release candidate. Commands in `README.md`.

## Completed — preservation and reconstruction design

Original revision `61f481e` is unchanged. Full Git bundle verified. `python tools/archive.py "../mobile game" "../IVO-archive-61f481e" --verify` matched all 970 files (945 tracked and 25 existing untracked UIDs) against the inventory and separate ZIP after development. Ignored caches and builds are outside that set. Local backups share a disk with both projects.

## Implemented — game

* Conservatory prologue and evolving returns; Descent, Glade, Tombs, Bridge and Pear; Weir, Nave, Loft and Choir; Ink, Ribs, Salt, Nursery and Canopy. Original story beats, optional objects, pressed pages, six verbs, two Choir outcomes and three Canopy resolutions. Persistent companion, gallery and return crossing.
* Blender-built articulated keeper, two-link leg solve, moving cloak and lantern. 3D cast, fear behaviors, calming/striking, guard, shard, rebound, wind, vines and rings. Camera-relative movement, orbit, zoom, swept camera arm and dialogue focus. Fruit checkpoints, revision, health, soot, cloak progression, menu, settings, journal, ending history and dedicated save/backup files.
* Scenic meshes, painted horizons, fog, shadows, stylized water and silverpoint-to-solid materials. Some story props are reliefs. Original recordings have regional crossfades, localized cues, surface footsteps, hush and mix controls.
* Adaptations: the Canopy offers a woven walking path and deliberate confirmation at the low turn. Hear all panes before darkening one. The Pear entrance requires Cinder for return so a dark bridge cannot strand a player. Checkpoints refill health and soot. Encounters, timings and layouts have changed. The keeper uses a joint hierarchy with procedural IK, not a skin-weighted cinematic rig. No claim of identical line or mechanic parity.

## Tested — input runs versus staged coverage

* Three fresh headless campaigns at 60 Hz, each from Begin into both credit pages, all 15 rooms, no injected progression, teleporting, manual refills or disabling enemies. Spoken: 25,971 ticks, 24 door crossings, three calms, one syllable. Shared: 26,826 ticks, true verse, four calms, two syllables. Tended: 23,151 ticks, four calms, two syllables, deliberate turn and 138 ticks of light. Zero revisions. Both summit runs used the in-game woven path. Scripts read world state and advance dialogue quickly; these are not human completion times.
* `story`: two assisted 15-room circuits, 1,018 checks, 107 save reads, pages and branches; uses placement, direct callbacks, accelerated dialogue and boss damage. `menu`: keyboard and simulated controller, credits, settings, pause, prologue and Continue. `grove`: entire Orchard outbound and home. `crossing`: intentional fall and recovery, pause, mirrors, birth and return. `flood`: partial light failure, reflections, both bell launches. `ascent`: isolated late crossings with room starts, Moth Burst and ordinary enemies dismissed.
* Rendered every room at 1280×720. Fixed Credits adjusting music volume, washed-out paving, obstructing arches, checkpoint/glint overlap and white bloom artifacts. Disabled global glow; retained local sources. A sampled pass reported 72–177 draws and ~0.35–1.39 million rendered primitives per gameplay frame. Scripted shots are not frame pacing measurements.
* Windows EXE launched with Vulkan. A separate pack test loaded 15 rooms from `IVO.pck` without the QA scripts. The first checker quit before mixer cleanup; it exited cleanly after allowing the final audio callbacks to finish. ZIP integrity and contents verified. Full input campaigns ran against the project, not the Windows executable.

## In progress — refinement

Repeated arches, tile edges and long straight approaches still read as modular stages. Vary distant architecture, ground the high ledges more organically, inspect reliefs from behind and check feet and camera on fast reversals. A late burst bypasses the short Weir gap but not the longer one. Continue after a saved ending allows revisiting the eye; confirm that policy before locking saves.

## Planned — release gates

1. Full wind-and-jump summit without silk, all optional detours, interrupted encounters and physical controller. Fresh human runs for pacing, difficulty, camera comfort and comprehension.
2. Headphone and speaker listening at normal speed. Profile frame times, swap stalls and memory through repeated visits on representative hardware. Check a second clean Windows machine.
3. Verify original artwork and recording rights, third-party notices, packaging and signing before any public release. No publication, mobile certification or storefront submission.
