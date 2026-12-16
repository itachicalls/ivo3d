extends "res://finds/margin.gd"
## Three type wheels share an axle. Turning one advances its right neighbour.
const TINT := ["57e3de","ffbb45","bd65fc"]
const WORD := ["sea","honey","plum"]
const ANSWER := [2,1,0]
var wheels := [0,1,2]
var lenses := []
var fires := []
var steps := []
var fixed := false
var source:Node3D

func build() -> void:
	leave("blot",Vector3(-5.2,0,-3.1))
	for i in 3:
		var at := Vector3(5.65,0,-43.5-3.2*i)
		var lens = w.prop("mirror",at,1.6)
		mark(at,0.82)
		lenses.append(lens)
		fires.append(w.light(at+Vector3(0,1,0.35),TINT[i],2.1,2.85))
		steps.append(w.bank(Vector3(6,0.72+0.84*i,-53.7-3.5*i),Vector2(3.3,3.35),true))
	source = w.prop("lantern",Vector3(3.72,0,-51),1.1)
	fixed = w.f.get("type_set",false)
	if fixed:
		wheels = ANSWER.duplicate()
	else:
		w.beam(source,"Print the reflected line",0.75,print_line,2.65)
	leave("hem",Vector3(6,2.4,-60.7),w.f.get("margin_erased",false))
	if fixed:
		summon()
	show_type()

func summon() -> void:
	if not w.f.get("margin_erased",false):
		w.foe("erratum",Vector3(4.62,1.76,-54.6),"margin_erased")

func show_type() -> void:
	for i in 3:
		var lens:Node3D = lenses[i]
		w.forget(lens)
		fires[i].light_color = Color(TINT[wheels[i]])
		if not fixed:
			w.ask(lens,"Turn type %d   ·   %s   ·   turns the next too"%[i+1,WORD[wheels[i]]],turn.bind(i),1.95)
		w.art.remember(steps[i],1.0 if fixed else 0.18)

func turn(i:int) -> void:
	for slot in [i,(i+1)%3]:
		wheels[slot] = (wheels[slot]+1)%3
	w.sound("mirror",lenses[i].position)
	show_type()
	var letters := PackedStringArray()
	for index in wheels:
		letters.append(WORD[index])
	w.note("   ·   ".join(letters)+"     /     Light the press to print.",3)

func print_line() -> void:
	if not owns("blot"):
		w.note("The blotter is on the near bank, west of the little desk.")
		return
	if wheels!=ANSWER:
		w.sound("ui_back")
		w.note("The pattern runs backwards. From the desk: plum, honey, sea.")
		return
	fixed = true
	w.forget(source)
	w.set_flag("type_set")
	w.sound("span",source.position)
	show_type()
	summon()

func tick(dt:float) -> void:
	if fixed and w.f.get("margin_erased",false):
		reveal("hem")
	for i in 3:
		var lens:Node3D = lenses[i]
		var goal := float(wheels[i]-1)*0.64
		lens.rotation.y = move_toward(lens.rotation.y,goal,dt*3.2)
