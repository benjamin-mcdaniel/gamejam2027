class_name Loot
extends RefCounted
## What things are and what they do. An item is a short text such as "sword|2|4711": kind, rarity and seed.
## The same text always gives the same item, so it is easy to save and share. Rules only, no graphics.

const KINDS := {
	"staff": {"name": "Staff", "slot": "Both hands", "does": "Left click: magic missiles that bend to raiders. Hold to build up.", "base": {"missiles": 2}},
	"sword": {"name": "Sword", "slot": "Main hand", "does": "Left click: a swing that sends a magic slash ahead. Every third swing sends three.", "base": {}},
	"shield": {"name": "Shield", "slot": "Off hand", "does": "Takes a third of every blow.", "base": {"health": 10}},
	"ember": {"name": "Ember", "slot": "One hand", "does": "Left click: missiles that burst and burn whoever stands beside.", "base": {}},
	"frost": {"name": "Frost", "slot": "One hand", "does": "Left click: missiles that slow raiders down.", "base": {}},
	"ring": {"name": "Ring", "slot": "Finger", "does": "", "base": {}},
	"charm": {"name": "Charm", "slot": "Neck", "does": "", "base": {}},
}
const RARITY := ["Worn", "Fine", "Rare", "Storied", "Legendary"]
const COLOR: Array[Color] = [Color(0.72, 0.68, 0.60), Color(0.45, 0.80, 0.38), Color(0.36, 0.62, 0.96), Color(0.74, 0.47, 0.95), Color(1.0, 0.62, 0.20)]
## Stat: [words, least, most for a fine item, name in front, name behind]. They grow with rarity.
const STATS := {
	"power": ["+%d%% damage", 4, 9, "Kindled", "of Ruin"], "haste": ["+%d%% casting speed", 3, 7, "Quick", "of Swallows"], "missiles": ["+%d missiles when you hold", 1, 1, "Swarming", "of the Hive"],
	"mana": ["+%d mana", 6, 14, "Deep", "of the Still Lake"], "flow": ["+%d%% mana coming back", 6, 14, "Flowing", "of Springs"], "health": ["+%d health", 6, 14, "Stout", "of Old Oaks"],
	"wide": ["+%d%% size of the big spell", 4, 9, "Vast", "of Thunderheads"], "pace": ["+%d%% running speed", 2, 4, "Fleet", "of the Long Road"], "luck": ["+%d%% gold", 8, 18, "Gilded", "of Magpies"]}

static func kind(item: String) -> String: return item.get_slice("|", 0)
static func rarity(item: String) -> int: return int(item.get_slice("|", 1)) if "|" in item else 0
static func make(k: String, rare: int, seed_: int) -> String: return "%s|%d|%d" % [k, rare, seed_]

## Every stat of an item: {stat: amount}.
static func stats(item: String) -> Dictionary:
	if item == "": return {}
	var out: Dictionary = (KINDS[kind(item)].base as Dictionary).duplicate(); var rare := rarity(item)
	for s: Array in _rolls(item): out[s[0]] = out.get(s[0], 0) + s[1]
	return out if rare > 0 else out

static func _rolls(item: String) -> Array:
	var rare := rarity(item); var r := RandomNumberGenerator.new(); r.seed = hash(item); var pool := STATS.keys(); var out := []
	if kind(item) in ["shield", "ring", "charm"]: pool.erase("missiles")
	for i in rare:
		var s: String = pool[r.randi() % pool.size()]; pool.erase(s); var l: Array = STATS[s]; out.append([s, 1 + int(rare > 3) if s == "missiles" else roundi(r.randf_range(l[1], l[2]) * (0.75 + rare * 0.3))])
	return out

static func title(item: String) -> String:
	var n: String = KINDS[kind(item)].name; var rolls := _rolls(item)
	if rolls.is_empty(): return ("Oak staff" if kind(item) == "staff" else "Iron sword" if kind(item) == "sword" else "Round shield" if kind(item) == "shield" else n)
	var front: String = STATS[rolls[0][0]][3]; return "%s %s" % [front, n.to_lower()] if rolls.size() == 1 else "%s %s %s" % [front, n.to_lower(), STATS[rolls[1][0]][4]]

static func lines(item: String) -> Array[String]:
	var out: Array[String] = []; var s := stats(item)
	for k: String in s: out.append(STATS[k][0] % s[k])
	return out

## All stats of several items together.
static func sum(items: Array) -> Dictionary:
	var out := {}
	for i: String in items: var s := stats(i); for k: String in s: out[k] = out.get(k, 0) + s[k]
	return out

static func worth(item: String) -> int: return [3, 12, 40, 140, 500][rarity(item)]

## good lifts the odds: 0 for an ordinary raider, 1 for a chest.
static func roll(r: RandomNumberGenerator, good := 0.0) -> String:
	var x := r.randf() * (1.0 - good * 0.55); var rare := 4 if x < 0.006 else 3 if x < 0.035 else 2 if x < 0.15 else 1 if x < 0.60 else 0
	var k: String = ["staff", "sword", "shield", "ember", "frost", "ring", "ring", "charm", "charm"][r.randi() % 9]
	if k in ["ring", "charm"]: rare = maxi(rare, 1)
	return make(k, rare, r.randi() % 100000)
