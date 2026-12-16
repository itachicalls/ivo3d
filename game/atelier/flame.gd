extends MeshInstance3D
## One open flame and its warm envelope. The same geometry fits a candle,
## the brass cage, the ghost light and the miniature lamps on the film set.
const Brush = preload("res://scenery/brush.gd")
const Liquid = preload("res://atelier/liquid.gd")
const Y := Vector3.UP
static var _shape: ArrayMesh
static var _burn: ShaderMaterial
var phase := 0.0
var size := 1.0
var slip := Vector2.ZERO
var runner: MeshInstance3D
var well: MeshInstance3D
var pool: MeshInstance3D
var bead: Liquid
var base: Vector3
var draft := 1.0

func place(parent: Node3D, foot: Vector3, height: float, seed_value: float, wax := false) -> void:
	if not _shape:
		var tongue := Brush.new()
		tongue.tube([Vector3.ZERO,Y*0.06,Y*0.16,Y*0.29,Y*0.44,Y*0.57,Y*0.72,Y*0.88,Y],
				[0.023,0.113,0.157,0.18,0.151,0.116,0.079,0.041,0.002],Color.WHITE,18)
		tongue.tube([Vector3.ZERO,Y*0.16,Y*0.39,Y*0.76,Y],
				[0.125,0.48,0.56,0.32,0.026],Color.WHITE,16,1)
		_shape = tongue.bake()
		_burn = ShaderMaterial.new()
		_burn.shader = preload("res://atelier/flame.gdshader")
	name = "Wickfire"
	mesh = _shape
	material_override = _burn
	cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	extra_cull_margin = 0.38
	phase = seed_value
	base = foot
	size = height
	position = foot+Y*0.696*size
	scale = Vector3.ONE*size*0.333
	parent.add_child(self)
	if wax:
		var cream := Color("ffd5a8")
		runner = Liquid.glass(parent,cream)
		well = Liquid.glass(parent,cream)
		well.position = foot+Y*0.658*size
		well.scale = Vector3(0.091,0.012,0.091)*size
		pool = Liquid.glass(parent,cream)
		pool.position = foot+Vector3(0.021,0.146,0.129)*size
		bead = Liquid.new()
		parent.add_child(bead)
		bead.prepare(cream)
	animate(0,Vector2.ZERO,1.0)

func animate(clock: float, wind: Vector2, heat: float) -> void:
	var age := clock+phase
	set_instance_shader_parameter("fire",Vector4(age,heat,wind.x,wind.y))
	if runner:
		var u := fposmod(age*0.19,1.0)
		var amount := smoothstep(0,0.64,u)
		var rim := base+Vector3(0.031,0.647,0.145)*size
		var toe := rim-Y*0.321*size*amount
		var neck := amount*(1.0-smoothstep(0.68,0.97,u))
		runner.position = rim.lerp(toe,0.5*(1.0-smoothstep(0.68,0.97,u)))
		runner.scale = Vector3(0.022*(1.0-0.41*neck),0.017+0.161*neck,0.019)*size
		var swell := sin(PI*smoothstep(0.8,1.0,u))
		pool.scale = Vector3(0.113+0.009*swell,0.021+0.011*swell,0.094)*size
		bead.sample(toe,pool.position+Y*size*0.025,(u-0.51)*2.12,0.026*size,0.084*size)
