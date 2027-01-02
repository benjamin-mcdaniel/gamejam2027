class_name Crowd
extends MultiMeshInstance3D
## Big fights: thousands of enemies of four roles (D-115). Flow field for the way, separation so they do not overlap, and motions
## recorded from the animation library, played by the graphics card.

const MOST := 3000
const SPEED := 7.6
const REACH := 2.1            ## They stop this close and strike.
const TOUCH := 1.25           ## Nobody stands closer together than this.
const G := 1.5
const GN := 300
const HEALTH := 30.0
const HIT := 3.5              ## What one blow costs you.
const HIT_EVERY := 1.05
const CROWDED := 6            ## At most this many can reach you at once.
const SETTLE := 0.3          ## Seconds before they may change their mind again, so they never flicker.
const PER_SECOND: Array[float] = [1.56, 0.56, 0.95, 1.25, 0.75, 0.55, 0.22, 0.36, 1.0, 1.35]   ## Rounds of each motion in a second.
enum { MELEE, ARCHER, HEAVY, SNEAK }
## By role: health, speed, what a blow costs you, how close they come, seconds between blows, size.
const ROLES := [[30.0, 1.0, 3.5, 2.1, 1.05, 1.0], [22.0, 0.95, 7.0, 27.0, 2.4, 0.97], [170.0, 0.72, 15.0, 3.1, 2.0, 1.62], [24.0, 1.18, 6.0, 1.9, 1.2, 0.95]]
## What each land's enemies do to you besides hurting: by role.
const GIFTS := {"forest": ["", "", "", ""], "plains": ["", "poison", "", "slow"], "cursed": ["", "slow", "", "poison"], "cave": ["", "slow", "", "poison"]}
const NAMES := {"forest": "orcs", "plains": "jackals", "cursed": "hollow ones", "cave": "hollow ones"}
const ARROW := 36.0
const SHOWS := 11.0           ## A sneak is hard to see until he is this close or gets hit.
const NOTICE := 46.0          ## They see you this far from their camp or patrol.
const HOME := 84.0            ## And give up when you are this far from their camp.
enum { RUN, IDLE, STRIKE, FLUNG, WALK, SIT, WORK, TALK, DANCE, SIDE }
## What they do at home. The rest wander about, each on his own.
enum { WANDER, SEAT, DIG, CHAT, PARTY, GUARD, PATROL }
var land: Land
var flow: Flow
var count := 0
var beaten := 0
var at := PackedVector3Array()
var vel := PackedVector2Array()
var face := PackedFloat32Array()
var doing := PackedByteArray()
var fling := PackedVector3Array()
var health := PackedFloat32Array()
var rest := PackedFloat32Array()     ## Seconds until the next blow.
var flash := PackedFloat32Array()
var cold := PackedFloat32Array()     ## Seconds of frost left: half speed.
var go := PackedVector2Array()       ## How they really move: follows vel without jumps.
var was := PackedByteArray()         ## The motion before this one, to blend from.
var blend := PackedFloat32Array()    ## 0 just changed, 1 settled.
var cycle := PackedFloat32Array()    ## Where they are in their motion. Runs as fast as their feet do.
var band := PackedInt32Array()       ## Which band they belong to, or -1 for those who always hunt you.
var job := PackedByteArray()
var spot_ := PackedVector2Array()    ## Where that is done.
var eye := PackedVector2Array()      ## What they look at meanwhile.
var place := PackedInt32Array()      ## Their spot in the band.
var bands: Array[Dictionary] = []
var role := PackedByteArray()
var seen := PackedFloat32Array()     ## 1 for all but sneaks, who fade in and out.
var pain := 0.0                      ## What you lost in this step, before your shield.
var gifts: Array[String] = []        ## "poison" or "slow", for what hit you in this step.
var arrows: Array[Dictionary] = []
var boss := -1                       ## Who leads the tower, or -1.
var boss_down := false
var world := "forest"
var danger := 0                      ## See Recipe.DANGER.
var _more: Array[MultiMeshInstance3D] = []
const START := [0, MOST, MOST + MOST / 3]
var _quiver := MultiMesh.new()
var blows := 0                       ## Blows that landed on you in this step.
var cries: Array[Array] = []         ## What was heard in this step: [sound, place].
var hunting := true                  ## False while you are down.
var rng := RandomNumberGenerator.new()
var _hold := PackedFloat32Array()
var _data := PackedFloat32Array()
var _head := PackedInt32Array()
var _next := PackedInt32Array()
var _tick := 0

func setup(l: Land) -> void:
	land = l; rng.seed = 5; flow = Flow.new(l); _head.resize(GN * GN); _head.fill(-1); _next.resize(MOST)
	world = l.kind if NAMES.has(l.kind) else "forest"; var look := "cursed" if world == "cave" else world
	for k in 3:
		var mm := MultiMesh.new(); mm.transform_format = MultiMesh.TRANSFORM_3D; mm.use_custom_data = true; mm.mesh = load("res://raider/%s%d.res" % [look, k]); mm.instance_count = MOST if k == 0 else MOST / 3; mm.visible_instance_count = 0;
		var n: MultiMeshInstance3D = self if k == 0 else MultiMeshInstance3D.new(); n.multimesh = mm; n.custom_aabb = AABB(Vector3(-400, -50, -400), Vector3(800, 300, 800)); var m := ShaderMaterial.new(); m.shader = load("res://raider.gdshader"); m.set_shader_parameter("moves", load("res://raider/%s%d_moves.res" % [look, k])); n.material_override = m
		if k > 0: add_child(n)
		_more.append(n)
	_data.resize((MOST + MOST / 3 * 2) * 16); var shaft := CylinderMesh.new(); shaft.top_radius = 0.012; shaft.bottom_radius = 0.03; shaft.height = 0.95; shaft.radial_segments = 4; shaft.rings = 0; _quiver.transform_format = MultiMesh.TRANSFORM_3D; _quiver.mesh = shaft; _quiver.instance_count = 300; _quiver.visible_instance_count = 0
	var q := MultiMeshInstance3D.new(); q.multimesh = _quiver; q.custom_aabb = custom_aabb; var w := StandardMaterial3D.new(); w.albedo_color = Color(0.86, 0.78, 0.60); w.emission_enabled = true; w.emission = Color(0.5, 0.4, 0.2); w.emission_energy_multiplier = 0.4; q.material_override = w; add_child(q)

func add(n: int, around: Vector3) -> void:
	if flow._from.x < 0: flow.follow(around, true)
	for i in mini(n, MOST - count):
		for attempt in 30:
			var a := rng.randf() * TAU; var d := rng.randf_range(38, 90); var x := around.x + cos(a) * d; var z := around.z + sin(a) * d
			if flow.is_open(x, z) and flow.reaches(x, z): put(Vector3(x, land.rough(x, z), z), -1, 0, _any(rng)); break

## A band for every raider camp. They sit, dig in the loot, talk, stand guard, walk rounds and wander, until they notice you.
func settle(plan: Layout) -> void:
	flow.follow(Vector3.ZERO, true); var r := RandomNumberGenerator.new(); r.seed = plan.rng.seed + 99
	for d: Dictionary in plan.dens:
		if not flow.reaches(d.at.x, d.at.y) and not flow.reaches(d.at.x + 3.0, d.at.y): continue
		var b := {"home": d.at, "at": d.at, "goal": d.at, "angry": false, "lost": 0.0, "wait": 1.0, "round": r.randf() * TAU}; bands.append(b); var g := bands.size() - 1
		for s: Array in d.seats: if r.randf() < 0.75: _hire(g, SEAT, s[0], s[1], r)
		for s: Array in d.work: _hire(g, DIG, s[0], s[1], r)
		for k in 1 + r.randi() % 3: var p := _near(d.at, r, 4.0, 11.0); var o := Vector2.from_angle(r.randf() * TAU) * 0.8; _hire(g, CHAT, p + o, p, r); _hire(g, CHAT, p - o, p, r)
		if r.randf() < 0.45: for k in 3: var f: Vector2 = d.fires[-1]; _hire(g, PARTY, f + Vector2.from_angle(k * 2.1 + 1.0) * 3.5, f, r)
		if d.get("keep", false):
			# The tower: its lord, two heavies at the gate, archers and guards.
			var g_: Vector2 = d.gate; var way := (g_ - (d.at as Vector2)).normalized(); _hire(g, GUARD, d.at + way * 10.0, g_ + way * 20.0, r, HEAVY); boss = count - 1; health[boss] = 1100.0 * Recipe.DANGER[danger][0]
			for o: float in [-3.2, 3.2]: _hire(g, GUARD, g_ + way.orthogonal() * o + way * 2.0, g_ + way * 20.0, r, HEAVY)
			for k in 9: var p := _near(d.at, r, 9.0, 13.0); _hire(g, GUARD, p, p + (p - (d.at as Vector2)), r, ARCHER if k % 2 else MELEE)
			for k in 10: var p := _near(d.at, r, 16.0, 24.0); _hire(g, WANDER, p, p, r)
			continue
		if d.get("lord", false): _hire(g, GUARD, d.chest + (d.at - d.chest).normalized() * 3.0, d.at, r, HEAVY); boss = count - 1; health[boss] = 1100.0 * Recipe.DANGER[danger][0]
		for k in 3 + d.size: var a: float = k * TAU / (3 + d.size) + r.randf(); var p: Vector2 = d.at + Vector2.from_angle(a) * r.randf_range(13, 16); _hire(g, GUARD, p, p + Vector2.from_angle(a) * 9.0, r, HEAVY if k == 0 and d.size > 0 else ARCHER if k % 2 else MELEE)
		for k in 5: _hire(g, PATROL, d.at, d.at, r, ARCHER if k == 4 else SNEAK if k == 3 else MELEE)
		for k in r.randi_range(8, 15): var p := _near(d.at, r, 3.0, 14.0); _hire(g, WANDER, p, p, r, _any(r))

## Mostly melee, a good few archers, now and then a heavy or a sneak.
func _any(r: RandomNumberGenerator) -> int: var x := r.randf(); return MELEE if x < 0.64 else ARCHER if x < 0.84 else SNEAK if x < 0.94 else HEAVY

func _near(mid: Vector2, r: RandomNumberGenerator, low: float, high: float) -> Vector2:
	for i in 14: var p := mid + Vector2.from_angle(r.randf() * TAU) * r.randf_range(low, high); if flow.is_open(p.x, p.y) and flow.reaches(p.x, p.y): return p
	return mid

func _hire(g: int, what: int, where: Vector2, looks: Vector2, r: RandomNumberGenerator, as_ := MELEE) -> void:
	if not flow.is_open(where.x, where.y): where = _near(bands[g].home, r, 2.0, 9.0); what = WANDER
	put(Vector3(where.x, land.rough(where.x, where.y), where.y), g, bands[g].get("n", 0), as_); bands[g].n = bands[g].get("n", 0) + 1; var i := count - 1; job[i] = what; spot_[i] = where; eye[i] = looks; rest[i] = r.randf_range(0, 7); face[i] = atan2(looks.x - where.x, looks.y - where.y) if looks != where else r.randf() * TAU; doing[i] = IDLE

func show_some() -> void: for m in _more: m.multimesh.visible_instance_count = 2
func calm() -> void: for b in bands: b.angry = false; b.lost = 0.0
func _heal(g: int) -> void: for i in count: if band[i] == g: health[i] = (1100.0 if i == boss else ROLES[role[i]][0]) * Recipe.DANGER[danger][0]
func wake(i: int) -> void: if band[i] >= 0: bands[band[i]].angry = true; bands[band[i]].lost = 0.0

func _bands(you: Vector3, dt: float) -> void:
	var near := Vector2(you.x, you.z)
	for b in bands:
		var far: float = b.at.distance_to(near)
		if not hunting: b.angry = false
		elif not b.angry and (far < NOTICE * 0.62 or b.home.distance_to(near) < NOTICE) and b.home.distance_to(near) < HOME - 12.0: b.angry = true; cries.append(["yell", Vector3(b.at.x, you.y + 1.5, b.at.y)]); b.lost = 0.0
		elif b.angry:
			b.lost = b.lost + dt if b.home.distance_to(near) > HOME else 0.0
			if b.lost > 1.5: b.angry = false; _heal(bands.find(b))
		if b.angry: continue
		# The patrol walks its round.
		b.round += dt * 1.9 / 27.0; b.at = b.home + Vector2(cos(b.round), sin(b.round)) * (27.0 + 7.0 * sin(b.round * 3.0))

func put(p: Vector3, group := -1, k := 0, as_ := MELEE) -> void:
	if as_ != MELEE and as_ != SNEAK and role.count(as_) >= MOST / 3 - 1: as_ = MELEE
	role.append(as_); seen.append(0.0 if as_ == SNEAK else 1.0); health.append(ROLES[as_][0] * Recipe.DANGER[danger][0]); rest.append(rng.randf() * 0.6); flash.append(0.0); cold.append(0.0); band.append(group); place.append(k)
	at.append(p); vel.append(Vector2.ZERO); face.append(rng.randf() * TAU); doing.append(RUN); fling.append(Vector3.ZERO); count += 1; go.append(Vector2.ZERO); was.append(IDLE); job.append(WANDER); spot_.append(Vector2(p.x, p.z)); eye.append(Vector2(p.x, p.z)); blend.append(1.0); cycle.append(rng.randf()); _hold.append(0.0)

func clear() -> void:
	count = 0; beaten = 0; boss = -1; boss_down = false; role = PackedByteArray(); seen = PackedFloat32Array(); arrows.clear(); for m in _more: m.multimesh.visible_instance_count = 0
	bands.clear(); health = PackedFloat32Array(); rest = PackedFloat32Array(); flash = PackedFloat32Array(); cold = PackedFloat32Array(); band = PackedInt32Array(); place = PackedInt32Array()
	at = PackedVector3Array(); vel = PackedVector2Array(); face = PackedFloat32Array(); doing = PackedByteArray(); go = PackedVector2Array(); was = PackedByteArray(); job = PackedByteArray(); spot_ = PackedVector2Array(); eye = PackedVector2Array(); blend = PackedFloat32Array(); cycle = PackedFloat32Array(); _hold = PackedFloat32Array(); fling = PackedVector3Array()

func _slot(x: float, z: float) -> int: return clampi(int((x + GN * G / 2) / G), 1, GN - 2) * GN + clampi(int((z + GN * G / 2) / G), 1, GN - 2)

func step(you: Vector3, dt: float) -> void:
	flow.follow(you); blows = 0; pain = 0.0; gifts.clear(); _bands(you, dt); _fly(you, dt)
	if count == 0: for m in _more: m.multimesh.visible_instance_count = 0
	if count == 0: return
	_tick += 1
	_head.fill(-1)
	for i in count: if doing[i] != FLUNG: var s := _slot(at[i].x, at[i].z); _next[i] = _head[s]; _head[s] = i
	# Thinking is spread over several frames. Moving happens every frame.
	var share := 3 if count < 800 else 6 if count < 1800 else 10; var i := 0; var n := [0, 0, 0]
	while i < count:
		var p := at[i]
		if doing[i] == FLUNG:
			var f := fling[i]; f.y -= 22.0 * dt; p += f * dt; fling[i] = f; face[i] += dt * 7.0
			if f.y < 0 and p.y < land.rough(p.x, p.z) - 1.5: _remove(i); beaten += 1; continue
		else:
			if (i + _tick) % share == 0: _think(i, you)
			if doing[i] == STRIKE and hunting:
				rest[i] -= dt
				if rest[i] < 0.0: rest[i] = ROLES[role[i]][4] * (0.9 + 0.2 * rng.randf()); _blow(i, p, you)
			var v := go[i].lerp(vel[i], 1.0 - exp(-(8.0 if doing[i] == RUN or doing[i] == WALK else 60.0) * dt)); go[i] = v
			if cold[i] > 0.0: cold[i] -= dt; v *= 0.45
			if role[i] == SNEAK: seen[i] = move_toward(seen[i], 1.0 if cold[i] > 0.0 or p.distance_squared_to(you) < SHOWS * SHOWS else 0.0, dt * (1.6 if p.distance_squared_to(you) < SHOWS * SHOWS else 0.35))
			p.x += v.x * dt; p.z += v.y * dt; p.y = lerpf(p.y, maxf(land.rough(p.x, p.z), Land.WATER - 1.0), minf(1.0, 14.0 * dt))
			# They look where they run, and at you once they stand.
			var look := atan2(v.x, v.y) if (doing[i] == RUN or doing[i] == WALK) and v.length_squared() > 0.4 else (face[i] if (eye[i] - Vector2(p.x, p.z)).length_squared() < 0.2 else atan2(eye[i].x - p.x, eye[i].y - p.z)) if not _hunts(i) else atan2(you.x - p.x, you.z - p.z); face[i] = lerp_angle(face[i], look, minf(1.0, 9.0 * dt))
		at[i] = p
		var c := cos(face[i]); var s := sin(face[i]); var sheet: int = 0 if role[i] == SNEAK else role[i]; var k: int = (START[sheet] + n[sheet]) * 16; n[sheet] += 1; var vary := fmod(i * 0.618, 1.0); var big: float = (1.0 + vary * 0.22) * ROLES[role[i]][5] * (1.55 if i == boss else 1.0)
		_data[k] = c * big; _data[k + 1] = 0; _data[k + 2] = s * big; _data[k + 3] = p.x
		_data[k + 4] = 0; _data[k + 5] = big; _data[k + 6] = 0; _data[k + 7] = p.y
		_data[k + 8] = -s * big; _data[k + 9] = 0; _data[k + 10] = c * big; _data[k + 11] = p.z
		var m := doing[i]; var pace := v_len(i); blend[i] = minf(1.0, blend[i] + dt * 5.5); _hold[i] -= dt
		cycle[i] = fposmod(cycle[i] + dt * PER_SECOND[m] * (clampf(pace / SPEED, 0.45, 1.25) if m == RUN else clampf(pace / 1.8, 0.5, 1.5) if m == WALK else (1.0 if i % 2 else -1.0) * clampf(pace / 2.4, 0.6, 1.3) if m == SIDE else 0.93 + vary * 0.14), 64.0)
		_data[k + 12] = m + 16 * was[i] + minf(blend[i], 0.99) ; _data[k + 13] = vary + (1.0 + floorf((1.0 - seen[i]) * 8.0) if seen[i] < 1.0 else 0.0); _data[k + 14] = flash[i] if cold[i] <= 0.0 or flash[i] > 0.1 else -1.0; flash[i] = maxf(0.0, flash[i] - dt * 6.0); _data[k + 15] = cycle[i]
		i += 1
	for m in 3: var mm := _more[m].multimesh; if n[m] > 0: mm.buffer = _data.slice(START[m] * 16, (START[m] + mm.instance_count) * 16)
	for m in 3: _more[m].multimesh.visible_instance_count = n[m]

func _blow(i: int, p: Vector3, you: Vector3) -> void:
	if role[i] == ARCHER:
		# Aimed a little high, and never perfect.
		var from := p + Vector3.UP * 1.5; var to := you + Vector3.UP * 1.1 + Vector3(rng.randfn(), rng.randfn() * 0.5, rng.randfn()) * 0.5; var t := from.distance_to(to) / ARROW; var v := (to - from) / t; v.y += 0.5 * 9.0 * t
		if arrows.size() < 290: arrows.append({"at": from, "v": v, "t": 0.0, "hurt": ROLES[ARCHER][2], "gift": GIFTS[world][ARCHER]}); cries.append(["shoot", p])
		return
	if absf(p.y - you.y) < 2.5 and blows < CROWDED: blows += 1; pain += ROLES[role[i]][2] * (1.8 if i == boss else 1.0); cries.append(["strike", p]); var g: String = GIFTS[world][role[i]]; if g != "": gifts.append(g)

func _fly(you: Vector3, dt: float) -> void:
	for k in range(arrows.size() - 1, -1, -1):
		var a := arrows[k]; a.t += dt; var was_: Vector3 = a.at; a.v.y -= 9.0 * dt; a.at += a.v * dt; var gone: bool = a.t > 4.0 or a.at.y < land.rough(a.at.x, a.at.z)
		if hunting and Geometry3D.get_closest_point_to_segment(you + Vector3.UP * 0.95, was_, a.at).distance_to(you + Vector3.UP * 0.95) < 0.85: pain += a.hurt; blows += 1; gone = true; if a.gift != "": gifts.append(a.gift)
		if not gone: for s: Vector3 in land.solids_near(a.at.x, a.at.z): if Vector2(a.at.x - s.x, a.at.z - s.y).length() < s.z * 0.8 and a.at.y < land.rough(s.x, s.y) + maxf(s.z, 6.0): gone = true
		if gone: arrows.remove_at(k)
	_quiver.visible_instance_count = arrows.size()
	for k in arrows.size(): var y: Vector3 = (arrows[k].v as Vector3).normalized(); var x := y.cross(Vector3.UP).normalized(); _quiver.set_instance_transform(k, Transform3D(Basis(x, y, x.cross(y)), arrows[k].at))

## How many are after you and close.
func after(you: Vector3) -> int:
	var n := 0
	for i in range(0, count, 3): if doing[i] != FLUNG and _hunts(i) and at[i].distance_squared_to(you) < 3600.0: n += 3
	return n

func v_len(i: int) -> float: return go[i].length()

## Change what a raider does, but not again right away, and blend from the last motion.
func _now(i: int, what: int) -> void:
	if doing[i] == what or (_hold[i] > 0.0 and what != FLUNG): return
	was[i] = doing[i]; doing[i] = what; blend[i] = 0.0; _hold[i] = SETTLE

func _think(i: int, you: Vector3) -> void:
	var p := Vector2(at[i].x, at[i].z); var to := Vector2(you.x, you.z) - p; var far := to.length(); var push := Vector2.ZERO; var blocked := false; var s := _slot(p.x, p.y); var seen := 0
	for o: int in [0, 1, -1, GN, -GN, GN + 1, GN - 1, 1 - GN, -GN - 1]:
		var j := _head[s + o]
		while j >= 0 and seen < 10:
			if j != i and j < count: # Some fall out of the list in mid-frame.
				var gap := p - Vector2(at[j].x, at[j].z); var d := gap.length(); seen += 1
				if d < TOUCH:
					push += (gap / d if d > 0.01 else Vector2.from_angle(i)) * (TOUCH - d) / TOUCH
					# Someone in front already stands: wait behind them instead of circling.
					if (doing[j] != RUN or go[j].length_squared() < 4.0) and -gap.dot(to) > 0.55 * d * far: blocked = true
			j = _next[j]
	if not _hunts(i): _stroll(i, p, push); return
	var reach: float = ROLES[role[i]][3] * (1.5 if i == boss else 1.0)
	# Archers stand and shoot once they have a clear line.
	if role[i] == ARCHER:
		if far < reach + (5.0 if doing[i] == STRIKE else 0.0) and (far < 9.0 or _clear(p, to)): _now(i, STRIKE); vel[i] = push * 6.0; return
		reach = REACH
	if far < reach: _now(i, STRIKE); vel[i] = push * 6.0 - to / maxf(far, 0.1) * maxf(0.0, reach * 0.7 - far) * 3.0; return
	# Waiting behind others: every few seconds a couple of steps to the side, looking for a gap.
	if blocked and far < 7.5 and far > reach + 0.3 and fmod(_tick * 0.0167 + i * 1.7, 6.0) < 0.9: _now(i, SIDE); var aside := to.orthogonal() / far * (1.0 if i % 2 else -1.0); vel[i] = (aside + push * 1.5).limit_length(1.0) * 2.4 if flow.is_open(p.x + aside.x, p.y + aside.y) else push * 8.0; return
	if blocked and far < 30.0: _now(i, STRIKE if far < reach + 0.9 else IDLE); vel[i] = push * 8.0; return
	var dir := to / far if far < 9.0 else flow.at(p.x, p.y)
	if dir == Vector2.ZERO: dir = to / maxf(far, 0.1) if flow.is_open(p.x, p.y) else Vector2.ZERO
	_now(i, RUN)
	var want: Vector2 = (dir * maxf(0.0, 1.0 - push.length() * 0.9) + push * 1.7).limit_length(1.0) * SPEED * (0.9 + fmod(i * 0.37, 0.22)) * ROLES[role[i]][1] * land.pace(p.x, p.y)
	var now := vel[i].lerp(want, 0.45)
	# Never step onto closed ground.
	if flow.is_open(p.x, p.y) and not flow.is_open(p.x + now.x * 0.25, p.y + now.y * 0.25): now = flow.at(p.x, p.y) * SPEED * 0.7
	if now.length() < 1.0: _now(i, IDLE)   # No way through: stand and wait.
	vel[i] = now

func _clear(p: Vector2, to: Vector2) -> bool:
	for k in range(1, 8): var q := p + to * k / 8.0; if not flow.is_open(q.x, q.y) and land.rough(q.x, q.y) > Land.WATER - 1.0: return false
	return true

func _hunts(i: int) -> bool: return hunting and (band[i] < 0 or bands[band[i]].angry)

func _stroll(i: int, p: Vector2, push: Vector2) -> void:
	if band[i] < 0: _now(i, IDLE); vel[i] = push * 2.0; return
	var goal := spot_[i]; var moving := false
	if job[i] == PATROL: goal = bands[band[i]].at + Vector2.from_angle(place[i] * 1.3) * 1.9; moving = true; eye[i] = goal
	var to := goal - p; var d := to.length()
	if d < (0.5 if moving else 1.3 if doing[i] not in [WALK, RUN] else 0.45) or (d < 4.0 and not flow.is_open(goal.x, goal.y)):
		_now(i, [IDLE, SIT, WORK, TALK, DANCE, IDLE, IDLE][job[i]] if job[i] != WANDER else WORK if place[i] % 4 == 1 else IDLE); vel[i] = push * (2.0 if job[i] in [WANDER, PATROL, GUARD] else 0.0)
		if job[i] == WANDER:
			rest[i] -= 0.05
			if rest[i] < 0.0:
				rest[i] = rng.randf_range(3, 11); var g := (bands[band[i]].home as Vector2) + Vector2.from_angle(rng.randf() * TAU) * rng.randf_range(3, 15)
				if flow.is_open(g.x, g.y): spot_[i] = g; eye[i] = g + Vector2.from_angle(rng.randf() * TAU) * 4.0
		return
	var dir := to / d
	# Going home: take the open neighbor that lies closest to it.
	if d > 5.0 and not flow.is_open(p.x + dir.x * 2.5, p.y + dir.y * 2.5):
		var best := INF
		for k in 8:
			var o := Vector2.from_angle(k * TAU / 8); var q := p + o * 3.0
			if flow.is_open(q.x, q.y) and q.distance_to(goal) < best: best = q.distance_to(goal); dir = o
	var hurry := d > (7.0 if doing[i] == RUN else 13.0); var pace := 7.0 if hurry else clampf(1.1 + d * 0.35, 1.2, 2.8); _now(i, RUN if hurry else WALK); vel[i] = vel[i].lerp((dir + push).limit_length(1.0) * pace, 0.5)

## A swing: everyone close in front of you, nearest first, up to a few.
func strike(from: Vector3, ahead: Vector3, reach: float, most: int, damage: float) -> int:
	var got := []
	for i in count:
		if doing[i] == FLUNG: continue
		var to := Vector3(at[i].x - from.x, 0, at[i].z - from.z); var d := to.length()
		if d < reach and absf(at[i].y - from.y) < 2.6 and (d < 0.9 or to.normalized().dot(ahead) > 0.35): got.append([d, i])
	got.sort()
	for k in mini(most, got.size()): hurt(got[k][1], damage, (at[got[k][1]] - from).normalized())
	return mini(most, got.size())

## The closest raider you could hit near a spot, or -1.
func nearest(p: Vector3, reach: float) -> int:
	var best := -1; var least := reach; var n := ceili(reach / G); var s := _slot(p.x, p.z)
	for a in range(-n, n + 1):
		for b in range(-n, n + 1):
			var k := s + a * GN + b
			if k < 0 or k >= GN * GN: continue
			var j := _head[k]
			while j >= 0:
				if j < count and doing[j] != FLUNG: var d := (at[j] + Vector3.UP).distance_to(p); if d < least: least = d; best = j
				j = _next[j]
	return best

func hurt(i: int, damage: float, push: Vector3) -> void:
	health[i] -= damage; if i == boss and health[i] <= 0.0: boss_down = true
	seen[i] = 1.0; flash[i] = 1.0; wake(i)
	if health[i] <= 0.0 and doing[i] != FLUNG: _now(i, FLUNG); cries.append(["die", at[i]]); fling[i] = push * rng.randf_range(4, 8) + Vector3.UP * rng.randf_range(5, 8)

func blast(center: Vector3, radius: float) -> void:
	for i in count:
		var away := Vector3(at[i].x - center.x, 0, at[i].z - center.z); var d := away.length()
		if d < radius + 14.0: wake(i)   # Those who see it happen come for you.
		if d < radius and i == boss: hurt(i, 320.0, Vector3.UP); continue
		if d < radius and doing[i] != FLUNG:
			var k := 1.0 - d / radius; _now(i, FLUNG); cries.append(["die", at[i]])
			fling[i] = away.normalized() * (8.0 + 20.0 * k) * rng.randf_range(0.7, 1.3) + Vector3.UP * (7.0 + 13.0 * k) * rng.randf_range(0.7, 1.3)

## Everyone near is torn off the ground toward a place in the sky. Returns how many it swallowed.
func pull(to: Vector3, reach: float, dt: float) -> int:
	var got := 0
	for i in range(count - 1, -1, -1):
		var gap := to - at[i]; var flat := Vector2(gap.x, gap.z).length()
		if flat > reach + 16.0: continue
		wake(i)
		if flat > reach or i == boss: continue
		if doing[i] != FLUNG: _now(i, FLUNG); fling[i] = Vector3.UP * 3.0; cries.append(["die", at[i]])
		var v := fling[i]; v += (gap.normalized() * (24.0 + 260.0 / maxf(gap.length(), 3.0)) + Vector3.UP * 22.0 + gap.cross(Vector3.UP).normalized() * 14.0) * dt; fling[i] = (v * (1.0 - 2.4 * dt)).limit_length(26.0)
		if gap.length() < 3.0: _remove(i); beaten += 1; got += 1
	return got

func _remove(i: int) -> void:
	count -= 1
	if i == boss: boss = -1
	elif boss == count: boss = i
	role[i] = role[count]; seen[i] = seen[count]; role.resize(count); seen.resize(count)
	health[i] = health[count]; rest[i] = rest[count]; flash[i] = flash[count]; cold[i] = cold[count]; band[i] = band[count]; place[i] = place[count]
	at[i] = at[count]; vel[i] = vel[count]; face[i] = face[count]; doing[i] = doing[count]; fling[i] = fling[count]
	go[i] = go[count]; was[i] = was[count]; job[i] = job[count]; spot_[i] = spot_[count]; eye[i] = eye[count]; blend[i] = blend[count]; cycle[i] = cycle[count]; _hold[i] = _hold[count]
	go.resize(count); was.resize(count); job.resize(count); spot_.resize(count); eye.resize(count); blend.resize(count); cycle.resize(count); _hold.resize(count)
	health.resize(count); rest.resize(count); flash.resize(count); cold.resize(count); band.resize(count); place.resize(count)
	at.resize(count); vel.resize(count); face.resize(count); doing.resize(count); fling.resize(count)
