class_name Dust
extends MultiMeshInstance3D
## Soft puffs: dust from rubble, leaves from trees, smoke.

const MOST := 500
var list: Array[Dictionary] = []
var rng := RandomNumberGenerator.new()

func _init() -> void:
	var q := QuadMesh.new(); q.size = Vector2(2, 2); var mm := MultiMesh.new(); mm.transform_format = MultiMesh.TRANSFORM_3D; mm.use_custom_data = true; mm.mesh = q; mm.instance_count = MOST; mm.visible_instance_count = 0; multimesh = mm
	var m := ShaderMaterial.new(); m.shader = load("res://dust.gdshader"); material_override = m; cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; custom_aabb = AABB(Vector3(-400, -50, -400), Vector3(800, 300, 800))

func puff(at: Vector3, n: int, wide: float, c: Color, size := 1.0, rise := 1.0) -> void:
	for i in n:
		if list.size() >= MOST: return
		var d := Vector3(rng.randfn(), absf(rng.randfn()) * 0.6, rng.randfn()); list.append({"at": at + d * wide * 0.4, "v": d * wide * 0.8 + Vector3.UP * rise, "t": 0.0, "life": rng.randf_range(0.7, 1.6), "size": size * rng.randf_range(0.6, 1.3), "c": c.lightened(rng.randf() * 0.2), "fall": 0.0})

func leaves(at: Vector3, n: int, wide: float, c: Color) -> void:
	for i in n:
		if list.size() >= MOST: return
		list.append({"at": at + Vector3(rng.randfn(), rng.randfn() * 0.6, rng.randfn()) * wide, "v": Vector3(rng.randfn(), rng.randf() * 1.5, rng.randfn()) * 1.6, "t": 0.0, "life": rng.randf_range(1.2, 2.8), "size": rng.randf_range(0.10, 0.22), "c": c.lightened(rng.randf() * 0.25), "fall": 2.2})

func step(dt: float) -> void:
	for i in range(list.size() - 1, -1, -1):
		var d := list[i]; d.t += dt
		if d.t > d.life: list[i] = list[-1]; list.pop_back(); continue
		d.v *= 1.0 - 1.8 * dt; d.v.y -= d.fall * dt; d.at += d.v * dt
	multimesh.visible_instance_count = list.size()
	for i in list.size(): var d := list[i]; var k: float = d.t / d.life; multimesh.set_instance_transform(i, Transform3D(Basis.from_scale(Vector3.ONE * d.size * (1.0 if d.fall > 0.0 else 0.5 + k * 1.3)), d.at)); multimesh.set_instance_custom_data(i, Color(d.c.r, d.c.g, d.c.b, (1.0 - k) * (2.0 if d.fall > 0.0 else 1.0)))
