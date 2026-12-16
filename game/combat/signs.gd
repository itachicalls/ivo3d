extends Node3D
## All transient marks use the encounter clock, including the last few
## fragments after the room falls quiet. No lights, timers or tweens.

const GLASS := Color("98ede9")
const GOLD := Color("ffd08a")
const ROSE := Color("ff8376")
const PEARL := Color("fff3db")
const Brush = preload("res://scenery/brush.gd")
const X := Vector3.RIGHT
const Y := Vector3.UP
const Z := Vector3.BACK
static var _scatter: ArrayMesh
static var _thread: ArrayMesh

var _inks := {}
var _ring := TorusMesh.new()
var _chip := PrismMesh.new()
var _fading: Dictionary[MeshInstance3D,float] = {}
var _retiring: Dictionary[Node3D,float] = {}
var _cut: Node3D
var _cut_age := 0.0
var _cut_length := 0.0
var _side := 1.0


func _init() -> void:
	_ring.inner_radius = 0.94
	_ring.outer_radius = 1.0
	_ring.rings = 40
	_ring.ring_segments = 6
	_chip.size = Vector3.ONE


func _mark(host: Node3D, mesh: Mesh, color: Color) -> MeshInstance3D:
	if not _inks.has(color):
		var ink := StandardMaterial3D.new()
		ink.albedo_color = color
		ink.emission_enabled = true
		ink.emission = color
		ink.emission_energy_multiplier = 1.55
		ink.roughness = 0.34
		_inks[color] = ink
	var mark := MeshInstance3D.new()
	mark.mesh = mesh
	mark.material_override = _inks[color]
	mark.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	host.add_child(mark)
	return mark


func _group(at: Vector3) -> Node3D:
	var root := Node3D.new()
	add_child(root)
	root.global_position = at
	return root


# Two tapered brushstrokes describe the swing plane, with a fine break
# between the porcelain edge and its warm afterimage.
func _crescent(radius: float, weight: float) -> ArrayMesh:
	var vertices := PackedVector3Array()
	var indices := PackedInt32Array()
	for i in 25:
		var angle := lerpf(-1.23, 1.23, i / 24.0)
		var width := weight * sin(PI * i / 24.0)
		var out := Vector3(sin(angle), 0.0, cos(angle))
		vertices.append(out * radius)
		vertices.append(out * (radius - width) + Vector3.UP * width * 0.45)
		if i > 0:
			var n := 2 * i
			indices.append_array([n - 2, n, n - 1, n - 1, n, n + 1])
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = vertices
	arrays[Mesh.ARRAY_INDEX] = indices
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	return mesh


func sweep(combo: int, at: Vector3, facing: Vector3) -> void:
	if not _cut:
		_cut = _group(at)
		for i in 2:
			var ribbon := _mark(_cut, _crescent(1.0 - i * 0.11, 0.065 - i * 0.045), PEARL if i == 0 else GOLD)
			var ink := ribbon.material_override.duplicate() as StandardMaterial3D
			ink.cull_mode = BaseMaterial3D.CULL_DISABLED
			ribbon.material_override = ink
	_cut_age = 0.0
	_cut_length = 0.24 if combo == 2 else 0.17
	_side = -1.0 if combo == 1 else 1.0
	_cut.global_position = at
	_cut.rotation = Vector3(0.0, atan2(facing.x, facing.z), 0.0)
	_cut.rotate_object_local(Vector3.BACK, _side * 0.31)
	_cut.show()
	_cut.scale = Vector3.ONE * 0.35
	_cut.reset_physics_interpolation()


func tell() -> Node3D:
	var root := _group(Vector3.ZERO)
	root.hide()
	_mark(root, _ring, ROSE)
	# Inward-pointing teeth gather against a fixed rim. The longest tooth
	# indicates the committed direction, even if Ivo runs past the hunter.
	for i in 6:
		var point := _mark(root, _chip, PEARL if i == 0 else ROSE)
		point.rotation = Vector3(-PI * 0.5, i * TAU / 6.0, 0.0)
		point.scale = Vector3(0.13, 0.46 if i == 0 else 0.2, 0.04)
	return root


func warning(root: Node3D, at: Vector3, direction: Vector3, charge: float, radius: float) -> void:
	root.show()
	root.global_position = at
	root.rotation.y = atan2(direction.x, direction.z)
	root.get_child(0).scale = Vector3(radius, 1.1, radius)
	for i in 6:
		var tooth := root.get_child(i + 1) as Node3D
		tooth.position = Vector3.BACK.rotated(Vector3.UP, i * TAU / 6.0) * (radius + 0.55 * (1.0 - charge))
		tooth.position.y = 0.04 + 0.13 * (1.0 - charge)


func gust(at: Vector3) -> Node3D:
	# Choir wind carries, but does not hurt. Keep it distinct from a shot.
	if not _thread:
		var brush := Brush.new()
		brush.tube([-Z*0.98, -Z*0.62+Y*0.22, -Z*0.22+Y*0.19, Z*0.05, Z*0.32-Y*0.03],
			[0.001,0.043,0.065,0.037,0.002], PEARL)
		_thread = brush.bake()
	var thread := _mark(self,_thread,GLASS)
	thread.global_position = at
	return thread


func retire(portrait:Node3D) -> void:
	_retiring[portrait] = 0.46


static func _inlay() -> ArrayMesh:
	var brush := Brush.new()
	for i in 17:
		var hue := Color.WHITE if i%3 == 0 else Color.BLACK
		var width := 0.038 if i%2 == 0 else 0.026
		brush.tube([-X*0.145,-X*0.032+Y*0.013,X*0.042,X*0.137],
			[0.001,width,0.68*width,0.001],hue,4,float(i))
		brush.panel(X*0.018,0.55*X+Z*0.017,X,0.55*X-Z*0.017,hue,i,1.0)
	for i in 5:
		var path := PackedVector3Array()
		var radii := PackedFloat32Array()
		for j in 15:
			var t := j/14.0
			var angle := (i + t*0.86)*TAU/5.0
			path.append(Vector3(cos(angle),0.064*sin(angle*3.0),sin(angle)))
			radii.append(0.001+0.016*sin(PI*t))
		var start := brush.finish.size()
		brush.tube(path,radii,Color.BLACK,5)
		for j in range(start,brush.finish.size()):
			brush.finish[j].y = 2.0
	var mesh := brush.bake()
	var ink := ShaderMaterial.new()
	ink.shader = preload("res://combat/scatter.gdshader")
	mesh.surface_set_material(0,ink)
	return mesh


func burst(at: Vector3, color: Color, size: float = 1.0, ward: Vector3 = Vector3.ZERO) -> void:
	if not _scatter:
		_scatter = _inlay()
	var mark := MeshInstance3D.new()
	mark.mesh = _scatter
	mark.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mark.custom_aabb = AABB(Vector3.ONE*-1.4,Vector3.ONE*2.8)
	mark.set_instance_shader_parameter(&"tint",color)
	mark.set_instance_shader_parameter(&"progress",0.0)
	add_child(mark)
	mark.global_position = at
	var normal := Y if ward.is_zero_approx() else ward.normalized()
	mark.quaternion = Quaternion(Y,normal)
	mark.scale = Vector3.ONE*size
	_fading[mark] = 0.0


func tick(dt: float) -> void:
	for node in _retiring.keys():
		_retiring[node] -= dt
		if _retiring[node] <= 0.0:
			_retiring.erase(node)
			node.queue_free()
	if _cut and _cut.visible:
		_cut_age += dt
		var fraction := minf(1.0, _cut_age / _cut_length)
		_cut.visible = fraction < 1.0
		var radius := (2.25 if _cut_length > 0.2 else 1.85) * (0.2 + 0.8 * smoothstep(0.0, 0.62, fraction))
		_cut.scale = Vector3.ONE * radius
		for ribbon: Node3D in _cut.get_children():
			ribbon.rotation.y = _side * (fraction - 0.55) * 1.42
			ribbon.scale.x = maxf(0.01, sin(fraction * PI))
	for effect in _fading.keys():
		var u: float = _fading[effect] + dt / 0.47
		if u >= 1.0:
			effect.queue_free()
			_fading.erase(effect)
		else:
			_fading[effect] = u
			effect.set_instance_shader_parameter(&"progress",u)
