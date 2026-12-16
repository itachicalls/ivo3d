extends Node3D
## Add this node to the room. Both constructors attach their result here;
## centres and feet are relative to this node, in metres, +Z facing.

const Banks = preload("banks.gd")
const Relics = preload("relics.gd")
const Flame = preload("flame.gd")
const VARNISH = preload("varnish.gdshader")
const SHALE = preload("shale.png")
const ALABASTER = preload("alabaster.png")
const LOAM = preload("loam.png")
const HEARTWOOD = preload("heartwood.png")
const ART = "res://assets/paintings/"
const CARVINGS = [
	"pear","fruit","fruit_dark","lantern","seed","light_seed","mirror","arch","gate",
	"ring","perch_ring","ring_gold","vine","stirrup","tether","flower","bell","candle","candle_ink",
	"chime","cage","shard","glint","wax_seal","pressed_page","ink_desk","nursery_crib"
] + Relics.FITTINGS

var room: String = "conservatory":
	set(value):
		if value != room:
			_banks.clear()
		room = value

var _banks: Dictionary = {}
var _models: Dictionary = {}
var _materials: Dictionary = {}
var fires: Array[Flame] = []
var clock := 0.0


func _texture(path: String) -> Texture2D:
	var file := ART+path+".png"
	return load(file) as Texture2D if ResourceLoader.exists(file) else null


func _finish(mesh: ArrayMesh, painting := "", projection := Vector4(1,1,0.5,1), ground := false) -> void:
	var key := [painting,projection,room if ground else ""]
	if not _materials.has(key):
		var material := ShaderMaterial.new()
		material.shader = VARNISH
		material.set_shader_parameter("strokes",_texture("props/ground_orchard"))
		material.set_shader_parameter("frequency",0.51 if ground else 1.98)
		var grain: Texture2D = SHALE
		# Tile frequency, damp coverage, metal inlay, directional grain.
		var weather := Vector4(0.29,0.34,0.0,0.0)
		if ground:
			match room:
				"descent","glade","pear":
					grain = LOAM
					weather = Vector4(0.36,0.54,0.0,0.0)
				"weir","nave","loft","choir":
					weather = Vector4(0.275,0.86,0.74,0.0)
				"canopy","nursery":
					grain = HEARTWOOD
					weather = Vector4(0.34,0.18,0.0,1.0)
				"salt","ink","ribs","conservatory":
					grain = ALABASTER
					weather = Vector4(0.217,0.38,0.95,0.0)
		material.set_shader_parameter("relief",grain)
		material.set_shader_parameter("weather",weather)
		if not painting.is_empty():
			material.set_shader_parameter("original",_texture(painting))
			material.set_shader_parameter("projection",projection)
		_materials[key] = material
	mesh.surface_set_material(0,_materials[key])


func floor_piece(center: Vector3, size: Vector2, memory: bool = false) -> StaticBody3D:
	assert(size.x > 0.0 and size.y > 0.0)
	var body := StaticBody3D.new()
	body.name = "memory" if memory else "bank"
	body.position = center
	body.collision_mask = 0
	var variant := posmod(hash(center),3)
	var key := [size,variant]
	if not _banks.has(key):
		var mesh := Banks.new().carve(room,size,variant)
		_finish(mesh,"",Vector4(1,1,0.5,1),true)
		if _banks.size() >= 32:
			_banks.clear()
		_banks[key] = mesh
	var surface := MeshInstance3D.new()
	surface.name = "carving"
	surface.mesh = _banks[key]
	# Offset by the original placement, never the moving body's current pose.
	surface.set_instance_shader_parameter(&"footprint",Vector4(size.x*0.5,size.y*0.5,center.x,center.z))
	body.add_child(surface)
	var collider := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = Vector3(size.x,0.29 if room=="canopy" else 0.62,size.y)
	collider.shape = box
	collider.position = -Vector3.UP*box.size.y*0.5
	body.add_child(collider)
	if memory:
		remember(body,0.0)
	add_child(body)
	return body


func remember(body: StaticBody3D, amount: float) -> void:
	var solid := amount > 0.58
	var layer := 1 if solid else 0
	if body.collision_layer != layer:
		body.collision_layer = layer
	var surface := body.get_node(^"carving") as MeshInstance3D
	surface.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON if solid else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	# Supply an explicit endpoint on the oil side to keep CPU/GPU precision
	# differences from ever disagreeing with the collision threshold.
	surface.set_instance_shader_parameter(&"weight",1.0 if solid else clampf(amount,0.0,0.58))


func prop(kind: String, at: Vector3, height: float) -> Node3D:
	assert(height > 0.0)
	var item := Node3D.new()
	item.name = kind
	item.position = at
	if not _models.has(kind):
		var artist := Relics.new()
		var art: Texture2D = null if kind in CARVINGS else _texture("props/"+kind)
		var mesh := artist.carve(kind,art)
		if mesh:
			_finish(mesh,artist.painting,artist.projection)
			_models[kind] = mesh
	if _models.has(kind):
		var model := MeshInstance3D.new()
		model.name = "carving"
		model.mesh = _models[kind]
		# These two carvings are authored against physical attachment points.
		if kind not in ["stirrup", "tether"]:
			var bounds := model.mesh.get_aabb()
			var factor := height/bounds.size.y
			model.scale = Vector3.ONE * factor
			model.position.y = -bounds.position.y*factor
		item.add_child(model)
		if kind in ["candle","candle_ink","cage","ink_desk","salt_ghostlight"]:
			var fire := Flame.new()
			var phase := fposmod(1.23*at.x+0.61*at.z+0.31*at.y,11.83)
			match kind:
				"ink_desk": fire.place(model,Vector3(0.278,0.763,-0.092),0.26,phase)
				"cage": fire.place(model,Vector3.UP*0.116,0.204,phase)
				"salt_ghostlight": fire.place(model,Vector3.UP*0.364,0.56,phase)
				_: fire.place(model,Vector3.ZERO,1.0,phase,height>=0.53)
			fires.append(fire)
	else:
		push_warning("No carving or original painting for '%s'." % kind)
	add_child(item)
	return item


func charge(item: Node3D, amount: float) -> void:
	var surface := item.get_node_or_null(^"carving") as MeshInstance3D
	if surface:
		surface.set_instance_shader_parameter(&"charge",clampf(amount,0.0,1.0))

func breathe(dt: float, feet := Vector3.INF, velocity := Vector3.ZERO) -> void:
	clock += dt
	for i in range(fires.size()-1,-1,-1):
		var fire := fires[i]
		if not is_instance_valid(fire):
			fires.remove_at(i)
			continue
		var carving := fire.get_parent() as MeshInstance3D
		var distance := 6.0 if feet==Vector3.INF else fire.global_position.distance_to(feet)
		if distance>38.0 or not fire.is_visible_in_tree():
			continue
		var wake := Vector2.ZERO
		if distance<2.7 and velocity.length_squared()>0.05:
			var draft := carving.global_basis.orthonormalized().transposed()*velocity
			wake = Vector2(draft.x,draft.z).limit_length(6)*0.067*(1-smoothstep(0.38,2.7,distance))
		fire.slip = fire.slip.lerp(wake,1.0-exp(-6.53*dt))
		fire.animate(clock,fire.slip,fire.draft)
		carving.set_instance_shader_parameter(&"ember",Vector3(clock+fire.phase,fire.size,fire.draft))
