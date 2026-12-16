extends Node3D

## One room, one sky, one shadow caster. No game state, collision or process loop.
const Brush := preload("res://scenery/brush.gd")
const Wings := preload("res://scenery/wings.gd")
const CYCLORAMA := preload("res://scenery/cyclorama.gdshader")
const UNDERTOW := preload("res://scenery/undertow.gdshader")
const GOUACHE := preload("res://scenery/gouache.gdshader")
const BREATH := preload("res://scenery/breath.gdshader")
const SHAFTS := preload("res://scenery/shafts.gdshader")
const LEAVES := preload("res://scenery/leaves.gdshader")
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

static var _herbarium: Texture2D
static var _relief: Texture2D
var _room: String
var _trim := Brush.new()
var _trim_mesh: MeshInstance3D
var _queued := false
var _rng := RandomNumberGenerator.new()


## The PNGs are only referenced from code, so automatic 3D import detection
## may leave them without mip levels. Build those once, not on every crossing.
static func _mipped(path: String) -> Texture2D:
	var source: Texture2D
	var image: Image
	if ResourceLoader.exists(path):
		source = load(path) as Texture2D
		image = source.get_image()
	else:
		# Permit a runtime-only preview of freshly generated maps.
		image = Image.load_from_file(path)
		if image != null and image.get_format() == Image.FORMAT_RGBA8:
			image.fix_alpha_edges()
	if image == null or image.is_empty() or image.has_mipmaps():
		return source
	if image.is_compressed() and image.decompress() != OK:
		return source
	if image.generate_mipmaps() != OK:
		return source
	return ImageTexture.create_from_image(image)


func build(room: String, climb: float, width: float, rise: float, extension := 0.0) -> void:
	var length := climb + extension
	if not _herbarium:
		_herbarium = _mipped("res://scenery/herbarium.png")
		_relief = _mipped("res://scenery/relief.png")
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
	var key_angles := Vector3(-46, -129, 0)
	if wet:
		key_angles = Vector3(-53, 128, 0)
	elif room in ["salt", "ribs", "ink"]:
		key_angles = Vector3(-58, -152, 0)
	elif room in ["bridge", "canopy", "nursery"]:
		key_angles = Vector3(-38, -144, 0)
	var sun := Basis.from_euler(key_angles * (PI/180.0)).z
	var panorama := {
		"plate": plate, "sky_oil": sky_oil, "air": air, "exposure": recipe[7],
		"waterline": recipe[1], "tall": 1.0 if room == "nave" else 0.0, "canopy": room == "canopy",
		"sun": sun, "sun_color": Color(recipe[4]),
	}
	# The added routes follow the *top* of the climb. Keep the original
	# pools of stage light over the desk, the archive and the duet.
	_light(recipe, _paint(CYCLORAMA, panorama), climb, rise, key_angles, wet)
	_shafts(sun, Color(recipe[4]), length, rise, width, climb)
	var pool_mat := _paint(UNDERTOW, panorama.merged({
		"deep": Color(recipe[5]),
		"wash": load(BG % ("water_aviary" if wet else "mist_pool")),
		"flooded": wet, "copper": room == "ink", "ripples": _relief,
	}))
	var pool := PlaneMesh.new()
	pool.size = Vector2(320.0, 320.0)
	_show("Undertow", pool, pool_mat, false).position = Vector3(0, minf(rise, 0.0) - 6.3, -length * 0.5)

	var pigment := _paint(GOUACHE, {"ground": plate, "wings": true, "channel": width * 0.5,
		"relief": _relief, "weathered": true, "damp": wet})
	var sparks := Brush.new()
	var leaves := Brush.new()
	for side: float in [-1.0, 1.0]:
		var wing := Wings.new()
		wing.grow(room, climb, width * 0.5, rise, side, sparks, leaves, extension)
		var shell := wing.bake()
		var main := _show("East" if side > 0 else "West", shell, pigment)
		main.scale.x = side
		if not wing.pools.is_empty():
			var target_z := -length * (0.23 if side < 0.0 else 0.76)
			var best: Vector3 = wing.pools[0]
			for p: Vector3 in wing.pools:
				if absf(p.z - target_z) < absf(best.z - target_z):
					best = p
			_candle(best * Vector3(side, 1, 1))

	if not leaves.indices.is_empty():
		_show("Crown", leaves.bake(), _paint(LEAVES, {"herbarium": _herbarium, "channel": width*0.5}))
	var dust := Color("a0f7ec") if wet else Color("ffd89d")
	for i in int(length * 1.4):
		var z := _rng.randf_range(-length - 9, 8)
		var p := Vector3(_rng.randf_range(-width, width), clampf(-z/climb,0,1)*rise + _rng.randf_range(-3, 10), z)
		sparks.halo(p, _rng.randf_range(0.045, 0.15), dust, _rng.randf_range(0.12, 0.81))
	_show("Pollen", sparks.bake(), _paint(BREATH, {}), false).extra_cull_margin = 3.0
	_trim_mesh = _show("Selvedge", null, _paint(LEAVES, {"herbarium": _herbarium, "channel": 0.0}))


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


func _shafts(sun: Vector3, hue: Color, length: float, rise: float, width: float, climb: float) -> void:
	var beams := Brush.new()
	var strength := 0.063
	if _room in ["canopy", "nursery", "bridge"]:
		strength = 0.037
	elif _room in ["salt", "ink", "ribs"]:
		strength = 0.047
	var z := -_rng.randf_range(6.0, 10.0)
	while z > -length - 5.0:
		var foot := Vector3(_rng.randf_range(-0.33, 0.33)*width, minf(-z/climb,1)*rise-2.6, z)
		var span := _rng.randf_range(17.5, 23.0)
		var center := foot + sun * span*0.5
		beams.halo(center, _rng.randf_range(2.4, 4.3), hue, span)
		beams.halo(center + X*_rng.randf_range(1.3, 2.4) - Z*0.57, _rng.randf_range(0.49, 1.2), hue, span)
		z -= _rng.randf_range(13.7, 21.0)
	var mat := _paint(SHAFTS, {"axis": sun, "cloud": _relief, "density": strength})
	_show("Clerestory", beams.bake(), mat, false).extra_cull_margin = 14.0


func _light(recipe: Array, sky_mat: ShaderMaterial, length: float, rise: float,
		key_angles: Vector3, wet: bool) -> void:
	var world := WorldEnvironment.new()
	var env := Environment.new()
	var sky := Sky.new()
	sky.sky_material = sky_mat
	sky.radiance_size = Sky.RADIANCE_SIZE_128
	env.sky = sky
	env.background_mode = Environment.BG_SKY
	env.reflected_light_source = Environment.REFLECTION_SOURCE_SKY
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(recipe[3])
	env.ambient_light_energy = 0.49 if _room in ["canopy", "nursery"] else 0.43
	env.ambient_light_sky_contribution = 0.0
	env.fog_enabled = true
	env.fog_light_color = Color(recipe[2])
	env.fog_light_energy = 0.67 if _room in ["canopy","nursery"] else 0.48
	env.fog_sun_scatter = 0.12
	env.fog_density = recipe[6]
	env.fog_sky_affect = 0.0
	env.fog_height = minf(0.0, rise) - 2.1
	env.fog_height_density = 0.19
	env.glow_enabled = false
	env.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	env.tonemap_exposure = 1.02
	env.tonemap_white = 3.8
	env.ssao_enabled = true
	env.ssao_radius = 0.69
	env.ssao_intensity = 1.95
	env.ssao_detail = 0.64
	env.ssao_light_affect = 0.23
	# Only the four flooded galleries pay for screen-space reflections.
	# The viewport owns MSAA and internal resolution at both quality levels.
	env.ssr_enabled = wet
	if wet:
		env.ssr_max_steps = 28
		env.ssr_depth_tolerance = 0.32
	world.environment = env
	add_child(world)

	var key := DirectionalLight3D.new()
	key.name = "Skylight"
	key.light_color = Color(recipe[4])
	key.light_energy = 1.29 if _room == "canopy" else 1.18
	key.shadow_enabled = true
	key.shadow_opacity = 0.89
	key.directional_shadow_max_distance = 35.0
	key.directional_shadow_mode = DirectionalLight3D.SHADOW_PARALLEL_2_SPLITS
	key.directional_shadow_blend_splits = true
	key.light_angular_distance = 0.84
	key.rotation_degrees = key_angles
	add_child(key)
	var fill := DirectionalLight3D.new()
	fill.name = "Reflected indigo"
	fill.light_color = Color(recipe[3]).lerp(Color("b9caff"), 0.47)
	fill.light_energy = 0.22
	fill.rotation_degrees = Vector3(-22, key_angles.y + 166, 0)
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


## Only the lateral hems. Keep the landing lips and central lane readable.
func dress(center: Vector3, size: Vector2) -> void:
	if size.x < 0.72 or size.y < 1.24:
		return
	var orchard := _room in ["descent","glade","pear","tombs"]
	var indoor := _room in ["ink", "nursery", "salt", "ribs"]
	var tint := Color("81ac8b")
	var petal := Color("ffe1ae")
	match _room:
		"glade", "descent":
			tint = Color("74a793")
			petal = Color("f5bdd9")
		"pear", "tombs":
			tint = Color("869caa")
			petal = Color("ffcfe3")
		"weir", "nave", "loft", "choir":
			tint = Color("57ac9a")
			petal = Color("a3ffea")
		"ink":
			tint = Color("646491")
			petal = Color("da824d")
		"ribs", "salt":
			tint = Color("9a5364")
			petal = Color("e9c6a3")
		"nursery", "canopy":
			tint = Color("96a6c3")
			petal = Color("fff1bd")
	var margin := size.x * 0.5
	var lush := orchard and size.x >= 6.0 and size.y > 2.6
	var depth := minf(3.6, margin - 1.9) if lush else minf(0.32, margin*0.32)
	var count := maxi(1, int(size.y*(depth*0.76 + (0.48 if indoor else 1.03))))
	for side: float in [-1.0, 1.0]:
		for i in count:
			var z := (size.y - (2.15 if lush else 1.16)) * _rng.randf_range(-0.5, 0.5)
			var patch := 0.5 + 0.3*sin((z+center.z)*0.93 + side) + 0.2*cos(z*2.1 - side)
			if _rng.randf() > patch + 0.32:
				continue
			var inset := depth * pow(_rng.randf(), 1.6) * (0.35 + patch*0.65)
			var p := center + Vector3(side*(margin-0.072-inset), -0.007, z)
			if indoor:
				# Fallen petals rather than a clipped hedge along the stage.
				for j in 3:
					var radial := X.rotated(Y, _rng.randf()*TAU)
					_trim.frond(p + Y*0.021, radial*0.16, radial.cross(Y)*0.052,
						tint if j else petal, 2, 0.018, 0.005)
				continue
			var h := _rng.randf_range(0.36, 0.84) if lush else _rng.randf_range(0.14, 0.35)
			h *= (0.76+patch*0.46) * (1.0-0.53*inset/depth)
			_rosette(p, h, tint, petal)
	if not _queued:
		_queued = true
		_finish_trim.call_deferred()


func _finish_trim() -> void:
	_queued = false
	if is_instance_valid(_trim_mesh):
		_trim_mesh.mesh = _trim.bake()

func _rosette(p: Vector3, h: float, tint: Color, petal: Color) -> void:
	var a := _rng.randf()*TAU
	var cell := 0 if _rng.randf() < 0.6 else 2
	var shade := tint.lerp(Color("58507c"), _rng.randf()*0.52)
	for j in 7:
		var spoke := X.rotated(Y, a+j*2.4)
		var spread := 1.0-j*0.12
		var stem := (spoke*spread + Y*(0.12+j*0.124))*h*_rng.randf_range(0.6, 1.0)
		var hue := shade.lerp(tint.lightened(0.27), j*0.124)
		var half_width := h*_rng.randf_range(0.19, 0.36)
		_trim.frond(p, stem, spoke.cross(Y)*half_width, hue, cell, h*0.18*spread, h*0.09)
	if _rng.randf() < 0.32:
		var axis := X.rotated(Y, a)
		_trim.frond(p, (Y + axis*0.32)*h*1.2, axis.cross(Y)*h*0.47, petal, 3, 0.0, h*0.14)
