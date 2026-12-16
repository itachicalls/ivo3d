extends SceneTree
## Run after import: godot --headless --path game --script ../tools/atelier_check.gd
## Check the same material maps and texture import paths as the release.
## For the Forward+ contact sheet, omit --headless and append -- --plate.

const Studio = preload("res://atelier/objects.gd")


func _initialize() -> void:
	call_deferred("_check")


func _check() -> void:
	var studio := Studio.new()
	root.add_child(studio)
	var center := Vector3(2,3.5,7)
	var size := Vector2(4.25,3.75)
	for key in Studio.Banks.PALETTES:
		studio.room = key
		var platform := studio.floor_piece(center,size,true)
		assert(platform.position == center and platform.collision_layer == 0)
		var collision := platform.get_child(1) as CollisionShape3D
		var box := collision.shape as BoxShape3D
		assert(box.size.x == size.x and box.size.z == size.y)
		assert(is_zero_approx(collision.position.y+box.size.y*0.5))
		var carving := platform.get_child(0) as MeshInstance3D
		var original := carving.mesh
		assert(original.get_surface_count() == 1)
		for value in [0.58,0.580001,1.0,0.0]:
			studio.remember(platform,value)
			assert(platform.collision_layer == (1 if value>0.58 else 0))
			assert(carving.mesh == original)
		platform.free()
		var ordinary := studio.floor_piece(center,size)
		assert(ordinary.collision_layer == 1 and ordinary.get_child(0).mesh == original)
		ordinary.free()
	var kinds := Studio.CARVINGS + ["pane_name","pane_keeper","pane_lamp","coat","letter","mural"]
	for kind in kinds:
		var item := studio.prop(kind,center,1.875)
		assert(item.position == center and item.get_child_count() == 1)
		var model := item.get_child(0) as MeshInstance3D
		var bounds := model.transform * model.get_aabb()
		# The keeper's grip and the unit-length suspension are authored in
		# socket space. Normalising either one to prop height breaks the rig.
		if kind in ["stirrup","tether"]:
			assert(model.transform.is_equal_approx(Transform3D.IDENTITY),kind)
			if kind=="stirrup":
				assert(bounds.has_point(Vector3.ZERO) and absf(bounds.size.x-0.232)<0.004,kind)
			else:
				assert(bounds.has_point(Vector3.UP*0.001) and bounds.has_point(Vector3.UP*0.999),kind)
				# Leaves and braid extend past the ferrules. Test the actual
				# socket vertices in the cord's end caps, not the leaf tips.
				var verts: PackedVector3Array = model.mesh.surface_get_arrays(0)[Mesh.ARRAY_VERTEX]
				assert(verts.count(Vector3.ZERO)==10 and verts.count(Vector3.UP)==10,kind)
		else:
			assert(is_zero_approx(bounds.position.y) and is_equal_approx(bounds.size.y,1.875),kind)
		assert(bounds.size.z > 0.001 and model.mesh.get_surface_count() == 1)
		var second := studio.prop(kind,center,0.75)
		assert(second.get_child(0).mesh == model.mesh)
		var other: MeshInstance3D = second.get_child(0)
		if kind in ["stirrup","tether"]:
			assert(other.transform.is_equal_approx(model.transform),kind)
		else:
			assert(is_equal_approx((other.transform*other.get_aabb()).size.y,0.75),kind)
		studio.charge(item,1.0)
		studio.charge(second,0.0)
		item.free()
		second.free()
	print("Atelier: ",Studio.Banks.PALETTES.size()," rooms, ",kinds.size()," carvings OK")
	if "--plate" in OS.get_cmdline_user_args():
		await _plate(studio)
	studio.free()
	quit()


func _plate(studio: Studio) -> void:
	var view := SubViewport.new()
	view.size = Vector2i(1600,1432)
	view.msaa_3d = Viewport.MSAA_4X
	view.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	root.add_child(view)
	studio.reparent(view)
	var camera := Camera3D.new()
	camera.projection = Camera3D.PROJECTION_ORTHOGONAL
	camera.size = 8.95
	camera.position = Vector3(0,0,24)
	var world := Environment.new()
	world.background_mode = Environment.BG_COLOR
	world.background_color = Color("221930")
	world.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	world.ambient_light_color = Color("e3d8fc")
	world.ambient_light_energy = 0.49
	camera.environment = world
	view.add_child(camera)
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-41,-32,0)
	sun.light_energy = 1.65
	sun.light_color = Color("ffeedb")
	view.add_child(sun)
	var subjects := ["pear","seed","mirror","arch","gate","vine",
		"ring","chime","bell","lantern","cage","candle",
		"fruit","fruit_dark","glint","shard","flower","wax_seal",
		"pressed_page","ink_desk","nursery_crib","coat","pane_name","pane_lamp"]
	for i in subjects.size():
		var item := studio.prop(subjects[i],Vector3((i%6-2.5)*1.65,2.83-floori(i/6.0)*1.67,0),1.35)
		item.rotation_degrees = Vector3(11,-16,0)
		if subjects[i]=="mirror":
			studio.charge(item,0.52)
	for i in 4:
		studio.room = ["bridge","salt","ribs","canopy"][i]
		var bank := studio.floor_piece(Vector3((i-1.5)*2.46,-3.15,0),Vector2(2.64,1.84),i==0)
		bank.rotation_degrees = Vector3(24,-14,0)
		bank.scale = Vector3.ONE*0.714
	for i in 6:
		await RenderingServer.frame_post_draw
	var result := view.get_texture().get_image().save_png("res://../tools/atelier_plate.png")
	assert(result == OK)
