class_name SkyLife
extends Node3D
## Blocky, fluffy clouds far up, and a few birds.

var clouds := Node3D.new()

func _ready() -> void:
	var rng := RandomNumberGenerator.new(); rng.seed = 3; var box := BoxMesh.new(); box.size = Vector3(1, 1, 1); var spots := []
	for i in 64:
		var at := Vector3(rng.randf_range(-620, 620), rng.randf_range(165, 205), rng.randf_range(-620, 620)); var wide := rng.randf_range(14, 34)
		for k in rng.randi_range(9, 18):
			var s := Vector3(snappedf(rng.randf_range(0.3, 0.75) * wide, 2), rng.randf_range(6, 14), snappedf(rng.randf_range(0.3, 0.65) * wide, 2))
			spots.append(Transform3D(Basis.from_scale(s), at + Vector3(snappedf(rng.randf_range(-1, 1) * wide, 4), snappedf(rng.randf_range(0, 9), 3), snappedf(rng.randf_range(-0.8, 0.8) * wide, 4))))
	var mm := MultiMesh.new(); mm.transform_format = MultiMesh.TRANSFORM_3D; mm.mesh = box; mm.instance_count = spots.size()
	for i in spots.size(): mm.set_instance_transform(i, spots[i])
	var n := MultiMeshInstance3D.new(); n.multimesh = mm; n.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; var m := ShaderMaterial.new(); m.shader = load("res://cloud.gdshader"); n.material_override = m; clouds.add_child(n); add_child(clouds)
	var st := SurfaceTool.new(); st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for s: float in [-1.0, 1.0]:
		for v: Vector3 in [Vector3(0, 0, 0.16), Vector3(0, 0, -0.2), Vector3(s * 0.42, 0, 0.02), Vector3(0, 0, -0.2), Vector3(s * 0.42, 0, -0.16), Vector3(s * 0.42, 0, 0.02), Vector3(s * 0.42, 0, 0.02), Vector3(s * 0.42, 0, -0.16), Vector3(s * 0.95, 0, -0.2)]: st.set_normal(Vector3.UP); st.add_vertex(v)
	for v: Vector3 in [Vector3(0, -0.03, 0.42), Vector3(0.07, 0, -0.3), Vector3(-0.07, 0, -0.3)]: st.set_normal(Vector3.UP); st.add_vertex(v)
	var bm := MultiMesh.new(); bm.transform_format = MultiMesh.TRANSFORM_3D; bm.use_custom_data = true; bm.mesh = st.commit(); bm.instance_count = 27
	for i in 27:
		var flock := i / 9; var mate := i % 9; bm.set_instance_transform(i, Transform3D.IDENTITY)
		bm.set_instance_custom_data(i, Color(flock / 3.0 + mate * 0.012 + rng.randf() * 0.006, 0.35 + flock * 0.25 + (mate % 3) * 0.035, rng.randf(), 0.4 + flock * 0.2 + rng.randf() * 0.05))
	var birds := MultiMeshInstance3D.new(); birds.multimesh = bm; birds.custom_aabb = AABB(Vector3(-300, 0, -300), Vector3(600, 200, 600)); birds.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; var b := ShaderMaterial.new(); b.shader = load("res://bird.gdshader"); birds.material_override = b; add_child(birds)

func _process(dt: float) -> void:
	clouds.position.x = wrapf(clouds.position.x + dt * 1.6, -300, 300)
