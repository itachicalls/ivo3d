extends "res://ways/channel.gd"
## Two contrary winds above the last roots. The walking path is continuous,
## including when the player changes their mind at the upper flower.
var silk: Array[StaticBody3D] = []
var gusts: Array[MeshInstance3D] = []
var calm := false
var time := 0.0

func build(stage) -> void:
	prepare(stage)
	deck(4.6,4,0.9,4.8,4.45)
	deck(7.7,10,2.02,4.7,4.45)
	deck(8,16,2.6,4.15,4.3)
	platform(5.1,21.8,1.38,Vector2(4.2,4.35),21)
	deck(0,28,0,12,5.95)
	w.checkpoint(at(3.25,27.6))
	deck(-4.9,34,1,4.4,4.3)
	platform(-8.55,40,1.82,Vector2(4.55,4.12),17)
	deck(-5.57,46,0.85,4.2,4.2)
	mark([at(4.6,4,0.9),at(8,16,2.6),at(-4.9,34,1),at(-5.57,46,0.85)])
	for d: float in [13,39]:
		var air := Stitch.new()
		air.weather()
		gusts.append(air.hang(self,"HighWind",at(0,d,2)))
	for bounds: Vector2 in [Vector2(0,25.025),Vector2(30.975,50)]:
		silk.append(lane(at(0,bounds.x),at(0,bounds.y),3.4,true))
	# A pair of diverging limbs frames the eye. No tall posts on its bank.
	for sign_x: float in [-1,1]:
		var root := at(sign_x*15,40,-8)
		var toe := Vector3(root.x+sign_x*4.0,w.low-1.64,root.z+2.43)
		trim.tube([toe,toe.lerp(root,0.5)+Z*2.35,root,root+Y*1.91-X*sign_x*0.57],
				[2.04,1.41,1.12,0.36],Color("bc9186"),12,0.12,-2)
		for i in 5:
			var tip := at(sign_x*(16-i*1.78),46+i*0.47,4+i*1.13)
			var elbow := at(sign_x*(12+i*0.49),45-i,6.2)
			trim.tube([root,elbow-Y*5,elbow,tip],[0.67,0.47,0.21,0.012],Color("c8a086"),9,0.12,-2)
			trim.bead(tip,0.11,0.26,Stitch.WICK,0.74,true)
			trim.wire([tip,tip+Y*17],0.015,Stitch.GOLD)
			for j in 9:
				var twig := elbow.lerp(tip,j/9.0)
				var ray := X.rotated(Y,2.4*j)
				trim.blade(twig,ray*0.69+Y*(0.22+0.33*cos(j)),ray.cross(Y)*0.17,
						Stitch.WICK if j%2 else BLUE,0.18,1.5)
	trim.hang(self,"TheLastLimbs")
	_silk()

func _silk() -> void:
	calm = w.chapter.walking
	for plank in silk:
		w.art.remember(plank,1.0 if calm else 0.0)
		plank.visible = calm
	for i in stations.size():
		carry(stations[i],stations[i].p)
	for gust in gusts:
		gust.hide()

func step(dt: float) -> void:
	if w.chapter.walking!=calm:
		_silk()
	var d := distance()
	if d < -14 or w.chapter.breath.active:
		return
	if d > -5 and d<45:
		intro("The silk runs straight to the eye." if calm else
			"Start right. The second wind blows the other way. A flower can still the air.")
	if calm:
		return
	time += dt
	for i in 2:
		var sign_x := 1.0 if i==0 else -1.0
		var cycle := fposmod(time+2.4*i,5.4)
		var wind := smoothstep(0.8,1.25,cycle)*(1.0-smoothstep(2.2,2.83,cycle))
		var drift := Vector3(sign_x*0.89*sin(1.54*time+i),0.14*cos(time*1.31),0)
		carry(stations[i],stations[i].p+drift)
		var flow := gusts[i]
		var middle := 13.0+i*26.0
		flow.visible = cycle<2.9
		flow.position = at(sign_x*(0.5+11*smoothstep(0.65,2.8,cycle)),middle,3.55-i*0.56)
		flow.rotation.y = i*PI
		if absf(d-middle)<8.85:
			w.p.push += X*sign_x*wind*(4.6+i*0.48)
			w.hint("Cloak against the gust." if cycle<2.83 else "Leap before the next breath.")
