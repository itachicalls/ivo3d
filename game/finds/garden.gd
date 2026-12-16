extends "res://finds/margin.gd"

const ORDER := [1,2,0]
var bells := []
var lamps := []
var notes := 0
var bridge:StaticBody3D

func build() -> void:
	if w.room == "descent":
		leave("score",Vector3(3.8,0,1.2))
		var frame := Stitch.new()
		var rail := Vector3(5,3.6,-5.5)
		frame.wire([rail+Vector3.BACK*4.5,rail+Vector3.FORWARD*4.5],0.08,Stitch.BRONZE)
		for side:float in [-1,1]:
			var top := rail+Vector3.BACK*side*4.5
			var foot := top+Vector3(0.42,-3.6,0)
			frame.tube([foot,foot+Vector3.UP*0.42,top+Vector3(0.42,-0.63,0),top],
				[0.19,0.13,0.07,0.09],Stitch.BRONZE,9)
			frame.bead(top,0.16,0.26,Stitch.GOLD,0.52)
		for i in 3:
			var foot := Vector3(5,0,-2.2-3.3*i)
			var h:float = [0.25,1.44,0.81][i]
			frame.wire([foot+Vector3.UP*3.6,foot+Vector3.UP*(h+0.83)],0.025,Stitch.GOLD)
			var bell = w.prop("bell",foot+Vector3.UP*h,0.92)
			bells.append(bell)
			lamps.append(w.light(foot+Vector3.UP*h,"efbd66",0.34,2.4))
			mark(foot,0.5)
			w.hit(bell,ring.bind(i),2.45)
		frame.hang(self,"RainScale")
		if w.f.get("garden_tuned",false):
			notes = 3
		_color()
	else:
		# The eastern fork crosses the first vine gap obliquely. Its last
		# step rejoins the next checkpoint; the original swing is unchanged.
		bridge = w.bank(Vector3(7,0.92,-41.1),Vector2(4.2,4),true)
		w.bank(Vector3(5.24,0,-37.5),Vector2(1.18,2.9))
		w.bank(Vector3(8,1.78,-46.4),Vector2(4.3,4.4))
		w.bank(Vector3(6.7,0.91,-51.6),Vector2(4.4,4.2))
		var tuned:bool = w.f.get("garden_tuned",false)
		w.art.remember(bridge,1.0 if tuned else 0.18)
		leave("clasp",Vector3(8,1.78,-46.4),tuned)
		if not tuned:
			var reed = w.prop("chime",Vector3(3.9,0,-35.2),1.64)
			w.ask(reed,"The silent trellis",func(): w.say(["One string runs back to three bells in the Descent."]))

func ring(_kind:String,i:int) -> void:
	if notes == 3:
		return
	if not owns("score"):
		w.note("A scrap of music lies at the near end of the rail.")
		return
	notes = notes+1 if i==ORDER[notes] else (1 if i==ORDER[0] else 0)
	w.sound(["bell","verger_bell","mirror"][i],bells[i].position)
	_color()
	if notes == 3:
		w.set_flag("garden_tuned")
		w.note("In the Glade, a branch unfolds east of the first vine.",5)
	else:
		w.note("Rain falls from mouth to mouth.   %d / 3"%notes,1.3)

func _color() -> void:
	for i in 3:
		lamps[i].light_energy = 2.0 if ORDER.find(i)<notes else 0.32

func tick(_dt:float) -> void:
	if not bells.is_empty():
		if notes < 3 and w.near(Vector3(5,0,-5.5),5.0):
			w.hint("Strike the bells from highest to lowest." if owns("score") else "Find the score at the end of the rail.")
		if not w.g.book.options.reduced_motion:
			for i in 3:
				bells[i].rotation.z = sin(w.time*4+i)*lamps[i].light_energy*0.065
