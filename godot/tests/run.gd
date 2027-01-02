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
	# Loot: the same text is always the same thing, better things have more, and wearing them helps.
	var r := RandomNumberGenerator.new(); r.seed = 3; var per := [0, 0, 0, 0, 0]; var fine := true
	for i in 4000:
		var it := Loot.roll(r); var rare := Loot.rarity(it); per[rare] += 1
		if Loot.stats(it) != Loot.stats(it) or Loot._rolls(it).size() != rare or Loot.title(it) == "": fine = false
	check(fine, "every item has a name and one bonus for each step of rarity"); check(per[0] > per[2] and per[1] > per[2] and per[2] > per[3] and per[3] > per[4] and per[4] > 3, "rare things are rare %s" % str(per))
	var w := Bag.new(); w.add("ring|3|5"); w.add("charm|2|8"); w.use(0); w.use(1); check(w.ring != "" and w.charm != "" and w.room() == Bag.SIZE, "a ring and a charm go on without using your hands"); w.add("ring|1|9"); w.use(w.find("ring|1|9")); check(w.find("ring|3|5") >= 0, "swapping a ring keeps the old one")
	w.add("sword|0|4"); w.add("sword|2|4"); w.sort(); check(Loot.rarity(w.slots[0]) >= Loot.rarity(w.slots[1]) and w.slots[-1] == "", "sorting puts the best first"); var g := w.refine_all(1); check(g >= 1 and w.stuff.dust >= 1 and w.find("sword|0|4") < 0 and w.find("sword|2|4") >= 0, "refining takes worn and fine things only"); w.refine(w.find("sword|2|4")); check(w.stuff.gem == 1, "rarer things give gems")
	var f := Fighter.new(); f.wear({"health": 50, "power": 100}, true); check(f.most_health() == 150.0 and f.damage(20.0) == 40.0, "what you wear counts"); f.hit(30.0); check(f.health > 79.0, "a shield takes a third")

func _init() -> void:
	var land := Land.new(7)
	var run := Walker.RUN
	var w := Walker.new(land); var a := w.pos
	go(w, 1, 0, 1); check(absf(flat(a, w.pos) - run) < 0.5, "runs %.1f yards a second" % run)
	a = w.pos; go(w, 0, 0, 1); check(flat(a, w.pos) < 0.8, "stops almost at once on foot")
	w = Walker.new(land); a = w.pos; go(w, -1, 0, 1); check(absf(flat(a, w.pos) - Walker.BACK) < 0.4, "walks backward slower")
	w = Walker.new(land); a = w.pos; go(w, 1, 1, 1); check(absf(flat(a, w.pos) - run) < 0.5, "diagonal is not faster")
	w = Walker.new(land); go(w, 1, 0, 0.3); w.step(1, 0, 0, true, false, 1.0 / 60); a = w.pos; check(not w.grounded, "jump leaves the ground")
	go(w, 0, 0, 0.3); check(flat(a, w.pos) > 1.8, "letting go in mid-air still carries you"); var before := w.vel; go(w, 0, 1, 0.3); check(before.dot(w.vel) < before.length() * w.vel.length() * 0.8, "you can steer in mid-air")
	go(w, 0, 0, 1.5); check(w.grounded and is_equal_approx(w.pos.y, land.surface(w.pos.x, w.pos.z)), "lands on the polygon you see")
	w = Walker.new(land); w.step(0, 0, 0, false, true, 1.0 / 60); go(w, 1, 0, 2); a = w.pos; go(w, 1, 0, 0.5); check(w.mounted and absf(flat(a, w.pos) - run) < 0.8, "levitation is 100% faster")
	a = w.pos; go(w, 0, 0, 0.5); check(flat(a, w.pos) > 3.0 and w.vel.length() < 5.0, "levitation drifts to a stop, but not for long")
	w = Walker.new(land, land.lake.x, land.lake.y); w.pos.y = 2.0; w.grounded = false; go(w, 0, 0, 2); check(w.swimming and absf(w.pos.y + Walker.SWIM_DEPTH) < 0.1, "floats in the lake")
	go(w, 1, 0, 30); check(not w.swimming, "can swim to shore and walk out")
	w = Walker.new(land); w.step(0, 0, 0, false, true, 1.0 / 60); go(w, 0, 0, 1); a = w.pos; w.step(0, 0, 0, true, false, 1.0 / 60); go(w, 0, 0, 0.4); check(w.pos.y > a.y + 1.2, "can jump while levitating"); go(w, 0, 0, 1.3); check(w.pos.y < a.y + 0.3, "and comes down in one arc")
	w.pos.y += 20.0; var high := w.pos.y; go(w, 0, 0, 2); check(w.pos.y > high - 11.0 and w.pos.y < high - 6.0, "levitating, you sink slowly")
	w = Walker.new(land); w.pos.y += 60.0; w.grounded = false; go(w, 0, 0, 3); check(w.gliding and w.rise > -7.0, "a long fall turns into a float"); go(w, 0, 0, 20); check(w.grounded and not w.gliding, "and ends on the ground")
	# The mountainside (D-48) stops you on foot, jumping and levitating.
	var tops := []
	for i in 72: k_climb(land, i * TAU / 72, i % 3, func(e: float) -> void: tops.append(e))
	var far: float = tops.max(); check(far <= Land.LIMIT + 2.0 and far > 190.0, "the mountainside is the edge, reached %.0f" % far)
	# Brambles (D-50).
	var thick := Land.new(7); thick.add_slow(0, 0, 40, 0.35); w = Walker.new(thick); a = w.pos; go(w, 1, 0, 1); check(absf(flat(a, w.pos) - run * 0.35) < 0.3, "brambles slow you down")
	for s: int in [7, 12, 23, 31, 48, 77]:
		var l := Land.new(s); var plan := Layout.new(l); var seen := plan.reachable()
		check(seen > 0.9 and plan.camp != Vector2.ZERO, "seed %d: %d%% of the valley can be reached, camp included" % [s, roundi(seen * 100)])
	wild(); foes(); places()
	var one := Layout.new(Land.new(7)); var two := Layout.new(Land.new(7)); check(one.things.hash() == two.things.hash(), "the same seed gives the same valley")
	bag_rules()
	for s in range(1, 41):
		var l := Land.new(s); var r := RandomNumberGenerator.new(); r.seed = s; var k := Walker.new(l); var bad := ""
		for i in 2400:
			if i % 40 == 0: k.facing = r.randf() * TAU
			k.step(1, 0, 0, r.randf() < 0.02, r.randf() < 0.002, 1.0 / 30)
			if is_nan(k.pos.y) or maxf(absf(k.pos.x), absf(k.pos.z)) > Land.HALF or k.pos.y < l.surface(k.pos.x, k.pos.z) - 0.01: bad = str(k.pos)
		if bad != "": check(false, "seed %d stays in the world %s" % [s, bad])
	check(true, "random walks finished on 40 seeds")
	# Health, mana and spells (D-56).
	var me := Fighter.new(); check(me.bolt(true, 0.01) == 3 and me.mana < 97.0 and me.bolt(true, 0.01) == 0, "a round is three missiles, costs mana and needs a moment")
	var most := 0; var quick := 0.0
	for i in 300: me.step(1.0 / 60); most = maxi(most, me.bolt(true, 1.0 / 60)); if me.mana < 5.0 and quick == 0.0: quick = i / 60.0
	check(most >= 10 and most <= 12 and quick > 2.0, "holding builds up to %d missiles and empties you in %.1f seconds" % [most, quick])
	me = Fighter.new(); me.floating = true; for i in 50: me.step(0.1)
	check(me.mana < 76.0, "levitating costs mana"); me.floating = false
	me.mana = 3.0; me._wait = 0.0; me.mana = 1.0; check(me.bolt(true, 0.01) == 0 and not me.begin_big(), "no mana, no spell"); me.mana = 3.0; me.step(1.0); check(me.mana > 9.0, "mana comes back")
	me.stand_up(); me.hit(40); for i in 40: me.step(0.1)
	check(me.health == 60.0, "health does not come back in a fight"); for i in 40: me.step(0.1)
	check(me.health > 75.0, "and does after a quiet moment"); me.hit(500); me.step(1); check(me.dead() and me.health == 0.0 and me.bolt(true, 0.1) == 0, "you can die")
	me.stand_up(); me.begin_big(); var fed := 0.0; while me.feed_big(0.1): fed += 0.1
	check(fed > 2.0, "a fresh mage can fully charge the big spell"); me.level = 60; check(me.most_mana() > 400.0 and me.mana_back() > 20.0, "levels give more mana and faster recovery")
	# Bands (D-43, D-50, D-56).
	for s: int in [7, 12, 23, 31, 48, 77]:
		var l := Land.new(s); var plan := Layout.new(l); var b := Crowd.new(); b.setup(l); b.settle(plan)
		check(b.bands.size() >= 8 and b.count > 200 and b.bands.all(func(q: Dictionary) -> bool: return b.flow.reaches(q.home.x, q.home.y)), "valley %d: %d bands, %d raiders, all within reach" % [s, b.bands.size(), b.count]); b.free()
	var home := Land.new(7); var lay := Layout.new(home); var g := Crowd.new(); g.setup(home); g.settle(lay); var b0: Dictionary = g.bands[0]
	for i in 300: g.step(Vector3.ZERO, 1.0 / 30)
	check(not g.bands.any(func(q: Dictionary) -> bool: return q.angry), "nobody attacks while you keep your distance"); var n0 := g.count
	var stand := Vector3.INF
	for k in 40: var o: Vector2 = b0.at + Vector2.from_angle(k * 0.7) * 20.0; if stand == Vector3.INF and g.flow.is_open(o.x, o.y): stand = Vector3(o.x, 0, o.y)
	stand.y = home.rough(stand.x, stand.z); var landed := 0
	for i in 400: g.step(stand, 1.0 / 30); landed += g.blows
	check(b0.angry and g.bands.filter(func(q: Dictionary) -> bool: return q.angry).size() < 4, "only bands close by notice you"); check(landed > 10, "they hurt you (%d blows)" % landed); landed = 0
	g.arrows.clear(); g.cries.clear(); for i in 60: g.step(stand + Vector3.UP * 6, 1.0 / 30); landed += g.cries.filter(func(q: Array) -> bool: return q[0] == "strike").size(); g.cries.clear()
	check(landed == 0, "but only archers reach you while you float above them"); var away := Vector3(-stand.x, 0, -stand.z)
	for i in 1500: g.step(away, 1.0 / 30)
	check(not b0.angry or Vector2(away.x, away.z).distance_to(b0.at) < 80.0, "they give up when you get away")
	g.step(stand, 0.01); var victim := 0; g.hurt(victim, Fighter.BOLT_DAMAGE, Vector3.RIGHT); check(g.doing[victim] != Crowd.FLUNG, "one bolt is not enough"); g.hurt(victim, Fighter.BOLT_DAMAGE, Vector3.RIGHT); check(g.doing[victim] == Crowd.FLUNG, "two bolts beat a raider")
	for i in 90: g.step(away, 1.0 / 30)
	check(g.count == n0 - 1 and g.health.size() == g.count and g.band.size() == g.count, "the beaten one is gone, the lists still match")
	# Smooth walking: nobody steps back and forth, nobody flickers between motions.
	g.hunting = true
	for mode in 2:
		var b2: Dictionary = g.bands[2]; var spot := Vector3(b2.at.x + [15, 90][mode], 0, b2.at.y); var flips := 0; var back := 0; var seen := 0; var stood := g.at.duplicate(); var did := g.doing.duplicate(); var moved := []; moved.resize(g.count); moved.fill(Vector2.ZERO)
		for f in 400:
			g.step(spot, 1.0 / 60)
			for i in g.count:
				var d := Vector2(g.at[i].x - stood[i].x, g.at[i].z - stood[i].z) * 60.0; stood[i] = g.at[i]; seen += 1
				if g.doing[i] != did[i]: flips += 1; did[i] = g.doing[i]
				if d.length() > 0.4 and moved[i].length() > 0.4 and d.dot(moved[i]) < 0.0: back += 1
				moved[i] = d
		check(back * 60.0 / seen < 0.05 and flips * 60.0 / seen < 1.0, "%s, raiders move smoothly (%.2f turn-backs, %.2f changes a second)" % [["Chasing", "Strolling"][mode], back * 60.0 / seen, flips * 60.0 / seen])
	g.calm(); g.hunting = false; var miss := Bolts.new(); miss.setup(home, g); g.step(stand, 0.03); var who := 0; var most_near := 0
	for i in range(0, g.count, 7):
		var n := 0
		for p in g.at: if p.distance_to(g.at[i]) < 4.0: n += 1
		if n > most_near and home.solids_near(g.at[i].x, g.at[i].z).is_empty(): most_near = n; who = i
	var mark := g.at[who] + Vector3.UP * 1.1; var was_up := g.beaten
	for i in 8: miss.cast(3)
	for i in 200: miss.leave(mark + Vector3(0, 13, 5), mark + Vector3(1.5, 0, 0), Color.WHITE, 1.0 / 60); miss.step(1.0 / 60); g.step(stand, 1.0 / 60)
	check(miss.landed.size() >= 6 and g.beaten - was_up >= 3, "missiles bend to raiders (%d of 24 hit, %d beaten)" % [miss.landed.size(), g.beaten - was_up]); miss.step(9.0); check(miss.at.is_empty(), "missiles do not stay forever"); miss.free(); g.free()
	# Raiders (D-44, D-65): reach you, face where they run, keep apart, stay off the mountains.
	var full := Land.new(7); Layout.new(full); var c := Crowd.new(); c.setup(full); c.add(5000, Vector3.ZERO); check(c.count == Crowd.MOST, "the crowd has a limit"); c.clear(); c.add(600, Vector3.ZERO)
	var sideways := 0; var moving := 0; var out := 0
	for i in 900:
		c.step(Vector3.ZERO, 1.0 / 30)
		if i == 60: for q in c.count: if c.vel[q].length() > 3.0: moving += 1; if absf(angle_difference(c.face[q], atan2(c.vel[q].x, c.vel[q].y))) > 1.0: sideways += 1
		if i % 50 == 0: for p in c.at: if full.edge_at(p.x, p.z) > Land.LIMIT: out += 1
	check(moving > 300 and sideways < moving * 0.03, "they look where they run (%d of %d do not)" % [sideways, moving]); check(out == 0, "nobody climbs the mountains")
	var close := 0; var overlap := 0; var drift := 0.0; var was := c.at.duplicate()
	for p in c.at: if Vector2(p.x, p.z).length() < 30.0: close += 1
	for q in c.count: for o in q: if Vector2(c.at[q].x - c.at[o].x, c.at[q].z - c.at[o].z).length() < 0.6: overlap += 1
	for i in 60: c.step(Vector3.ZERO, 1.0 / 30)
	for q in c.count: drift += was[q].distance_to(c.at[q]) / c.count
	check(close > c.count * 0.88, "raiders reach you (%d of %d)" % [close, c.count]); check(overlap < 110, "they do not stand inside each other (%d pairs)" % overlap); check(drift < 2.4, "they stand once they arrive, apart from a few side steps (%.2f yards in 2 seconds)" % drift)
	c.blast(Vector3(8, 0, 0), 60.0)
	for i in 300: c.step(Vector3.ZERO, 1.0 / 30)
	check(c.count < 20, "one huge spell clears them"); c.free()
	quit(1 if failed else 0)

## Rivers, plants to pick and the number keys (D-101 to D-121).
func wild() -> void:
	var wet := 0; var crossed := 0; var dry := ""
	for s in range(1, 31):
		var l := Land.new(s)
		if l.river.size() > 20: wet += 1
		if l.fords.size() > 0: crossed += 1
		for i in range(24, l.river.size()): if l.height(l.river[i].x, l.river[i].y) > Land.WATER - 0.2: dry = "seed %d at %d" % [s, i]
		for f in l.fords:
			var over := Vector2.from_angle(f.z).orthogonal(); var deep := 0.0
			for k in range(-9, 10): deep = minf(deep, l.height(f.x + over.x * k, f.y + over.y * k))
			if deep < -Walker.SWIM_DEPTH + 0.3: dry = "seed %d ford %.1f deep" % [s, deep]
	check(wet == 30 and crossed >= 24, "every valley has a river, nearly all have crossings (%d)" % crossed); check(dry == "", "the river runs all the way and you can walk the crossings %s" % dry)
	var l := Land.new(7); var plan := Layout.new(l); var kinds := {}; var odd := 0
	for f in plan.forage: kinds[f.kind] = kinds.get(f.kind, 0) + 1; odd += int(l.height(f.at.x, f.at.z) < 0.2)
	check(kinds.size() == 5 and plan.forage.size() > 60 and odd == 0, "five kinds of plants to pick, all on dry land %s" % kinds)
	var b := Bag.new(); b.pick("carrot"); b.pick("herb"); check(b.eat(true, false) == "carrot" and b.eat(true, false) == "" and b.eat(false, true) == "herb", "you eat what you need, once")
	var me := Fighter.new(); me.health = 50; me.eat("carrot"); check(me.health == 72.0, "a root heals")
	check(me.cast(1) == "" and me.mana == 82.0 and me.cast(1) == "wait", "a fireball costs mana and makes you wait"); me.step(4.1); check(me.cast(1) == "", "and then goes again"); me.mana = 5.0; check(me.cast(2) == "mana", "no mana, no spell")
	var c := Crowd.new(); c.setup(l); var bolts := Bolts.new(); bolts.setup(l, c); var sp := Spells.new(); sp.setup(l, c, bolts); var mid := Vector3(0, l.surface(0, 0), 0)
	for i in 12: c.put(mid + Vector3(sin(i), 0, cos(i)) * 3.0)
	check(sp.frost(mid, 1.0) == 12 and c.cold[3] > 4.0, "the frost ring slows everyone around you")
	sp.fireball(mid + Vector3(14, 6, 0), mid, 60.0); for i in 90: sp.step(1.0 / 30)
	check(c.beaten + Array(c.doing).count(Crowd.FLUNG) >= 8, "a fireball throws a group down")
	var w := Walker.new(l); var far := 0.0; for i in 16: w.pos = mid; far = maxf(far, sp.blink(w, Vector2.from_angle(i * TAU / 16))); if w.pos.y < l.surface(w.pos.x, w.pos.z) - 0.01: far = -99.0
	check(far > 12.0, "blink carries you %.0f yards, never into the ground" % far); w.pos = Vector3(0, l.surface(0, -190), -190); for i in 30: sp.blink(w, Vector2(0, -1))
	check(l.edge_at(w.pos.x, w.pos.z) <= Land.LIMIT, "blink cannot leave the valley")
	# Trees stand with their whole foot in the ground, and can be felled (D-104).
	var loose := 0; var trees := 0
	for t: Dictionary in plan.things:
		if not Layout.KINDS.has(t.kind): continue
		trees += 1
		for i in 8: var q: Vector2 = Vector2(t.at.x, t.at.z) + Vector2.from_angle(i * TAU / 8) * t.trunk * 1.35; if t.at.y - 0.35 * t.size.y > l.surface(q.x, q.y) + 0.08: loose += 1; break
	check(loose == 0, "%d trees, all rooted (%d are not)" % [trees, loose])
	var du := Dust.new(); var spo := Spoils.new(); spo.setup(l); var br := Breaks.new(); br.setup(l, c, du, spo); l.add_solid(5, 5, 0.6); br.add({"kind": "bramble", "at": Vector3(5, l.surface(5, 5), 5), "r": 0.6, "high": 2.0, "hp": 18.0})
	check(br.shot(Vector3(5, l.surface(5, 5) + 1.0, 5), 20.0, false) and br.near(Vector3(5, l.surface(5, 5), 5), 1.0).is_empty() and not l.solids.has(Vector3(5, 5, 0.6)), "brambles break and free the way")
	for i in 20: c.put(mid + Vector3(sin(i), 0, cos(i)) * 6.0)
	var full := c.count; for i in 200: c.pull(mid + Vector3.UP * 15.0, 14.0, 1.0 / 60); for k in range(c.count - 1, -1, -1): if c.doing[k] == Crowd.FLUNG: c.at[k] += c.fling[k] / 60.0
	check(c.count < full / 2, "the black hole swallows them (%d of %d left)" % [c.count, full]); br.free(); du.free(); spo.free()
	me.health = 100.0; me.blocking = true; me.shield = true; me.hit(50.0); check(me.health > 93.0, "a raised shield stops nearly all of a blow")
	check(Bag.yields("ring|2|1").gem == 1, "rare things give a gem");  c.free(); bolts.free(); sp.free()

## Archers, heavies and sneaks, and the way home (D-114, D-115).
func foes() -> void:
	var l := Land.new(7, "plains"); var c := Crowd.new(); c.setup(l); var you := Vector3(0, l.surface(0, 0), 0); c.put(you + Vector3(18, 0, 0), -1, 0, Crowd.ARCHER); var hurt := 0.0; var gift := ""; c.flow.follow(you, true)
	for i in 400: c.step(you, 1.0 / 60); hurt += c.pain; if not c.gifts.is_empty(): gift = c.gifts[0]
	check(hurt > 0.0 and gift == "poison" and c.at[0].distance_to(you) > 8.0, "archers hit from afar, and the jackals' arrows are poisoned (%.0f)" % hurt)
	c.clear(); for k in Crowd.HEAVY + 2: c.put(you + Vector3(30, 0, k * 3.0), -1, 0, k % 4)
	c.step(you, 0.02); check(c.health[2] > c.health[0] * 4.0 and c.seen[3] == 0.0 and c.seen[0] == 1.0, "heavies last, sneaks start unseen"); c.hurt(3, 1.0, Vector3.RIGHT); for i in 30: c.step(you, 1.0 / 60)
	check(c.seen[3] > 0.2, "a hit shows a sneak"); c.hurt(0, 99.0, Vector3.UP); for i in 200: c.step(you, 1.0 / 60)
	check(c.role.size() == c.count and c.seen.size() == c.count, "lists stay in step"); c.clear(); c.settle(Layout.new(l)); var b: Dictionary = c.bands[0]; c.step(Vector3(b.home.x + 30, 5, b.home.y), 0.02); check(b.angry, "they notice you from 30 yards")
	for i in 120: c.step(Vector3(b.home.x + 130, 5, b.home.y), 1.0 / 30)
	check(not b.angry, "and go home when you leave"); c.free()

## Every land comes from the same recipe (D-116 to D-118).
func places() -> void:
	for kind: String in ["forest", "plains", "cursed", "cave"]:
		var poor := ""; var towers := 0; var mouths := 0
		for s in range(1, 9):
			var l := Land.new(s, kind); var p := Layout.new(l); var f := Flow.new(l); f.follow(Vector3.ZERO, true); var all := 0; var got := 0; var lost := 0
			for k in f.open.size(): if f.open[k] == 1 and (kind != "cave" or l.outside((k / Flow.N + 0.5) * Flow.CELL - Flow.HALF, (k % Flow.N + 0.5) * Flow.CELL - Flow.HALF) < -1.5): all += 1; got += int(f.steps[k] >= 0)
			for d in p.dens:
				if not f.reaches(d.at.x, d.at.y) and not f.reaches(d.at.x + 3.0, d.at.y) and not f.reaches(d.chest.x, d.chest.y + 2.5): lost += 1
				if d.has("keep"): towers += 1; var g: Vector2 = d.gate; if not f.reaches(g.x, g.y): poor += " %d gate" % s
			if p.mouth != Vector2.INF: var m := p.mouth + Vector2(sin(p.mouth_turn), cos(p.mouth_turn)) * 3.0; mouths += int(f.reaches(m.x, m.y))
			if float(got) / all < 0.8 or lost > 2 or p.dens.size() < 5: poor += " %d: %d%%, %d of %d camps lost" % [s, got * 100 / all, lost, p.dens.size()]
		check(poor == "", "%s: every place can be walked%s" % [kind, poor]); check(mouths >= 7 and (kind == "cave" or towers >= 7), "%s: %d towers, %d cave mouths in 8" % [kind, towers, mouths])
	var home := Land.new(1, "hideout"); Layout.new(home); var w := Walker.new(home); check(absf(w.pos.y - 7.0) < 1.0, "the hideout is flat and dry"); w.pos = Vector3(10, home.surface(10, 60), 60); w.facing = atan2(w.pos.x, w.pos.z); var near := 999.0; for i in 900: w.step(1, 0, 0, false, false, 1.0 / 30); near = minf(near, Vector2(w.pos.x, w.pos.z).length())
	check(near < 5.0, "you can swim back to your hideout and walk up the beach")
	var b := Bag.new(); b.gold = 5; b.store("wood", 3); check(b.put_home() == 8 and b.gold == 0 and Bag.hoard.wood >= 3, "what you bring home stays there")
