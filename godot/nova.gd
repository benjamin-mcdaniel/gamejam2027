class_name Nova
extends Node3D
## The huge channeled spell. Hold to grow it, let go to release it.

const MOST := 45.0
var power := 0.0             ## Grows from 0 to 1 over about two seconds.
var _age := -1.0
var _reach := 0.0
var _ring := MeshInstance3D.new()
var _dome := MeshInstance3D.new()
var _light := OmniLight3D.new()
var _mats: Array[ShaderMaterial] = []

func _ready() -> void:
	var disc := PlaneMesh.new(); disc.size = Vector2(2, 2); disc.subdivide_width = 40; disc.subdivide_depth = 40; _ring.mesh = disc
	var ball := SphereMesh.new(); ball.radial_segments = 32; ball.rings = 16; ball.radius = 1; ball.height = 2; _dome.mesh = ball
	for pair: Array in [[_ring, "res://rune.gdshader"], [_dome, "res://dome.gdshader"]]:
		var m := ShaderMaterial.new(); m.shader = load(pair[1]); var mi: MeshInstance3D = pair[0]; mi.material_override = m; mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; mi.hide(); add_child(mi); _mats.append(m)
	_light.light_color = Color(0.45, 0.95, 1.0); _light.omni_range = 30; _light.light_energy = 0; add_child(_light)

func radius() -> float: return 8.0 + (MOST - 8.0) * power

## Returns the blast radius on the frame the spell is released, otherwise 0.
func step(holding: bool, at: Vector3, dt: float) -> float:
	var out := 0.0
	if _age < 0.0: position = at
	if holding and _age < 0.0: power = minf(1.0, power + dt / 2.0)
	elif power > 0.0 and _age < 0.0: out = radius(); _reach = out; _age = 0.0; power = 0.0
	if _age >= 0.0:
		_age += dt
		if _age > 0.9: _age = -1.0
	_ring.visible = power > 0.0; _ring.scale = Vector3.ONE * radius(); _ring.position.y = 0.4; _mats[0].set_shader_parameter("power", power)
	_dome.visible = _age >= 0.0
	if _age >= 0.0:
		var k := 1.0 - pow(1.0 - _age / 0.9, 3.0); _dome.scale = Vector3.ONE * maxf(0.1, _reach * k); _mats[1].set_shader_parameter("fade", 1.0 - _age / 0.9)
	_light.position.y = 3.0; _light.light_energy = power * 5.0 if _age < 0.0 else (1.0 - _age / 0.9) * 14.0
	return out
