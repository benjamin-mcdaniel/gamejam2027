class_name Walker
extends RefCounted
## Movement rules (D-13, D-14, D-15, D-35). No graphics.

const RUN := 7.0
const BACK := 4.5
const SWIM := 4.7
const TURN := PI
const JUMP := 7.96
const GRAVITY := 19.3
const HOVER := 0.9
const SWIM_DEPTH := 1.35     ## Water this deep lifts you off your feet.
const STEEP := 1.25          ## Rise over run you cannot walk up, about 51 degrees.

var land: Land
var pos := Vector3.ZERO
var facing := 0.0            ## 0 looks toward -z.
var rise := 0.0
var mounted := false
var swimming := false
var grounded := true

func _init(l: Land, x := 0.0, z := 0.0) -> void:
	land = l
	pos = Vector3(x, l.height(x, z), z)

## forward and right run from -1 to 1. There is no momentum: no key, no movement, even in the air.
func step(forward: float, right: float, turn: float, jump: bool, mount: bool, dt: float) -> void:
	facing -= turn * TURN * dt
	if mount: mounted = not mounted and grounded
	var size := Vector2(forward, right).length()
	if size > 0.0:
		var speed := BACK if forward < 0.0 else RUN
		if swimming: speed = minf(speed, SWIM)
		elif mounted: speed *= 2.0
		var go := Vector3(-sin(facing) * forward + cos(facing) * right, 0, -cos(facing) * forward - sin(facing) * right) / size * speed * dt
		# Blocked by a steep slope? Try to slide along it.
		if not _walk(go): if not _walk(Vector3(go.x, 0, 0)): _walk(Vector3(0, 0, go.z))
	for s: Vector3 in land.solids_near(pos.x, pos.z):
		var away := Vector2(pos.x - s.x, pos.z - s.y)
		var least := s.z + 0.4
		if away.length() < least:
			away = (away.normalized() if away.length() > 0.001 else Vector2.RIGHT) * least
			pos.x = s.x + away.x; pos.z = s.y + away.y
	var lim := Land.HALF - 4.0
	pos.x = clampf(pos.x, -lim, lim); pos.z = clampf(pos.z, -lim, lim)

	var ground := land.height(pos.x, pos.z)
	if mounted:
		# Levitation skims over water too.
		pos.y = lerpf(pos.y, maxf(ground, Land.WATER) + HOVER, 1.0 - exp(-10.0 * dt))
		rise = 0.0; grounded = true; swimming = false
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
	else:
		pos.y = ground
		if was - ground > 0.6: # Walked off an edge.
			pos.y = was; grounded = false; rise = 0.0
	swimming = ground < float_at and pos.y <= float_at + 0.25 and rise <= 0.0
	if swimming:
		grounded = true
		pos.y = maxf(pos.y, ground)
	elif pos.y <= ground:
		pos.y = ground; rise = 0.0; grounded = true
	elif ground < float_at and grounded and pos.y > float_at: grounded = false

func _walk(go: Vector3) -> bool:
	var length := Vector2(go.x, go.z).length()
	if length < 0.00001: return false
	var up := land.height(pos.x + go.x, pos.z + go.z) - maxf(pos.y, land.height(pos.x, pos.z))
	if up / length > STEEP and not mounted and not swimming: return false
	pos += go
	return true
