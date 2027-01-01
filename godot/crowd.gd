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
enum { RUN, IDLE, STRIKE, FLUNG }
var land: Land
var flow: Flow
var count := 0
var beaten := 0
var at := PackedVector3Array()
var vel := PackedVector2Array()
var face := PackedFloat32Array()
var doing := PackedByteArray()
var fling := PackedVector3Array()
var rng := RandomNumberGenerator.new()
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

func put(p: Vector3) -> void:
	at.append(p); vel.append(Vector2.ZERO); face.append(rng.randf() * TAU); doing.append(RUN); fling.append(Vector3.ZERO); count += 1

func clear() -> void:
	count = 0; beaten = 0
	at = PackedVector3Array(); vel = PackedVector2Array(); face = PackedFloat32Array(); doing = PackedByteArray(); fling = PackedVector3Array(); multimesh.visible_instance_count = 0

func _slot(x: float, z: float) -> int: return clampi(int((x + GN * G / 2) / G), 1, GN - 2) * GN + clampi(int((z + GN * G / 2) / G), 1, GN - 2)

func step(you: Vector3, dt: float) -> void:
	flow.follow(you)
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
			var v := vel[i]; p.x += v.x * dt; p.z += v.y * dt; p.y = lerpf(p.y, maxf(land.rough(p.x, p.z), Land.WATER - 1.0), minf(1.0, 14.0 * dt))
			# They look where they run, and at you once they stand.
			var look := atan2(v.x, v.y) if doing[i] == RUN and v.length_squared() > 1.0 else atan2(you.x - p.x, you.z - p.z); face[i] = lerp_angle(face[i], look, minf(1.0, 9.0 * dt))
		at[i] = p
		var c := cos(face[i]); var s := sin(face[i]); var k := i * 16; var vary := fmod(i * 0.618, 1.0); var big := 1.0 + vary * 0.22
		_data[k] = c * big; _data[k + 1] = 0; _data[k + 2] = s * big; _data[k + 3] = p.x
		_data[k + 4] = 0; _data[k + 5] = big; _data[k + 6] = 0; _data[k + 7] = p.y
		_data[k + 8] = -s * big; _data[k + 9] = 0; _data[k + 10] = c * big; _data[k + 11] = p.z
		_data[k + 12] = doing[i]; _data[k + 13] = vary; _data[k + 14] = 0; _data[k + 15] = 0
		i += 1
	multimesh.buffer = _data; multimesh.visible_instance_count = count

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
					if doing[j] != RUN and -gap.dot(to) > 0.55 * d * far: blocked = true
			j = _next[j]
	if far < REACH: doing[i] = STRIKE; vel[i] = push * 4.0 - to / maxf(far, 0.1) * maxf(0.0, 1.5 - far) * 3.0; return
	if blocked and far < 30.0: doing[i] = STRIKE if far < REACH + 0.9 else IDLE; vel[i] = push * 4.5; return
	var dir := to / far if far < 9.0 else flow.at(p.x, p.y)
	if dir == Vector2.ZERO: dir = to / maxf(far, 0.1) if flow.is_open(p.x, p.y) else Vector2.ZERO
	doing[i] = RUN
	var want := (dir * maxf(0.0, 1.0 - push.length() * 0.9) + push * 1.7).limit_length(1.0) * SPEED * (0.9 + fmod(i * 0.37, 0.22)) * land.pace(p.x, p.y)
	var now := vel[i].lerp(want, 0.45)
	# Never step onto closed ground.
	if flow.is_open(p.x, p.y) and not flow.is_open(p.x + now.x * 0.25, p.y + now.y * 0.25): now = flow.at(p.x, p.y) * SPEED * 0.7
	vel[i] = now

func blast(center: Vector3, radius: float) -> void:
	for i in count:
		var away := Vector3(at[i].x - center.x, 0, at[i].z - center.z); var d := away.length()
		if d < radius and doing[i] != FLUNG:
			var k := 1.0 - d / radius; doing[i] = FLUNG
			fling[i] = away.normalized() * (8.0 + 20.0 * k) * rng.randf_range(0.7, 1.3) + Vector3.UP * (7.0 + 13.0 * k) * rng.randf_range(0.7, 1.3)

func _remove(i: int) -> void:
	count -= 1
	at[i] = at[count]; vel[i] = vel[count]; face[i] = face[count]; doing[i] = doing[count]; fling[i] = fling[count]
	at.resize(count); vel.resize(count); face.resize(count); doing.resize(count); fling.resize(count)
