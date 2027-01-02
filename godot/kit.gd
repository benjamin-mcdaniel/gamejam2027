class_name Kit
extends RefCounted
## Free models by Quaternius (nature) and Kay Lousberg (camp), made small by pack_nature.gd.

static var _mats := {}
## Surface name: picture, leaf, cut, wind, soft, wash.
const LOOKS := {"Bark_NormalTree": ["Bark_NormalTree", 0, 0, 0, 0, Color(0.62, 0.70, 0.70)], "Bark_Birch": ["Bark_BirchTree", 0, 0, 0, 0, Color(1, 0.97, 0.92)], "Bark_Pine": ["Bark_PineTree", 0, 0, 0, 0, Color(1.0, 0.85, 0.75)], "Bark_TwistedTree": ["Bark_TwistedTree", 0, 0, 0, 0, Color(1, 0.90, 0.80)],
	"Leaves_NormalTree": ["Leaves_NormalTree_C", 1, 1, 0.1, 0, Color.WHITE], "Leaves_TwistedTree": ["Leaves_TwistedTree_C", 1, 1, 0.1, 0, Color.WHITE], "Leaves_Pine": ["Leaf_Pine_C", 1, 1, 0.12, 0, Color.WHITE], "Leaves_GiantPine": ["Leaves_GiantPine_C", 1, 1, 0.1, 0, Color.WHITE], "Leaves_Birch": ["Leaves_Birch_C", 1, 1, 0.14, 0, Color.WHITE], "Leaves_TallThick": ["Leaves_TallThick_C", 1, 1, 0.1, 0, Color.WHITE],
	"Leaves": ["Leaves", 0, 1, 0.05, 1, Color(0.80, 0.78, 0.62)], "Flowers": ["Flowers", 0, 1, 0.05, 1, Color(0.95, 0.95, 0.95)], "Grass": ["Grass", 0, 0, 0.14, 1, Color(0.84, 0.64, 0.62)], "Rocks": ["Rocks_Diffuse", 0, 0, 0, 0, Color(0.95, 0.90, 0.82)], "Mushrooms": ["Mushrooms", 0, 0, 0, 0, Color.WHITE]}

static func mesh(name_: String, step := 0) -> ArrayMesh:
	var m: ArrayMesh = load("res://nature/%s_%d.res" % [name_, step])
	for s in m.get_surface_count(): m.surface_set_material(s, _mat(m.surface_get_name(s)))
	return m

static func _mat(name_: String) -> ShaderMaterial:
	if not _mats.has(name_):
		var l: Array = LOOKS.get(name_, ["camp_h" if "hexagon" in name_ else "camp_d", 0, 0, 0, 0, Color(0.60, 0.66, 0.64)]); var m := ShaderMaterial.new(); m.shader = load("res://nature.gdshader"); m.set_shader_parameter("tex", load("res://nature/%s.webp" % l[0]))
		for i in 4: m.set_shader_parameter(["leaf", "cut", "wind", "soft"][i], float(l[i + 1]))
		m.set_shader_parameter("wash", l[5]); _mats[name_] = m
	return _mats[name_]
