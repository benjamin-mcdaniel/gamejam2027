class_name Nova
extends Node3D
## The huge channeled spell. Hold to grow it where you look, let go and it falls from the sky.

const MOST := 34.0
var more := 1.0              ## Size from what you wear.
var power := 0.0             ## Grows from 0 to 1 over about two seconds.
var _age := -1.0
var _reach := 0.0
var _ring := MeshInstance3D.new()
var _dome := MeshInstance3D.new()
var _beam := MeshInstance3D.new()
var _light := OmniLight3D.new()
var _mats: Array[ShaderMaterial] = []

func _ready() -> void:
	var disc := PlaneMesh.new(); disc.size = Vector2(2, 2); disc.subdivide_width = 40; disc.subdivide_depth = 40; _ring.mesh = disc
	var ball := SphereMesh.new(); ball.radial_segments = 32; ball.rings = 16; ball.radius = 1; ball.height = 2; _dome.mesh = ball
	var tube := CylinderMesh.new(); tube.top_radius = 1; tube.bottom_radius = 1; tube.height = 1; tube.radial_segments = 24; tube.cap_top = false; tube.cap_bottom = false; _beam.mesh = tube
	for pair: Array in [[_ring, "res://rune.gdshader"], [_dome, "res://dome.gdshader"], [_beam, "res://dome.gdshader"]]:
		var m := ShaderMaterial.new(); m.shader = load(pair[1]); var mi: MeshInstance3D = pair[0]; mi.material_override = m; mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; mi.hide(); add_child(mi); _mats.append(m)
	# The light always stays on, very faint. Switching lights on makes the graphics card stop and prepare.
	_light.light_color = Color(0.45, 0.95, 1.0); _light.omni_range = 34; _light.light_energy = 0.01; add_child(_light)

func radius() -> float: return (7.0 + (MOST - 7.0) * power) * more
func show_all(at: Vector3) -> void: position = at; for m: MeshInstance3D in [_ring, _dome, _beam]: m.show(); _light.light_energy = 1.0
func rest() -> void: for m: MeshInstance3D in [_ring, _dome, _beam]: m.hide(); _light.light_energy = 0.01; power = 0.0; _age = -1.0

## Returns the blast radius on the frame the spell is released, otherwise 0.
## feed is false when the mana runs dry: it stays as big as it is.
func step(holding: bool, at: Vector3, dt: float, feed := true) -> float:
	var out := 0.0
	if _age < 0.0: position = at if power == 0.0 else position.lerp(at, 1.0 - exp(-12.0 * dt))
	if holding and _age < 0.0: power = minf(1.0, power + (dt / 2.0 if feed else 0.0))
	elif power > 0.0 and _age < 0.0: out = radius(); _reach = out; _age = 0.0; power = 0.0
	if _age >= 0.0:
		_age += dt
		if _age > 0.9: _age = -1.0
	_ring.visible = power > 0.0; _ring.scale = Vector3.ONE * radius(); _ring.position.y = 0.5; _mats[0].set_shader_parameter("power", power)
	_dome.visible = _age >= 0.0; _beam.visible = _age >= 0.0 or power > 0.0
	if _age >= 0.0:
		var left := 1.0 - _age / 0.9; var k := 1.0 - pow(left, 3.0); _dome.scale = Vector3.ONE * maxf(0.1, _reach * k); _mats[1].set_shader_parameter("fade", left)
		_beam.scale = Vector3(_reach * 0.16 * left + 0.1, 130, _reach * 0.16 * left + 0.1); _mats[2].set_shader_parameter("fade", left * 1.25)
	elif power > 0.0: _beam.scale = Vector3(0.25 + power * 0.6, 130, 0.25 + power * 0.6); _mats[2].set_shader_parameter("fade", 0.35 + power * 0.3)
	_beam.position.y = 65; _light.position.y = 3.0; _light.light_energy = 0.01 + (power * 4.0 if _age < 0.0 else (1.0 - _age / 0.9) * 12.0)
	return out
