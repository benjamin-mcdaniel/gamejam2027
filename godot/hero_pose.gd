class_name HeroPose
extends SkeletonModifier3D
## Adjusts the free motions: arms hold what is in your hands, legs trail while you levitate, the hood stays calm.

var lift := 0.0        ## 0 on the ground, 1 levitating.
var speed := 0.0       ## 0 still, 1 moving.
var cast := 0.0        ## 1 right after a missile, then fades.
var channel := 0.0     ## 1 while the big spell grows: staff or hands held high.
var side := 0.0        ## Sidestep: -1 left, 1 right.
var air := 0.0         ## 1 in a jump or fall.
var wide := 0.0        ## In a jump: 0 pushing off, 1 at the top and falling. Arms swing out, knees come up.
var block := 0.0       ## 1 while you hold the right button.
var braced := 0.0       ## 1 in a fight: knees bent, back forward.
var dip := 0.0         ## How far the body sinks into the knees after a landing, in yards.
var swing := 0.0       ## A sword swing, from 0 to 1. 0 is none.
var look := Vector2.ZERO  ## Where the head turns: sideways and down.
var fallen := false
var stow := 0.0        ## 1 puts long gear on your back, for swimming.
var main := ""
var off := ""
var held := {}         ## "main" and "off" nodes.
var hood: Node3D
var lean := 0.0        ## How far the back tips forward, for the cape.
var _b := {}
var _fix := {}

func _learn() -> void:
	var sk := get_skeleton()
	for i in sk.get_bone_count(): _b[sk.get_bone_name(i).replace("DEF-", "").replace("_", ".")] = i
	for s: String in ["R", "L"]: var x := -0.845 if s == "R" else 0.845; _fix[s] = sk.get_bone_global_rest(_b["hand." + s]).affine_inverse() * Vector3(x, 1.40, -0.07)

func _aim(bone: String, child: String, dir: Vector3, weight: float) -> void:
	var sk := get_skeleton(); var p := sk.get_bone_global_pose(_b[bone]); var now := (sk.get_bone_global_pose(_b[child]).origin - p.origin).normalized()
	p.basis = Basis(Quaternion.IDENTITY.slerp(Quaternion(now, dir.normalized()), weight)) * p.basis; sk.set_bone_global_pose(_b[bone], p)

## Bends an arm so the hand lands on a spot.
func _reach(s: String, goal: Vector3, elbow: Vector3, weight: float) -> void:
	var sk := get_skeleton(); var a := sk.get_bone_global_pose(_b["upper.arm." + s]).origin; var b := sk.get_bone_global_pose(_b["forearm." + s]).origin; var c := sk.get_bone_global_pose(_b["hand." + s]).origin
	goal = c.lerp(goal, weight); var l1 := a.distance_to(b); var l2 := b.distance_to(c); var to := goal - a; var d := clampf(to.length(), 0.05, l1 + l2 - 0.01); to = to.normalized()
	var along := (l1 * l1 - l2 * l2 + d * d) / (2.0 * d); var out := sqrt(maxf(0.0, l1 * l1 - along * along)); var side := (elbow - to * elbow.dot(to)).normalized()
	var mid := a + to * along + side * out
	_aim("upper.arm." + s, "forearm." + s, mid - a, minf(1.0, weight * 1.3)); _aim("forearm." + s, "hand." + s, goal - sk.get_bone_global_pose(_b["forearm." + s]).origin, minf(1.0, weight * 1.3))

## Bends a leg so the foot lands on a spot and stays flat.
func _step(s: String, goal: Vector3, weight: float) -> void:
	var sk := get_skeleton(); var a := sk.get_bone_global_pose(_b["thigh." + s]).origin; var b := sk.get_bone_global_pose(_b["shin." + s]).origin; var foot := sk.get_bone_global_pose(_b["foot." + s]); var c := foot.origin
	goal = c.lerp(goal, weight); var l1 := a.distance_to(b); var l2 := b.distance_to(c); var to := goal - a; var d := clampf(to.length(), 0.1, l1 + l2 - 0.004); to = to.normalized()
	var along := (l1 * l1 - l2 * l2 + d * d) / (2.0 * d); var out := sqrt(maxf(0.0, l1 * l1 - along * along)); var knee := Vector3(0.15 if s == "L" else -0.15, 0, 1); var mid := a + to * along + (knee - to * knee.dot(to)).normalized() * out
	_aim("thigh." + s, "shin." + s, mid - a, 1.0); _aim("shin." + s, "foot." + s, goal - sk.get_bone_global_pose(_b["shin." + s]).origin, 1.0)
	var now := sk.get_bone_global_pose(_b["foot." + s]); now.basis = Basis(foot.basis.get_rotation_quaternion().slerp(sk.get_bone_global_rest(_b["foot." + s]).basis.get_rotation_quaternion(), absf(side) * 0.7)); sk.set_bone_global_pose(_b["foot." + s], now)

## Turns the fist so that what it holds points along dir.
func _grip(s: String, dir: Vector3, weight: float) -> void:
	var sk := get_skeleton(); var h := sk.get_bone_global_pose(_b["hand." + s]); var rest := sk.get_bone_global_rest(_b["hand." + s]).basis
	var now := (h.basis * rest.inverse() * Vector3(0, 0, 1)).normalized(); h.basis = Basis(Quaternion.IDENTITY.slerp(Quaternion(now, dir.normalized()), weight)) * h.basis; sk.set_bone_global_pose(_b["hand." + s], h)
	for f: String in ["index", "middle", "ring", "pinky"]:
		for k in 3: # Close the fingers.
			var n := "f.%s.0%d.%s" % [f, k + 1, s]; var p := sk.get_bone_pose_rotation(_b[n]); var r := sk.get_bone_rest(_b[n]).basis.get_rotation_quaternion(); var curl := Quaternion(Vector3.RIGHT, [0.95, 1.25, 0.8][k]); sk.set_bone_pose_rotation(_b[n], p.slerp(r * curl, weight))

func _palm(s: String) -> Vector3: return get_skeleton().get_bone_global_pose(_b["hand." + s]) * _fix[s]

func _stand(y: Vector3, z: Vector3) -> Basis:
	y = y.normalized(); var x := y.cross(z).normalized(); return Basis(x, y, x.cross(y))

func _process_modification_with_delta(_dt: float) -> void:
	if _b.is_empty(): _learn()
	var sk := get_skeleton(); var t := Time.get_ticks_msec() * 0.001
	if fallen: lift = 0.0
	if lift > 0.01:
		for s: String in ["L", "R"]:
			var k := 1.0 if s == "L" else -1.0; var wave := sin(t * 1.7 + (0.0 if s == "L" else 1.3)); var back := 0.16 + dip * 2.2 + speed * 0.20 + (0.14 if s == "R" else 0.0)
			_aim("thigh." + s, "shin." + s, Vector3(k * 0.07, -1, (0.10 if s == "R" else 0.0) - speed * 0.13 + wave * 0.05), lift); _aim("shin." + s, "foot." + s, Vector3(k * 0.02, -1, -back * 1.5 + wave * 0.09), lift); _aim("foot." + s, "toe." + s, Vector3(0, -1, 0.35 - speed * 0.25 + wave * 0.1), lift)
		if off == "" : _reach("L", Vector3(0.50, 0.98 + sin(t * 1.7) * 0.03, 0.05 - speed * 0.20), Vector3(0.5, -0.3, -1), lift * 0.8)
		if main == "": _reach("R", Vector3(-0.50, 0.98 + sin(t * 1.7 + 0.7) * 0.03, 0.05 - speed * 0.20), Vector3(-0.5, -0.3, -1), lift * 0.8)
	if braced > 0.01 and not fallen and lift < 0.5 and speed < 0.9:
		for b: String in ["spine.001", "spine.002"]: var p := sk.get_bone_global_pose(_b[b]); p.basis = Basis(Vector3.RIGHT, 0.17 * braced * (1.0 - speed)) * p.basis; sk.set_bone_global_pose(_b[b], p)
	if (absf(side) > 0.01 or dip > 0.004 or air > 0.01) and not fallen and lift < 0.5:
		for s: String in ["L", "R"]:
			var k := 1.0 if s == "L" else -1.0; var f := sk.get_bone_global_pose(_b["foot." + s]).origin; var hip := sk.get_bone_global_pose(_b["thigh." + s]).origin
			# A sidestep: the swing that went forward now goes sideways, one foot passing in front of the other.
			var aside := Vector3(k * 0.10 - side * (f.z - hip.z + 0.12) * 0.66, f.y, hip.z - 0.02 + k * 0.07)
			var goal := f.lerp(aside, absf(side)) + Vector3.UP * dip
			# At the top of a jump the knees come up, one higher than the other. Feet spread for a deep landing.
			var tuck := air * sin(clampf(wide, 0.0, 1.0) * PI * 0.72); goal = goal.lerp(Vector3(k * 0.13, 0.40 if s == "L" else 0.30, 0.10 if s == "L" else -0.16), tuck); goal.x += k * dip * 0.42
			_step(s, goal, 1.0)
	if air > 0.01 and lift < 0.5 and not fallen:
		for s: String in ["L", "R"]: if (off if s == "L" else main) == "": var k := 1.0 if s == "L" else -1.0; _reach(s, Vector3(k * 0.34, 1.02, 0.16).lerp(Vector3(k * 0.66, 1.46, 0.02), wide), Vector3(k * 0.5, -0.6 + wide * 0.3, -0.8), air * 0.95)
	var hands := 0.0 if fallen else 1.0 - stow; var sway := sk.get_bone_global_pose(_b["spine.003"]).origin - sk.get_bone_global_rest(_b["spine.003"]).origin; var on_back := sk.get_bone_global_pose(_b["spine.003"]) * sk.get_bone_global_rest(_b["spine.003"]).affine_inverse()
	lean = atan2(on_back.basis.y.z, on_back.basis.y.y); var out := air * wide
	for s: String in ["R", "L"]:
		var item := main if s == "R" else off; var k := -1.0 if s == "R" else 1.0; var node: Node3D = held.get("main" if s == "R" else "off")
		if item == "" or node == null: continue
		match item:
			"staff":
				var dir := Vector3(-0.05, 1, 0.10 + speed * 0.28 * (1.0 - channel)).lerp(Vector3(0.05, 0.45, 1), cast).lerp(Vector3(0.95, 0.45, 0.1), block); _reach(s, Vector3(-0.37, 1.10, 0.27).lerp(Vector3(-0.22, 1.28, 0.50), cast).lerp(Vector3(-0.26, 1.72, 0.22), channel).lerp(Vector3(-0.44, 1.22, 0.24), out).lerp(Vector3(-0.10, 1.24, 0.46), block) + sway, Vector3(-0.7, -1, -0.5), hands); _grip(s, dir, hands)
				node.transform = Transform3D(_stand(dir, Vector3.BACK), _palm(s)); if stow > 0.5: node.transform = on_back * Transform3D(_stand(Vector3(0.45, 1, 0), Vector3.BACK), Vector3(0, 1.2, -0.24))
			"sword":
				var dir := Vector3(0.34, 0.72 - speed * 0.25, 0.62).lerp(Vector3(0.95, 0.42, 0.25), block); _reach(s, Vector3(-0.44, 0.98, 0.20).lerp(Vector3(-0.25, 1.30, 0.50), cast).lerp(Vector3(-0.3, 1.75, 0.2), channel).lerp(Vector3(-0.38, 1.12, 0.28), out).lerp(Vector3(-0.16, 1.22, 0.44), block) + sway, Vector3(-0.6, -0.6, -1), hands * lerpf(1.0 - speed * 0.25, 1.0, maxf(out, block))); _grip(s, dir, hands)
				if swing > 0.0:
					var p := smoothstep(0.0, 1.0, swing); var w := sin(minf(1.0, swing * 1.3) * PI * 0.5) * smoothstep(1.0, 0.82, swing); var a := Vector3(-0.52, 1.72, -0.05); var b := Vector3(-0.15, 1.35, 0.95); var c := Vector3(0.34, 0.92, 0.38)
					dir = dir.lerp(Vector3(-0.35, 0.9, -0.45).lerp(Vector3(0.1, 0.25, 1.0), minf(1.0, p * 2.0)).lerp(Vector3(0.95, -0.35, 0.25), maxf(0.0, p * 2.0 - 1.0)), w); _reach(s, a.lerp(b, p).lerp(b.lerp(c, p), p) + sway, Vector3(-0.8, -0.4, -0.6), w); _grip(s, dir, 1.0)
				node.transform = Transform3D(_stand(dir, Vector3(0, 0, 1) if speed > 2.0 else Vector3(1, 0, 0)), _palm(s)); if stow > 0.5: node.transform = on_back * Transform3D(_stand(Vector3(0.5, -1, 0), Vector3.BACK), Vector3(-0.16, 1.48, -0.20))
			"shield":
				# The fist closes around a handle behind the middle of the shield, thumb up, knuckles to the front.
				var face_ := Vector3(0.30, 0.04, 1).lerp(Vector3(-0.05, 0.10, 1), block); _reach(s, Vector3(0.22, 1.12, 0.32).lerp(Vector3(0.20, 1.16, 0.34), out).lerp(Vector3(0.06, 1.33, 0.46), block) + sway, Vector3(0.9, -0.8, -0.1), hands); _grip(s, Vector3(-0.25, 1, 0.0), hands)
				node.transform = Transform3D(_stand(Vector3(0, 1, 0), face_), _palm(s) + face_.normalized() * 0.07); if stow > 0.5: node.transform = on_back * Transform3D(_stand(Vector3.UP, Vector3(0, 0, -1)), Vector3(0, 1.22, -0.26))
			_:
				_reach(s, Vector3(k * 0.30, 1.08 + sin(t * 1.6 + k) * 0.015, 0.34).lerp(Vector3(k * 0.16, 1.36, 0.56), cast).lerp(Vector3(k * 0.34, 1.85, 0.18), channel).lerp(Vector3(k * 0.10, 1.30, 0.50), block) + sway, Vector3(k * 0.7, -1, -0.5), hands * (1.0 - speed * 0.25)); node.transform = Transform3D(Basis.IDENTITY, _palm(s) + Vector3(0, 0.20, 0.03)); node.visible = stow < 0.5; Gear.spin(node, t)
	if hood:
		var h := sk.get_bone_global_pose(_b.head); var turn := (h.basis * sk.get_bone_global_rest(_b.head).basis.inverse()).get_rotation_quaternion(); hood.transform = Transform3D(Basis(Vector3.UP, 0.0 if fallen else look.x) * Basis(Vector3.RIGHT, 0.0 if fallen else look.y) * Basis(on_back.basis.get_rotation_quaternion().slerp(turn, 0.55)), h.origin)
