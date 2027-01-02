class_name Sounds
extends Node
## Every sound, all made from numbers by tools/make_sounds.py. Calm music always runs; drums fade in over it when a fight starts.

const MANY := {"step": 5, "splash": 3, "cast": 4, "hit": 4, "yell": 4, "die": 4, "strike": 4, "bird": 6, "rustle": 3, "swing": 3}
static var music := 0.7
static var effects := 0.8
var _clips := {}
var _loops := {}              ## Name: [player, loudness now, loudness wanted].
var _free: Array[AudioStreamPlayer] = []
var _far: Array[AudioStreamPlayer3D] = []
var _last := {}               ## When each sound last played, so a hundred hits do not stack up.
var _walked := 0.0
var _was := Vector3.ZERO
var _wet := false
var _air := false
var _lift := false
var _bird := 3.0
var _fight := 0.0
var rng := RandomNumberGenerator.new()

func _ready() -> void:
	for n: String in MANY: for i in MANY[n]: _clips[n + str(i)] = load("res://sound/%s%d.ogg" % [n, i])
	for n: String in ["jump", "land", "boom", "hurt", "fall", "rise", "take", "coin", "click", "win", "fire", "burst", "frost", "blink", "munch", "pluck", "crack", "timber", "crash", "void", "zap", "shoot"]: _clips[n] = load("res://sound/%s.ogg" % n)
	for n: String in ["wind", "water", "levitate", "charge", "march", "calm", "war"]:
		var p := AudioStreamPlayer.new(); var s: AudioStreamOggVorbis = load("res://sound/%s_loop.ogg" % n); s.loop = true; p.stream = s; p.volume_db = -80.0; add_child(p); _loops[n] = [p, 0.0, 0.0]
	for i in 14: var p := AudioStreamPlayer.new(); add_child(p); _free.append(p)
	for i in 18: var p := AudioStreamPlayer3D.new(); p.unit_size = 9.0; p.max_distance = 130.0; p.attenuation_filter_cutoff_hz = 9000.0; add_child(p); _far.append(p)
	# The two pieces of music start on the same beat and stay together.
	for n: String in _loops: _loops[n][0].play()

func _pick(n: String) -> AudioStream: return _clips[n + str(rng.randi() % MANY[n]) if MANY.has(n) else n]
func _ok(n: String, gap: float) -> bool:
	var now := Time.get_ticks_msec() * 0.001
	if now - _last.get(n, -9.0) < gap: return false
	_last[n] = now; return true

func play(n: String, loud := 1.0, gap := 0.03) -> void:
	if effects <= 0.0 or not _ok(n, gap): return
	for p in _free: if not p.playing: p.stream = _pick(n); p.volume_db = linear_to_db(loud * effects); p.pitch_scale = rng.randf_range(0.94, 1.07); p.play(); return

func at(n: String, where: Vector3, loud := 1.0, gap := 0.05) -> void:
	if effects <= 0.0 or not _ok(n, gap): return
	for p in _far: if not p.playing: p.stream = _pick(n); p.position = where; p.volume_db = linear_to_db(loud * effects); p.pitch_scale = rng.randf_range(0.88, 1.12); p.play(); return

func _want(n: String, loud: float) -> void: _loops[n][2] = loud

## Call once a frame. fight: how many raiders are after you nearby.
func step(w: Walker, fight: int, charging: float, down: bool, dt: float) -> void:
	var moved := Vector2(w.pos.x - _was.x, w.pos.z - _was.z).length(); _was = w.pos
	if moved < 4.0 and not down:
		if w.swimming or w.grounded and not w.mounted: _walked += moved
		if _walked > (3.4 if w.swimming else 4.1):
			_walked = 0.0
			if w.swimming or w.pos.y < Land.WATER + 0.25: play("splash", 0.5)
			elif w.land.pace(w.pos.x, w.pos.z) < 0.99: play("rustle", 0.35)
			else: play("step", 0.17)
	var air := not w.grounded and not w.mounted and not w.swimming and not w.gliding
	if air and not _air and w.rise > 2.0: play("jump", 0.5)
	var wet := w.swimming or w.pos.y < Land.WATER + 0.2
	if _air and not air and w.grounded: play("splash" if wet else "land", 1.0 if wet else 0.6)
	if wet != _wet and not w.mounted and not _air: play("splash", 0.8, 0.25)
	_wet = wet
	_air = air
	if w.mounted != _lift: _lift = w.mounted; if _lift: play("rise", 0.35)
	var lake := 1.0
	for k in 8: for d: float in [7.0, 18.0]: var q := Vector2(w.pos.x, w.pos.z) + Vector2.from_angle(k * TAU / 8) * d; if w.land.rough(q.x, q.y) < Land.WATER: lake = minf(lake, d / 26.0)
	if w.pos.y < Land.WATER + 0.3: lake = 0.0
	_want("water", effects * 0.5 * (1.0 - lake)); _want("wind", effects * (0.26 + clampf(w.pos.y / 60.0, 0, 1) * 0.4))
	_want("levitate", effects * 0.30 if w.mounted or w.gliding else 0.0); _want("charge", effects * (0.25 + 0.5 * charging) if charging > 0.0 else 0.0); _want("march", effects * clampf(fight / 40.0, 0.0, 1.0) * 0.5)
	_fight = move_toward(_fight, 1.0 if fight > 0 and not down else 0.0, dt / (1.2 if fight > 0 else 7.0)); _want("war", music * _fight * 0.75); _want("calm", music * lerpf(0.42, 0.30, _fight) * (0.4 if down else 1.0))
	_bird -= dt
	if _bird < 0.0: _bird = rng.randf_range(2.0, 9.0) * (1.0 + _fight * 2.0); at("bird", w.pos + Vector3(rng.randf_range(-35, 35), rng.randf_range(8, 20), rng.randf_range(-35, 35)), 0.55)
	for n: String in _loops:
		var l: Array = _loops[n]; l[1] = lerpf(l[1], l[2], 1.0 - exp(-(9.0 if n == "charge" else 2.5) * dt)); l[0].volume_db = linear_to_db(maxf(0.0001, l[1]))
