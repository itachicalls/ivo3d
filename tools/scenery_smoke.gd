extends SceneTree
## Optional post-import test. Supply game/ as the project and this file as
## the script. Checks the assembled geometry, not just the source constants.
const Orchard := preload("res://scenery/orchard.gd")
var failures := 0


func _initialize() -> void:
	_run.call_deferred()


func _check(ok: bool, detail: String) -> void:
	if not ok:
		failures += 1
		push_error(detail)


func _run() -> void:
	_check(Orchard.ROOMS.size() == 15, "Expected fifteen painted rooms")
	for id: String in Orchard.ROOMS:
		var room := Orchard.new()
		root.add_child(room)
		var rise := 14.0 if id in ["canopy", "loft"] else (-6.0 if id == "descent" else 0.0)
		room.build(id, 45, 14, rise)
		room.dress(Vector3.ZERO, Vector2(7, 6))
		room.dress(Vector3(0, rise, -45), Vector2(5, 5))
		await process_frame
		var count := 0
		var sunlight := 0
		var environments := 0
		for child in room.get_children():
			if child is WorldEnvironment:
				environments += 1
				_check(child.environment.sky != null, id + ": missing sky")
			if child is Light3D and child.shadow_enabled:
				sunlight += 1
			_check(not (child is CollisionObject3D), id + ": decorative collision")
			if not child is MeshInstance3D:
				continue
			var mesh: Mesh = child.mesh
			if mesh == null:
				_check(false, id + ": missing " + str(child.name))
				continue
			count += mesh.get_surface_count()
			if child.name not in [&"East", &"West"]:
				continue
			var points: PackedVector3Array = mesh.surface_get_arrays(0)[Mesh.ARRAY_VERTEX]
			_check(points.size() > 100, id + ": empty wing")
			for point in points:
				if not point.is_finite() or (absf(point.x) < 7 and point.z >= -49 and point.z <= 4):
					_check(false, id + ": invalid wing vertex " + str(point))
					break
		_check(count >= 5 and count <= 7, id + ": unexpected surface count " + str(count))
		_check(sunlight == 1 and environments == 1, id + ": invalid light rig")
		room.free()
	print("Scenery smoke failures: ", failures)
	quit(1 if failures > 0 else 0)
