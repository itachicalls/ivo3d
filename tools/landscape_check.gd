extends SceneTree

## Runtime geometry smoke test. From project root:
## godot --headless --path game --script ../tools/landscape_check.gd
## One continuous sample bank per room: counts exclude chapter-specific props.

func _initialize() -> void:
	_check.call_deferred()

func _check() -> void:
	var orchard := load("res://scenery/orchard.gd") as GDScript
	var stage := load("res://run/stage.gd") as GDScript
	if not orchard.can_instantiate():
		quit(1)
		return
	var dimensions := {
		"conservatory": [21, 34, 2], "descent": [84, 19, -1.6], "glade": [100, 23, 0],
		"tombs": [84, 34, 2.2], "bridge": [56, 18, 0], "pear": [36, 24, 0],
		"weir": [59, 20, 0], "nave": [64, 21, 11.9], "loft": [53, 21, 0], "choir": [61, 22, 3.9],
		"ink": [64, 20, 0], "ribs": [80, 20, 0], "salt": [60, 20, 0], "nursery": [60, 20, 0],
		"canopy": [109, 25, 21.6],
	}
	for id in dimensions:
		var size: Array = dimensions[id]
		var room = orchard.new()
		root.add_child(room)
		var extension: float = stage.CHANNEL_LENGTH if id in stage.CROSSINGS else 0.0
		room.build(id, size[0], size[1], size[2], extension)
		room.dress(Vector3.ZERO, Vector2(mini(14, size[1]), size[0]+extension))
		await process_frame
		var tris := 0
		var batches := 0
		for piece in room.get_children():
			assert(not piece is CollisionObject3D)
			if piece is WorldEnvironment:
				assert(not piece.environment.glow_enabled)
				assert(piece.environment.ssr_enabled == (id in ["weir", "nave", "loft", "choir"]))
			if piece is MeshInstance3D and piece.mesh:
				batches += piece.mesh.get_surface_count()
				for surface in piece.mesh.get_surface_count():
					var arrays: Array = piece.mesh.surface_get_arrays(surface)
					tris += arrays[Mesh.ARRAY_INDEX].size() / 3
					for v: Vector3 in arrays[Mesh.ARRAY_VERTEX]:
						assert(v.is_finite())
		print(id, ": ", batches, " surfaces, ", tris, " triangles")
		assert(batches >= 6 and batches <= 7 and tris < 170000)
		room.free()
	print("LANDSCAPE_OK ",dimensions.size()," rooms including ",stage.CROSSINGS.size()," full-length extensions")
	quit()
