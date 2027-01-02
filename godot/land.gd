class_name Land
extends RefCounted
## The shape of a valley. Pure numbers from a seed, so tests can run it without graphics. One unit is one yard.

const HALF := 300.0          ## The place ends here. Mountains rise before the edge.
const WATER := 0.0
const TILE := 2.5
const N := 240
const SOFT := 172.0          ## From here the climb gets slower, until nobody gets any higher.
const LIMIT := 212.0
var lake := Vector2(38, -62)
var relief := 26.0
var _big := FastNoiseLite.new()
var _small := FastNoiseLite.new()
var solids: Array[Vector3] = []   ## x, z and radius of trees and rocks.
var slows: Array[Vector4] = []    ## x, z, radius and how fast you move inside, from 0 to 1.
var _cells := {}
var _slow_cells := {}
var _grid := PackedVector3Array() ## Corners of the polygons you see.

func _init(world_seed: int) -> void:
	for n: FastNoiseLite in [_big, _small]:
		n.seed = world_seed
		n.noise_type = FastNoiseLite.TYPE_SIMPLEX_SMOOTH
		n.fractal_octaves = 3
	_big.frequency = 0.0055
	_small.frequency = 0.03
	_small.seed = world_seed + 1
	if world_seed != 7: # Seed 7 is the first valley the owner liked. Keep it as it was.
		var r := RandomNumberGenerator.new(); r.seed = world_seed; lake = Vector2.from_angle(r.randf() * TAU) * r.randf_range(62, 100); relief = r.randf_range(17, 36)

func height(x: float, z: float) -> float:
	var h := 7.0 + _big.get_noise_2d(x, z) * relief + _small.get_noise_2d(x, z) * 2.4
	# A gentle meadow where you start.
	h = lerpf(5.0 + _small.get_noise_2d(x, z) * 1.2, h, smoothstep(14.0, 60.0, Vector2(x, z).length()))
	var d := (Vector2(x, z) - lake).length() + _small.get_noise_2d(z, x) * 14.0
	h = lerpf(-7.5, h, smoothstep(16.0, 58.0, d))
	# Mountains rise smoothly out of the grass on every side.
	h += pow(maxf(0.0, edge_at(x, z) - 185.0) / 100.0, 1.4) * 70.0 * (1.0 + _small.get_noise_2d(x * 0.6, z * 0.6) * 0.35)
	return h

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
