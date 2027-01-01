class_name Shape
extends RefCounted
## Builds low-poly trees, rocks, bushes, brambles and flowers from code. Leaves take their color from each plant, bark and rock carry their own.

var st: SurfaceTool
var rng := RandomNumberGenerator.new()
var fine := true
const TINTS := {
	"pine": [Color(0.16, 0.29, 0.20), Color(0.20, 0.33, 0.17), Color(0.14, 0.27, 0.25), Color(0.27, 0.34, 0.16)],
	"oak": [Color(0.36, 0.44, 0.17), Color(0.28, 0.40, 0.18), Color(0.47, 0.46, 0.18), Color(0.33, 0.37, 0.14)],
	"maple": [Color(0.66, 0.24, 0.14), Color(0.75, 0.40, 0.14), Color(0.55, 0.16, 0.15), Color(0.80, 0.53, 0.18)],
	"birch": [Color(0.72, 0.62, 0.20), Color(0.56, 0.58, 0.22), Color(0.80, 0.52, 0.18), Color(0.45, 0.53, 0.22)],
	"sequoia": [Color(0.22, 0.34, 0.20), Color(0.18, 0.31, 0.21), Color(0.27, 0.37, 0.19), Color(0.20, 0.30, 0.16)],
	"bush": [Color(0.27, 0.38, 0.18), Color(0.36, 0.42, 0.17), Color(0.23, 0.33, 0.21), Color(0.50, 0.33, 0.17)],
	"flower": [Color(0.93, 0.90, 0.82), Color(0.86, 0.42, 0.20), Color(0.52, 0.42, 0.80), Color(0.93, 0.76, 0.24), Color(0.82, 0.32, 0.42)]}

static func tint(kind: String, which: int, r: RandomNumberGenerator) -> Color:
	if not TINTS.has(kind): return Color(1, 1, 1, r.randf())
	var c: Color = TINTS[kind][which]; var k := r.randf_range(0.93, 1.07)
	return Color(c.r * k, c.g * k, c.b * k, r.randf())

## detail 1 is for close by, 0 for far away.
func make(kind: String, shape: int, detail := 1) -> ArrayMesh:
	st = SurfaceTool.new(); st.begin(Mesh.PRIMITIVE_TRIANGLES); rng.seed = hash(kind) + shape * 7; fine = detail > 0
	match kind:
		"pine": _pine(shape)
		"oak": _leafy(shape, Color(0.56, 0.45, 0.36), 23.0, 0.85, 8.5)
		"maple": _leafy((shape + 1) % 4, Color(0.52, 0.41, 0.35), 17.0, 0.55, 5.6)
		"birch": _birch(shape)
		"sequoia": _sequoia(shape)
		"rock": _rock(shape)
		"bush": _bush(shape)
		"bramble": _bramble()
		"drift": _drift(shape)
		"flower": _flower()
	return st.commit()

## Bark and rock pass a color. Leaves pass how light they are.
func _tri(a: Vector3, b: Vector3, c: Vector3, col: Color, leaf := false) -> void:
	var n := (c - a).cross(b - a).normalized(); var k := rng.randf_range(0.93, 1.07)
	for v: Vector3 in [a, b, c]:
		st.set_normal(n)
		if leaf: st.set_uv(Vector2(1, col.r * k)); st.set_uv2(Vector2.ZERO)
		else: st.set_uv(Vector2(0, col.r * k)); st.set_uv2(Vector2(col.g, col.b) * k)
		st.add_vertex(v)

func _limb(from: Vector3, to: Vector3, r0: float, r1: float, col: Color, sides := 6, closed := false) -> void:
	var d := (to - from).normalized(); var u := d.cross(Vector3.FORWARD if absf(d.z) < 0.8 else Vector3.RIGHT).normalized(); var v := u.cross(d)
	var lo := []; var hi := []
	for i in sides:
		var a := TAU * i / sides; var o := u * cos(a) + v * sin(a); lo.append(from + o * r0); hi.append(to + o * r1)
	for i in sides:
		var j := (i + 1) % sides; _tri(lo[i], lo[j], hi[i], col)
		if r1 > 0.005: _tri(lo[j], hi[j], hi[i], col)
		if closed: _tri(lo[j], lo[i], from - d * r0 * 0.3, col.lightened(0.12)); _tri(hi[i], hi[j], to + d * r1 * 0.3, col.lightened(0.12))

## A branch that bends and thins out.
func _branch(from: Vector3, to: Vector3, r: float, col: Color, lift := 0.18) -> void:
	var n := 4 if fine else 2; var last := from; var up := Vector3.UP * from.distance_to(to) * lift
	for i in n:
		var t := (i + 1.0) / n; var next := from.lerp(to, t) + up * (t * t - t) * 1.6; _limb(last - (next - last) * 0.05, next, r * (1.0 - t * 0.68 + 0.68 / n), r * (1.0 - t * 0.68), col, 7 if fine else 4); last = next

## Trunk and roots are one skin. The roots spread as they go down and keep going far below ground,
## so they always run into the earth, whatever the slope.
func _trunk(path: Array, r: float, col: Color, roots := 6, spread := 1.0) -> void:
	var sides := 24 if fine else 9; var turn := rng.randf() * TAU; var long := []
	for i in roots: long.append(rng.randf_range(0.65, 1.3))
	var rings := []; var base: Vector3 = path[0]; var tall: float = (path[-1] as Vector3).y
	var heights := [-3.2 * r, -1.5 * r, -0.5 * r, 0.05 * r, 0.5 * r, 1.0 * r, 1.7 * r, 2.8 * r, 4.4 * r] if fine else [-2.6 * r, 0.0, 1.2 * r, 4.0 * r]
	for k in range(1, 7 if fine else 4): heights.append(lerpf(4.4 * r, tall, k / (6.0 if fine else 3.0)))
	for y: float in heights:
		var ring := []; var t := clampf(y / tall, 0, 1); var mid := base
		for p in path.size() - 1: if y >= path[p].y: mid = (path[p] as Vector3).lerp(path[p + 1], clampf((y - path[p].y) / maxf(0.01, path[p + 1].y - path[p].y), 0, 1))
		var flare := pow(clampf(1.0 - y / (2.9 * r), 0.0, 2.2), 2.1); var wide := r * (1.0 - t * 0.55)
		for i in sides:
			var a := TAU * i / sides; var at := fposmod(a * roots / TAU, roots); var which := int(at) % roots; var ridge := pow(absf(cos((at - floorf(at) - 0.5) * PI)), 2.6)
			var out: float = wide * (1.0 + flare * (0.16 + ridge * 1.35 * long[which] * spread)) * (1.0 + 0.05 * sin(a * 5.0 + y * 1.3)); ring.append(Vector3(mid.x + cos(a + turn) * out, y, mid.z + sin(a + turn) * out))
		rings.append(ring)
	for k in rings.size() - 1:
		for i in sides: var j := (i + 1) % sides; var c := col.darkened(0.16 * clampf(1.0 - heights[k] / (2.0 * r), 0, 1)) if i % 2 else col; _tri(rings[k][i], rings[k][j], rings[k + 1][i], c); _tri(rings[k][j], rings[k + 1][j], rings[k + 1][i], c)

func _blob(at: Vector3, r: float, flat := 0.8) -> void:
	var rows := []; var sides := 10 if fine else 6; var levels := [-0.80, -0.42, 0.05, 0.48, 0.82] if fine else [-0.55, 0.30]
	for y: float in levels:
		var ring := []; var turn := rng.randf()
		for i in sides:
			var a := TAU * i / sides + turn; var q := r * sqrt(1.0 - y * y) * rng.randf_range(0.84, 1.16); ring.append(at + Vector3(cos(a) * q, (y + rng.randf_range(-0.09, 0.09)) * r * flat, sin(a) * q))
		rows.append(ring)
	var bottom := at + Vector3.DOWN * r * flat; var top := at + Vector3.UP * r * flat * 1.05; var last := rows.size() - 1
	for i in sides:
		var j := (i + 1) % sides; _tri(rows[0][i], bottom, rows[0][j], Color(0.50, 0, 0), true); _tri(rows[last][i], rows[last][j], top, Color(1.16, 0, 0), true)
		for k in last: var c := Color(lerpf(0.66, 1.12, (k + 0.5) / last), 0, 0); _tri(rows[k][i], rows[k][j], rows[k + 1][i], c, true); _tri(rows[k][j], rows[k + 1][j], rows[k + 1][i], c, true)

func _leafy(shape: int, bark: Color, tall: float, r: float, wide: float) -> void:
	var tips := []; var fork: float = tall * [0.42, 0.20, 0.34, 0.55][shape]; var lean := Vector3(rng.randf_range(-0.5, 0.5), 0, rng.randf_range(-0.5, 0.5)); var head := Vector3(0, fork, 0) + lean
	match shape:
		1: # Splits into a Y.
			_trunk([Vector3.ZERO, head], r * 1.12, bark)
			for s: float in [-1.0, 1.0]:
				var top := Vector3(s * wide * 0.42, tall * 0.66, s * wide * 0.12); _branch(head - Vector3.UP * r, top, r * 0.82, bark, 0.05); tips.append(top + Vector3.UP * tall * 0.12)
				for k in 3: var a := k * 2.1 + s; var end := top + Vector3(cos(a) * wide * 0.5, tall * rng.randf_range(0.0, 0.16), sin(a) * wide * 0.5); _branch(head.lerp(top, 0.7), end, r * 0.36, bark); tips.append(end)
		_:
			_trunk([Vector3.ZERO, head * 0.6, head, Vector3(lean.x * 0.4, tall * 0.80, lean.z * 0.4)], r, bark); tips.append(Vector3(lean.x * 0.4, tall * 0.86, lean.z * 0.4))
			var n := 8 if shape != 3 else 6
			for k in n: var a := k * 2.4 + shape; var y := lerpf(fork, tall * 0.74, k / (n - 1.0)); var far := wide * lerpf(0.72, 0.42, k / (n - 1.0)) * rng.randf_range(0.85, 1.15); var end := Vector3(cos(a) * far, y + tall * 0.13, sin(a) * far); _branch(Vector3(0, y * 0.93, 0) + lean * 0.6, end, r * lerpf(0.42, 0.24, k / (n - 1.0)), bark); tips.append(end)
			if shape == 2: # One heavy branch low down.
				var end := Vector3(wide * 0.95, tall * 0.33, wide * 0.25); _branch(Vector3(0, tall * 0.17, 0), end, r * 0.5, bark, 0.3); tips.append(end)
	for p: Vector3 in tips: _blob(p, wide * rng.randf_range(0.34, 0.47))
	for k in 5: var a := k * 1.26; _blob(Vector3(cos(a) * wide * 0.42, tall * rng.randf_range(0.70, 0.86), sin(a) * wide * 0.42), wide * rng.randf_range(0.32, 0.42))

func _birch(shape: int) -> void:
	var bark := Color(0.82, 0.79, 0.73); var dark := Color(0.22, 0.20, 0.19); var tops: Array = [[Vector3(0.9, 17, 0.4)], [Vector3(1.9, 16, 0.5), Vector3(-1.7, 14, -0.6)], [Vector3(-1.2, 15, 0.8)], [Vector3(2.0, 16, 1.2), Vector3(-1.6, 18, 0.5), Vector3(0.3, 13, -2.2)]][shape]
	for top: Vector3 in tops:
		var out := Vector3(top.x, 0, top.z) * 0.12; var path := []; for k in 5: var t := k / 4.0; path.append(out + Vector3(top.x * pow(t, 1.6), top.y * 0.94 * t, top.z * pow(t, 1.6)))
		_trunk(path, 0.30, bark, 5, 0.7)
		if fine: for k in 10: var t := 0.07 + k * 0.085; var q := t * 4.0; var p: Vector3 = (path[int(q)] as Vector3).lerp(path[int(q) + 1], q - int(q)); var w := 0.30 * (1.0 - t * 0.55) + 0.012; _limb(p, p + Vector3.UP * rng.randf_range(0.08, 0.24), w, w, dark, 9)
		for k in 9: var a := k * 2.4 + top.x; var t := 0.42 + k * 0.066; var w := 1.35 * (1.0 - absf(t - 0.6) * 0.9); var p := out + Vector3(top.x * pow(t, 1.6) + cos(a) * w, top.y * t, top.z * pow(t, 1.6) + sin(a) * w); _branch(Vector3(top.x * pow(t, 1.6), top.y * (t - 0.06), top.z * pow(t, 1.6)) + out, p, 0.09, bark); _blob(p, rng.randf_range(1.4, 2.1), 0.9)
		_blob(top + out, 1.5, 1.2)

## Skirts of needles around a straight trunk.
func _skirts(low: float, high: float, wide: float, tiers: int) -> void:
	var gap := (high - low) / tiers
	for i in tiers:
		var t := float(i) / tiers; var r := wide * pow(1.0 - t, 0.8) * rng.randf_range(0.88, 1.1) + 0.25; var y := low + i * gap; var off := Vector3(rng.randf_range(-0.15, 0.15), 0, rng.randf_range(-0.15, 0.15)) * r * 0.5; var ring := []; var n := 16 if fine else 8
		for k in n: var a := TAU * k / n + i * 0.7; var q := r * (rng.randf_range(0.95, 1.18) if k % 2 else rng.randf_range(0.62, 0.78)); ring.append(off + Vector3(cos(a) * q, y - (0.30 if k % 2 else 0.05) * r * 0.55 + rng.randf_range(-0.1, 0.1), sin(a) * q))
		var tip := off * 0.3 + Vector3(0, y + gap * 2.1, 0); var under := Vector3(0, y + gap * 0.45, 0)
		for k in n: _tri(ring[k], ring[(k + 1) % n], tip, Color(0.82 + t * 0.36, 0, 0), true); _tri(ring[k], under, ring[(k + 1) % n], Color(0.44, 0, 0), true)

func _pine(shape: int) -> void:
	var bark := Color(0.53, 0.40, 0.32); var tall: float = [29.0, 35.0, 24.0, 31.0][shape]; var low: float = tall * [0.20, 0.34, 0.50, 0.10][shape]; var wide: float = [4.2, 3.5, 3.9, 4.8][shape]
	_trunk([Vector3.ZERO, Vector3(0, tall * 0.9, 0)], 0.52, bark, 6, 0.9); _skirts(low, tall * 0.96, wide, [11, 12, 7, 14][shape] if fine else 6)
	if fine: for k in 7: var a := k * 2.4; var y := low * rng.randf_range(0.35, 0.98); _limb(Vector3(0, y, 0), Vector3(cos(a) * 1.5, y + 0.1, sin(a) * 1.5), 0.10, 0.02, bark, 5)

func _sequoia(shape: int) -> void:
	var bark := Color(0.60, 0.40, 0.30); var tall: float = [66.0, 74.0, 58.0, 70.0][shape]; _trunk([Vector3.ZERO, Vector3(0.6, tall * 0.5, 0.3), Vector3(0.2, tall * 0.94, 0)], 2.15, bark, 8, 0.75); var n := 34 if fine else 20
	for k in n:
		var t := float(k) / n; var a := k * 2.4 + shape; var y := tall * (0.42 + t * 0.54); var w := lerpf(6.6, 1.2, t) * rng.randf_range(0.75, 1.15); var p := Vector3(cos(a) * w, y, sin(a) * w)
		if fine: _branch(Vector3(0.3, y - 1.5, 0.1), p, 0.42 * (1.0 - t * 0.6), bark, 0.25)
		_blob(p, lerpf(4.5, 2.3, t) * rng.randf_range(0.85, 1.15), 0.62)
	_blob(Vector3(0.2, tall * 0.98, 0), 2.2, 1.3)

## Five rocks with very different outlines. Moss and shading come from the shader, because rocks get turned every way.
func _rock(shape: int) -> void:
	var cuts := []; var c: int = [9, 16, 7, 22, 12][shape]
	for i in c: cuts.append([Vector3(rng.randfn(), rng.randfn(), rng.randfn()).normalized(), rng.randf_range([0.55, 0.72, 0.42, 0.80, 0.60][shape], 0.94)])
	var squash: Vector3 = [Vector3(1.1, 0.85, 0.95), Vector3(1.35, 0.60, 1.0), Vector3(0.75, 1.45, 0.62), Vector3(1.0, 1.0, 1.05), Vector3(1.5, 0.8, 0.7)][shape]; var p := []; var rows := 9; var sides := 14
	for i in rows + 1:
		var row := []
		for j in sides:
			var a := PI * i / rows; var b := TAU * j / sides + (i % 2) * PI / sides; var v := Vector3(sin(a) * cos(b), cos(a), sin(a) * sin(b))
			for q: Array in cuts: var over: float = v.dot(q[0]) - q[1]; if over > 0.0: v -= q[0] * over
			row.append(v * squash)
		p.append(row)
	for i in rows:
		for j in sides:
			var k := (j + 1) % sides; var a: Vector3 = p[i][j]; var b: Vector3 = p[i][k]; var d: Vector3 = p[i + 1][j]; var e: Vector3 = p[i + 1][k]
			for t: Array in ([[a, d, b], [b, d, e]] if i % 2 == 0 else [[a, d, e], [a, e, b]]):
				if ((t[2] - t[0]) as Vector3).cross(t[1] - t[0]).length() > 0.00001: _tri(t[0], t[1], t[2], Color(0.47, 0.475, 0.49))

func _drift(shape: int) -> void:
	var col := Color(0.62, 0.57, 0.49); var mid := Vector3(0.1, 0.14, 0.12)
	_limb(Vector3(-1.3, 0.02, 0), mid, 0.10, 0.155, col, 8, true); _limb(mid, Vector3(1.4, 0.20, -0.25), 0.155, 0.07, col, 8, true)
	if shape != 1: _limb(mid, Vector3(0.75, 0.72, 0.38), 0.085, 0.03, col, 6, true); _limb(Vector3(-0.6, 0.08, 0.04), Vector3(-0.95, 0.42, -0.42), 0.06, 0.02, col, 6, true)
	if shape == 2: for a in 5: _limb(Vector3(-1.3, 0.05, 0), Vector3(-1.65, 0.1 + 0.3 * sin(a * 1.3), 0.32 * cos(a * 1.3)), 0.055, 0.015, col, 5, true)

func _bush(shape: int) -> void:
	for i in 3 + shape: var a := i * 2.3; _blob(Vector3(cos(a) * 0.55, 0.35 + rng.randf() * 0.3, sin(a) * 0.55) * (1.0 if i else 0.3), rng.randf_range(0.5, 0.78), 0.9)

func _bramble() -> void:
	for i in 13:
		var a := rng.randf() * TAU; var b := a + rng.randf_range(1.5, 4.0); var from := Vector3(cos(a), 0, sin(a)) * rng.randf_range(0.5, 1.5); var to := Vector3(cos(b), 0, sin(b)) * rng.randf_range(0.5, 1.5); var high := rng.randf_range(0.7, 1.5); var last := from + Vector3.DOWN * 0.2; var col := Color(0.30, 0.17, 0.17).lerp(Color(0.38, 0.28, 0.20), rng.randf())
		for k in 6:
			var t := (k + 1) / 6.0; var next := from.lerp(to, t) + Vector3.UP * (sin(t * PI) * high - (0.2 if k == 5 else 0.0)) + Vector3(rng.randf() - 0.5, 0, rng.randf() - 0.5) * 0.18
			_limb(last, next, 0.055, 0.05, col, 4); var mid := (last + next) / 2; var out := Vector3(rng.randfn(), rng.randfn(), rng.randfn()).normalized(); _limb(mid, mid + out * 0.2, 0.03, 0.0, Color(0.55, 0.45, 0.36), 3)
			if rng.randf() < 0.55: var s := Vector3(rng.randfn(), 0.4, rng.randfn()).normalized() * 0.2; var w := s.cross(Vector3.UP) * 0.5; _tri(next, next + s + w, next + s * 1.7, Color(0.30, 0.27, 0.13)); _tri(next + s * 1.7, next + s + w, next, Color(0.24, 0.20, 0.12))
			last = next

func _flower() -> void:
	for i in 3:
		var a := i * 2.1; var o := Vector3(cos(a), 0, sin(a)) * 0.13; var h := rng.randf_range(0.26, 0.48); var top := o * 1.5 + Vector3.UP * h; var side := Vector3(0.015, 0, 0.01)
		_tri(o - side, o + side, top, Color(0.24, 0.34, 0.14)); var tilt := Vector3(cos(a), 0, sin(a)) * 0.35 + Vector3.UP
		for k in 5:
			var b := TAU * k / 5; var c := b + TAU / 5; var u := tilt.normalized().cross(Vector3.FORWARD).normalized(); var v := u.cross(tilt.normalized()); var mid := (b + c) / 2
			_tri(top, top + (u * cos(b) + v * sin(b)) * 0.055 + Vector3.UP * 0.015, top + (u * cos(mid) + v * sin(mid)) * 0.13 + Vector3.UP * 0.03, Color(1.1, 0, 0), true); _tri(top, top + (u * cos(mid) + v * sin(mid)) * 0.13 + Vector3.UP * 0.03, top + (u * cos(c) + v * sin(c)) * 0.055 + Vector3.UP * 0.015, Color(0.95, 0, 0), true)
