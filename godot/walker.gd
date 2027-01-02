class_name Walker
extends RefCounted
## Movement rules (D-13, D-14, D-35, D-47, D-61 to D-64). No graphics.

const RUN := 10.5
const BACK := 6.75
const SWIM := 7.0
const TURN := PI
const JUMP := 7.96
const GRAVITY := 19.3
const HOVER := 0.9
const SWIM_DEPTH := 1.35     ## Water this deep lifts you off your feet.
const GLIDE := 5.0           ## Levitating, you sink this fast and no faster.
const LONG_FALL := 13.0      ## Falling this fast, your magic catches you.
const STEEP := 1.25          ## Rise over run you cannot walk up, about 51 degrees.

var land: Land
var pos := Vector3.ZERO
var facing := 0.0            ## 0 looks toward -z.
var vel := Vector2.ZERO      ## Over the ground.
var rise := 0.0
var mounted := false
var swimming := false
var grounded := true
var guard := 1.0             ## Slower while you block.
var quick := 1.0             ## Running speed from what you wear.
var landed := 0.0            ## How hard you touched down in the last step, in yards a second.
var gliding := false         ## Caught by your magic during a long fall.

func _init(l: Land, x := 0.0, z := 0.0) -> void:
	land = l
	pos = Vector3(x, l.surface(x, z), z)

## forward and right run from -1 to 1.
func step(forward: float, right: float, turn: float, jump: bool, mount: bool, dt: float) -> void:
	facing -= turn * TURN * dt; landed = 0.0
	if mount: mounted = not mounted; gliding = false
	var wish := Vector2.ZERO; var size := Vector2(forward, right).length()
	if size > 0.0:
		var speed := (BACK if forward < 0.0 else RUN) * quick * guard
		if swimming: speed = minf(speed, SWIM)
		elif mounted: speed *= 2.0
		if not swimming and pos.y < land.rough(pos.x, pos.z) + 1.7: speed *= land.pace(pos.x, pos.z)
		wish = Vector2(-sin(facing) * forward + cos(facing) * right, -cos(facing) * forward - sin(facing) * right) / size * speed
	# On foot you start at once and stop almost at once. In the air and levitating you drift.
	var grip := 30.0 if wish != Vector2.ZERO else 20.0
	if mounted: grip = 5.2 if wish != Vector2.ZERO else 3.4
	elif swimming: grip = 7.0
	elif not grounded: grip = 5.5 if wish != Vector2.ZERO else 2.2
	vel = vel.lerp(wish, 1.0 - exp(-grip * dt))
	if wish == Vector2.ZERO and vel.length() < 0.15: vel = Vector2.ZERO
	var go := Vector3(vel.x, 0, vel.y) * dt
	# Blocked by a steep slope? Try to slide along it.
	if not _walk(go): if not _walk(Vector3(go.x, 0, 0)): _walk(Vector3(0, 0, go.z))
	for s: Vector3 in land.solids_near(pos.x, pos.z):
		var away := Vector2(pos.x - s.x, pos.z - s.y); var least := s.z + 0.4
		if away.length() < least:
			away = (away.normalized() if away.length() > 0.001 else Vector2.RIGHT) * least
			pos.x = s.x + away.x; pos.z = s.y + away.y
	var lim := Land.HALF - 4.0
	pos.x = clampf(pos.x, -lim, lim); pos.z = clampf(pos.z, -lim, lim)

	var ground := land.surface(pos.x, pos.z)
	if mounted:
		# Levitation skims over water too.
		var floor_ := maxf(ground, Land.WATER); var rest := floor_ + HOVER
		swimming = false
		if grounded and jump: rise = JUMP; grounded = false
		if rise > 0.0 or pos.y > rest + 0.05:
			# One arc: up like any jump, then a soft sink. It is not flying.
			rise = maxf(rise - (16.0 if rise > 0.0 else 11.0) * dt, -GLIDE); pos.y += rise * dt; grounded = pos.y < rest + 0.25 and rise <= 0.0
			if pos.y <= rest and rise < 0.0: landed = maxf(landed, -rise); rise = -rise * 0.28 if rise < -2.0 else 0.0; grounded = true
		else: pos.y = lerpf(pos.y, rest, 1.0 - exp(-5.0 * dt)); rise = 0.0; grounded = true
		pos.y = maxf(pos.y, floor_ + 0.35)   # Uphill you stay tied to the ground.
		return
	var float_at := Land.WATER - SWIM_DEPTH
	if grounded and jump:
		rise = JUMP; grounded = false
	var was := pos.y
	if not grounded or swimming:
		if swimming and not jump:
			rise = 0.0; pos.y = lerpf(pos.y, float_at, 1.0 - exp(-8.0 * dt))
		else:
			pos.y += rise * dt - GRAVITY * dt * dt / 2.0; rise -= GRAVITY * dt
			if rise < -LONG_FALL: gliding = true
			if gliding: rise = lerpf(rise + GRAVITY * dt, -GLIDE, 1.0 - exp(-6.0 * dt))
	else:
		pos.y = ground
		if was - ground > 0.6: # Walked off an edge.
			pos.y = was; grounded = false; rise = 0.0
	swimming = ground < float_at and pos.y <= float_at + 0.25 and rise <= 0.0
	if swimming:
		grounded = true
		pos.y = maxf(pos.y, ground)
	elif pos.y <= ground:
		if not grounded: landed = maxf(landed, -rise)
		pos.y = ground; rise = 0.0; grounded = true
	elif ground < float_at and grounded and pos.y > float_at: grounded = false
	if grounded: gliding = false
	if land.kind == "cave": pos.y = maxf(ground, minf(pos.y, land.ceiling(pos.x, pos.z) - 2.2))

func _walk(go: Vector3) -> bool:
	if Vector2(go.x, go.z).length() < 0.00001: return false
	# The mountainside slows you down, then stops you (D-48).
	var edge := land.edge_at(pos.x, pos.z)
	if edge > Land.SOFT:
		# Only the part that climbs is slowed. Along the slope and back down you keep your speed.
		var out := Vector2(land.edge_at(pos.x + 1.0, pos.z) - land.edge_at(pos.x - 1.0, pos.z), land.edge_at(pos.x, pos.z + 1.0) - land.edge_at(pos.x, pos.z - 1.0)).normalized(); var up := Vector2(go.x, go.z).dot(out)
		if up > 0.0: var less := up * smoothstep(Land.SOFT, Land.LIMIT, edge); go.x -= out.x * less; go.z -= out.y * less
	var length := Vector2(go.x, go.z).length()
	if length < 0.00001: return false
	var next := land.surface(pos.x + go.x, pos.z + go.z); var here := land.surface(pos.x, pos.z)
	# Jumping or levitating does not help you up a wall.
	if pos.y > next + 2.0: here = pos.y
	if (next - here) / length > STEEP and not (swimming and next < -0.4): return false
	pos += go
	return true
