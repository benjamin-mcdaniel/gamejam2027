class_name Land
extends RefCounted
## The shape of a valley. Pure numbers from a seed, so tests can run it without graphics. One unit is one yard.

const HALF := 300.0          ## The place ends here. Mountains rise before the edge.
const WATER := 0.0
const TILE := 2.5
const N := 240
const SOFT := 172.0          ## From here the climb gets slower, until nobody gets any higher.
const LIMIT := 212.0
var river := PackedVector2Array()   ## From the foot of the mountain down to the lake, a point every few yards.
var fords: Array[Vector3] = []      ## Shallow places to cross: x, z and the direction of the river.
var snow := 30.0                    ## Snow lies above this height.
var _far := PackedFloat32Array()    ## Yards along the river at each point.
var _reach := {}                    ## By area: the pieces of river close enough to matter.
const THORNS := 0.7                 ## Pace in brambles. Bushes are slower but do not hurt.
const REACH := 44.0
const FORD := 46.0                  ## Yards between crossings.
var lake := Vector2(38, -62)
var rooms: Array[Vector3] = []      ## Caves: x, z and radius. The first is where you come in.
var links: Array[Vector2i] = []     ## Caves: which rooms a passage joins.
var relief := 26.0
var _big := FastNoiseLite.new()
var _small := FastNoiseLite.new()
var solids: Array[Vector3] = []   ## x, z and radius of trees and rocks.
var slows: Array[Vector4] = []    ## x, z, radius and how fast you move inside, from 0 to 1.
var _cells := {}
var _slow_cells := {}
var _grid := PackedVector3Array() ## Corners of the polygons you see.

var kind := "forest"                ## Which recipe made this place (recipe.gd).
func _init(world_seed: int, kind_ := "forest") -> void:
	kind = kind_
	for n: FastNoiseLite in [_big, _small]:
		n.seed = world_seed
		n.noise_type = FastNoiseLite.TYPE_SIMPLEX_SMOOTH
		n.fractal_octaves = 3
	_big.frequency = 0.0055
	_small.frequency = 0.03
	_small.seed = world_seed + 1
	if world_seed != 7: # Seed 7 is the first valley the owner liked. Keep it as it was.
		var r := RandomNumberGenerator.new(); r.seed = world_seed; lake = Vector2.from_angle(r.randf() * TAU) * r.randf_range(62, 100); relief = r.randf_range(17, 36)
	snow = [30.0, 36.0, 21.0][posmod(hash(world_seed * 7 + 3), 3)]; relief *= Recipe.of(kind).relief
	if kind == "cave": snow = 999.0; lake = Vector2(999, 999); _rooms(world_seed)
	elif kind == "hideout": lake = Vector2.ZERO
	else: _dig()

## Rooms spread out and joined by passages: first the shortest way to reach them all, then two more, so there are loops.
func _rooms(world_seed: int) -> void:
	var r := RandomNumberGenerator.new(); r.seed = world_seed * 13 + 5; rooms.append(Vector3(0, 0, 13))
	for i in 900:
		if rooms.size() >= 10: break
		var p := Vector3(r.randf_range(-145, 145), r.randf_range(-145, 145), r.randf_range(14, 23))
		if not rooms.any(func(o: Vector3) -> bool: return Vector2(o.x - p.x, o.y - p.y).length() < o.z + p.z + 16.0): rooms.append(p)
	var far := func(a: int, b: int) -> float: return Vector2(rooms[a].x - rooms[b].x, rooms[a].y - rooms[b].y).length()
	var done := [0]; var all: Array = []
	while done.size() < rooms.size():
		var best := [1e9, 0, 0]
		for a: int in done: for b in rooms.size(): if not done.has(b) and far.call(a, b) < best[0]: best = [far.call(a, b), a, b]
		links.append(Vector2i(best[1], best[2])); done.append(best[2])
	for a in rooms.size(): for b in range(a + 1, rooms.size()): if not links.has(Vector2i(a, b)) and not links.has(Vector2i(b, a)): all.append([far.call(a, b), Vector2i(a, b)])
	all.sort(); for k in mini(2, all.size()): links.append(all[k][1])

## Caves: how far outside the open space you are. Below zero is inside.
func outside(x: float, z: float) -> float:
	var d := 1e9; var p := Vector2(x, z)
	for o in rooms: d = minf(d, p.distance_to(Vector2(o.x, o.y)) - o.z)
	for l in links:
		var a := rooms[l.x]; var b := rooms[l.y]; var q := Geometry2D.get_closest_point_to_segment(p + Vector2(_small.get_noise_2d(x * 0.7, z * 0.7), _small.get_noise_2d(z * 0.7, x * 0.7 + 90.0)) * 9.0, Vector2(a.x, a.y), Vector2(b.x, b.y)); d = minf(d, (p + Vector2(_small.get_noise_2d(x * 0.7, z * 0.7), _small.get_noise_2d(z * 0.7, x * 0.7 + 90.0)) * 9.0).distance_to(q) - 7.2)
	return d + _small.get_noise_2d(x * 2.2, z * 2.2) * 2.6

func _floor_of(x: float, z: float) -> float:
	var h := 3.2 + _big.get_noise_2d(x * 1.5, z * 1.5) * 4.0 + _small.get_noise_2d(x, z) * 0.9
	for k in range(3, rooms.size(), 4): h -= 6.5 * smoothstep(rooms[k].z * 0.62, rooms[k].z * 0.2, Vector2(x, z).distance_to(Vector2(rooms[k].x, rooms[k].y)))   # Some rooms hold a pool.
	return h

## Where the rock above you begins. Under the open sky that is very far.
func ceiling(x: float, z: float) -> float:
	if kind != "cave": return 999.0
	var d := outside(x, z); return 5.5 + _big.get_noise_2d(x * 1.5, z * 1.5) * 4.0 + 12.0 * smoothstep(0.5, -12.0, d) + _small.get_noise_2d(x * 2.0, z * 2.0 + 300.0) * 2.5 - maxf(0.0, d) * 1.5

func height(x: float, z: float) -> float:
	if kind == "cave": return _floor_of(x, z) + minf(34.0, pow(maxf(0.0, outside(x, z) + 1.2), 1.5) * 2.4)
	if kind == "hideout":
		# A flat rock in a mountain lake: cliffs all around, a beach on one side.
		var p := Vector2(x, z); var far := p.length() + _small.get_noise_2d(x, z) * 5.0; var wide := lerpf(8.0, 34.0, smoothstep(0.5, 0.95, p.normalized().dot(Vector2(0.3, 1).normalized())))
		return lerpf(7.0 + _small.get_noise_2d(x, z) * 0.5, -6.5, smoothstep(22.0, 22.0 + wide, far)) + _rise(x, z)
	var h := 7.0 + _big.get_noise_2d(x, z) * relief + _small.get_noise_2d(x, z) * 2.4
	# A gentle meadow where you start.
	h = lerpf(5.0 + _small.get_noise_2d(x, z) * 1.2, h, smoothstep(14.0, 60.0, Vector2(x, z).length()))
	var d := (Vector2(x, z) - lake).length() + _small.get_noise_2d(z, x) * 14.0
	h = lerpf(-7.5, h, smoothstep(16.0, 58.0, d))
	h += _rise(x, z)
	# The river cuts its bed down to the water. Every so often it is shallow enough to walk through.
	var r := river_at(x, z)
	if r.x < REACH:
		var half := 3.9 + 1.3 * sin(r.y * 0.045); var bed := lerpf(-1.9, -0.45, smoothstep(6.5, 3.0, absf(fmod(r.y, FORD) - FORD * 0.5)))
		h = minf(h, lerpf(bed, h, lerpf(1.0, smoothstep(half * 0.5, half + 9.0 + maxf(0.0, h) * 1.25, r.x), smoothstep(0.0, 22.0, r.y))))
		if r.y > 26.0 and d > 46.0: h = maxf(h, lerpf(-9.0, -0.55, smoothstep(6.5, 3.0, absf(fmod(r.y, FORD) - FORD * 0.5)) * smoothstep(19.0, 12.0, r.x)))
	return h

## Mountains rise smoothly out of the grass on every side.
func _rise(x: float, z: float) -> float:
	var h := pow(maxf(0.0, edge_at(x, z) - 185.0) / 100.0, 1.4) * 70.0 * (1.0 + _small.get_noise_2d(x * 0.6, z * 0.6) * 0.35)
	# Sharp ridges, gullies and ledges instead of smooth walls.
	var high := edge_at(x, z) - 196.0
	if high > 0.0:
		var ridge := 1.0 - absf(_small.get_noise_2d(x * 0.55 + 700.0, z * 0.55)) * 3.2; h += (ridge * 20.0 + _small.get_noise_2d(x * 1.9, z * 1.9) * 7.0) * smoothstep(0.0, 42.0, high)
		h = lerpf(h, roundf(h / 7.0) * 7.0 + _small.get_noise_2d(x * 2.0, z * 2.0) * 2.0, 0.45 * smoothstep(8.0, 40.0, high))
	return h

## How far the river is, and how far along it that is.
func river_at(x: float, z: float) -> Vector2:
	var out := Vector2(999, 0); var p := Vector2(x, z)
	for i: int in _reach.get(Vector2i(floori(x / 12.0), floori(z / 12.0)), []):
		var q := Geometry2D.get_closest_point_to_segment(p, river[i], river[i + 1]); var d := p.distance_to(q)
		if d < out.x: out = Vector2(d, _far[i] + river[i].distance_to(q))
	return out

## Finds the lowest way from the mountains to the lake and smooths it into bends.
func _dig() -> void:
	var grid := AStarGrid2D.new(); grid.region = Rect2i(-24, -24, 49, 49); grid.diagonal_mode = AStarGrid2D.DIAGONAL_MODE_ALWAYS; grid.update()
	for i in range(-24, 25): for j in range(-24, 25): var x := i * 10.0; var z := j * 10.0; grid.set_point_weight_scale(Vector2i(i, j), 1.0 + pow(maxf(0.0, height(x, z) - 1.0) / 5.0, 2.0) + maxf(0.0, 0.5 + _small.get_noise_2d(x * 1.7, z * 1.7)) * 2.5 + (60.0 if Vector2(x, z).length() < 42.0 else 0.0))
	var r := RandomNumberGenerator.new(); r.seed = hash(_big.seed) + 5; var way := -lake.normalized().rotated(r.randf_range(-0.9, 0.9)); var top := way * 120.0
	while edge_at(top.x, top.y) < 198.0: top += way * 4.0
	var path := PackedVector2Array(); for c in grid.get_id_path(Vector2i((top / 10.0).round()).clamp(Vector2i(-24, -24), Vector2i(24, 24)), Vector2i((lake / 10.0).round())): path.append(Vector2(c) * 10.0)
	if path.size() < 4: return
	for k in 3:
		var soft := PackedVector2Array([path[0]])
		for i in path.size() - 1: soft.append(path[i].lerp(path[i + 1], 0.25)); soft.append(path[i].lerp(path[i + 1], 0.75))
		soft.append(path[-1]); path = soft
	for i in range(1, path.size() - 1): path[i] += (path[i + 1] - path[i - 1]).normalized().orthogonal() * _small.get_noise_1d(i * 0.7) * 9.0
	_far.append(0.0); for i in range(1, path.size()): _far.append(_far[-1] + path[i].distance_to(path[i - 1]))
	for i in path.size() - 1:
		var m := (path[i] + path[i + 1]) / 2; var n := ceili(REACH / 12.0) + 1; var c := Vector2i(floori(m.x / 12.0), floori(m.y / 12.0))
		for a in range(-n, n + 1): for b in range(-n, n + 1):
			if Vector2(a, b).length() * 12.0 > REACH + 20.0: continue
			if not _reach.has(c + Vector2i(a, b)): _reach[c + Vector2i(a, b)] = []
			_reach[c + Vector2i(a, b)].append(i)
	river = path
	for k in int(_far[-1] / FORD):
		var along := (k + 0.5) * FORD; var i := 0
		while i < _far.size() - 2 and _far[i + 1] < along: i += 1
		var p := river[i].lerp(river[i + 1], (along - _far[i]) / maxf(0.01, _far[i + 1] - _far[i]))
		var turn := (river[i + 1] - river[i]).angle(); var deep := 0.0
		for q in range(-9, 10): var o := p + Vector2.from_angle(turn).orthogonal() * q; deep = minf(deep, height(o.x, o.y))
		if along > 26.0 and p.distance_to(lake) > 46.0 and deep > -1.0: fords.append(Vector3(p.x, p.y, turn))

func edge_at(x: float, z: float) -> float: return maxf(absf(x), absf(z)) + _big.get_noise_2d(z, x) * 30.0

func normal(x: float, z: float) -> Vector3:
	return Vector3(height(x - 0.5, z) - height(x + 0.5, z), 1.0, height(x, z - 0.5) - height(x, z + 0.5)).normalized()

## Corners sit slightly off the grid, so the polygons do not line up in rows.
func corners() -> PackedVector3Array:
	if _grid.is_empty():
		_grid.resize((N + 1) * (N + 1))
		for i in N + 1:
			for j in N + 1:
				var n := hash(Vector2i(i, j)); var x := -HALF + i * TILE + ((n & 255) / 255.0 - 0.5) * TILE * 0.62; var z := -HALF + j * TILE + (((n >> 8) & 255) / 255.0 - 0.5) * TILE * 0.62
				_grid[i * (N + 1) + j] = Vector3(x, height(x, z), z)
	return _grid

## The exact height of the polygon under you, so feet never sink into what you see.
func surface(x: float, z: float) -> float:
	var g := corners(); var ci := floori((x + HALF) / TILE); var cj := floori((z + HALF) / TILE); var p := Vector2(x, z)
	for o: Vector2i in [Vector2i.ZERO, Vector2i(-1, 0), Vector2i(1, 0), Vector2i(0, -1), Vector2i(0, 1), Vector2i(-1, -1), Vector2i(1, 1), Vector2i(1, -1), Vector2i(-1, 1)]:
		var i := ci + o.x; var j := cj + o.y
		if i < 0 or j < 0 or i >= N or j >= N: continue
		var k := i * (N + 1) + j; var a := g[k]; var b := g[k + N + 1]; var c := g[k + N + 2]; var d := g[k + 1]
		for t: Array in ([[a, b, c], [a, c, d]] if (i + j) % 2 else [[a, b, d], [b, c, d]]):
			var v0 := Vector2(t[0].x, t[0].z); var e1 := Vector2(t[1].x, t[1].z) - v0; var e2 := Vector2(t[2].x, t[2].z) - v0; var q := p - v0; var area := e1.cross(e2)
			var u := q.cross(e2) / area; var v := e1.cross(q) / area
			if u >= -0.0001 and v >= -0.0001 and u + v <= 1.0002: return t[0].y + (t[1].y - t[0].y) * u + (t[2].y - t[0].y) * v
	return height(x, z)

## Quick height for crowds.
func rough(x: float, z: float) -> float:
	var fx := clampf((x + HALF) / TILE, 0, N - 0.01); var fz := clampf((z + HALF) / TILE, 0, N - 0.01); var i := int(fx); var j := int(fz); var k := i * (N + 1) + j; fx -= i; fz -= j
	return lerpf(lerpf(_grid[k].y, _grid[k + N + 1].y, fx), lerpf(_grid[k + 1].y, _grid[k + N + 2].y, fx), fz)

func _add(cells: Dictionary, x: float, z: float, what: Variant) -> void:
	var key := Vector2i(floori(x / 8.0), floori(z / 8.0))
	if not cells.has(key): cells[key] = []
	cells[key].append(what)

func add_solid(x: float, z: float, r: float) -> void: solids.append(Vector3(x, z, r)); _add(_cells, x, z, Vector3(x, z, r))
func add_slow(x: float, z: float, r: float, pace_: float) -> void: slows.append(Vector4(x, z, r, pace_)); _add(_slow_cells, x, z, Vector4(x, z, r, pace_))

## Something that stood here is gone.
func remove_at(x: float, z: float) -> void:
	var c := Vector2i(floori(x / 8.0), floori(z / 8.0)); var here := func(s: Variant) -> bool: return absf(s.x - x) < 0.02 and absf(s.y - z) < 0.02
	for s: Vector3 in _cells.get(c, []).filter(here): _cells[c].erase(s); solids.erase(s)
	for s: Vector4 in _slow_cells.get(c, []).filter(here): _slow_cells[c].erase(s); slows.erase(s)

## Thorns here. They scratch.
func thorns(x: float, z: float) -> bool:
	var c := Vector2i(floori(x / 8.0), floori(z / 8.0))
	for i in range(-1, 2): for j in range(-1, 2): for s: Vector4 in _slow_cells.get(c + Vector2i(i, j), []): if s.w == THORNS and Vector2(x - s.x, z - s.y).length() < s.z: return true
	return false

## How fast you can move here. Bushes and brambles hold you back.
func pace(x: float, z: float) -> float:
	var out := 1.0; var c := Vector2i(floori(x / 8.0), floori(z / 8.0))
	for i in range(-1, 2):
		for j in range(-1, 2):
			for s: Vector4 in _slow_cells.get(c + Vector2i(i, j), []):
				if Vector2(x - s.x, z - s.y).length() < s.z: out = minf(out, s.w)
	return out

func solids_near(x: float, z: float) -> Array:
	var out := []
	var c := Vector2i(floori(x / 8.0), floori(z / 8.0))
	for i in range(-1, 2):
		for j in range(-1, 2): out.append_array(_cells.get(c + Vector2i(i, j), []))
	return out
