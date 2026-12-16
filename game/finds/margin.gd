extends Node3D
## A side path belongs to this visit. Only acquired objects and irreversible
## changes live in the profile. No deferred callbacks outlive the room.
const Pockets = preload("res://book/pockets.gd")
const Stitch = preload("res://chapters/home_stitch.gd")
var w
var items := {}
var lights := {}

func setup(stage) -> void:
	w = stage
	build()

func build() -> void:
	pass

func retry() -> void:
	pass

func tick(_dt:float) -> void:
	pass

func owns(id:String) -> bool:
	return Pockets.has_item(w.f,id)

func mark(at:Vector3, radius:=0.68) -> void:
	var stamp := Stitch.new()
	stamp.rosette(Vector3.UP*0.038,radius)
	stamp.hang(self,"Needlework",at)

func leave(id:String, at:Vector3, available:=true) -> void:
	if owns(id):
		return
	var data:Array = Pockets.OBJECTS[id]
	mark(at)
	var obj:Node3D = w.prop(data[2],at+Vector3.UP*0.35,0.78)
	items[id] = obj
	lights[id] = w.light(at+Vector3.UP*1.01,"ffc57c",1.2,3.25)
	obj.visible = available
	lights[id].visible = available
	w.ask(obj,"Keep   ·   "+data[0],take.bind(id),1.7)

func reveal(id:String) -> void:
	if items.has(id) and not items[id].visible:
		items[id].show()
		lights[id].show()
		w.sound("shard_take",items[id].position)

func take(id:String) -> void:
	if owns(id) or not items.has(id) or not items[id].visible:
		return
	var at:Vector3 = items[id].position
	w.forget(items[id])
	items[id].queue_free()
	lights[id].queue_free()
	items.erase(id)
	lights.erase(id)
	w.f["found_"+id] = true
	w.refresh_pockets()
	var entry:Array = Pockets.OBJECTS[id]
	var lines := [entry[0]+"   ·   "+entry[3],entry[4]]
	var link := Pockets.entry(w.f,id)
	if link != "":
		lines.append(link)
		match Pockets.links(w.f).size():
			2: lines.append("Two pairs. The lantern now recovers faster in the dark.")
			4: lines.append("Four pairs. Every fourth glint now mends the mask.")
	w.save()
	w.sound("page",at)
	w.say(lines,at+Vector3.UP*0.48,func(): w.note("Kept in the field journal   ·   Pause to inspect"))

func step(dt:float) -> void:
	if not w.g.book.options.reduced_motion:
		for id in items:
			var obj:Node3D = items[id]
			if obj.visible:
				obj.rotation.y = 0.36*sin(w.time*1.4+obj.position.z)
				lights[id].light_energy = 1.24+0.3*sin(w.time*2.2)
	tick(dt)

func carry(deck:StaticBody3D, dest:Vector3, half:Vector2) -> void:
	var local:Vector3 = w.p.position-deck.position
	if w.p.is_on_floor() and absf(local.y)<0.09 and absf(local.x)<=half.x and absf(local.z)<=half.y:
		w.p.position += dest-deck.position
	deck.position = dest
