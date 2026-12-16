extends "res://finds/margin.gd"

const NEAR := Vector3(-5.67,0.02,-13.7)
const FAR := Vector3(-5.67,0.02,-19.25)
var deck:StaticBody3D
var cage:Node3D
var clock := 0.0
var moving := false
var stop := 0
var bell:Node3D

func build() -> void:
	w.bank(Vector3(-4.9,1.2,-1.5),Vector2(3.8,3.8))
	leave("tongue",Vector3(-5,1.2,-1.5))
	cage = w.prop("cage",Vector3(-6,0,-10.4),2.1)
	w.ask(cage,"Repair the ferryman’s cage",repair,2.1)
	deck = w.art.floor_piece(NEAR,Vector2(3.72,3.4))
	var keel := Stitch.new()
	keel.rosette(Vector3.UP*0.035,1.3)
	for x:float in [-1.65,1.65]:
		keel.wire([Vector3(x,0,-1.5),Vector3(x,0.57,0),Vector3(x,0,1.5)],0.045,Stitch.GOLD)
	keel.hang(deck,"Gunwales")
	bell = w.prop("bell",NEAR+Vector3(-1.27,0.18,0),0.8)
	bell.reparent(deck)
	w.bank(Vector3(-7.75,0.82,-23.5),Vector2(3.5,4.6))
	leave("steps",Vector3(-8.1,0.82,-23.65),w.f.get("ferry_crossed",false))
	if w.f.get("ferry_repaired",false):
		start()

func repair() -> void:
	if not owns("tongue"):
		w.note("The bell has no tongue. Search the raised bank behind the Verger.")
		return
	w.set_flag("ferry_repaired")
	w.sound("bell",cage.position)
	w.note("Board the little ferry. The brass rails rise on the downbeat.")
	start()

func start() -> void:
	w.forget(cage)
	w.prop("chime",cage.position+Vector3.UP*0.32,0.81)
	w.light(cage.position+Vector3.UP,"75e0d5",1.4,3.9)
	moving = true

func tick(dt:float) -> void:
	if not moving:
		return
	clock = fposmod(clock+dt,12.0)
	var progress := smoothstep(2.6,5.9,clock)-smoothstep(8.6,11.9,clock)
	var dest := NEAR.lerp(FAR,progress)
	dest.y += sin(progress*PI)*0.43
	carry(deck,dest,Vector2(1.89,1.73))
	bell.rotation.z = sin(clock*4.8)*0.24
	var dock := 1 if progress>=1 else (-1 if progress<=0 else 0)
	if dock!=0 and dock!=stop and w.near(dest,7):
		w.sound("verger_bell",dest)
	stop = dock
	if dock==1 and w.p.is_on_floor() and w.near(dest,1.86) and not w.f.get("ferry_crossed",false):
		w.set_flag("ferry_crossed")
		reveal("steps")
		w.note("A little heel in the salt, above the west landing.")
