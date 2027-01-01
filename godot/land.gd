class_name Land
extends RefCounted
## The shape of the test valley. Pure numbers from a seed, so tests can run it without graphics. One unit is one yard.

const HALF := 300.0          ## The place ends here. Mountains rise before the edge.
const WATER := 0.0
const LAKE := Vector2(38, -62)
var _big := FastNoiseLite.new()
var _small := FastNoiseLite.new()
var solids: Array[Vector3] = []   ## x, z and radius of trees and rocks.
var slows: Array[Vector4] = []    ## x, z, radius and how fast you move inside, from 0 to 1.
var _cells := {}
var _slow_cells := {}

func _init(world_seed: int) -> void:
	for n: FastNoiseLite in [_big, _small]:
		n.seed = world_seed
		n.noise_type = FastNoiseLite.TYPE_SIMPLEX_SMOOTH
		n.fractal_octaves = 3
	_big.frequency = 0.0055
	_small.frequency = 0.03
	_small.seed = world_seed + 1

func height(x: float, z: float) -> float:
	var h := 7.0 + _big.get_noise_2d(x, z) * 26.0 + _small.get_noise_2d(x, z) * 2.4
	# A gentle meadow where you start.
	h = lerpf(5.0 + _small.get_noise_2d(x, z) * 1.2, h, smoothstep(14.0, 60.0, Vector2(x, z).length()))
	# The lake.
	var d := (Vector2(x, z) - LAKE).length() + _small.get_noise_2d(z, x) * 14.0
	h = lerpf(-7.5, h, smoothstep(16.0, 58.0, d))
	# Mountains close the valley on every side.
	var edge := edge_at(x, z)
	h += pow(maxf(0.0, edge - 185.0) / 100.0, 1.4) * 70.0 * (1.0 + _small.get_noise_2d(x * 0.6, z * 0.6) * 0.35)
	# A rock wall nobody can walk up. This is where the place really ends.
	h += smoothstep(204.0, 218.0, edge) * 26.0
	return h

func edge_at(x: float, z: float) -> float:
	return maxf(absf(x), absf(z)) + _big.get_noise_2d(z, x) * 30.0

func normal(x: float, z: float) -> Vector3:
	return Vector3(height(x - 0.5, z) - height(x + 0.5, z), 1.0, height(x, z - 0.5) - height(x, z + 0.5)).normalized()

func add_solid(x: float, z: float, r: float) -> void:
	solids.append(Vector3(x, z, r))
	var key := Vector2i(floori(x / 8.0), floori(z / 8.0))
	if not _cells.has(key): _cells[key] = []
	_cells[key].append(Vector3(x, z, r))

func add_slow(x: float, z: float, r: float, pace: float) -> void:
	slows.append(Vector4(x, z, r, pace))
	var key := Vector2i(floori(x / 8.0), floori(z / 8.0))
	if not _slow_cells.has(key): _slow_cells[key] = []
	_slow_cells[key].append(Vector4(x, z, r, pace))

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
