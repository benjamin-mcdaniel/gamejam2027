extends SceneTree
## Run with: godot --headless --path godot -s tests/run.gd
var failed := 0
func check(ok: bool, what: String) -> void:
	print(("ok   " if ok else "FAIL ") + what)
	if not ok: failed += 1
func go(w: Walker, f: float, r: float, seconds: float, jump := false) -> void:
	for i in roundi(seconds * 60): w.step(f, r, 0, jump, false, 1.0 / 60)
func flat(a: Vector3, b: Vector3) -> float: return Vector2(a.x - b.x, a.z - b.z).length()

func k_climb(land: Land, turn: float, how: int, tell: Callable) -> void:
	var k := Walker.new(land); k.facing = turn
	if how == 2: k.step(0, 0, 0, false, true, 1.0 / 30)
	for i in 2600: k.step(1, 0.4 if i % 400 > 300 else 0.0, 0, how > 0 and i % 25 == 0, false, 1.0 / 30)
	tell.call(land.edge_at(k.pos.x, k.pos.z))

func bag_rules() -> void:
	var b := Bag.new(); b.add("staff"); b.add("sword"); b.add("shield"); b.add("ember"); b.add("frost")
	b.use(b.find("sword")); b.use(b.find("shield")); check(b.main == "sword" and b.off == "shield", "sword and shield together")
	b.use(b.find("staff")); check(b.main == "staff" and b.off == "" and b.find("sword") >= 0 and b.find("shield") >= 0, "a staff needs both hands, and nothing is lost")
	b.use(b.find("shield")); check(b.main == "" and b.off == "shield" and b.find("staff") >= 0, "a shield puts the staff away")
	b.use(b.find("ember")); b.use(b.find("frost")); check(b.main == "ember" and b.off == "frost", "a spell in each hand")
	var full := Bag.new()
	for i in Bag.SIZE: full.add("sword")
	check(not full.add("sword"), "a full bag takes nothing more")
	full.slots[0] = "shield"; full.use(0); full.add("staff"); full.use(1); var held := full.slots.count("sword") + int(full.main == "sword"); check(held == Bag.SIZE - 1, "swapping with a full bag loses nothing")
	check(full.slots.size() == Bag.SIZE, "the bag keeps its size")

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
	# Levitation (D-47): floats off a cliff, hugs the ground uphill, jumps.
	w = Walker.new(land); w.step(0, 0, 0, false, true, 1.0 / 60); go(w, 0, 0, 1); a = w.pos; w.step(0, 0, 0, true, false, 1.0 / 60); go(w, 0, 0, 0.5); check(w.mounted and w.pos.y > a.y + 1.5, "can jump while levitating")
	go(w, 0, 0, 4); w.pos.y += 20.0; var high := w.pos.y; go(w, 0, 0, 2); check(w.pos.y > high - 8.0 and w.pos.y < high - 4.0, "levitating, you sink slowly")
	w = Walker.new(land); w.pos.y += 60.0; w.grounded = false; go(w, 0, 0, 3); check(w.gliding and w.rise > -6.0, "a long fall turns into a float"); go(w, 0, 0, 20); check(w.grounded and not w.gliding, "and ends on the ground")
	# The mountainside (D-48) stops you on foot, jumping and levitating.
	var tops := []
	for i in 72:
		k_climb(land, i * TAU / 72, i % 3, func(e: float) -> void: tops.append(e))
	var far: float = tops.max()
	check(far <= Walker.LIMIT + 0.01 and far > 190.0, "the mountainside is the edge, reached %.0f" % far)
	# Brambles (D-50).
	var thick := Land.new(7); thick.add_slow(0, 0, 40, 0.35); w = Walker.new(thick); a = w.pos; go(w, 1, 0, 1); check(absf(flat(a, w.pos) - 2.45) < 0.05, "brambles slow you down")
	for s in [7, 1, 2, 3, 4, 5]:
		var l := Land.new(s); var plan := Layout.new(l); var seen := plan.reachable()
		check(seen > 0.93 and plan.camp != Vector2.ZERO, "seed %d: %d%% of the valley can be reached, camp included" % [s, roundi(seen * 100)])
	var one := Layout.new(Land.new(7)); var two := Layout.new(Land.new(7)); check(one.things.hash() == two.things.hash(), "the same seed gives the same valley")
	bag_rules()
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
