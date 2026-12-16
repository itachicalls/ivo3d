# Live cinema · production contract

No slideshow or prerendered movie. Each beat is a performed 3D set. `run/game.gd` owns time, input, story and pause. `cinema/director.gd` owns temporary scenes, cuts and restoration; `cinema/set.gd` owns camera, light and actor helpers. No cinematic state in saves. The original paintings remain reference material only for these beats.

Playback runs automatically, at least 4.15 s per line, longer for wordier captions and 55% longer in large text. Escape freezes choreography, E advances and Tab skips the exchange. Reduced Motion fixes the lens per beat. Regular conversations in the room still wait for input. The run executes the same continuation for natural completion and skip. Never gate a flag on elapsed film time.

## Edit list

* Opening: field → keepers → lantern → crack. Moth flight, swinging fruit and lamp handoff, glass fracture.
* Choir: verse ×4. The flooded orchard closes over the last line. Only for the true verse.
* Chapel: hands ×3. Maren assembles the mask, cloak and light on the bench.
* Spoken: end_voice ×2 → end_dawn ×2 → end_children ×3. The word returns and the lamps die back.
* Shared: end_moths → end_rain ×2 → end_door ×2. The coat stays behind.
* Tended: turn → end_glass ×2 → end_keeper ×2. Glass closes and the lamps return.

## Shot contract

Shot scripts extend Node3D, local root transform identity, added to the live Set node under a translated parent far above the game. All positions LOCAL unless explicitly noted. Y up, 1 m = 1 unit; high-quality aim for camera looking from +Z toward -Z, with a band of subtitles occupying the bottom 20% of the picture. `func build(s, key:String) -> void` called once in tree per key. `func sample(dt:float, t:float, beat:int, age:float) -> void` called from Set every active physics tick and on first pose (dt=0). t accumulates seconds on this key. beat zero-based index of consecutive lines sharing a key. age seconds on this line. Store `var film` in script and `film=s`; s is dynamic, use `=` instead of type inference from Variant. Set will call cast.tick(dt) after sample. No timers/tweens, _process or input. Key changes rebuild fresh Set. Shots may add their own geometry and shaders as children of self. No gameplay node dependencies.

Set API:

* `s.look(eye:Vector3, target:Vector3, fov:float=38, focus_distance:float=0, blur:float=0.15)` called each sample, default focus eye to target. fov vertical degrees. Small camera motions only, Set respects reduced motion. `s.camera` Camera3D, `s.environment` Environment. No viewport of your own.
* `s.sky(top:String, horizon:String, fog:String, density:float, energy:float=1.0)` sets procedural sky palette and atmospheric mist. Hex strings without #. `s.key(color:String, energy:float, from:Vector3)` shadowed sun shining FROM given direction toward origin. `s.fill(color:String, energy:float)` ambient color. `s.light(at:Vector3,color:String,energy:float=2.0,radius:float=5.0,shadows:bool=false)` returns OmniLight3D. Use your own SpotLight if desired. Defaults are dusk and warm key. `s.cue(name:String)` nonspatial original take e.g. seed, door, birth, coat, bell_ring, flutter, span; only call once per action.
* `s.keeper(at:Vector3, yaw:float=PI)` returns live keeper/portrait.gd 1.65m, intrinsic faces -Z so default PI faces camera. Each frame call `hero.perform(dt, gesture, amount)` amount 0..1, 'still','receive','offer','release' (lamp rises & vanishes), 'mourn'. `hero.lamp_position()` and `hero.hand_position(right:bool)` GLOBAL; use `to_local(...)` in your script. `s.actor(kind:String,at:Vector3,height:float,yaw:float=0)` returns cast/company.gd actor Node3D faces +Z, scale 1, local origin at feet. Calls `s.cast.gesture(node, action:String, amount:float)` ('reach','offer','listen','speak','mourn','release','idle'); `s.cast.joint(node,key:String)` GLOBAL. `cinder` is soot spirit, `borrower` clothed young figure, `maren` keeper in moth coat, `moth_small` flaps procedurally. Creature/moth height is entire bounding box, test proportions.
* `s.prop(kind:String,at:Vector3,height:float)` returns modeled prop Node3D facing +Z, feet origin. See game/atelier/objects.gd. `s.art.charge(prop,amount)` 0..1. `s.place(mesh:Mesh, material:Material, at:Vector3)` returns attached MeshInstance3D. `s.dye(color:String,rough:float=0.65,metal:float=0,heat:float=0)` returns StandardMaterial3D with optional emission. For custom sets, use full 3D geometry not cutout planes for characters, props or backgrounds. `s.camera.environment` is unique. Don't alter shared resources.
