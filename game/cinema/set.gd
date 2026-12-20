extends Node3D
## The stage is in the main world, outside the gameplay camera's far plane.
## Each take gets a private lens, environment, performer clock and lighting rig.

const Portrait = preload("res://keeper/portrait.gd")
var camera := Camera3D.new()
var environment := Environment.new()
var optics := CameraAttributesPractical.new()
var cast := preload("res://cast/company.gd").new()
var art := preload("res://atelier/objects.gd").new()
var sun := DirectionalLight3D.new()
var audio
var still := false
var fine := true
var shot
var time := 0.0
var age := 0.0
var beat := 0
var _framed := false

func _ready() -> void:
	add_child(cast)
	add_child(art)
	add_child(sun)
	add_child(camera)
	camera.near = 0.022
	camera.far = 240.0
	camera.environment = environment
	camera.attributes = optics
	camera.current = true
	environment.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	environment.tonemap_white = 4.8
	environment.tonemap_exposure = 1.14
	environment.ssao_enabled = fine
	environment.ssao_radius = 0.46
	environment.ssao_intensity = 1.5
	sun.shadow_enabled = true
	sun.directional_shadow_max_distance = 36
	sun.shadow_bias = 0.022
	sun.shadow_normal_bias = 0.72
	sun.light_angular_distance = 1.1
	sky("18162d","975f70","674358",0.018)
	key("ffdaaa",1.8,Vector3(-4,5,3))
	fill("a4a3d6",0.52)

func stage(script:Script, id:String) -> void:
	shot = script.new()
	add_child(shot)
	shot.build(self,id)
	step(0)

func next_line() -> void:
	beat += 1
	age = 0.0
	_framed = false
	step(0)

func step(dt:float) -> void:
	time += dt
	age += dt
	shot.sample(dt,time,beat,age)
	art.breathe(dt)
	cast.tick(dt)

func look(eye:Vector3, target:Vector3, fov:=38.0, focus_distance:=0.0, blur:=0.15) -> void:
	if still and _framed:
		return
	_framed = true
	camera.position = eye
	camera.look_at(to_global(target))
	camera.fov = fov
	var distance := focus_distance if focus_distance > 0 else eye.distance_to(target)
	var depth := maxf(0.14,distance*0.18)
	optics.dof_blur_amount = clampf(blur,0,0.42)
	# Depth of field is a Forward+ effect. On the web renderer it clears the picture.
	var soft := fine and blur > 0.0 and not OS.has_feature("web")
	optics.dof_blur_far_enabled = soft
	optics.dof_blur_far_distance = distance + depth
	optics.dof_blur_far_transition = maxf(0.6,distance*0.85)
	optics.dof_blur_near_enabled = soft and distance > 0.65
	optics.dof_blur_near_distance = maxf(0.05,distance-depth)
	optics.dof_blur_near_transition = maxf(0.4,distance*0.44)

func sky(top:String, horizon:String, fog:String, density:float, energy:=1.0) -> void:
	var sphere := Sky.new()
	var paint := ProceduralSkyMaterial.new()
	paint.sky_top_color = Color(top)
	paint.sky_horizon_color = Color(horizon)
	paint.ground_horizon_color = Color(horizon)
	paint.ground_bottom_color = Color(fog).darkened(0.62)
	paint.sky_energy_multiplier = energy
	paint.sun_angle_max = 3.5
	sphere.sky_material = paint
	environment.sky = sphere
	environment.background_mode = Environment.BG_SKY
	environment.fog_enabled = density > 0
	environment.fog_density = density
	environment.fog_light_color = Color(fog)
	environment.fog_light_energy = 0.74
	environment.fog_sky_affect = 0.12

func key(color:String,energy:float,from:Vector3) -> void:
	sun.light_color = Color(color)
	sun.light_energy = energy
	sun.position = from
	sun.look_at(global_position,Vector3.RIGHT if absf(from.normalized().y)>0.999 else Vector3.UP)

func fill(color:String,energy:float) -> void:
	environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	environment.ambient_light_sky_contribution = 0.0
	environment.ambient_light_color = Color(color)
	environment.ambient_light_energy = energy

func light(at:Vector3,color:String,energy:=2.0,radius:=5.0,shadows:=false) -> OmniLight3D:
	var lamp := OmniLight3D.new()
	lamp.position = at
	lamp.light_color = Color(color)
	lamp.light_energy = energy
	lamp.omni_range = radius
	lamp.shadow_enabled = shadows and fine
	add_child(lamp)
	return lamp

func cue(id:String) -> void:
	if audio:
		audio.play(id)

func keeper(at:Vector3,yaw:=PI) -> Node3D:
	var hero := Portrait.new()
	add_child(hero)
	hero.position = at
	hero.rotation.y = yaw
	hero.perform(0,"still",0)
	return hero

func actor(kind:String,at:Vector3,height:float,yaw:=0.0) -> Node3D:
	var figure := cast.actor(kind,at,height)
	figure.rotation.y = yaw
	return figure

func prop(kind:String,at:Vector3,height:float) -> Node3D:
	return art.prop(kind,at,height)

func place(mesh:Mesh,material:Material,at:Vector3) -> MeshInstance3D:
	var piece := MeshInstance3D.new()
	piece.mesh = mesh
	piece.material_override = material
	piece.position = at
	add_child(piece)
	return piece

func dye(color:String,rough:=0.65,metal:=0.0,heat:=0.0) -> StandardMaterial3D:
	var paint := StandardMaterial3D.new()
	paint.albedo_color = Color(color)
	paint.roughness = rough
	paint.metallic = metal
	paint.emission_enabled = heat > 0
	paint.emission = Color(color)
	paint.emission_energy_multiplier = heat
	return paint
