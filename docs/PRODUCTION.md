# IVO 3D · production bible

## Direction

Make a country built out of a bedtime story, not a dungeon beneath a forest. A sightline should first read as a still painting, then be contradicted by walking into it. Reuse the original distant paintings, pin their horizon below the playable skyline and build **through** them with dimensional landmarks, shadows, undergrowth and occluding wings. Keep the brightest warm in the playable plane. The lantern answers first, the camera second. No compass, task list, morality screen or replacement narrator.

The keeper is slight, about 1.65 m, with wrapped feet and a triangular torn violet-to-absinthe hem, seams, weight in the hanging glass, a swept hood, a porcelain oval and one warm fissure. At gameplay size the triangle and circular glass must read from behind. From the front the crack, not the eyes, should draw attention. Maren is tall, rectangular, pinned with moths; Cinder short, soot and ember without cloak. Use separate silhouettes for each fear. Let the light precede Cinder's appearance. Keep breathing before dialogue, release control only on stable ground.

* Glass Orchard: indigo `1E2A4A`, plum `4A2744`, night `140C22`, silver grasses `C9D4C4`, glass `8FE7E0`, porcelain `F3E6D8`, voice `F0C27A`. Frame the traverse with grafted trunks. Chalk lines turn into weight; the far chapel is a fruit, not a castle.
* Aviary: low teal haze, candle pools, broken vertical reflections and gold cages hanging open from inside. Ink: low blue shelves framing one line of hot copper. Ribs: the ivory vaults turn inward, veins align with the filing route. Salt: bone and dried rose, one rehearsal isolated by amber footlights. Nursery: the eye-level of furniture is wrong, graphite within milk. Canopy: almost no architecture, thin gold and blue, wide sky at the end of a narrow climb.

## Technical decision

This machine has UE 5.7, Unity 6000.3.2f1, Godot 4.7 stable with Windows export templates, Blender 5.0.1, Python 3.14/Pillow and an RTX 5070. Unreal offers strong GI and cinematic tools but a new gameplay, editor automation and packaging stack. Unity offers mature rigging and broad platform coverage but requires a C# and asset pipeline rebuild without a matching source/test advantage. **Godot 4.7 Forward+ for Windows x64** keeps the existing story tooling, script language, local headless tests and offline exporter, with spatial shaders, shadows and fog. No need to inherit the 2D renderer or autoload graph. Blender is the DCC, not the runtime. No paid service or engine install. Do not imply Web/phone parity.

## Production contracts

Repository `IVO-3D/` contains `game/` (Godot project only), `tools/` (reproducible art and QA), `docs/`, ignored `build/` and `review/`. Metres, Y up, -Z forward, feet at origin; Blender Z up, glTF Y-up export with unit transforms. Lower snake case paths, stable names for rig bindings, local materials per moving effect, glTF binary runtime assets. Keep original paintings/audio/fonts as local copies, not links. Review silhouette, normals, UV scale, origin, moving seams and shadows after import. Never install a global Blender addon as a build requirement.

* A run owns progression, room and checkpoint. Store only stable keys, not NodePaths or transforms over void. Isolate profiles and settings. Room changes replace a bounded environment and encounter set. Stage authoring owns physical footing and interactive props; decorative scenery never silently adds a walkable floor.
* CharacterBody3D movement at 60 Hz; physics bit 1 world, 2 player. Camera-relative inputs, queued jump, variable ascent, ground snap, acceleration and collision-aware orbit. Keep momentum and presentation separate. Contextual listening is distinct from sustained light. Reject targets across walls. Lock input and clear queued actions on scene transitions. Assist cues use words and value changes, not color alone.
* Aim for 60 fps at 1080p on the local desktop, separately profile slower machines. Instance repeated meshes, cap shadow distance, avoid unbounded lights, profile both steady navigation and room swaps. Original paintings belong in story leaves, horizon and material detail. Retain Cormorant, recognizable glass takes, layered regional air/music, localized effects, and near silence around the missing word.

## Order and gates

1. Establish source inventory, route discrepancies, restore procedure and engine decision. See `RECONSTRUCTION.md`.
2. Build one continuous test: three seeds out, mirrors at different heights, ask the seed, watch the child stand, cross without paying again. Falling revises safely. Inspect behind the keeper and close up from the front. This is a reference test, not the final scope.
3. Extend through the opening, hub and first flower, Aviary's two outcomes, then Ink, Ribs, Salt, Nursery and Canopy in order. Keep the hub responsive, reversible travel, page record, revisits and all three finales. Track deviations from the source by name.
4. Art review at normal camera distance, low angle, under obstruction, in motion and on approach from both directions. Reject foot slide, camera clipping, ungrounded props, dark-on-dark hazards, repeated set dressing that masks gates, missing shadows, flat fallback forms and text cutoffs. Match sound locally and on speakers. Screenshots alone are not motion or audio approval.
5. Validate checkpoint reloads, failed crossings, skipped and ordinary scenes, both choir paths, denied gates and endings. Separate direct state tests from input playback. Require unaided full playthroughs, fresh-player comprehension, independent clean-machine boot, rights review and measured frame pacing before release. Keep local developer builds clearly marked until then.
