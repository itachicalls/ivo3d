extends Node3D
## Folded vanes of a bellows. They grow out of the eyelid, but neither the
## pupil nor the face behind the dream is shown before the original ending.
const Stitch = preload("res://chapters/home_stitch.gd")
const X := Vector3.RIGHT
const Y := Vector3.UP
const Z := Vector3.BACK
const PETROL := Color("236378")
const VELVET := Color("281936")
const LIP := Color("df7271")
const HONEY := Color("ffcf7b")
const FOAM := Color("93e3dc")
var ribs := []
var clasps := []
var stems := []
var flames := []
var pulse:Node3D
var core:Node3D
var fall:Node3D
var gust:Node3D
var light:OmniLight3D
var daylight:DirectionalLight3D
var sky:Environment
var day_color:Color
var day_energy:float
var shadow := 0.0
var recoil := 0.0
var clock := 0.0

func build(w,eye:Vector3,at:Array) -> void:
	position = eye
	daylight = w.scenery.get_node("Skylight")
	day_color = daylight.light_color
	day_energy = daylight.light_energy
	sky = (w.scenery.find_children("*","WorldEnvironment",false,false)[0] as WorldEnvironment).environment
	for side:float in [-1,1]:
		for i in 7:
			var fan := Stitch.new()
			var tint := VELVET.lerp(PETROL,i/7.0)
			var span := 5.6-0.49*i
			var path := PackedVector3Array()
			for j in 29:
				var t := j/28.0
				var curl := sin(t*PI)
				var p := Vector3(side*span*t,0.58*curl+0.45*t*t,-1.55*curl)
				path.append(p)
				if j>0:
					var a := path[j-1]
					var breadth := (Y*0.67-Z*0.23)*curl
					fan.panel(a,p,p+breadth,a+breadth,tint,0.14)
				if j%3==1:
					fan.bead(p,0.042,0.074,HONEY,1.4)
					fan.blade(p,Vector3(side*0.38,0.58*curl+0.12,0.05),X*0.091,FOAM,0.51,0)
			fan.wire(path,0.044,HONEY,0.65)
			fan.blade(path[-1],Vector3(side*0.9,0.56,-0.18),Y*0.17,LIP,0.58,0)
			ribs.append(fan.hang(self,"Pleat",Vector3(side*0.25,1.03,-0.72)))
	var knot := Stitch.new()
	for i in 9:
		var u := X.rotated(Z,i*TAU/9)
		var v := u.cross(Z)
		knot.hoop(u*0.57,u*0.58,v*0.23,0.032,HONEY,0.88,36)
		knot.blade(u*0.15,u*0.85,v*0.175,LIP,0.52,0)
	knot.bead(Vector3.ZERO,0.33,0.68,VELVET,0.36,true,24)
	knot.wire([Y*0.44,Z*0.37,-Y*0.44],0.042,FOAM,1.9)
	core = knot.hang(self,"UnfinishedWord",Vector3(0,2.12,0.12))
	light = w.light(eye+Vector3(0,2,1),"ff9574",2.2,7.5)
	for i in 3:
		var pin := Stitch.new()
		pin.rosette(Y*0.054,0.97)
		for j in 3:
			var x := X.rotated(Y,j*TAU/3)
			pin.hoop(Y*0.85,x*0.38,Y*0.75,0.031,HONEY,1.13,36)
		pin.bead(Y*0.84,0.255,0.58,LIP,0.7,true,18)
		var local:Vector3 = at[i]-eye
		clasps.append(pin.hang(self,"Knot",local))
		flames.append(w.light(at[i]+Y*1.15,"ff9d60",1.3,3.15))
		var stem := Stitch.new()
		for j in 4:
			var cord := PackedVector3Array()
			for k in 25:
				var t := k/24.0
				var bow := Vector3(0.27*sin(j*1.64),1.0+0.18*j,0.23*cos(j*1.8))
				cord.append((local+Y*1.4).lerp(core.position,t)+bow*sin(PI*t))
			stem.wire(cord,0.016,HONEY if j%2 else LIP,1.36)
		stems.append(stem.hang(self,"Binding"))
	var hoop := Stitch.new()
	for i in 2:
		hoop.hoop(Vector3.ZERO,X*(1-0.03*i),Z*(1-0.03*i),0.009,LIP if i==0 else HONEY,2.0,96)
	pulse = hoop.hang(self,"Inhale",Y*0.17)
	var rain := Stitch.new()
	rain.hoop(Y*0.05,X*1.55,Z*1.55,0.042,LIP,2.1,64)
	for i in 12:
		var ray := X.rotated(Y,TAU*i/12)
		rain.blade(ray*1.51+Y*0.08,-ray*0.36,ray.cross(Y)*0.1,HONEY,1.5,0)
	fall = rain.hang(self,"Rain")
	var air := Stitch.new()
	air.weather()
	gust = air.hang(self,"Exhale")
	gust.scale = Vector3(0.76,0.52,0.32)
	rest()

func weather(side:int,time:float,power:float,still:bool) -> void:
	gust.visible = power>0.06 and not still
	gust.position = Vector3(-cos(time*2.0)*side*3.3,1.42,3.6)
	gust.rotation.y = 0 if side>0 else PI
	gust.scale.y = 0.52*power+0.01

func rest() -> void:
	hide()
	eclipse(0)
	gust.hide()
	pulse.hide()
	fall.hide()
	light.hide()
	for flame in flames:
		flame.hide()

func eclipse(depth:float) -> void:
	shadow = depth
	daylight.light_color = day_color.lerp(Color("86a3e1"),depth)
	daylight.light_energy = day_energy*(1.0-depth*0.63)
	sky.background_energy_multiplier = 1.0-depth*0.84

func pose(dt:float,phase:int,hp:Array,focus:int,charge:float,still:bool) -> void:
	show()
	light.show()
	clock += dt
	recoil = maxf(0,recoil-dt*2.45)
	var motion := 0.0 if still else sin(clock*2.66)
	var weight := sin(recoil*PI)
	eclipse(move_toward(shadow,[0.68,1.0,0.74,0.0][phase],dt*0.53))
	var fold := 1.0-0.056*weight
	if phase!=2:
		gust.hide()
	core.rotation.z = 0.0 if still else clock*0.2
	core.scale = Vector3.ONE*(1.0-0.32*weight+0.07*motion)*fold
	light.light_energy = (1.45+0.4*motion+3.35*weight)*fold
	for i in ribs.size():
		var side := -1.0 if i<7 else 1.0
		var t := (i%7)/6.0
		var spread := 0.12+1.13*t+0.18*phase+motion*0.072
		ribs[i].rotation.z = side*(spread+0.26*weight)*fold
		ribs[i].scale = Vector3.ONE*fold
	for i in 3:
		var active:bool = (phase==0 and i<2 and hp[i]>0) or (phase==2 and i==focus)
		clasps[i].visible = active
		flames[i].visible = active
		stems[i].visible = active and i==focus
		if active:
			flames[i].light_color = FOAM if phase==2 else HONEY
			flames[i].light_energy = 2.8+charge*2.8+motion*0.26 if focus==i else 0.0
			clasps[i].rotation.y = 0.0 if still else clock*0.63
			clasps[i].scale.y = 1.0-0.29*weight if focus==i else 0.23
