class_name Layout
extends RefCounted
## Decides where everything in the valley stands, from the seed. No graphics, so tests can prove you can get around.

const TREES := ["pine", "oak", "maple", "birch"]
var land: Land
var rng := RandomNumberGenerator.new()
var things: Array[Dictionary] = []    ## kind, shape, at, turn, size (x, y, z) and tint.
var flowers: Array[Dictionary] = []
var camp := Vector2.ZERO
var camp_turn := 0.0

func _init(l: Land) -> void:
	land = l; rng.seed = hash(land._big.seed) + 11
	_camp(); _walls(); _trains(); _brambles(); _groves(); _bushes(); _driftwood(); _flowers()

func _open(x: float, z: float, r: float, low := 1.4, steep := 0.80) -> bool:
	var h := land.height(x, z)
	if h < low or h > 46.0 or land.normal(x, z).y < steep or land.edge_at(x, z) > 214.0: return false
	if Vector2(x, z).length() < 13.0 + r or Vector2(x, z).distance_to(camp) < 15.0 + r: return false
	for s: Vector3 in land.solids_near(x, z): if Vector2(s.x - x, s.y - z).length() < s.z + r: return false
	return true

func _put(kind: String, shape: int, x: float, z: float, size: Vector3, tint := 0) -> void:
	things.append({"kind": kind, "shape": shape, "at": Vector3(x, land.height(x, z), z), "turn": rng.randf() * TAU, "size": size, "tint": tint})

func _camp() -> void:
	var best := INF
	for i in 900:
		var p := Vector2.from_angle(rng.randf() * TAU) * rng.randf_range(42, 110); var h := land.height(p.x, p.y)
		if h < 2.4 or h > 20.0 or land.edge_at(p.x, p.y) > 170.0: continue
		var rough := 0.0
		for k in 8:
			var q := p + Vector2.from_angle(k * TAU / 8) * 9.0; rough += absf(land.height(q.x, q.y) - h)
		if rough < best: best = rough; camp = p
	camp_turn = atan2(-camp.x, -camp.y)   # Opens toward where you start.

## Long rock walls across the way out from the start. Go around, or push through the brambles in the gap.
func _walls() -> void:
	var first := rng.randf() * TAU
	for i in 6:
		var a := first + i * TAU / 6 + rng.randf_range(-0.25, 0.25); var mid := Vector2.from_angle(a) * rng.randf_range(62, 140)
		var along := Vector2.from_angle(a + PI / 2 + rng.randf_range(-0.35, 0.35)); var half := rng.randf_range(20, 36); var bend := rng.randf_range(-0.012, 0.012); var gap := rng.randf_range(-half * 0.5, half * 0.5)
		var t := -half
		while t < half:
			var r := rng.randf_range(1.5, 2.7) * (1.0 - 0.35 * absf(t) / half); var p := mid + along * t + along.orthogonal() * t * t * bend
			if absf(t - gap) < 4.5:
				if _open(p.x, p.y, 1.2): _bramble(p.x, p.y, 1.7)
				t += 2.0; continue
			if _open(p.x, p.y, -1.0, 1.0, 0.72):
				land.add_solid(p.x, p.y, r * 0.92); _put("rock", rng.randi() % 4, p.x, p.y, Vector3(r, r * rng.randf_range(0.9, 1.5), r))
			t += r * 1.45

## Lines of rocks that start big and get smaller.
func _trains() -> void:
	for i in 30:
		var p := Vector2(rng.randf_range(-190, 190), rng.randf_range(-190, 190)); var a := rng.randf() * TAU; var r := rng.randf_range(1.2, 2.4)
		for k in rng.randi_range(5, 10):
			if _open(p.x, p.y, r, 0.2, 0.7):
				if r > 0.5: land.add_solid(p.x, p.y, r * 0.9)
				_put("rock", rng.randi() % 4, p.x, p.y, Vector3(r, r * rng.randf_range(0.7, 1.15), r))
			a += rng.randf_range(-0.4, 0.4); p += Vector2.from_angle(a) * r * rng.randf_range(1.8, 3.0) + Vector2(rng.randf() - 0.5, rng.randf() - 0.5) * r; r *= rng.randf_range(0.66, 0.92)

func _bramble(x: float, z: float, r: float) -> void:
	land.add_slow(x, z, r, 0.35); _put("bramble", rng.randi() % 2, x, z, Vector3(r, r * rng.randf_range(0.75, 1.1), r) / 1.5)

func _brambles() -> void:
	for i in 11:
		var mid := Vector2(rng.randf_range(-170, 170), rng.randf_range(-170, 170)); var wide := rng.randf_range(5, 11)
		for k in int(wide * wide * 0.55):
			var p := mid + Vector2.from_angle(rng.randf() * TAU) * sqrt(rng.randf()) * wide
			if _open(p.x, p.y, 0.6): _bramble(p.x, p.y, rng.randf_range(1.2, 1.9))

func _tree(x: float, z: float, kind: String) -> void:
	if not _open(x, z, 3.1): return
	# No two the same: height and width vary on their own.
	var wide := rng.randf_range(0.75, 1.25); var tall := wide * rng.randf_range(0.8, 1.55)
	if rng.randf() < 0.16: wide *= 0.5; tall *= 0.5
	land.add_solid(x, z, 0.5 * wide); _put(kind, rng.randi() % 4, x, z, Vector3(wide, tall, wide), rng.randi() % 4)

func _groves() -> void:
	for i in 60:
		var mid := Vector2(rng.randf_range(-205, 205), rng.randf_range(-205, 205)); var wide := rng.randf_range(15, 36)
		var kind: String = "pine" if land.height(mid.x, mid.y) > 15.0 else TREES[rng.randi() % 4]
		for k in int(wide * rng.randf_range(0.45, 0.85)):
			var p := mid + Vector2.from_angle(rng.randf() * TAU) * sqrt(rng.randf()) * wide
			_tree(p.x, p.y, kind if rng.randf() < 0.72 else TREES[rng.randi() % 4])
	for i in 130: _tree(rng.randf_range(-210, 210), rng.randf_range(-210, 210), TREES[rng.randi() % 4])

func _bushes() -> void:
	for i in 75:
		var mid := Vector2(rng.randf_range(-200, 200), rng.randf_range(-200, 200))
		for k in rng.randi_range(1, 7):
			var p := mid + Vector2.from_angle(rng.randf() * TAU) * rng.randf() * 6.0
			if not _open(p.x, p.y, 0.7): continue
			var r := rng.randf_range(0.7, 1.3); land.add_slow(p.x, p.y, r, 0.6); _put("bush", rng.randi() % 3, p.x, p.y, Vector3(r, r * rng.randf_range(0.8, 1.2), r), rng.randi() % 4)

func _driftwood() -> void:
	for i in 2200:
		var x := rng.randf_range(-190, 190); var z := rng.randf_range(-190, 190); var h := land.height(x, z)
		if h > 0.1 and h < 0.9 and land.normal(x, z).y > 0.85 and rng.randf() < 0.6: _put("drift", rng.randi() % 2, x, z, Vector3.ONE * rng.randf_range(0.7, 1.4))

func _flowers() -> void:
	for i in 95:
		var mid := Vector2(rng.randf_range(-170, 170), rng.randf_range(-170, 170)) if i > 8 else Vector2.from_angle(rng.randf() * TAU) * rng.randf_range(5, 40); var wide := rng.randf_range(2.5, 9); var tint := rng.randi() % 5
		for k in int(wide * wide * 1.1):
			var p := mid + Vector2.from_angle(rng.randf() * TAU) * sqrt(rng.randf()) * wide; var h := land.height(p.x, p.y)
			if h < 1.7 or h > 38.0 or land.normal(p.x, p.y).y < 0.84 or p.distance_to(camp) < 8.0: continue
			flowers.append({"at": Vector3(p.x, h, p.y), "turn": rng.randf() * TAU, "size": rng.randf_range(0.7, 1.3), "tint": tint if rng.randf() < 0.88 else rng.randi() % 5})

## The share of walkable ground you can reach on foot from the start. Zero if the camp is cut off.
func reachable() -> float:
	var step := 2.0; var n := int(200 / step); var open := {}; var total := 0
	for i in range(-n, n + 1):
		for j in range(-n, n + 1):
			var x := i * step; var z := j * step
			if land.edge_at(x, z) > 195.0 or land.normal(x, z).y < 0.66: continue
			var free := true
			for s: Vector3 in land.solids_near(x, z): if Vector2(s.x - x, s.y - z).length() < s.z + 0.45: free = false
			if free: open[Vector2i(i, j)] = true; total += 1
	var queue: Array[Vector2i] = [Vector2i.ZERO]; var seen := {Vector2i.ZERO: true}; var at := 0
	while at < queue.size():
		var c := queue[at]; at += 1
		for d: Vector2i in [Vector2i.LEFT, Vector2i.RIGHT, Vector2i.UP, Vector2i.DOWN]:
			if open.has(c + d) and not seen.has(c + d): seen[c + d] = true; queue.append(c + d)
	return float(seen.size()) / total if seen.has(Vector2i(roundi(camp.x / step), roundi(camp.y / step))) else 0.0
