extends Node3D
## Paired fans mounted on the ink animal's moving shoulders. Fold flat at
## rest; separate into two rows of pen nibs before drawing a line.
const Stitch = preload("res://chapters/home_stitch.gd")
var fans: Array[Node3D] = []
var fan := 0.0

func _ready() -> void:
	position = Vector3(0,0.54,-0.09)
	for side: float in [-1,1]:
		var row := Stitch.new()
		for i in 5:
			var base := Vector3(0.11*side,0,0.17-i*0.084)
			var spine := Vector3((0.07+i*0.087)*side,0.72-i*0.064,0.08-i*0.11)
			var wide := Vector3(spine.y,-spine.x,0).normalized()*0.085
			var tip := base+spine
			row.blade(base,spine,wide,Color("49416d") if i%2 else Color("273156"),0.12,0)
			row.wire([base,tip],0.009,Stitch.GOLD,0.33)
			row.blade(tip-spine*0.28,spine*0.31,wide*0.48,Stitch.WICK,0.57,0)
			row.bead(tip-spine*0.13,0.018,0.032,Stitch.LACQUER)
			for j in 4:
				var root := base+spine*(0.27+j*0.095)
				row.wire([root,root+wide*side*0.72+spine*0.086],0.004,Stitch.GOLD,0.18)
		fans.append(row.hang(self,"NibFan"))

func pose(dt: float, winding: bool, draw: float, still: bool) -> void:
	var opening := (0.38 + draw*0.62) if winding else 0.0
	fan = move_toward(fan,opening,dt*(4.0 if winding else 8.5))
	for i in 2:
		var side := 2*i-1
		fans[i].rotation = Vector3(-0.85 + fan*0.94, side*0.18, -side*(0.04+fan*0.51))
		if not still:
			fans[i].rotation.z += 0.028*sin(draw*PI*5.0)*side*fan
