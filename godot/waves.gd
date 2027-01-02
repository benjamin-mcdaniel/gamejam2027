class_name Waves
extends MultiMeshInstance3D
## Slashes of light that fly out from the sword and cut through everyone in their way.

const MOST := 24
const SPEED := 27.0
const TIME := 0.62
var crowd: Crowd
var land: Land
var list: Array[Dictionary] = []
var landed := PackedVector3Array()

func setup(l: Land, c: Crowd) -> void:
	land = l; crowd = c; var st := SurfaceTool.new(); st.begin(Mesh.PRIMITIVE_TRIANGLES); var n := 14
	for i in n: # A crescent, two yards to each side, lying flat with its belly forward.
		for v: Array in [[i, 0], [i + 1, 0], [i + 1, 1], [i, 0], [i + 1, 1], [i, 1]]:
			var u: float = float(v[0]) / n; var a := lerpf(-1.15, 1.15, u); var r := 1.9 if v[1] == 1 else 1.9 - 0.95 * sin(u * PI); st.set_uv(Vector2(u, v[1])); st.add_vertex(Vector3(sin(a) * r, 0, -cos(a) * r + 1.0))
	var mm := MultiMesh.new(); mm.transform_format = MultiMesh.TRANSFORM_3D; mm.use_custom_data = true; mm.mesh = st.commit(); mm.instance_count = MOST; mm.visible_instance_count = 0; multimesh = mm
	var m := ShaderMaterial.new(); m.shader = load("res://wave.gdshader"); material_override = m; cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; custom_aabb = AABB(Vector3(-400, -50, -400), Vector3(800, 300, 800))

## roll tilts the slash; turn sends it off to a side.
func cast(from: Vector3, facing: float, turn: float, roll: float, damage: float, c: Color, wait := 0.0) -> void:
	if list.size() < MOST: list.append({"at": from, "turn": facing + turn, "roll": roll, "t": -wait, "damage": damage, "color": c, "hit": {}})

func step(dt: float) -> void:
	for k in range(list.size() - 1, -1, -1):
		var w := list[k]; w.t += dt
		if w.t < 0.0: continue
		if w.t > TIME: list.remove_at(k); continue
		var ahead := Vector3(-sin(w.turn), 0, -cos(w.turn)); w.at += ahead * SPEED * dt; w.at.y = lerpf(w.at.y, maxf(land.rough(w.at.x, w.at.z), Land.WATER) + 1.1, minf(1.0, dt * 12.0)); var wide: float = 1.0 + w.t * 1.3
		for i in crowd.count:
			if crowd.doing[i] == Crowd.FLUNG: continue
			var to := crowd.at[i] - (w.at as Vector3); var fwd := to.x * ahead.x + to.z * ahead.z
			if absf(fwd) < 1.1 and absf(to.x * ahead.z - to.z * ahead.x) < 1.9 * wide and absf(to.y + 1.0) < 2.2 and crowd.flash[i] < 0.75: crowd.hurt(i, w.damage, ahead); landed.append(crowd.at[i])
	multimesh.visible_instance_count = list.size()
	for k in list.size():
		var w := list[k]; var wide: float = 1.0 + maxf(0.0, w.t) * 1.3; multimesh.set_instance_transform(k, Transform3D(Basis(Vector3.UP, w.turn) * Basis(Vector3.BACK, w.roll) * Basis.from_scale(Vector3(wide, 1, 1.0 + w.t * 0.4)), w.at)); var c: Color = w.color; multimesh.set_instance_custom_data(k, Color(c.r, c.g, c.b, 0.0 if w.t < 0.0 else 1.0 - w.t / TIME))
