extends Node

# Render the same approach from a playable camera in each room.
# This tour positions the keeper. It is not traversal coverage.
const MARKS := {
	"conservatory":Vector3.ZERO, "descent":Vector3(0,0,-4),
	"glade":Vector3(0,0,-4), "tombs":Vector3(0,0,-35.4),
	"bridge":Vector3(0,0,-1.8),"pear":Vector3(0,0,-10),
	"weir":Vector3.ZERO,"nave":Vector3(-1,5,-31),
	"loft":Vector3.ZERO,"choir":Vector3(0,0,-38.6),
	"ink":Vector3(0,0,-6),"ribs":Vector3(0,0,-56.5),
	"salt":Vector3(0,0,-38.2),"nursery":Vector3(0,0,-2),
	"canopy":Vector3.ZERO
}
var game
var folder := ProjectSettings.globalize_path("res://../review/")

func run(root) -> void:
	if not "--tour" in OS.get_cmdline_user_args():
		return
	game = root
	DirAccess.make_dir_recursive_absolute(folder)
	await frames(24)
	await capture("title")
	game.profile.begin()
	game.profile.flags.merge({"met_maren":true,"prologue_seen":true,"moth_burst":true})
	for id in MARKS:
		if id == "weir":
			game.profile.flags.cinder_following = true
		game.travel(id)
		await frames(66)
		if game.stage == null or game.stage.room != id:
			push_error("Failed to enter " + id)
			await _finish(1)
			return
		game.p.reset_at(MARKS[id]+Vector3.UP*0.02)
		await frames(12)
		await capture(id)
		if id == "conservatory":
			game.command("resume")
			game._pause()
			await frames(15)
			await capture("pause")
			game.command("resume")
			game.p.camera.turn(Vector2(PI/0.0026,0),0.016,1,false)
			await frames(8)
			await capture("keeper")
	await _finish(0)

func _finish(code: int) -> void:
	# The tour starts as a child of the game. Outlive its audio players so
	# the real-time mixer can retire playbacks even under --fixed-fps.
	var tree := get_tree()
	reparent(tree.root)
	game.queue_free()
	game = null
	for mix in 6:
		await tree.process_frame
		OS.delay_msec(20)
	if code == 0:
		print("TOUR_OK ", MARKS.size())
	tree.quit(code)

func frames(n:int) -> void:
	for i in n:
		await get_tree().physics_frame

func capture(id:String) -> void:
	await RenderingServer.frame_post_draw
	var image := get_viewport().get_texture().get_image()
	if image.save_png(folder + id + ".png") != OK:
		push_error("Cannot write " + id)
	print("REVIEW ",id,"  draws=",Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME),
		" primitives=",Performance.get_monitor(Performance.RENDER_TOTAL_PRIMITIVES_IN_FRAME))
