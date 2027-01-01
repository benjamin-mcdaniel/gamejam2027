extends SceneTree
## Run with: godot --headless --path godot -s tests/run.gd
var failed := 0
func check(ok: bool, what: String) -> void:
	print(("ok   " if ok else "FAIL ") + what)
	if not ok: failed += 1
func go(w: Walker, f: float, r: float, seconds: float, jump := false) -> void:
	for i in roundi(seconds * 60): w.step(f, r, 0, jump, false, 1.0 / 60)
func flat(a: Vector3, b: Vector3) -> float: return Vector2(a.x - b.x, a.z - b.z).length()

func _init() -> void:
	var land := Land.new(7)
	var w := Walker.new(land); var a := w.pos
	go(w, 1, 0, 1); check(absf(flat(a, w.pos) - 7.0) < 0.05, "runs 7 yards a second")
	w = Walker.new(land); a = w.pos; go(w, -1, 0, 1); check(absf(flat(a, w.pos) - 4.5) < 0.05, "walks backward at 4.5")
	w = Walker.new(land); a = w.pos; go(w, 1, 1, 1); check(absf(flat(a, w.pos) - 7.0) < 0.05, "diagonal is not faster")
	w = Walker.new(land); w.step(1, 0, 0, true, false, 1.0 / 60); var top := 0.0
	for i in 15: w.step(1, 0, 0, false, false, 1.0 / 60)
	a = w.pos; check(not w.grounded, "jump leaves the ground"); go(w, 0, 0, 0.05); check(flat(a, w.pos) == 0.0, "no momentum in the air")
	go(w, 0, 0, 1.5); check(w.grounded and is_equal_approx(w.pos.y, land.height(w.pos.x, w.pos.z)), "lands on the ground")
	w = Walker.new(land); w.step(0, 0, 0, false, true, 1.0 / 60); a = w.pos; go(w, 1, 0, 1); check(w.mounted and absf(flat(a, w.pos) - 14.0) < 0.1, "levitation is 100% faster")
	w = Walker.new(land, Land.LAKE.x, Land.LAKE.y); w.pos.y = 2.0; w.grounded = false; go(w, 0, 0, 2); check(w.swimming and absf(w.pos.y + Walker.SWIM_DEPTH) < 0.1, "floats in the lake")
	go(w, 1, 0, 30); check(not w.swimming, "can swim to shore and walk out")
	for s in range(1, 41):
		var l := Land.new(s); var r := RandomNumberGenerator.new(); r.seed = s; var k := Walker.new(l); var bad := ""
		for i in 2400:
			if i % 40 == 0: k.facing = r.randf() * TAU
			k.step(1, 0, 0, r.randf() < 0.02, r.randf() < 0.002, 1.0 / 30)
			if is_nan(k.pos.y) or maxf(absf(k.pos.x), absf(k.pos.z)) > Land.HALF or k.pos.y < minf(l.height(k.pos.x, k.pos.z), 0) - 0.01: bad = str(k.pos)
		if bad != "": check(false, "seed %d stays in the world %s" % [s, bad])
	check(true, "random walks finished on 40 seeds")
	var c := Crowd.new(); c.setup(land); c.add(5000, Vector3.ZERO); check(c.count == Crowd.MOST, "the crowd has a limit")
	for i in 1200: c.step(Vector3.ZERO, 1.0 / 30)
	var close := 0
	for p in c.at: if Vector2(p.x, p.z).length() < 36.0: close += 1
	check(close > c.count * 0.95, "raiders reach you")
	c.blast(Vector3.ZERO, 45.0)
	for i in 300: c.step(Vector3.ZERO, 1.0 / 30)
	check(c.count < 20 and c.beaten > 2900, "one huge spell clears the army"); c.free()
	quit(1 if failed else 0)
