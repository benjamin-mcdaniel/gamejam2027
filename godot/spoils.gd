class_name Spoils
extends Node3D
## What falls when raiders do: gold that flies to you and things that wait in a beam of light.

signal gold(n: int)
const MOST := 400
var land: Land
var items: Array[Dictionary] = []        ## at, item, node.
var rng := RandomNumberGenerator.new()
var _coins: Array[Dictionary] = []       ## at, up, n, t, mine.
var _mm := MultiMesh.new()

func setup(l: Land) -> void:
	land = l; rng.randomize(); var c := CylinderMesh.new(); c.top_radius = 0.13; c.bottom_radius = 0.13; c.height = 0.045; c.radial_segments = 8; c.rings = 0
	_mm.transform_format = MultiMesh.TRANSFORM_3D; _mm.mesh = c; _mm.instance_count = MOST; _mm.visible_instance_count = 0; var n := MultiMeshInstance3D.new(); n.multimesh = _mm; n.custom_aabb = AABB(Vector3(-400, -50, -400), Vector3(800, 300, 800)); n.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var m := StandardMaterial3D.new(); m.albedo_color = Color(1.0, 0.78, 0.30); m.metallic = 0.3; m.roughness = 0.35; m.emission_enabled = true; m.emission = Color(0.9, 0.55, 0.12); m.emission_energy_multiplier = 0.55; n.material_override = m; add_child(n)

## Somebody fell here. luck is in percent.
func fall(where: Vector3, luck: float) -> void:
	if rng.randf() < 0.45: scatter(where, rng.randi_range(1, 6) * (1.0 + luck / 100.0))
	if rng.randf() < 0.045: drop(where, Loot.roll(rng))

func scatter(where: Vector3, n: float) -> void:
	var left := maxi(1, roundi(n)); var pile := mini(9, ceili(left / 3.0))
	for i in pile: if _coins.size() < MOST: _coins.append({"at": where + Vector3.UP, "up": Vector3(rng.randfn() * 2.2, rng.randf_range(4, 7), rng.randfn() * 2.2), "n": left / pile + int(i < left % pile), "t": 0.0, "mine": false})

func drop(where: Vector3, item: String) -> void:
	var p := Vector3(where.x, maxf(land.surface(where.x, where.z), Land.WATER), where.z); var n := Node3D.new(); n.position = p; add_child(n); var c: Color = Loot.COLOR[Loot.rarity(item)]; var tall := 1.6 + Loot.rarity(item) * 1.3
	n.add_child(light(c, tall, 0.6, 0.5))
	var g := Gear.make(Loot.kind(item)); g.position.y = 0.75; g.scale = Vector3.ONE * (2.9 if Loot.kind(item) in ["ring", "charm"] else 2.0 if Loot.kind(item) in ["ember", "frost"] else 1.35); g.rotation.z = 0.5; n.add_child(g); items.append({"at": p, "item": item, "node": n, "t": 0.0})

static var _tubes := {}
## A faint column of light. Materials are shared, so nothing has to be prepared in the middle of a fight.
static func light(c: Color, tall: float, wide: float, strength: float) -> MeshInstance3D:
	var k := "%s%s" % [c, strength]
	if not _tubes.has(k): var m := ShaderMaterial.new(); m.shader = load("res://beam.gdshader"); m.set_shader_parameter("tone", c); m.set_shader_parameter("strength", strength); _tubes[k] = m
	if not _tubes.has("mesh"): var q := QuadMesh.new(); q.size = Vector2(2, 1); _tubes.mesh = q
	var b := MeshInstance3D.new(); b.mesh = _tubes.mesh; b.material_override = _tubes[k]; b.scale = Vector3(wide, tall, wide); b.position.y = tall / 2; b.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; return b

## Things you walk over, a moment after they fell.
func under(you: Vector3) -> Array: return items.filter(func(d: Dictionary) -> bool: return d.t > 0.7 and not d.get("full", false) and d.at.distance_to(you) < 2.3)

func take(d: Dictionary) -> void: items.erase(d); d.node.queue_free()

func step(you: Vector3, dt: float) -> void:
	var t := Time.get_ticks_msec() * 0.001
	for d in items: d.t += 0.016; (d.node.get_child(1) as Node3D).rotation.y = t * 1.6; (d.node.get_child(1) as Node3D).position.y = 0.8 + sin(t * 2.0) * 0.08
	for k in range(_coins.size() - 1, -1, -1):
		var c := _coins[k]; c.t += dt; var to: Vector3 = you + Vector3.UP * 1.0 - c.at
		if c.mine or c.t > 0.7 and to.length() < 9.0:
			c.mine = true; c.at += to.normalized() * minf(to.length(), (9.0 + c.t * 9.0) * dt)
			if to.length() < 0.8: gold.emit(c.n); _coins.remove_at(k); continue
		else:
			c.up.y -= 20.0 * dt; c.at += c.up * dt; var low := maxf(land.rough(c.at.x, c.at.z), Land.WATER) + 0.06
			if c.at.y < low: c.at.y = low; c.up = Vector3(c.up.x * 0.4, -c.up.y * 0.35 if c.up.y < -1.5 else 0.0, c.up.z * 0.4)
	_mm.visible_instance_count = _coins.size()
	for k in _coins.size(): _mm.set_instance_transform(k, Transform3D(Basis.from_euler(Vector3(PI / 2 if _coins[k].mine else 0.15, t * 5.0 + k, 0)), _coins[k].at))
