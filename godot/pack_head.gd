extends SceneTree
## Turns the numbers from tools/make_head.py into a mesh: godot --headless --path godot -s pack_head.gd -- head.json
func _init() -> void:
	var d: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(OS.get_cmdline_user_args()[0])); var out := ArrayMesh.new()
	for k: String in d:
		var v := PackedVector3Array(); var n := PackedVector3Array(); var c := PackedColorArray()
		for r: Array in d[k]: v.append(Vector3(r[0], r[1], r[2])); n.append(Vector3(r[3], r[4], r[5]).normalized()); c.append(Color(r[6], r[7], r[8]))
		for i in range(0, v.size(), 3): var a := v[i]; v[i] = v[i + 1]; v[i + 1] = a; var b := n[i]; n[i] = n[i + 1]; n[i + 1] = b; var e := c[i]; c[i] = c[i + 1]; c[i + 1] = e   # Godot winds the other way.
		var a := []; a.resize(Mesh.ARRAY_MAX); a[Mesh.ARRAY_VERTEX] = v; a[Mesh.ARRAY_NORMAL] = n; a[Mesh.ARRAY_COLOR] = c; out.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a); out.surface_set_name(out.get_surface_count() - 1, k)
	ResourceSaver.save(out, "res://mage/head.res", ResourceSaver.FLAG_COMPRESS); print(out.get_aabb()); quit()
