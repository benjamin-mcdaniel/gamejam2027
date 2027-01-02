class_name Layout
extends RefCounted
## Decides where everything in the valley stands, from the seed. No graphics, so tests can prove you can get around.

## Trunk radius and room between trunks, in yards, after the tree models.
const KINDS := {"oak": [1.0, 9.5], "maple": [0.85, 8.0], "birch": [0.30, 4.6], "pine": [0.48, 5.8], "sequoia": [2.5, 14.0]}
var land: Land
var rng := RandomNumberGenerator.new()
var things: Array[Dictionary] = []    ## kind, shape, at, turn (x, y, z), size (x, y, z) and tint.
var flowers: Array[Dictionary] = []
var forage: Array[Dictionary] = []    ## Things to pick: kind, at, turn, size.
var crops: Array[Vector3] = []        ## Rock groups: x, z, radius. Bushes like their shelter.
var groves: Array[Vector3] = []       ## x, z, radius.
var dens: Array[Dictionary] = []      ## Raider camps: at, turn, fires, seats, work, tents, chest. Seats and work are [place, where they look].
var trail: Array[Vector2] = []        ## Worn path from the camp to the water, if the water is near.
var lands := 0                        ## What kind of country this is, from the seed.
const LANDS := ["Mixed forest", "Red plains", "Pine hills"]
var _where := FastNoiseLite.new()
var crystals: Array[Dictionary] = []  ## Caves: at, turn, size, color.
var mouth := Vector2.INF              ## Where a cave opens, and which way it looks.
var mouth_turn := 0.0
var camp := Vector2.ZERO
var camp_turn := 0.0

func _init(l: Land) -> void:
	land = l; rng.seed = hash(land._big.seed) + 11
	lands = posmod(hash(land._big.seed * 7 + 3), 3); _where.seed = land._big.seed + 41; _where.frequency = 0.0085; _where.fractal_octaves = 2
	match l.kind:
		"cave": camp = Vector2(9999, 9999); _deep(); return
		"hideout": camp = Vector2(9999, 9999); _home(); return
		"plains": lands = 1
	_camp(); _path(); _tower(); _mouth(); _dens(); _outcrops(); _groves(); _brambles(); _loose(); _driftwood(); _flowers(); _fords(); _forage()

func _open(x: float, z: float, r: float, low := 1.4, steep := 0.80) -> bool:
	if Vector2(x, z).length() < 13.0 + r or Vector2(x, z).distance_to(camp) < 15.0 + r: return false
	for d in dens: if Vector2(x, z).distance_to(d.at) < d.get("wide", 12.0) + r: return false
	if mouth != Vector2.INF and Vector2(x, z).distance_to(mouth) < 8.0 + r: return false
	for p in trail: if p.distance_to(Vector2(x, z)) < 2.6 + r or p == trail[-1] and p.distance_to(Vector2(x, z)) < 7.0 + r: return false
	var h := land.height(x, z)
	if h < low or land.edge_at(x, z) > 224.0 or land.normal(x, z).y < steep: return false
	for s: Vector3 in land.solids_near(x, z): if Vector2(s.x - x, s.y - z).length() < s.z + r: return false
	return true

func _put(kind: String, shape: int, x: float, z: float, size: Vector3, tint := 0, sink := 0.0, turn := Vector3.INF) -> void:
	if turn == Vector3.INF: turn = Vector3(0, rng.randf() * TAU, 0)
	things.append({"kind": kind, "shape": shape, "at": Vector3(x, land.height(x, z) - sink, z), "turn": turn, "size": size, "tint": tint})

func _around(mid: Vector2, wide: float) -> Vector2: return mid + Vector2.from_angle(rng.randf() * TAU) * sqrt(rng.randf()) * wide

func _camp() -> void:
	var best := INF
	for i in 900:
		var p := Vector2.from_angle(rng.randf() * TAU) * rng.randf_range(42, 110); var h := land.height(p.x, p.y)
		if h < 2.4 or h > 24.0 or land.edge_at(p.x, p.y) > 170.0: continue
		var rough := 0.0
		for k in 8: var q := p + Vector2.from_angle(k * TAU / 8) * 9.0; rough += absf(land.height(q.x, q.y) - h)
		if rough < best: best = rough; camp = p
	camp_turn = atan2(-camp.x, -camp.y)   # Opens toward where you start.

## Needle trees and leaf trees keep to their own parts of the valley. Needles like it high.
func kind_at(x: float, z: float) -> String:
	var cold: float = _where.get_noise_2d(x, z) + (land.height(x, z) - 15.0) / 34.0 + [0.0, -0.35, 0.38][lands]
	if cold > 0.06: return "pine"
	var n := _where.get_noise_2d(z + 500.0, x - 300.0)
	if lands == 1: return "maple" if n > -0.14 else "birch"
	return "oak" if n > 0.10 else "birch" if n > -0.10 else "maple"

## The way people walked to the water.
func _path() -> void:
	var best := Vector2.INF
	for k in 48:
		for d in range(14, 76, 2):
			var p := camp + Vector2.from_angle(k * TAU / 48) * d
			if land.height(p.x, p.y) < 0.9:
				if best == Vector2.INF or d < best.distance_to(camp): best = p
				break
	if best == Vector2.INF: return
	var n := ceili(camp.distance_to(best) / 3.0); var side := (best - camp).normalized().orthogonal(); var bend := rng.randf_range(-5, 5)
	for i in n + 1: var t := float(i) / n; trail.append(camp.lerp(best, t) + side * (sin(t * PI) * bend + sin(t * 9.0) * 0.8))

## Raider camps on fairly flat, dry ground, spread over the valley. Tents and logs around one or two fires, loot to dig in.
func _dens() -> void:
	var r := RandomNumberGenerator.new(); r.seed = land._big.seed * 3 + 77
	for i in 900:
		if dens.size() >= 12: break
		var p := Vector2(r.randf_range(-178, 178), r.randf_range(-178, 178)); var h := land.height(p.x, p.y)
		if h < 2.0 or h > 34.0 or p.length() < 72.0 or p.distance_to(camp) < 44.0 or land.edge_at(p.x, p.y) > 168.0 or dens.any(func(d: Dictionary) -> bool: return d.at.distance_to(p) < 47.0): continue
		var steep := 0.0
		for k in 8: var q := p + Vector2.from_angle(k * TAU / 8) * 8.0; steep = maxf(steep, absf(land.height(q.x, q.y) - h)); if land.height(q.x, q.y) < 1.2: steep = 99.0
		if steep > 2.6 + i * 0.004: continue
		if trail.any(func(t: Vector2) -> bool: return t.distance_to(p) < 14.0): continue
		_pitch(p, r)

## A camp around a place: fires, seats, tents, a pile of loot.
func _pitch(p: Vector2, r: RandomNumberGenerator) -> void:
	var turn := r.randf() * TAU; var d := {"at": p, "turn": turn, "fires": [], "seats": [], "work": [], "tents": [], "chest": Vector2.ZERO, "size": r.randi_range(0, 2)}; var here := func(a: float, far: float) -> Vector2: return p + Vector2.from_angle(a + turn) * far
	for f in 1 if d.size == 0 else 2:
		var at: Vector2 = p if d.size == 0 else here.call(f * PI, 4.6); d.fires.append(at)
		for k in 5: var a := turn + k * TAU / 5 + 0.3; var s := at + Vector2.from_angle(a) * 2.15; d.seats.append([s, at])
	for k in 2 + int(d.size): var a: float = 1.1 + k * (PI / (1.0 + d.size)) * 1.7; d.tents.append([here.call(a, 9.2), p])
	for k in 3: var s: Vector2 = here.call(-0.9 + k * 0.28, 8.2); d.work.append([s, here.call(-0.62, 10.0)])
	d.chest = here.call(-0.62, 10.0); for t: Array in d.tents: land.add_solid(t[0].x, t[0].y, 1.6)
	land.add_solid(d.chest.x, d.chest.y, 1.0); dens.append(d)

## One tower in every open land, on the flattest wide spot (D-118).
func _tower() -> void:
	var r := RandomNumberGenerator.new(); r.seed = land._big.seed * 5 + 31; var best := 4.6; var at := Vector2.INF
	for i in 1400:
		var p := Vector2(r.randf_range(-150, 150), r.randf_range(-150, 150)); var h := land.height(p.x, p.y)
		if h < 2.5 or h > 32.0 or p.length() < 62.0 or p.distance_to(camp) < 62.0 or land.edge_at(p.x, p.y) > 158.0: continue
		var steep := 0.0
		for k in 16: var q := p + Vector2.from_angle(k * TAU / 8) * (17.0 if k < 8 else 9.0); var g := land.height(q.x, q.y); steep = maxf(steep, absf(g - h)); if g < 1.4: steep = 99.0
		if steep < best and not trail.any(func(t: Vector2) -> bool: return t.distance_to(p) < 24.0): best = steep; at = p
	if at == Vector2.INF: return
	# The gate looks to the gentlest side.
	var turn := 0.0; var least := 99.0
	for k in 16: var a := k * TAU / 16; var q := at + Vector2.from_angle(a) * 24.0; var d := absf(land.height(q.x, q.y) - land.height(at.x + cos(a) * 15.0, at.y + sin(a) * 15.0)) + (50.0 if land.height(q.x, q.y) < 1.0 else 0.0); if d < least: least = d; turn = a
	var ahead := Vector2.from_angle(turn); dens.append({"at": at, "turn": turn, "keep": true, "wide": 21.0, "gate": at + ahead * 16.0, "fires": [at + ahead.rotated(0.9) * 10.5, at + ahead.rotated(-0.9) * 10.5], "seats": [], "work": [], "tents": [], "chest": at + ahead * 7.2, "size": 2})
	for i in 26: var a := i * TAU / 26; if absf(angle_difference(a, turn)) >= 0.26: for o: float in [-0.06, 0.06]: land.add_solid(at.x + cos(a + o) * 16.0, at.y + sin(a + o) * 16.0, 1.25)
	land.add_solid(at.x, at.y, 5.1); land.add_solid(at.x + ahead.x * 7.2, at.y + ahead.y * 7.2, 0.8)

## A cave opens at the foot of the mountains.
func _mouth() -> void:
	var r := RandomNumberGenerator.new(); r.seed = land._big.seed * 7 + 3; var best := 1e9
	for i in 700:
		var p := Vector2.from_angle(r.randf() * TAU) * r.randf_range(140, 230); var e := land.edge_at(p.x, p.y); var h := land.height(p.x, p.y)
		if e < 158.0 or e > 170.0 or h < 2.0 or h > 22.0 or land.river_at(p.x, p.y).x < 22.0: continue
		var steep := 0.0; for k in 8: var q := p + Vector2.from_angle(k * TAU / 8) * 6.0; steep += absf(land.height(q.x, q.y) - h)
		if steep < best: best = steep; mouth = p
	if mouth == Vector2.INF: return
	mouth_turn = atan2(-mouth.x, -mouth.y); var back := -Vector2(-mouth.x, -mouth.y).normalized(); var side := back.orthogonal()
	for o: Vector2 in [Vector2(0, 2.4), Vector2(-2.6, 0.8), Vector2(2.6, 0.8), Vector2(-4.0, 2.6), Vector2(4.0, 2.6)]: var q := mouth + side * o.x + back * o.y; land.add_solid(q.x, q.y, 1.3)

## A cave: camps in the rooms, crystals along the walls, stones, mushrooms come later.
func _deep() -> void:
	var r := RandomNumberGenerator.new(); r.seed = land._big.seed * 3 + 7; mouth = Vector2(0, 10.0); mouth_turn = PI; var last := 0; var far := 0.0
	for k in land.rooms.size(): var d := Vector2(land.rooms[k].x, land.rooms[k].y).length(); if d > far: far = d; last = k
	for k in range(1, land.rooms.size()):
		var o := land.rooms[k]; if k % 4 == 3: continue   # A pool.
		_pitch(Vector2(o.x, o.y), r); dens[-1].lord = k == last
	for i in 900:
		var p := Vector2(r.randf_range(-170, 170), r.randf_range(-170, 170)); var d := land.outside(p.x, p.y)
		if d < -3.4 or d > -0.9 or p.length() < 7.0 or crystals.any(func(c: Dictionary) -> bool: return Vector2(c.at.x, c.at.z).distance_to(p) < 9.0): continue
		crystals.append({"at": Vector3(p.x, land.height(p.x, p.y), p.y), "turn": r.randf() * TAU, "size": r.randf_range(0.7, 1.9), "color": [Color(0.25, 0.85, 1.0), Color(0.72, 0.42, 1.0), Color(0.35, 1.0, 0.62)][posmod(int(p.x / 60.0) + int(p.y / 60.0), 3)]}); land.add_solid(p.x, p.y, 0.7)
	for i in 420:
		var p := Vector2(r.randf_range(-170, 170), r.randf_range(-170, 170)); var d := land.outside(p.x, p.y)
		if d < -1.0 and p.length() > 8.0 and land.height(p.x, p.y) > 0.4 and land.rooms.any(func(o: Vector3) -> bool: return Vector2(o.x, o.y).distance_to(p) < o.z - 1.0): _rock(p.x, p.y, r.randf_range(0.3, 1.1) if d < -4.0 else r.randf_range(0.7, 2.2))

func _home() -> void:
	for i in 26: var p := Vector2.from_angle(rng.randf() * TAU) * rng.randf_range(15, 25); if land.height(p.x, p.y) > 5.5: _tree(p.x, p.y, ["birch", "maple", "pine"][i % 3], rng.randf_range(0.35, 0.8)) if i < 7 else _bush(p.x, p.y)
	for i in 9: var p := Vector2.from_angle(rng.randf() * TAU) * rng.randf_range(15, 26); _rock(p.x, p.y, rng.randf_range(0.5, 1.8))
	for i in 130: var p := Vector2.from_angle(rng.randf() * TAU) * rng.randf_range(5, 24); var h := land.height(p.x, p.y); if h > 5.0: flowers.append({"at": Vector3(p.x, h, p.y), "turn": rng.randf() * TAU, "size": rng.randf_range(0.7, 1.2), "tint": rng.randi() % 8, "sort": rng.randi() % 6})

## 0 for grass, 1 for bare earth: the camp, its path and the bank where it ends.
func worn(x: float, z: float) -> float:
	var p := Vector2(x, z); var d := p.distance_to(camp); var w := smoothstep(12.5, 6.5, d + land._small.get_noise_2d(x * 3.0, z * 3.0) * 7.0)
	for e in dens: var k := p.distance_to(e.at); if k < 15.0: w = maxf(w, 0.9 * smoothstep(11.5, 5.0, k + land._small.get_noise_2d(x * 3.0, z * 3.0) * 8.0))
	if d > 84.0 or trail.is_empty(): return w
	for i in trail.size() - 1: var q := Geometry2D.get_closest_point_to_segment(p, trail[i], trail[i + 1]); w = maxf(w, smoothstep(2.5, 0.9, p.distance_to(q)))
	return maxf(w, smoothstep(6.0, 2.5, p.distance_to(trail[-1])) * 0.9)

## Five rocks, used at any size and any angle, and always partly buried, so no two look the same.
func _rock(x: float, z: float, r: float, bury := 0.35) -> bool:
	if not _open(x, z, r * 0.35 if r < 1.5 else -r * 0.3, 0.3, 0.62): return false
	if r > 0.55: land.add_solid(x, z, r * 0.86)
	_put("rock", rng.randi() % 5, x, z, Vector3(r, r * rng.randf_range(0.85, 1.15), r), 0, r * (bury + rng.randf_range(-0.1, 0.2)), Vector3(rng.randf() * TAU, rng.randf() * TAU, rng.randf() * TAU)); return true

## Rock you have to walk around: one giant with a skirt of small ones, a loose many-sided patch, or a broken cliff.
func _outcrops() -> void:
	var first := rng.randf() * TAU
	for i in 13:
		var mid := Vector2.from_angle(first + i * 2.4) * rng.randf_range(48, 175); var form := rng.randi() % 3; crops.append(Vector3(mid.x, mid.y, 11.0))
		if form == 0:
			var r := rng.randf_range(4.5, 8.0)
			if not _rock(mid.x, mid.y, r, 0.4): continue
			for k in rng.randi_range(12, 22): var q := mid + Vector2.from_angle(rng.randf() * TAU) * r * rng.randf_range(0.95, 1.9); _rock(q.x, q.y, rng.randf_range(0.35, 1.7) * (1.3 if k < 4 else 1.0))
		elif form == 1:
			var far := []; var sides := rng.randi_range(5, 7)
			for k in sides: far.append(rng.randf_range(5, 13))
			for k in rng.randi_range(22, 34):
				var t := rng.randf() * sides; var a := int(t); var reach := lerpf(far[a], far[(a + 1) % sides], t - a); var d := sqrt(rng.randf()); var q := mid + Vector2.from_angle(t / sides * TAU) * reach * d; _rock(q.x, q.y, rng.randf_range(0.5, 1.3) + (1.0 - d) * rng.randf_range(1.0, 3.2))
		else:
			var along := Vector2.from_angle(rng.randf() * TAU); var side := along.orthogonal(); var half := rng.randf_range(11, 20); var bend := rng.randf_range(-0.03, 0.03)
			for k in rng.randi_range(16, 24):
				var t := rng.randf_range(-half, half); var q := mid + along * t + side * (t * t * bend + rng.randfn() * 1.6); _rock(q.x, q.y, rng.randf_range(1.8, 4.6) * (1.0 - 0.45 * absf(t) / half), 0.25)
			for k in 16: var q := mid + along * rng.randf_range(-half, half) * 1.2 + side * rng.randf_range(-7, 7); _rock(q.x, q.y, rng.randf_range(0.3, 1.0))

func _tree(x: float, z: float, kind: String, k: float) -> bool:
	var r: float = KINDS[kind][0] * k
	if not _open(x, z, KINDS[kind][1] * k * 0.5, 1.6, 0.74): return false
	land.add_solid(x, z, r * 1.25); _put(kind, rng.randi() % 4, x, z, Vector3(k * rng.randf_range(0.9, 1.12), k * rng.randf_range(0.85, 1.2), k * rng.randf_range(0.9, 1.12)), rng.randi() % 4)
	# On a slope the tree stands deeper, until its whole foot is in the ground.
	var t: Dictionary = things[-1]; t.trunk = r; var low: float = t.at.y
	for i in 10: var q := Vector2(x, z) + Vector2.from_angle(i * TAU / 10) * r * 1.45; low = minf(low, land.surface(q.x, q.y) + 0.35 * t.size.y - 0.06)
	t.at.y = low; return true

func _bush(x: float, z: float) -> void:
	if not _open(x, z, 0.5): return
	var r := rng.randf_range(0.7, 1.7); land.add_slow(x, z, r, 0.6); _put("bush", rng.randi() % 3, x, z, Vector3(r, r * rng.randf_range(0.8, 1.25), r), rng.randi() % 4, 0.1)

func _bushes(mid: Vector2, n: int, wide: float) -> void: for k in n: var p := _around(mid, wide); _bush(p.x, p.y)

## A stranger in the woods still belongs there: needles among needles, leaves among leaves.
func _kin(kind: String) -> String: return "pine" if kind in ["pine", "sequoia"] else ["oak", "maple", "birch"][rng.randi() % 3]

## Woods: many of one kind close together, a few strangers, young trees, bushes and stones between them.
func _groves() -> void:
	var giants := 0
	for i in 200:
		if groves.size() >= Recipe.of(land.kind).groves: break
		var mid := Vector2(rng.randf_range(-205, 205), rng.randf_range(-205, 205)); var h := land.height(mid.x, mid.y)
		if h < 2.5 or mid.length() < 34.0 or mid.distance_to(camp) < 32.0 or land.edge_at(mid.x, mid.y) > 205.0: continue
		var kind := kind_at(mid.x, mid.y)
		if giants < 2 and i > 3 and mid.length() > 75.0 and kind == "pine": kind = "sequoia"
		var room: float = KINDS[kind][1]; var want := rng.randi_range(15, 24) if kind != "sequoia" else rng.randi_range(7, 10); var wide := room * sqrt(want) * 0.62; var clash := false
		for g in groves: if Vector2(g.x, g.y).distance_to(mid) < (g.z + wide) * 0.85: clash = true
		if clash: continue
		var got := 0
		for k in want * 9:
			if got >= want: break
			var p := _around(mid, wide); if _tree(p.x, p.y, kind, rng.randf_range(0.78, 1.2)): got += 1
		if got < 6: continue
		if kind == "sequoia": giants += 1
		groves.append(Vector3(mid.x, mid.y, wide))
		for k in rng.randi_range(2, 3): var p := _around(mid, wide * 1.1); _tree(p.x, p.y, _kin(kind), rng.randf_range(0.7, 1.0))
		for k in rng.randi_range(8, 16): var p := _around(mid, wide * 1.25); _tree(p.x, p.y, kind if kind != "sequoia" and rng.randf() < 0.7 else _kin(kind), rng.randf_range(0.16, 0.42))
		for k in rng.randi_range(5, 8): _bushes(_around(mid, wide * 1.2), rng.randi_range(6, 14), rng.randf_range(2.5, 5.5))
		for k in rng.randi_range(4, 9): var p := _around(mid, wide * 1.2); _rock(p.x, p.y, rng.randf_range(0.3, 1.5))

func _bramble(x: float, z: float, r: float) -> void:
	land.add_slow(x, z, r, Land.THORNS); _put("bramble", rng.randi() % 2, x, z, Vector3(r, r * rng.randf_range(0.75, 1.1), r) / 1.5)

func _brambles() -> void:
	for i in int(Recipe.of(land.kind).brambles):
		var mid := Vector2(rng.randf_range(-170, 170), rng.randf_range(-170, 170)); var wide := rng.randf_range(4, 11)
		for k in int(wide * wide * 0.55): var p := _around(mid, wide); if _open(p.x, p.y, 0.6): _bramble(p.x, p.y, rng.randf_range(1.2, 1.9))

func _loose() -> void:
	for i in int(Recipe.of(land.kind).loose): var q := Vector2(rng.randf_range(-205, 205), rng.randf_range(-205, 205)); _tree(q.x, q.y, kind_at(q.x, q.y), rng.randf_range(0.5, 1.25))
	# Bushes lean against rock groups, stand in small clumps of their own, and here and there alone.
	for c in crops: for k in rng.randi_range(2, 4): _bushes(Vector2(c.x, c.y) + Vector2.from_angle(rng.randf() * TAU) * c.z * rng.randf_range(0.6, 1.25), rng.randi_range(3, 8), rng.randf_range(1.6, 3.4))
	for i in 46: _bushes(Vector2(rng.randf_range(-195, 195), rng.randf_range(-195, 195)), rng.randi_range(2, 5), 1.9)
	for i in int(90 * Recipe.of(land.kind).bushes): _bush(rng.randf_range(-195, 195), rng.randf_range(-195, 195))
	for i in 34: var mid := Vector2(rng.randf_range(-195, 195), rng.randf_range(-195, 195)); _bushes(mid, rng.randi_range(5, 16), rng.randf_range(2.5, 6)); for k in rng.randi_range(0, 4): var p := _around(mid, 6); _rock(p.x, p.y, rng.randf_range(0.3, 1.2))
	for i in 130: _rock(rng.randf_range(-205, 205), rng.randf_range(-205, 205), rng.randf_range(0.25, 1.6) if i % 9 else rng.randf_range(2.0, 3.6))

func _driftwood() -> void:
	for i in 5200:
		var x := rng.randf_range(-190, 190); var z := rng.randf_range(-190, 190); var h := land.height(x, z)
		if h > 0.05 and h < 1.0 and land.normal(x, z).y > 0.85 and rng.randf() < 0.75: _put("drift", rng.randi() % 3, x, z, Vector3.ONE * rng.randf_range(0.6, 1.9), 0, 0.03)

func _flowers() -> void:
	for i in [95, 150, 70][lands]:
		var mid := Vector2(rng.randf_range(-170, 170), rng.randf_range(-170, 170)) if i > 8 else Vector2.from_angle(rng.randf() * TAU) * rng.randf_range(5, 40); var wide := rng.randf_range(2.5, 9); var tint := rng.randi() % 8; var sort := rng.randi() % 6; var big := rng.randf_range(0.75, 1.35)
		for k in int(wide * wide * 1.1):
			var p := _around(mid, wide); var h := land.height(p.x, p.y)
			if h < 1.7 or h > land.snow - 1.0 or land.normal(p.x, p.y).y < 0.84 or worn(p.x, p.y) > 0.3: continue
			flowers.append({"at": Vector3(p.x, h, p.y), "turn": rng.randf() * TAU, "size": big * rng.randf_range(0.75, 1.3), "tint": tint if rng.randf() < 0.85 else rng.randi() % 8, "sort": sort if rng.randf() < 0.9 else rng.randi() % 6})

## Flat stones to hop over where the river is shallow.
func _fords() -> void:
	for f in land.fords:
		var over := Vector2.from_angle(f.z).orthogonal()
		for k in range(-4, 5): var p := Vector2(f.x, f.y) + over * k * 1.5 + Vector2(rng.randfn(), rng.randfn()) * 0.35; var h := land.height(p.x, p.y); if h < 0.25: var s := rng.randf_range(0.45, 0.75); _put("rock", rng.randi() % 5, p.x, p.y, Vector3(s * 1.2, s, s * 1.2), 0, h + 0.12)

const PICK := {"red": "red berries", "blue": "blue berries", "carrot": "carrots", "beet": "beets", "herb": "herbs", "fish": "fish", "fowl": "fowl"}
## Berries by the woods, roots in the meadows, herbs along the water.
func _forage() -> void:
	for g in groves: if rng.randf() < 0.75: var what: String = ["red", "blue"][rng.randi() % 2]; var mid := Vector2(g.x, g.y) + Vector2.from_angle(rng.randf() * TAU) * g.z * 1.25; for k in rng.randi_range(2, 4): _pick(what, _around(mid, 4.0), 0.9)
	for i in 30: var what: String = ["carrot", "beet"][rng.randi() % 2]; var mid := Vector2(rng.randf_range(-170, 170), rng.randf_range(-170, 170)); for k in rng.randi_range(3, 6): _pick(what, _around(mid, 2.6), 0.3)
	for i in 400:
		if forage.size() > 230: break
		var p := Vector2(rng.randf_range(-180, 180), rng.randf_range(-180, 180)); var h := land.height(p.x, p.y); if h > 0.5 and h < 2.4: for k in 3: _pick("herb", _around(p, 2.0), 0.3, 0.5)

func _pick(what: String, p: Vector2, r_: float, low := 1.5) -> void:
	if _open(p.x, p.y, r_, low) and land.height(p.x, p.y) < land.snow - 1.0: forage.append({"kind": what, "at": Vector3(p.x, land.height(p.x, p.y), p.y), "turn": rng.randf() * TAU, "size": rng.randf_range(0.85, 1.2), "taken": false})

## The share of walkable ground you can reach on foot from the start. Zero if the camp is cut off.
func reachable() -> float:
	var f := Flow.new(land); f.follow(Vector3.ZERO, true); var all := 0; var got := 0
	for k in f.open.size(): if f.open[k] == 1: all += 1; if f.steps[k] >= 0: got += 1
	var near := false
	for o: Vector2 in [Vector2.ZERO, Vector2(4, 0), Vector2(-4, 0), Vector2(0, 4), Vector2(0, -4)]: if f.reaches(camp.x + o.x, camp.y + o.y): near = true
	return float(got) / all if near else 0.0
