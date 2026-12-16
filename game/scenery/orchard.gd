extends Node3D

## One room, one sky, one shadow caster. No game state, collision or process loop.
const Brush := preload("res://scenery/brush.gd")
const Wings := preload("res://scenery/wings.gd")
const CYCLORAMA := preload("res://scenery/cyclorama.gdshader")
const UNDERTOW := preload("res://scenery/undertow.gdshader")
const GOUACHE := preload("res://scenery/gouache.gdshader")
const BREATH := preload("res://scenery/breath.gdshader")
const BG := "res://assets/paintings/backgrounds/%s.png"
const Y := Vector3.UP
const X := Vector3.RIGHT
const Z := Vector3.BACK

# Painting, horizon in the original composition, haze, ambient, moon, pit, density, sky exposure.
const ROOMS := {
	"conservatory": ["conservatory", 0.465, "584261", "b3a3d5", "ffe2c0", "20132d", 0.016, 0.87],
	"descent": ["descent", 0.47, "4c466d", "a9a9e0", "c3deff", "1c1738", 0.019, 0.88],
	"glade": ["glade", 0.43, "445868", "94b3d7", "d5ffe3", "182039", 0.022, 0.84],
	"tombs": ["tombs", 0.432, "674368", "b09ed8", "ffd4d3", "321832", 0.021, 0.79],
	"bridge": ["bridge", 0.39, "554974", "b2aed7", "ffe3c3", "221831", 0.017, 0.93],
	"pear": ["pear_room", 0.49, "644265", "aca5d7", "c2faff", "261330", 0.017, 0.75],
	"weir": ["aviary_stair", 0.52, "2b565f", "88b8c9", "b4f1ff", "082332", 0.021, 0.85],
	"nave": ["aviary_nave", 0.59, "31555d", "82a9c9", "b8e1ff", "102533", 0.024, 1.06],
	"loft": ["aviary_loft", 0.50, "305566", "81b3ce", "ffebbe", "0c2239", 0.019, 0.88],
	"choir": ["aviary_choir", 0.46, "2b4b58", "91aecb", "c4f5eb", "091c31", 0.018, 0.87],
	"ink": ["ink_margin", 0.48, "36365e", "9496cc", "a7caff", "12112c", 0.017, 0.94],
	"ribs": ["ribs_city", 0.55, "724960", "b99dc4", "ffe6cb", "27142a", 0.022, 0.74],
	"salt": ["salt_stage", 0.63, "57334c", "b298c2", "ffdfbb", "241324", 0.018, 0.79],
	"nursery": ["nursery_room", 0.65, "ab92a1", "c1afce", "fff0cf", "52415e", 0.019, 0.77],
	"canopy": ["canopy_eye", 0.337, "d8c5a4", "b2c6e7", "fff1c9", "596889", 0.014, 0.88],
}

var _room: String
var _trim := Brush.new()
var _trim_mesh: MeshInstance3D
var _queued := false
var _rng := RandomNumberGenerator.new()


func build(room: String, length: float, width: float, rise: float) -> void:
	_room = room
	_rng.seed = room.hash()
	var recipe: Array = ROOMS[room]
	var wet := room in ["weir", "nave", "loft", "choir"]
	var plate := load(BG % recipe[0]) as Texture2D
	var sky_name := "sky_aviary" if wet else "sky_dusk"
	if room == "canopy":
		sky_name = "canopy_roots"
	var sky_oil := load(BG % sky_name) as Texture2D
	var air := Color(recipe[2])
	var panorama := {
		"plate": plate, "sky_oil": sky_oil, "air": air, "exposure": recipe[7],
		"waterline": recipe[1], "tall": 1.0 if room == "nave" else 0.0, "canopy": room == "canopy",
	}
	_light(recipe, _paint(CYCLORAMA, panorama), length, rise)
	var pool_mat := _paint(UNDERTOW, panorama.merged({
		"deep": Color(recipe[5]),
		"wash": load(BG % ("water_aviary" if wet else "mist_pool")),
		"flooded": wet, "copper": room == "ink",
	}))
	var pool := PlaneMesh.new()
	pool.size = Vector2(320.0, 320.0)
	_show("Undertow", pool, pool_mat, false).position = Vector3(0, minf(rise, 0.0) - 6.3, -length * 0.5)

	var pigment := _paint(GOUACHE, {"ground": plate, "wings": true, "channel": width * 0.5})
	var sparks := Brush.new()
	for side: float in [-1.0, 1.0]:
		var wing := Wings.new()
		wing.grow(room, length, width * 0.5, rise, side, sparks)
		var shell := wing.bake()
		var main := _show("East" if side > 0 else "West", shell, pigment)
		main.scale.x = side
		# A staggered second rank breaks the silhouette through the open bays.
		if room not in ["canopy", "salt", "nursery"]:
			var echo := _show("Afterimage", shell, pigment, false)
			echo.scale = Vector3(side, 1.23, 1.08)
			echo.position = Vector3(side * 10.0, -1.3, 5.8 * side)
		if not wing.pools.is_empty():
			var target_z := -length * (0.23 if side < 0.0 else 0.76)
			var best: Vector3 = wing.pools[0]
			for p: Vector3 in wing.pools:
				if absf(p.z - target_z) < absf(best.z - target_z):
					best = p
			_candle(best * Vector3(side, 1, 1))

	var dust := Color("a0f7ec") if wet else Color("ffd89d")
	for i in int(length * 1.4):
		var z := _rng.randf_range(-length - 9, 8)
		var p := Vector3(_rng.randf_range(-width, width), -z * rise / length + _rng.randf_range(-3, 10), z)
		sparks.halo(p, _rng.randf_range(0.045, 0.15), dust, _rng.randf_range(0.12, 0.81))
	_show("Pollen", sparks.bake(), _paint(BREATH, {}), false).extra_cull_margin = 3.0
	_trim_mesh = _show("Selvedge", null, _paint(GOUACHE, {"ground": plate, "wings": false}), false)


func _paint(shader: Shader, params: Dictionary) -> ShaderMaterial:
	var mat := ShaderMaterial.new()
	mat.shader = shader
	for key in params:
		mat.set_shader_parameter(key, params[key])
	return mat


func _show(label: String, mesh: Mesh, mat: Material, shadow := true) -> MeshInstance3D:
	var node := MeshInstance3D.new()
	node.name = label
	node.mesh = mesh
	node.material_override = mat
	if not shadow:
		node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(node)
	return node


func _light(recipe: Array, sky_mat: ShaderMaterial, length: float, rise: float) -> void:
	var world := WorldEnvironment.new()
	var env := Environment.new()
	var sky := Sky.new()
	sky.sky_material = sky_mat
	env.sky = sky
	env.background_mode = Environment.BG_SKY
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(recipe[3])
	env.ambient_light_energy = 0.57
	env.ambient_light_sky_contribution = 0.0
	env.fog_enabled = true
	env.fog_light_color = Color(recipe[2])
	env.fog_light_energy = 0.78 if _room in ["canopy","nursery"] else 0.55
	env.fog_density = recipe[6]
	env.fog_sky_affect = 0.0
	env.fog_height = minf(0.0, rise) - 3.0
	env.fog_height_density = 0.15
	env.glow_enabled = false
	env.glow_intensity = 0.52
	env.glow_strength = 0.83
	env.glow_hdr_threshold = 1.08
	env.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	env.tonemap_exposure = 1.0
	env.tonemap_white = 3.5
	env.ssao_enabled = true
	env.ssao_radius = 0.8
	env.ssao_intensity = 1.4
	world.environment = env
	add_child(world)

	var key := DirectionalLight3D.new()
	key.name = "Skylight"
	key.light_color = Color(recipe[4])
	key.light_energy = 1.14 if _room == "canopy" else 0.89
	key.shadow_enabled = true
	key.shadow_opacity = 0.82
	key.directional_shadow_max_distance = 32.0
	key.directional_shadow_mode = DirectionalLight3D.SHADOW_PARALLEL_2_SPLITS
	key.directional_shadow_blend_splits = true
	key.light_angular_distance = 0.7
	key.rotation_degrees = Vector3(-51, -142, 0)
	add_child(key)
	var fill := DirectionalLight3D.new()
	fill.name = "Reflected indigo"
	fill.light_color = Color("aab6ff")
	fill.light_energy = 0.26
	fill.rotation_degrees = Vector3(-28, 27, 0)
	add_child(fill)
	if _room in ["salt", "ribs", "ink", "conservatory"]:
		var spot := SpotLight3D.new()
		spot.name = "Isolate"
		spot.light_color = Color("ffc887")
		spot.light_energy = 6.5 if _room == "salt" else 2.8
		spot.spot_attenuation = 0.6
		spot.spot_range = 17.0
		spot.spot_angle = 23
		spot.spot_angle_attenuation = 1.7
		var focus := Vector3(0, rise * 0.8, -length * 0.8)
		spot.position = focus + Vector3(3, 9, -3.5)
		add_child(spot)
		spot.look_at(to_global(focus))


func _candle(p: Vector3) -> void:
	var lamp := OmniLight3D.new()
	lamp.light_color = Color("ffb269")
	lamp.light_energy = 2.8
	lamp.omni_range = 5.8
	lamp.omni_attenuation = 0.78
	lamp.position = p
	add_child(lamp)


## Only the lateral hems. Leave the entire takeoff/landing end of each floor
## free; a short blade may wave, but no silhouette here can read as a step.
func dress(center: Vector3, size: Vector2) -> void:
	if minf(size.x, size.y) < 0.72:
		return
	if _room in ["descent","glade","pear","tombs"] and size.x >= 6.0:
		_meadow(center, size)
	var tint := Color("91a889")
	var petal := Color("ffe1ae")
	match _room:
		"weir", "nave", "loft", "choir":
			tint = Color("488b86")
			petal = Color("91e7d8")
		"ink":
			tint = Color("646491")
			petal = Color("da824d")
		"ribs", "salt":
			tint = Color("9a5364")
			petal = Color("e9c6a3")
		"nursery", "canopy":
			tint = Color("96a6c3")
			petal = Color("fff1bd")
	for side: float in [-1.0, 1.0]:
		for i in maxi(1, int(size.y * 1.8)):
			var edge := size.x * 0.5 - _rng.randf_range(0.042, 0.16)
			var p := center + X * side * edge + Z * (size.y - 0.68) * _rng.randf_range(-0.5, 0.5)
			if _room in ["ink", "nursery", "salt", "ribs"]:
				for j in 3:
					var q := p + Z * _rng.randf_range(-0.16, 0.16) + Y * 0.012
					var line := Vector3(side * 0.06, _rng.randf_range(0.013, 0.074), 0.11)
					_trim.blade(q, line, X * 0.036, petal if j == 1 else tint, 0.07, 0.0)
				continue
			for j in 6:
				var root := p + Z * _rng.randf_range(-0.16, 0.16) - Y * 0.015
				var stem := Vector3(side * _rng.randf_range(-0.08, 0.17), _rng.randf_range(0.08, 0.28), _rng.randf_range(-0.12, 0.12))
				_trim.blade(root, stem, (Z if j % 2 else X) * 0.02, tint.lerp(petal, _rng.randf() * 0.53), 0.07, 0.24)
			if _rng.randf() < 0.34:
				var head := p + Y * 0.18
				_trim.wire([p, head], 0.008, tint, 0.0, 3)
				for j in 5:
					var radial := X.rotated(Y, j * TAU / 5.0)
					_trim.blade(head, radial * 0.073 + Y * 0.052, radial.cross(Y) * 0.036, petal, 0.27, 0.06)
	if not _queued:
		_queued = true
		_finish_trim.call_deferred()


func _finish_trim() -> void:
	_queued = false
	if is_instance_valid(_trim_mesh):
		_trim_mesh.mesh = _trim.bake()

func _meadow(center: Vector3, size:Vector2) -> void:
	# Loose islands of silkgrass encroach from the sides. Keep a dark lane
	# down the middle and the final metre at each lip clear for judging leaps.
	var margin := size.x*0.5
	for side:float in [-1.0,1.0]:
		for i in int(size.y*margin*1.1):
			var z := _rng.randf_range(-0.5,0.5)*maxf(0,size.y-2.0)
			var lane := clampf(2.2+sin(z*0.57+side)*1.1,1.2,margin*.76)
			var x := lerpf(lane,margin-.22,sqrt(_rng.randf()))
			var at := center+Vector3(side*x,-.012,z)
			var h := _rng.randf_range(.22,.85)*smoothstep(0.0,margin,x)
			var hue := Color("50456d").lerp(Color("94b588"),_rng.randf())
			for j in 15:
				var radial := X.rotated(Y,_rng.randf()*TAU)
				var root := at+radial*_rng.randf_range(0,.32)
				var stem := (Y*_rng.randf_range(.4,1.12)+radial*.56)*h
				var width := radial.cross(Y)*_rng.randf_range(.022,.069)
				_trim.blade(root,stem,width,hue.lerp(Color("e5cbe6"),_rng.randf()*.55),.033,.43)
			if _rng.randf()<.25:
				var tip := at + Y*h*1.32
				_trim.wire([at,tip],.009,hue,0,3)
				for j in 5:
					var petal := X.rotated(Y,j*TAU/5.0)
					_trim.blade(tip,petal*.1+Y*.052,petal.cross(Y)*.05,Color("e0adc8"),.22,.05)
