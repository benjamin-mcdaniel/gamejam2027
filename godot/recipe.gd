class_name Recipe
extends RefCounted
## What each land is made of (D-116). Every map runs through the same steps; only these numbers differ.
## To add a land, add an entry here and bake its enemies with tools/bake_raider.py.

const LANDS := {
	"forest": {"name": "Forest", "hint": "Orcs. Deep woods and snow on the heights", "wild": true, "relief": 1.0, "groves": 27, "loose": 46, "brambles": 14, "bushes": 1.0, "lush": 0.0,
		"ground": [Color(0.27, 0.35, 0.17), Color(0.43, 0.41, 0.22), Color(0.40, 0.31, 0.20)], "grass": [Color(0.37, 0.41, 0.21), Color(0.55, 0.50, 0.27), Color(0.25, 0.37, 0.18), Color(0.43, 0.50, 0.21), Color(0.50, 0.39, 0.23)],
		"sky": [Color(0.26, 0.45, 0.66), Color(0.93, 0.74, 0.55)], "fog": Color(0.62, 0.60, 0.62), "haze": 0.0030, "sun": Color(1.0, 0.79, 0.54), "bright": 1.12, "shade": Color(0.56, 0.62, 0.76), "wisps": 0, "tints": {}},
	"plains": {"name": "Plains", "hint": "Jackals with poisoned arrows. Open grass, nowhere to hide", "wild": true, "relief": 0.42, "groves": 5, "loose": 22, "brambles": 6, "bushes": 0.5, "lush": 0.20,
		"ground": [Color(0.44, 0.41, 0.19), Color(0.57, 0.49, 0.25), Color(0.47, 0.34, 0.20)], "grass": [Color(0.55, 0.50, 0.24), Color(0.66, 0.58, 0.30), Color(0.46, 0.46, 0.21), Color(0.62, 0.52, 0.24), Color(0.56, 0.41, 0.22)],
		"sky": [Color(0.22, 0.50, 0.78), Color(0.95, 0.84, 0.66)], "fog": Color(0.74, 0.70, 0.62), "haze": 0.0022, "sun": Color(1.0, 0.88, 0.66), "bright": 1.08, "shade": Color(0.60, 0.66, 0.76), "wisps": 0, "tints": {}},
	"cursed": {"name": "Cursed forest", "hint": "Hollow ones. They creep up unseen", "wild": true, "relief": 0.8, "groves": 30, "loose": 50, "brambles": 26, "bushes": 0.6, "lush": -0.06,
		"ground": [Color(0.17, 0.21, 0.19), Color(0.26, 0.23, 0.27), Color(0.22, 0.17, 0.18)], "grass": [Color(0.27, 0.31, 0.29), Color(0.38, 0.33, 0.42), Color(0.20, 0.27, 0.27), Color(0.33, 0.36, 0.33), Color(0.36, 0.26, 0.34)],
		"sky": [Color(0.10, 0.11, 0.22), Color(0.40, 0.31, 0.50)], "fog": Color(0.29, 0.26, 0.40), "haze": 0.0080, "sun": Color(0.64, 0.72, 1.0), "bright": 1.05, "shade": Color(0.45, 0.43, 0.66), "wisps": 130,
		"tints": {"pine": [Color(0.12, 0.19, 0.22), Color(0.15, 0.21, 0.20), Color(0.16, 0.17, 0.25), Color(0.10, 0.16, 0.17)], "oak": [Color(0.27, 0.18, 0.34), Color(0.22, 0.17, 0.30), Color(0.34, 0.20, 0.34), Color(0.20, 0.20, 0.28)], "maple": [Color(0.42, 0.11, 0.24), Color(0.34, 0.09, 0.22), Color(0.48, 0.14, 0.20), Color(0.30, 0.12, 0.30)], "birch": [Color(0.46, 0.43, 0.52), Color(0.40, 0.42, 0.50), Color(0.52, 0.46, 0.50), Color(0.38, 0.36, 0.46)], "bush": [Color(0.20, 0.19, 0.28), Color(0.24, 0.22, 0.25), Color(0.17, 0.21, 0.24), Color(0.30, 0.16, 0.24)]}},
	"cave": {"name": "Cave", "hint": "Hollow ones in the dark. Crystals light the way", "wild": false, "relief": 1.0, "groves": 0, "loose": 0, "brambles": 0, "bushes": 0.0, "lush": -9.0,
		"ground": [Color(0.24, 0.23, 0.26), Color(0.31, 0.28, 0.28), Color(0.28, 0.22, 0.20)], "grass": [Color(0.3, 0.3, 0.3)], "sky": [Color(0.01, 0.01, 0.02), Color(0.01, 0.01, 0.02)], "fog": Color(0.03, 0.035, 0.06), "haze": 0.016, "sun": Color(0.5, 0.6, 1.0), "bright": 0.0, "shade": Color(0.58, 0.60, 0.78), "wisps": 40, "tints": {}},
	"hideout": {"name": "Hideout", "hint": "", "wild": false, "relief": 1.0, "groves": 0, "loose": 0, "brambles": 0, "bushes": 0.3, "lush": 0.05,
		"ground": [Color(0.27, 0.35, 0.17), Color(0.43, 0.41, 0.22), Color(0.40, 0.31, 0.20)], "grass": [Color(0.37, 0.41, 0.21), Color(0.55, 0.50, 0.27), Color(0.25, 0.37, 0.18), Color(0.43, 0.50, 0.21), Color(0.50, 0.39, 0.23)],
		"sky": [Color(0.30, 0.40, 0.66), Color(0.98, 0.70, 0.52)], "fog": Color(0.68, 0.60, 0.62), "haze": 0.0030, "sun": Color(1.0, 0.72, 0.48), "bright": 1.10, "shade": Color(0.56, 0.60, 0.78), "wisps": 0, "tints": {}}}
const PICK := ["forest", "plains", "cursed", "cave"]

## By danger: their health, what their blows cost you, and percent more luck for you.
const DANGER := [[1.0, 1.0, 0], [1.5, 1.3, 40], [2.3, 1.7, 110]]

static func of(kind: String) -> Dictionary: return LANDS[kind]
