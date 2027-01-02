extends SceneTree
## Turns the baked enemies into game files. Run after tools/bake_raider.py: godot --headless --path godot -s pack_raider.gd
func _init() -> void:
	for f in DirAccess.get_files_at("res://raider"):
		if not f.ends_with(".json"): continue
		var kind := f.get_basename(); var d: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://raider/" + f)); var n := int(d.vertices); var rows := int(d.frames); var raw := FileAccess.get_file_as_bytes("res://raider/%s.bin" % kind)
		ResourceSaver.save(ImageTexture.create_from_image(Image.create_from_data(n, rows, false, Image.FORMAT_RGBAH, raw)), "res://raider/%s_moves.res" % kind, ResourceSaver.FLAG_COMPRESS)
		var v := PackedVector3Array(); var u := PackedVector2Array(); var u2 := PackedVector2Array(); var r := RandomNumberGenerator.new(); r.seed = 1
		for i in n: v.append(Vector3(raw.decode_half(i * 8), raw.decode_half(i * 8 + 2), raw.decode_half(i * 8 + 4)))
		for c: Array in d.colors: var k := r.randf_range(0.9, 1.1); for q in 3: u.append(Vector2(float(c[0]) * k, float(c[1]) * k)); u2.append(Vector2(float(c[2]) * k, 1.0 if float(c[0]) > 0.95 else 0.0))
		var a := []; a.resize(Mesh.ARRAY_MAX); a[Mesh.ARRAY_VERTEX] = v; a[Mesh.ARRAY_TEX_UV] = u; a[Mesh.ARRAY_TEX_UV2] = u2; var m := ArrayMesh.new(); m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a); ResourceSaver.save(m, "res://raider/%s.res" % kind, ResourceSaver.FLAG_COMPRESS); print(kind, " ", n / 3)
	quit()
