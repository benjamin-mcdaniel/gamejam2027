class_name Layout
extends RefCounted
## Decides where everything in the valley stands, from the seed. No graphics, so tests can prove you can get around.

## Trunk radius and room between trunks, in yards, after the tree models.
const KINDS := {"oak": [1.0, 9.5], "maple": [0.85, 8.0], "birch": [0.30, 4.6], "pine": [0.48, 5.8], "sequoia": [2.5, 14.0]}
const COMMON := ["oak", "maple", "birch", "pine"]
var land: Land
var rng := RandomNumberGenerator.new()
var things: Array[Dictionary] = []    ## kind, shape, at, turn (x, y, z), size (x, y, z) and tint.
var flowers: Array[Dictionary] = []
var groves: Array[Vector3] = []       ## x, z, radius.
var camp := Vector2.ZERO
var camp_turn := 0.0

func _init(l: Land) -> void:
	land = l; rng.seed = hash(land._big.seed) + 11
	_camp(); _outcrops(); _groves(); _brambles(); _loose(); _driftwood(); _flowers()

func _open(x: float, z: float, r: float, low := 1.4, steep := 0.80) -> bool:
	if Vector2(x, z).length() < 13.0 + r or Vector2(x, z).distance_to(camp) < 15.0 + r: return false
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

## Five rocks, used at any size and any angle, and always partly buried, so no two look the same.
func _rock(x: float, z: float, r: float, bury := 0.35) -> bool:
	if not _open(x, z, r * 0.35 if r < 1.5 else -r * 0.3, 0.3, 0.62): return false
	if r > 0.55: land.add_solid(x, z, r * 0.86)
	_put("rock", rng.randi() % 5, x, z, Vector3(r, r * rng.randf_range(0.85, 1.15), r), 0, r * (bury + rng.randf_range(-0.1, 0.2)), Vector3(rng.randf() * TAU, rng.randf() * TAU, rng.randf() * TAU)); return true

## Rock you have to walk around: one giant with a skirt of small ones, a loose many-sided patch, or a broken cliff.
func _outcrops() -> void:
	var first := rng.randf() * TAU
	for i in 13:
		var mid := Vector2.from_angle(first + i * 2.4) * rng.randf_range(48, 175); var form := rng.randi() % 3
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
	land.add_solid(x, z, r * 1.25); _put(kind, rng.randi() % 4, x, z, Vector3(k * rng.randf_range(0.9, 1.12), k * rng.randf_range(0.85, 1.2), k * rng.randf_range(0.9, 1.12)), rng.randi() % 4); return true

func _bush(x: float, z: float) -> void:
	if not _open(x, z, 0.5): return
	var r := rng.randf_range(0.7, 1.7); land.add_slow(x, z, r, 0.6); _put("bush", rng.randi() % 3, x, z, Vector3(r, r * rng.randf_range(0.8, 1.25), r), rng.randi() % 4, 0.1)

func _bushes(mid: Vector2, n: int, wide: float) -> void: for k in n: var p := _around(mid, wide); _bush(p.x, p.y)

## Woods: many of one kind close together, a few strangers, young trees, bushes and stones between them.
func _groves() -> void:
	var giants := 0
	for i in 200:
		if groves.size() >= 27: break
		var mid := Vector2(rng.randf_range(-205, 205), rng.randf_range(-205, 205)); var h := land.height(mid.x, mid.y)
		if h < 2.5 or mid.length() < 34.0 or mid.distance_to(camp) < 32.0 or land.edge_at(mid.x, mid.y) > 205.0: continue
		var kind: String = "pine" if h > 17.0 else COMMON[rng.randi() % 4]
		if giants < 2 and i > 3 and mid.length() > 75.0: kind = "sequoia"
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
		for k in rng.randi_range(2, 3): var p := _around(mid, wide * 1.1); _tree(p.x, p.y, COMMON[rng.randi() % 4], rng.randf_range(0.7, 1.0))
		for k in rng.randi_range(8, 16): var p := _around(mid, wide * 1.25); _tree(p.x, p.y, kind if kind != "sequoia" and rng.randf() < 0.7 else COMMON[rng.randi() % 4], rng.randf_range(0.16, 0.42))
		for k in rng.randi_range(5, 8): _bushes(_around(mid, wide * 1.2), rng.randi_range(6, 14), rng.randf_range(2.5, 5.5))
		for k in rng.randi_range(4, 9): var p := _around(mid, wide * 1.2); _rock(p.x, p.y, rng.randf_range(0.3, 1.5))

func _bramble(x: float, z: float, r: float) -> void:
	land.add_slow(x, z, r, 0.35); _put("bramble", rng.randi() % 2, x, z, Vector3(r, r * rng.randf_range(0.75, 1.1), r) / 1.5)

func _brambles() -> void:
	for i in 14:
		var mid := Vector2(rng.randf_range(-170, 170), rng.randf_range(-170, 170)); var wide := rng.randf_range(4, 11)
		for k in int(wide * wide * 0.55): var p := _around(mid, wide); if _open(p.x, p.y, 0.6): _bramble(p.x, p.y, rng.randf_range(1.2, 1.9))

func _loose() -> void:
	for i in 46: _tree(rng.randf_range(-205, 205), rng.randf_range(-205, 205), COMMON[rng.randi() % 4], rng.randf_range(0.5, 1.25))
	for i in 34: var mid := Vector2(rng.randf_range(-195, 195), rng.randf_range(-195, 195)); _bushes(mid, rng.randi_range(5, 16), rng.randf_range(2.5, 6)); for k in rng.randi_range(0, 4): var p := _around(mid, 6); _rock(p.x, p.y, rng.randf_range(0.3, 1.2))
	for i in 130: _rock(rng.randf_range(-205, 205), rng.randf_range(-205, 205), rng.randf_range(0.25, 1.6) if i % 9 else rng.randf_range(2.0, 3.6))

func _driftwood() -> void:
	for i in 5200:
		var x := rng.randf_range(-190, 190); var z := rng.randf_range(-190, 190); var h := land.height(x, z)
		if h > 0.05 and h < 1.0 and land.normal(x, z).y > 0.85 and rng.randf() < 0.75: _put("drift", rng.randi() % 3, x, z, Vector3.ONE * rng.randf_range(0.6, 1.9), 0, 0.03)

func _flowers() -> void:
	for i in 95:
		var mid := Vector2(rng.randf_range(-170, 170), rng.randf_range(-170, 170)) if i > 8 else Vector2.from_angle(rng.randf() * TAU) * rng.randf_range(5, 40); var wide := rng.randf_range(2.5, 9); var tint := rng.randi() % 5
		for k in int(wide * wide * 1.1):
			var p := _around(mid, wide); var h := land.height(p.x, p.y)
			if h < 1.7 or h > 38.0 or land.normal(p.x, p.y).y < 0.84 or p.distance_to(camp) < 8.0: continue
			flowers.append({"at": Vector3(p.x, h, p.y), "turn": rng.randf() * TAU, "size": rng.randf_range(0.7, 1.3), "tint": tint if rng.randf() < 0.88 else rng.randi() % 5})

## The share of walkable ground you can reach on foot from the start. Zero if the camp is cut off.
func reachable() -> float:
	var f := Flow.new(land); f.follow(Vector3.ZERO, true); var all := 0; var got := 0
	for k in f.open.size(): if f.open[k] == 1: all += 1; if f.steps[k] >= 0: got += 1
	var near := false
	for o: Vector2 in [Vector2.ZERO, Vector2(4, 0), Vector2(-4, 0), Vector2(0, 4), Vector2(0, -4)]: if f.reaches(camp.x + o.x, camp.y + o.y): near = true
	return float(got) / all if near else 0.0
