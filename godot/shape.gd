class_name Shape
extends RefCounted
## Builds low-poly rocks, bushes, brambles and flowers from code. Leaves take their color from each plant, bark and rock carry their own.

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
	"flower": [Color(0.94, 0.91, 0.84), Color(0.88, 0.40, 0.18), Color(0.52, 0.42, 0.82), Color(0.95, 0.78, 0.24), Color(0.84, 0.30, 0.42), Color(0.42, 0.58, 0.90), Color(0.93, 0.62, 0.68), Color(0.66, 0.16, 0.22)]}

static func tint(kind: String, which: int, r: RandomNumberGenerator, other := {}) -> Color:
	if not TINTS.has(kind): return Color(1, 1, 1, r.randf())
	var c: Color = other.get(kind, TINTS[kind])[which]; var k := r.randf_range(0.93, 1.07)
	return Color(c.r * k, c.g * k, c.b * k, r.randf())

## detail 1 is for close by, 0 for far away.
func make(kind: String, shape: int, detail := 1) -> ArrayMesh:
	st = SurfaceTool.new(); st.begin(Mesh.PRIMITIVE_TRIANGLES); rng.seed = hash(kind) + shape * 7; fine = detail > 0
	match kind:
		"rock": _rock(shape)
		"bush": _bush(shape)
		"bramble": _bramble()
		"drift": _drift(shape)
		"flower": _flower(shape)
		"grass": _grass(shape)
		"reed": _reed()
		"red", "blue": _berries(kind)
		"carrot", "beet": _root(kind)
		"herb": _herb()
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

## One blade that bends over as it rises. UV.y is how far up, UV.x 1 for seeds.
func _blade(o: Vector3, way: Vector3, high: float, bend: float, wide: float, parts: int, fat := 0.35) -> Vector3:
	var side := Vector3(-way.z, 0, way.x) * wide; var last := o; var w0 := 1.0; var n := parts if fine else 2
	for k in n:
		var t := (k + 1.0) / n; var p := o + Vector3.UP * high * (t - 0.42 * bend * t * t) + way * high * bend * t * t * 0.95; var w1 := (1.0 - pow(t, 2.2)) * (1.0 + fat * sin(t * PI))
		for v: Array in ([[last - side * w0, k], [last + side * w0, k], [p + side * w1, k + 1], [last - side * w0, k], [p + side * w1, k + 1], [p - side * w1, k + 1]] if k < n - 1 else [[last - side * w0, k], [last + side * w0, k], [p, k + 1]]): st.set_normal(Vector3.UP); st.set_uv(Vector2(0, float(v[1]) / n)); st.add_vertex(v[0])
		last = p; w0 = w1
	return last

## Five sorts of grass: straight, curling, tall with seeds, short and dense, broad and drooping.
func _grass(shape: int) -> void:
	for i: int in [6, 6, 4, 9, 5][shape]:
		var a: float = i * 2.4 + rng.randf() * 0.8; var way := Vector3(cos(a), 0, sin(a)); var o: Vector3 = way * rng.randf() * [0.30, 0.16, 0.14, 0.34, 0.08][shape]
		match shape:
			0: _blade(o, way, rng.randf_range(0.40, 0.75), 0.18, 0.045, 3)
			1: _blade(o, way, rng.randf_range(0.55, 0.85), rng.randf_range(0.7, 1.05), 0.036, 6)
			2:
				var tip := _blade(o, way, rng.randf_range(0.95, 1.35), 0.32, 0.018, 4); _blade(o, -way, rng.randf_range(0.35, 0.5), 0.6, 0.03, 3)
				for k in 3 if fine else 1: var b: float = k * TAU / 3; var s := Vector3(cos(b), 0, sin(b)) * 0.035; var low := tip - (Vector3.UP + way * 0.35) * 0.21; for v: Vector3 in [low, (low + tip) / 2 + s, tip, low, tip, (low + tip) / 2 - s]: st.set_normal(Vector3.UP); st.set_uv(Vector2(1, 0.9)); st.add_vertex(v)
			3: _blade(o, way, rng.randf_range(0.18, 0.34), 0.35, 0.026, 3)
			4: _blade(o, way, rng.randf_range(0.45, 0.62), rng.randf_range(0.9, 1.2), 0.075, 6, 0.9)

func _reed() -> void:
	for i in 5:
		var a := i * 2.4; var way := Vector3(cos(a), 0, sin(a)); var o := way * 0.16 * (i % 3); _blade(o, way, rng.randf_range(1.0, 1.5), 0.45, 0.035, 5)
		if i % 2 == 0: var top := o + Vector3.UP * rng.randf_range(1.35, 1.75) + way * 0.1; for k in 3: var b: float = k * TAU / 3; var s := Vector3(cos(b), 0, sin(b)); for v: Array in [[o - s * 0.012, 0.0, 0.0], [o + s * 0.012, 0.0, 0.0], [top, 0.0, 0.7], [top - Vector3.UP * 0.30, 1.0, 0.0], [top - Vector3.UP * 0.15 + s * 0.05, 1.0, 0.1], [top, 1.0, 0.0]]: st.set_normal(Vector3.UP); st.set_uv(Vector2(v[1], v[2])); st.add_vertex(v[0])

## A petal with a raised middle: four triangles close by, two far away.
func _petal(c: Vector3, out: Vector3, up: Vector3, long: float, wide: float, rise: float, droop: float, light := 1.0) -> void:
	var side := up.cross(out).normalized(); var mid := c + out * long * 0.55 + up * rise; var tip := c + out * long + up * (rise - droop); var l := mid - side * wide - up * wide * 0.25; var r := mid + side * wide - up * wide * 0.25
	if fine: _tri(c, l, mid, Color(0.86 * light, 0, 0), true); _tri(c, mid, r, Color(0.98 * light, 0, 0), true); _tri(l, tip, mid, Color(1.02 * light, 0, 0), true); _tri(mid, tip, r, Color(1.14 * light, 0, 0), true)
	else: _tri(c, l, tip, Color(0.95 * light, 0, 0), true); _tri(c, tip, r, Color(1.05 * light, 0, 0), true)

## Six sorts: daisy, poppy, double star, tulip, lavender spike, bluebells. Each plant has a few stems.
func _flower(sort: int) -> void:
	var green := Color(0.25, 0.37, 0.15); var eye := Color(0.90, 0.68, 0.20)
	for i: int in [3, 2, 3, 2, 4, 2][sort]:
		var a := i * 2.3 + 0.4; var way := Vector3(cos(a), 0, sin(a)); var o := way * 0.11; var h: float = [0.36, 0.42, 0.28, 0.40, 0.46, 0.40][sort] * rng.randf_range(0.8, 1.2); var top := o * 1.7 + Vector3.UP * h; var bend := (o + top) / 2 + way * 0.03; var w := Vector3(-way.z, 0, way.x) * 0.011
		for s: Array in [[o, bend], [bend, top]]: _tri(s[0] - w, s[0] + w, s[1] + w, green); _tri(s[0] - w, s[1] + w, s[1] - w, green)
		for k in 2 if fine else 1: var b := a + 1.3 + k * 3.0; var d := Vector3(cos(b), 0, sin(b)); var q := Vector3(-d.z, 0, d.x) * 0.028; var m := o + d * 0.09 + Vector3.UP * 0.10; _tri(o, m - q, o + d * 0.19 + Vector3.UP * 0.09, green); _tri(o, o + d * 0.19 + Vector3.UP * 0.09, m + q, green.darkened(0.15))
		var up := (Vector3.UP + way * 0.38).normalized(); var u := up.cross(Vector3.FORWARD).normalized(); var v := u.cross(up); var ring := func(k: int, n: int, off := 0.0) -> Vector3: var b := TAU * (k + off) / n; return u * cos(b) + v * sin(b)
		match sort:
			0: for k in 11 if fine else 6: _petal(top, ring.call(k, 11 if fine else 6), up, 0.125, 0.021 if fine else 0.035, 0.012, 0.02)
			1: for k in 5: _petal(top - up * 0.02, ring.call(k, 5), up, 0.12, 0.072, 0.045, -0.035)
			2:
				for k in 5: _petal(top, ring.call(k, 5), up, 0.13, 0.036, 0.016, 0.01)
				if fine: for k in 5: _petal(top + up * 0.008, ring.call(k, 5, 0.5), up, 0.085, 0.028, 0.03, 0.0, 1.18)
			3: for k in 6: _petal(top - up * 0.05, ring.call(k, 6) * (0.42 if k % 2 else 0.52), up, 0.13, 0.045, 0.085, -0.075, 0.9 + 0.12 * (k % 2))
			4: for k in 13 if fine else 5: var t := float(k) / (13 if fine else 5); var b := k * 2.4; var d := Vector3(cos(b), 0.35, sin(b)); _petal(top + Vector3.DOWN * 0.03 + Vector3.UP * t * 0.20, d, Vector3.UP, 0.055 * (1.15 - t * 0.7), 0.020, 0.012, 0.0, 0.85 + t * 0.35)
			5:
				for k in 4 if fine else 3: var c := bend.lerp(top, 0.25 + k * 0.25) + way.rotated(Vector3.UP, k * 2.1) * 0.05; for q in 4: var b := q * TAU / 4; _petal(c, Vector3(cos(b), -1.1, sin(b)).normalized(), Vector3(cos(b), 0.3, sin(b)).normalized(), 0.085, 0.026, 0.012, -0.012)
		if sort in [0, 2] or sort == 1 and fine:
			var n := 6 if fine else 3; var e := eye if sort != 1 else Color(0.13, 0.10, 0.10)
			for k in n: _tri(top + up * 0.034, top + ring.call(k, n) * 0.028 + up * 0.014, top + ring.call(k + 1, n) * 0.028 + up * 0.014, e)

func _bead(c: Vector3, r: float, col: Color) -> void:
	var p := [Vector3.RIGHT, Vector3.BACK, Vector3.LEFT, Vector3.FORWARD]; for k in 4: _tri(c + p[k] * r, c + p[(k + 1) % 4] * r, c + Vector3.UP * r, col.lightened(0.12)); _tri(c + p[(k + 1) % 4] * r, c + p[k] * r, c + Vector3.DOWN * r, col.darkened(0.15))

## Only the berries. The bush under them is an ordinary one and stays when they are picked.
func _berries(kind: String) -> void:
	for i in 34: var a := i * 2.4; var y := 0.25 + 0.75 * fmod(i * 0.618, 1.0); var q := 0.98 * sqrt(maxf(0.05, 1.0 - pow(absf(y - 0.48) * 1.55, 2.0))); var c := Color(0.80, 0.14, 0.16) if kind == "red" else Color(0.30, 0.34, 0.78); for k in 2: _bead(Vector3(cos(a) * q, y, sin(a) * q) + Vector3(rng.randfn(), rng.randfn(), rng.randfn()) * 0.035, 0.062, c)

func _root(kind: String) -> void:
	var c := Color(0.90, 0.46, 0.14) if kind == "carrot" else Color(0.56, 0.14, 0.30); var green := Color(0.30, 0.48, 0.17) if kind == "carrot" else Color(0.24, 0.38, 0.17)
	_limb(Vector3(0, -0.12, 0), Vector3(0, 0.07, 0), 0.085 if kind == "carrot" else 0.13, 0.07 if kind == "carrot" else 0.10, c, 7); _limb(Vector3(0, 0.07, 0), Vector3(0, 0.10, 0), 0.07 if kind == "carrot" else 0.10, 0.02, c.lightened(0.1), 7)
	for i in 7:
		var a := i * 2.4; var d := Vector3(cos(a), 0, sin(a)); var high := rng.randf_range(0.28, 0.42); var tip := Vector3.UP * high + d * rng.randf_range(0.14, 0.26); var w := Vector3(-d.z, 0, d.x); var stem := Vector3(0, 0.09, 0); var rib := c.darkened(0.1) if kind == "beet" else green
		_tri(stem - w * 0.012, stem + w * 0.012, tip, rib); _tri(stem + w * 0.012, stem - w * 0.012, tip, rib)
		for k in 4 if kind == "carrot" else 1:
			var m := stem.lerp(tip, 0.45 + k * 0.17 if kind == "carrot" else 0.68); var s := 0.07 if kind == "carrot" else 0.10
			for e: Vector3 in [w, -w]: _tri(m, m + e * s + Vector3.UP * 0.05, m + (tip - stem).normalized() * s * (0.8 if kind == "carrot" else 1.9), green); _tri(m + (tip - stem).normalized() * s * (0.8 if kind == "carrot" else 1.9), m + e * s + Vector3.UP * 0.05, m, green.darkened(0.15))

func _herb() -> void:
	for i in 5:
		var a := i * 2.4; var d := Vector3(cos(a), 0, sin(a)); var tip := Vector3.UP * rng.randf_range(0.30, 0.48) + d * 0.12; _limb(d * 0.03, tip, 0.012, 0.008, Color(0.36, 0.42, 0.28), 3)
		for k in 6: var m := (d * 0.03).lerp(tip, 0.25 + k * 0.14); var b := a + k * 1.6; var e := Vector3(cos(b), 0.5, sin(b)); var w := Vector3(-e.z, 0, e.x) * 0.022; var c := Color(0.46, 0.60, 0.44); _tri(m, m + e * 0.05 + w, m + e * 0.11, c); _tri(m, m + e * 0.11, m + e * 0.05 - w, c.darkened(0.1)); _tri(m + e * 0.11, m + e * 0.05 + w, m, c); _tri(m + e * 0.05 - w, m + e * 0.11, m, c.darkened(0.1))
		_bead(tip, 0.03, Color(0.72, 0.60, 0.88))
