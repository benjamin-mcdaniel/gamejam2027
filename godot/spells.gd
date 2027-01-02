class_name Spells
extends Node3D
## Fireball, frost ring and blink (D-102). Costs and waits are in fighter.gd, sparkles come from bolts.gd.

const FIRE := Color(1.0, 0.46, 0.12)
const ICE := Color(0.62, 0.86, 1.0)
var land: Land
var crowd: Crowd
var bolts: Bolts
var heard: Array[Array] = []        ## Sounds to play: name, place, loudness.
var balls: Array[Dictionary] = []   ## Fireballs in the air.
var _shows: Array[Dictionary] = []  ## Growing domes: node, seconds, size, height.
var breaks: Breaks
var hole := {}                      ## The black hole while it is open: at, t, next.
var _dark := MeshInstance3D.new()
var _next := 0

func setup(l: Land, c: Crowd, b: Bolts) -> void:
	land = l; crowd = c; bolts = b; var ball := SphereMesh.new(); ball.radial_segments = 28; ball.rings = 12; ball.radius = 1; ball.height = 2
	for i in 6: var m := ShaderMaterial.new(); m.shader = load("res://dome.gdshader"); var n := MeshInstance3D.new(); n.mesh = ball; n.material_override = m; n.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; n.hide(); add_child(n); _shows.append({"node": n, "mat": m, "age": 9.0, "wide": 1.0, "flat": 1.0})

	_dark.mesh = ball; var dm := ShaderMaterial.new(); dm.shader = load("res://hole.gdshader"); _dark.material_override = dm; _dark.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; _dark.hide(); add_child(_dark)

## Opens in the sky over a place and swallows raiders and trees.
func black_hole(at: Vector3) -> void: hole = {"at": Vector3(at.x, minf(at.y + 15.0, land.ceiling(at.x, at.z) - 3.5), at.z), "low": at, "t": 0.0, "next": 0.5}; _dark.position = hole.at; heard.append(["void", at + Vector3.UP * 4.0, 1.5])

## Jumps from one raider to the next.
func lightning(from: Vector3, to: Vector3, damage: float) -> int:
	var done := {}; var p := from; var who := crowd.nearest(to, 7.0); var n := 0; heard.append(["zap", from, 0.9])
	if who < 0: _spark(from, to); return 0
	while who >= 0 and n < 7:
		var q := crowd.at[who] + Vector3.UP * 1.1; _spark(p, q); done[who] = true; crowd.hurt(who, damage, (q - p).normalized() * 0.4); n += 1; p = q; var best := 9.0; who = -1
		for i in crowd.count: if not done.has(i) and crowd.doing[i] != Crowd.FLUNG: var d := crowd.at[i].distance_to(p); if d < best: best = d; who = i
	return n

func _spark(a: Vector3, b: Vector3) -> void:
	var n := clampi(int(a.distance_to(b) * 2.2), 6, 70); var off := Vector3.ZERO
	for i in n: off = off * 0.72 + Vector3(bolts.rng.randfn(), bolts.rng.randfn(), bolts.rng.randfn()) * 0.16; bolts._add(a.lerp(b, float(i) / n) + off * sin(PI * i / n) * 1.6, Vector3(bolts.rng.randfn(), bolts.rng.randfn(), bolts.rng.randfn()) * 0.07, a, bolts.rng.randf_range(0.16, 0.5), true, Color(0.62, 0.72, 1.0))

func _dome(at: Vector3, wide: float, flat: float, c: Color) -> void:
	var s: Dictionary = _shows[_next]; _next = (_next + 1) % _shows.size(); s.age = 0.0; s.wide = wide; s.flat = flat; s.node.position = at; s.mat.set_shader_parameter("tone", c); s.mat.set_shader_parameter("hot", c.lerp(Color(1.0, 0.92, 0.7), 0.5))

## Thrown in an arc that comes down where you aim.
func fireball(from: Vector3, to: Vector3, damage: float) -> void:
	var t := clampf(from.distance_to(to) / 30.0, 0.35, 1.9); var v := (to - from) / t; v.y += 0.5 * 13.0 * t; balls.append({"at": from, "v": v, "age": 0.0, "damage": damage}); heard.append(["fire", from, 0.8])

func frost(at: Vector3, damage: float) -> int:
	var got := 0; _dome(at, Fighter.FROST_WIDE, 0.28, ICE); heard.append(["frost", at, 1.0])
	for i in crowd.count:
		if crowd.doing[i] == Crowd.FLUNG or crowd.at[i].distance_to(at) > Fighter.FROST_WIDE: continue
		crowd.cold[i] = 5.0; crowd.hurt(i, damage, (crowd.at[i] - at).normalized()); got += 1
	for k in 70: var d := Vector3(cos(k * TAU / 70), 0, sin(k * TAU / 70)); bolts._add(at + d * 1.5 + Vector3.UP * 0.5, d * 2.6 + Vector3.UP * bolts.rng.randf() * 0.5, at, bolts.rng.randf_range(0.5, 0.95), true, ICE)
	return got

## How far you get before something solid, a cliff or deep water is in the way.
func blink(w: Walker, way: Vector2) -> float:
	var p := Vector2(w.pos.x, w.pos.z); var h := w.pos.y; var far := 0.0
	while far < Fighter.BLINK:
		var q := p + way * 0.5; var up := land.surface(q.x, q.y)
		if up - h > 0.5 * Walker.STEEP + 0.15 or land.edge_at(q.x, q.y) > Land.SOFT + 6.0 or land.solids_near(q.x, q.y).any(func(s: Vector3) -> bool: return Vector2(q.x - s.x, q.y - s.y).length() < s.z + 0.5): break
		p = q; h = up; far += 0.5
	if far < 1.5: return 0.0
	bolts.burst(w.pos + Vector3.UP, Color(0.7, 0.55, 1.0), 26, 1.2); w.pos = Vector3(p.x, maxf(h, w.pos.y if w.mounted else h), p.y); bolts.burst(w.pos + Vector3.UP, Color(0.7, 0.55, 1.0), 26, 1.2); heard.append(["blink", w.pos, 0.9]); return far

func step(dt: float) -> void:
	for i in range(balls.size() - 1, -1, -1):
		var b: Dictionary = balls[i]; b.age += dt; b.v.y -= 13.0 * dt; b.at += b.v * dt
		for k in 3: bolts._add(b.at + Vector3(bolts.rng.randfn(), bolts.rng.randfn(), bolts.rng.randfn()) * 0.16, Vector3.UP * 0.25 - (b.v as Vector3) * 0.02, b.at, bolts.rng.randf_range(0.2, 0.65), true, FIRE.lerp(Color(1.0, 0.8, 0.3), bolts.rng.randf()))
		if b.at.y > maxf(land.rough(b.at.x, b.at.z), Land.WATER) + 0.2 and crowd.nearest(b.at, 1.4) < 0 and b.age < 4.0: continue
		balls.remove_at(i); _dome(b.at, Fighter.FIRE_WIDE, 0.8, FIRE); bolts.burst(b.at + Vector3.UP * 0.6, FIRE, 46, 2.0); heard.append(["burst", b.at, 1.4]); if breaks: breaks.area(b.at + Vector3.UP, Fighter.FIRE_WIDE * 0.7, b.damage)
		for w in crowd.count:
			var d := crowd.at[w].distance_to(b.at)
			if d < Fighter.FIRE_WIDE and crowd.doing[w] != Crowd.FLUNG: crowd.hurt(w, b.damage * (1.0 - 0.45 * d / Fighter.FIRE_WIDE), (crowd.at[w] - b.at).normalized())
	_dark.visible = not hole.is_empty()
	if not hole.is_empty():
		hole.t += dt; var t: float = hole.t; var size := 2.6 * smoothstep(0.0, 0.5, t) * (1.0 - smoothstep(4.0, 4.4, t)) * (1.0 + 0.05 * sin(t * 30.0)); _dark.scale = Vector3.ONE * maxf(0.05, size)
		if t > 0.4 and t < 4.0:
			crowd.pull(hole.at, Fighter.HOLE_WIDE, dt); hole.next -= dt
			if hole.next < 0.0 and breaks: hole.next = 0.16; breaks.uproot(hole.low, minf(11.0, 3.0 + t * 4.0), hole.at)
			for k in 5: var a := bolts.rng.randf() * TAU; var d := bolts.rng.randf_range(4, 11); var o := Vector3(cos(a) * d, bolts.rng.randf_range(-7, 2), sin(a) * d); bolts._add(hole.at + o, (-o * 0.45 + o.cross(Vector3.UP).normalized() * 1.1), hole.at, 0.55, true, Color(0.60, 0.35, 1.0))
		if t > 4.4: _dome(hole.at, 9.0, 1.0, Color(0.55, 0.3, 1.0)); bolts.burst(hole.at, Color(0.7, 0.5, 1.0), 60, 3.0); heard.append(["burst", hole.at, 1.6]); hole = {}
	for s: Dictionary in _shows:
		s.age += dt; var left: float = 1.0 - s.age / 0.55; s.node.visible = left > 0.0
		if left > 0.0: var k: float = s.wide * (1.0 - pow(left, 2.5)) + 0.1; s.node.scale = Vector3(k, k * s.flat, k); s.mat.set_shader_parameter("fade", left)
