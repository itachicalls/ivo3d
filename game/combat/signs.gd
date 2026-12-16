extends Node3D
## All transient marks use the encounter clock, including the last few
## fragments after the room falls quiet. No lights, timers or tweens.

const GLASS := Color("98ede9")
const GOLD := Color("ffd08a")
const ROSE := Color("ff8376")
const PEARL := Color("fff3db")

var _inks := {}
var _ring := TorusMesh.new()
var _chip := PrismMesh.new()
var _fading: Array[Dictionary] = []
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


func crown(at: Vector3) -> Node3D:
	var root := _group(at)
	for i in 3:
		var mote := _mark(root, _chip, GOLD)
		mote.position = Vector3.BACK.rotated(Vector3.UP, TAU * i / 3.0) * 0.28
		mote.scale = Vector3(0.068, 0.17, 0.065)
		mote.rotation.z = 0.34
	return root


func shard(at: Vector3, friendly: bool) -> Node3D:
	var root := _group(at)
	for i in 4:
		var fleck := _mark(root, _chip, PEARL if i == 0 else (GOLD if friendly else ROSE))
		var width := (0.155 if friendly else 0.23) * (1.0 - i * 0.22)
		fleck.scale = Vector3(width, width, 0.38 - 0.07 * i)
		fleck.rotation.z = i * 1.2
		fleck.position.z = -0.21 * i
	return root


func roots(at: Vector3) -> Node3D:
	var root := _group(at)
	for i in range(-3, 4):
		var thorn := _mark(root, _chip, ROSE if i % 2 else PEARL)
		thorn.position = Vector3(i * 0.23, 0.18, -0.025 * i * i)
		thorn.scale = Vector3(0.13, 0.52 - 0.03 * absf(i), 0.12)
		thorn.rotation = Vector3(0.4, 0.0, -0.13 * i)
	return root


func burst(at: Vector3, color: Color, size: float = 1.0, ward: Vector3 = Vector3.ZERO) -> void:
	var root := _group(at)
	if not ward.is_zero_approx():
		root.quaternion = Quaternion(Vector3.UP, ward.normalized())
	_mark(root, _ring, color)
	for i in 8:
		var chip := _mark(root, _chip, color if i % 3 else PEARL)
		chip.rotation = Vector3(i * 0.7, i * 2.4, i * 1.7)
		chip.scale = Vector3(0.055, 0.22, 0.043)
	_fading.append({"node": root, "age": 0.0, "size": size})


func tick(dt: float) -> void:
	if _cut and _cut.visible:
		_cut_age += dt
		var fraction := minf(1.0, _cut_age / _cut_length)
		_cut.visible = fraction < 1.0
		var radius := (2.25 if _cut_length > 0.2 else 1.85) * (0.2 + 0.8 * smoothstep(0.0, 0.62, fraction))
		_cut.scale = Vector3.ONE * radius
		for ribbon: Node3D in _cut.get_children():
			ribbon.rotation.y = _side * (fraction - 0.55) * 1.42
			ribbon.scale.x = maxf(0.01, sin(fraction * PI))
	for index in range(_fading.size() - 1, -1, -1):
		var effect := _fading[index]
		var root: Node3D = effect.node
		effect.age += dt
		var u: float = effect.age / 0.42
		if u >= 1.0:
			root.queue_free()
			_fading.remove_at(index)
			continue
		var span: float = effect.size * (0.1 + u * (2.0 - u))
		root.get_child(0).scale = Vector3(span, 1.3 * (1.0 - u), span)
		root.get_child(0).visible = u < 0.65
		for i in 8:
			var chip := root.get_child(i + 1) as Node3D
			chip.position = Vector3.BACK.rotated(Vector3.UP, i * 2.4) * span * (0.7 + i * 0.06)
			chip.position.y = u * (1.8 + 0.14 * i - 2.9 * u) * effect.size
			chip.rotate_y(dt * 9.0)
			chip.scale = Vector3(0.055, 0.22, 0.043) * (1.0 - u) * effect.size
