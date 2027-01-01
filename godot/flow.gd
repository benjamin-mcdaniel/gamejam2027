class_name Flow
extends RefCounted
## Flow field: the usual way to steer big crowds. One map of "which way to the player" shared by everyone,
## so enemies go around rocks, trees and water and never up the mountains.

const CELL := 2.5
const N := 170
const HALF := N * CELL / 2.0
var open := PackedByteArray()
var way := PackedVector2Array()      ## Direction to go from each cell. Zero means no way.
var steps := PackedInt32Array()
var _next_way := PackedVector2Array()
var _next_steps := PackedInt32Array()
var _task := -1
var _from := Vector2i(-99, -99)

func _init(land: Land) -> void:
	open.resize(N * N); open.fill(1); way.resize(N * N); steps.resize(N * N); steps.fill(-1); land.corners()
	for i in N:
		for j in N:
			var x := (i + 0.5) * CELL - HALF; var z := (j + 0.5) * CELL - HALF; var h := land.rough(x, z)
			if h < Land.WATER - 1.1 or land.edge_at(x, z) > Land.SOFT + 6.0 or absf(land.rough(x + 1, z) - h) > 1.1 or absf(land.rough(x, z + 1) - h) > 1.1: open[i * N + j] = 0
	for s: Vector3 in land.solids:
		var r := s.z + 0.5
		for i in range(floori((s.x - r + HALF) / CELL), floori((s.x + r + HALF) / CELL) + 1):
			for j in range(floori((s.y - r + HALF) / CELL), floori((s.y + r + HALF) / CELL) + 1):
				if i >= 0 and j >= 0 and i < N and j < N and Vector2((i + 0.5) * CELL - HALF - s.x, (j + 0.5) * CELL - HALF - s.y).length() < r: open[i * N + j] = 0

func cell(x: float, z: float) -> Vector2i: return Vector2i(clampi(floori((x + HALF) / CELL), 1, N - 2), clampi(floori((z + HALF) / CELL), 1, N - 2))
func at(x: float, z: float) -> Vector2: var c := cell(x, z); return way[c.x * N + c.y]
func reaches(x: float, z: float) -> bool: var c := cell(x, z); return steps[c.x * N + c.y] >= 0
func is_open(x: float, z: float) -> bool: var c := cell(x, z); return open[c.x * N + c.y] == 1

## Follows the player. The work happens on another thread, so the game does not stutter.
func follow(you: Vector3, wait := false) -> void:
	if _task >= 0:
		if not wait and not WorkerThreadPool.is_task_completed(_task): return
		WorkerThreadPool.wait_for_task_completion(_task); _task = -1; way = _next_way; steps = _next_steps
	var c := cell(you.x, you.z)
	if c == _from: return
	_from = c
	if wait: _solve(c); way = _next_way; steps = _next_steps
	else: _task = WorkerThreadPool.add_task(_solve.bind(c))

func _solve(from: Vector2i) -> void:
	var dist := PackedInt32Array(); dist.resize(N * N); dist.fill(-1); var queue := PackedInt32Array(); queue.resize(N * N); var head := 0; var tail := 1; var start := from.x * N + from.y
	queue[0] = start; dist[start] = 0
	while head < tail:
		var k := queue[head]; head += 1; var d := dist[k] + 1
		for o: int in [-N, N, -1, 1]:
			var q := k + o
			if q < N or q >= N * (N - 1) or q % N == 0 or q % N == N - 1: continue
			if dist[q] < 0 and open[q] == 1: dist[q] = d; queue[tail] = q; tail += 1
	var out := PackedVector2Array(); out.resize(N * N)
	for i in range(1, N - 1):
		for j in range(1, N - 1):
			var k := i * N + j; var here := dist[k]; var sum := Vector2.ZERO
			if here == 0: continue
			# Downhill over the neighbors gives a smooth direction. Blocked cells point to the nearest way out.
			for o: Vector2i in [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1), Vector2i(1, 1), Vector2i(1, -1), Vector2i(-1, 1), Vector2i(-1, -1)]:
				var d := dist[k + o.x * N + o.y]
				if d >= 0 and (here < 0 or d < here): sum += Vector2(o).normalized() * (1.0 if here < 0 else float(here - d))
			out[k] = sum.normalized()
	_next_way = out; _next_steps = dist
