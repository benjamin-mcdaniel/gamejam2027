class_name Crowd
extends MultiMeshInstance3D
## Big fights: thousands of raiders. Flow field for the way, separation so they do not overlap, and motions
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
const PER_SECOND: Array[float] = [1.56, 0.56, 0.95, 1.25, 0.75]   ## Rounds of each motion in a second.
const NOTICE := 27.0
const FORGET := 78.0
enum { RUN, IDLE, STRIKE, FLUNG, WALK }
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
var go := PackedVector2Array()       ## How they really move: follows vel without jumps.
var was := PackedByteArray()         ## The motion before this one, to blend from.
var blend := PackedFloat32Array()    ## 0 just changed, 1 settled.
var cycle := PackedFloat32Array()    ## Where they are in their motion. Runs as fast as their feet do.
var band := PackedInt32Array()       ## Which band they belong to, or -1 for those who always hunt you.
var place := PackedInt32Array()      ## Their spot in the band.
var bands: Array[Dictionary] = []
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
	land = l; rng.seed = 5; flow = Flow.new(l); _head.resize(GN * GN); _next.resize(MOST)
	var mm := MultiMesh.new(); mm.transform_format = MultiMesh.TRANSFORM_3D; mm.use_custom_data = true; mm.mesh = load("res://raider/raider.res"); mm.instance_count = MOST; mm.visible_instance_count = 0
	multimesh = mm; custom_aabb = AABB(Vector3(-400, -50, -400), Vector3(800, 300, 800))
	var m := ShaderMaterial.new(); m.shader = load("res://raider.gdshader"); m.set_shader_parameter("moves", load("res://raider/moves.res")); material_override = m
	_data.resize(MOST * 16)

func add(n: int, around: Vector3) -> void:
	if flow._from.x < 0: flow.follow(around, true)
	for i in mini(n, MOST - count):
		for attempt in 30:
			var a := rng.randf() * TAU; var d := rng.randf_range(38, 90); var x := around.x + cos(a) * d; var z := around.z + sin(a) * d
			if flow.is_open(x, z) and flow.reaches(x, z): put(Vector3(x, land.rough(x, z), z)); break

## Bands that live in the valley. They stroll near home, notice you, chase you, and give up when you get away.
func settle(plan: Layout) -> void:
	flow.follow(Vector3.ZERO, true); var r := RandomNumberGenerator.new(); r.seed = plan.rng.seed + 99
	for i in 600:
		if bands.size() >= 12: break
		var p := Vector2.from_angle(r.randf() * TAU) * r.randf_range(62, 185)
		if p.distance_to(plan.camp) < 40.0 or not flow.is_open(p.x, p.y) or not flow.reaches(p.x, p.y) or bands.any(func(b: Dictionary) -> bool: return b.home.distance_to(p) < 46.0): continue
		bands.append({"home": p, "at": p, "goal": p, "wait": r.randf_range(0, 6), "angry": false, "lost": 0.0})
		for k in r.randi_range(22, 48):
			var q := p + spot(k); if not flow.is_open(q.x, q.y): q = p
			put(Vector3(q.x, land.rough(q.x, q.y), q.y), bands.size() - 1, k)

func spot(k: int) -> Vector2: return Vector2.from_angle(k * 2.4) * sqrt(k + 0.5) * 1.75
func calm() -> void: for b in bands: b.angry = false; b.lost = 0.0
func wake(i: int) -> void: if band[i] >= 0: bands[band[i]].angry = true; bands[band[i]].lost = 0.0

func _bands(you: Vector3, dt: float) -> void:
	var near := Vector2(you.x, you.z)
	for b in bands:
		var far: float = b.at.distance_to(near)
		if not hunting: b.angry = false
		elif not b.angry and far < NOTICE: b.angry = true; cries.append(["yell", Vector3(b.at.x, you.y + 1.5, b.at.y)]); b.lost = 0.0
		elif b.angry:
			b.lost = b.lost + dt if far > FORGET else 0.0
			if b.lost > 4.0: b.angry = false
		if b.angry: continue
		b.wait -= dt
		if b.wait < 0.0:
			var to: Vector2 = b.goal - b.at
			if to.length() > 0.5: b.at += to.normalized() * 1.5 * dt
			else:
				b.wait = rng.randf_range(4, 11); var g: Vector2 = b.home + Vector2.from_angle(rng.randf() * TAU) * rng.randf_range(4, 13); if flow.is_open(g.x, g.y): b.goal = g

func put(p: Vector3, group := -1, k := 0) -> void:
	health.append(HEALTH); rest.append(rng.randf() * 0.6); flash.append(0.0); band.append(group); place.append(k)
	at.append(p); vel.append(Vector2.ZERO); face.append(rng.randf() * TAU); doing.append(RUN); fling.append(Vector3.ZERO); count += 1; go.append(Vector2.ZERO); was.append(IDLE); blend.append(1.0); cycle.append(rng.randf()); _hold.append(0.0)

func clear() -> void:
	count = 0; beaten = 0
	bands.clear(); health = PackedFloat32Array(); rest = PackedFloat32Array(); flash = PackedFloat32Array(); band = PackedInt32Array(); place = PackedInt32Array()
	at = PackedVector3Array(); vel = PackedVector2Array(); face = PackedFloat32Array(); doing = PackedByteArray(); go = PackedVector2Array(); was = PackedByteArray(); blend = PackedFloat32Array(); cycle = PackedFloat32Array(); _hold = PackedFloat32Array(); fling = PackedVector3Array(); multimesh.visible_instance_count = 0

func _slot(x: float, z: float) -> int: return clampi(int((x + GN * G / 2) / G), 1, GN - 2) * GN + clampi(int((z + GN * G / 2) / G), 1, GN - 2)

func step(you: Vector3, dt: float) -> void:
	flow.follow(you); blows = 0; _bands(you, dt)
	if count == 0: multimesh.visible_instance_count = 0; return
	_tick += 1
	_head.fill(-1)
	for i in count: if doing[i] != FLUNG: var s := _slot(at[i].x, at[i].z); _next[i] = _head[s]; _head[s] = i
	# Thinking is spread over several frames. Moving happens every frame.
	var share := 3 if count < 800 else 6 if count < 1800 else 10; var i := 0
	while i < count:
		var p := at[i]
		if doing[i] == FLUNG:
			var f := fling[i]; f.y -= 22.0 * dt; p += f * dt; fling[i] = f; face[i] += dt * 7.0
			if f.y < 0 and p.y < land.rough(p.x, p.z) - 1.5: _remove(i); beaten += 1; continue
		else:
			if (i + _tick) % share == 0: _think(i, you)
			if doing[i] == STRIKE and hunting:
				rest[i] -= dt
				if rest[i] < 0.0: rest[i] = HIT_EVERY; if absf(p.y - you.y) < 2.5 and blows < CROWDED: blows += 1; cries.append(["strike", p])
			var v := go[i].lerp(vel[i], 1.0 - exp(-(8.0 if doing[i] == RUN or doing[i] == WALK else 60.0) * dt)); go[i] = v; p.x += v.x * dt; p.z += v.y * dt; p.y = lerpf(p.y, maxf(land.rough(p.x, p.z), Land.WATER - 1.0), minf(1.0, 14.0 * dt))
			# They look where they run, and at you once they stand.
			var look := atan2(v.x, v.y) if (doing[i] == RUN or doing[i] == WALK) and v.length_squared() > 0.4 else face[i] if not _hunts(i) else atan2(you.x - p.x, you.z - p.z); face[i] = lerp_angle(face[i], look, minf(1.0, 9.0 * dt))
		at[i] = p
		var c := cos(face[i]); var s := sin(face[i]); var k := i * 16; var vary := fmod(i * 0.618, 1.0); var big := 1.0 + vary * 0.22
		_data[k] = c * big; _data[k + 1] = 0; _data[k + 2] = s * big; _data[k + 3] = p.x
		_data[k + 4] = 0; _data[k + 5] = big; _data[k + 6] = 0; _data[k + 7] = p.y
		_data[k + 8] = -s * big; _data[k + 9] = 0; _data[k + 10] = c * big; _data[k + 11] = p.z
		var m := doing[i]; var pace := v_len(i); blend[i] = minf(1.0, blend[i] + dt * 5.5); _hold[i] -= dt
		cycle[i] = fmod(cycle[i] + dt * PER_SECOND[m] * (clampf(pace / SPEED, 0.45, 1.25) if m == RUN else clampf(pace / 1.8, 0.5, 1.5) if m == WALK else 0.93 + vary * 0.14), 64.0)
		_data[k + 12] = m + 8 * was[i] + minf(blend[i], 0.99) ; _data[k + 13] = vary; _data[k + 14] = flash[i]; flash[i] = maxf(0.0, flash[i] - dt * 6.0); _data[k + 15] = cycle[i]
		i += 1
	multimesh.buffer = _data; multimesh.visible_instance_count = count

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
	if far < REACH: _now(i, STRIKE); vel[i] = push * 6.0 - to / maxf(far, 0.1) * maxf(0.0, 1.5 - far) * 3.0; return
	if blocked and far < 30.0: _now(i, STRIKE if far < REACH + 0.9 else IDLE); vel[i] = push * 8.0; return
	var dir := to / far if far < 9.0 else flow.at(p.x, p.y)
	if dir == Vector2.ZERO: dir = to / maxf(far, 0.1) if flow.is_open(p.x, p.y) else Vector2.ZERO
	_now(i, RUN)
	var want := (dir * maxf(0.0, 1.0 - push.length() * 0.9) + push * 1.7).limit_length(1.0) * SPEED * (0.9 + fmod(i * 0.37, 0.22)) * land.pace(p.x, p.y)
	var now := vel[i].lerp(want, 0.45)
	# Never step onto closed ground.
	if flow.is_open(p.x, p.y) and not flow.is_open(p.x + now.x * 0.25, p.y + now.y * 0.25): now = flow.at(p.x, p.y) * SPEED * 0.7
	if now.length() < 1.0: _now(i, IDLE)   # No way through: stand and wait.
	vel[i] = now

func _hunts(i: int) -> bool: return hunting and (band[i] < 0 or bands[band[i]].angry)

func _stroll(i: int, p: Vector2, push: Vector2) -> void:
	if band[i] < 0: _now(i, IDLE); vel[i] = push * 2.0; return
	var goal: Vector2 = bands[band[i]].at + spot(place[i]); var to := goal - p; var d := to.length()
	# The whole band walks at one pace. Catching up or falling behind changes it a little, never on and off.
	var moving: bool = bands[band[i]].wait < 0.0 and (bands[band[i]].goal - bands[band[i]].at).length() > 0.5
	if d < (0.5 if moving else 1.6 if doing[i] == IDLE else 0.7) or (d < 4.0 and not flow.is_open(goal.x, goal.y)): _now(i, IDLE); vel[i] = push * 2.0; return
	# Going home: take the open neighbor that lies closest to it.
	var dir := to / d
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
	health[i] -= damage; flash[i] = 1.0; wake(i)
	if health[i] <= 0.0 and doing[i] != FLUNG: _now(i, FLUNG); cries.append(["die", at[i]]); fling[i] = push * rng.randf_range(4, 8) + Vector3.UP * rng.randf_range(5, 8)

func blast(center: Vector3, radius: float) -> void:
	for i in count:
		var away := Vector3(at[i].x - center.x, 0, at[i].z - center.z); var d := away.length()
		if d < radius + 14.0: wake(i)   # Those who see it happen come for you.
		if d < radius and doing[i] != FLUNG:
			var k := 1.0 - d / radius; _now(i, FLUNG); cries.append(["die", at[i]])
			fling[i] = away.normalized() * (8.0 + 20.0 * k) * rng.randf_range(0.7, 1.3) + Vector3.UP * (7.0 + 13.0 * k) * rng.randf_range(0.7, 1.3)

func _remove(i: int) -> void:
	count -= 1
	health[i] = health[count]; rest[i] = rest[count]; flash[i] = flash[count]; band[i] = band[count]; place[i] = place[count]
	at[i] = at[count]; vel[i] = vel[count]; face[i] = face[count]; doing[i] = doing[count]; fling[i] = fling[count]
	go[i] = go[count]; was[i] = was[count]; blend[i] = blend[count]; cycle[i] = cycle[count]; _hold[i] = _hold[count]
	go.resize(count); was.resize(count); blend.resize(count); cycle.resize(count); _hold.resize(count)
	health.resize(count); rest.resize(count); flash.resize(count); band.resize(count); place.resize(count)
	at.resize(count); vel.resize(count); face.resize(count); doing.resize(count); fling.resize(count)
