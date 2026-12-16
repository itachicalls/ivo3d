extends "res://finds/margin.gd"
## Counterweighted cradle, reachable after lending the second leap. A
## call cord at floor level is always available, even after a revision.
const PAN := Vector3(-5.99,0,-34.1)
const LOAD := Vector3(-5.99,0,-29.8)
const HIGH := Vector3(-6.05,3.25,-38.75)
var deck:StaticBody3D
var crib:Node3D
var pear:Node3D
var cords := []
var lift := 0.0
var raised := false
var lever:Node3D
var light:OmniLight3D

func build() -> void:
	w.bank(Vector3(-5.15,1.08,-11.85),Vector2(3.46,4))
	leave("weight",Vector3(-5.15,1.08,-11.85))
	deck = w.art.floor_piece(PAN,Vector2(3.8,3.8))
	var brass := Stitch.new()
	brass.rosette(Vector3.UP*0.045,1.45)
	brass.hang(deck,"Seat")
	crib = w.prop("nursery_crib",LOAD,1.86)
	pear = w.prop("fruit_dark",LOAD+Vector3.UP*0.82,0.65)
	pear.reparent(crib)
	pear.visible = w.f.get("pear_seated",false)
	for side:float in [-1,1]:
		var line := Stitch.new()
		for z in [PAN.z,LOAD.z]:
			var point := Vector3(PAN.x+side*1.72,0,z)
			line.wire([point,point+Vector3.UP*9.0],0.03,Stitch.GOLD)
			cords.append(line.hang(self,"CradleCord"))
	lever = w.prop("ring_gold",PAN+Vector3(-1.14,0.71,0),0.72)
	lever.reparent(deck)
	w.ask(lever,"Balance the two cradles",balance,2.09)
	var recall = w.prop("chime",Vector3(-3.75,0,-37.1),1.5)
	w.ask(recall,"Call the cradle down",lower,1.73)
	w.bank(HIGH,Vector2(3.45,4.08))
	light = w.light(LOAD+Vector3.UP,"ffa254",1.05,4.3)
	leave("measure",HIGH,w.f.get("cradle_risen",false))

func balance() -> void:
	if not owns("weight"):
		w.note("A pear of lead, left on a shelf near the first crib.")
		return
	if not w.p.is_on_floor() or not w.near(deck.position,1.82):
		w.note("Stand inside the brass flower.")
		return
	if not pear.visible:
		pear.show()
		w.set_flag("pear_seated")
	w.sound("bell",deck.position)
	raised = not raised

func lower() -> void:
	raised = false
	w.sound("verger_bell",PAN)

func retry() -> void:
	raised = false

func tick(dt:float) -> void:
	lift = move_toward(lift,1 if raised else 0,dt*0.37)
	var height := 3.25*smoothstep(0,1,lift)
	carry(deck,PAN+Vector3.UP*height,Vector2(1.92,1.92))
	crib.position = LOAD+Vector3.UP*(3.25-height)
	light.position = crib.position+Vector3.UP
	for i in 4:
		var y:float = deck.position.y if i%2==0 else crib.position.y
		cords[i].position.y = y
		cords[i].scale.y = (9.0-y)/9.0
	if lift>=1 and not w.f.get("cradle_risen",false):
		w.set_flag("cradle_risen")
		reveal("measure")
		w.note("A length of red thread, behind you on the shelf.")
