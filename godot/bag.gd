class_name Bag
extends RefCounted
## What you carry and what is in your hands. Rules only, no graphics.

const SIZE := 24
signal changed
static var hoard := {"gold": 0, "dust": 0, "gem": 0, "wood": 0}   ## What lies in your hideout.
const FILE := "user://scryer.json"
var slots: Array[String] = []
var main := ""
var off := ""
var ring := ""
var charm := ""
var gold := 0
var stuff := {"dust": 0, "gem": 0, "wood": 0}   ## What you will build with. Takes no slots.
var food := {}         ## Picked plants by kind. They take no slots.

func _init() -> void:
	slots.resize(SIZE)

static func hands_for(item: String) -> String: return {"staff": "both", "sword": "main", "shield": "off"}.get(Loot.kind(item), "either")
func worn() -> Array: return [main, off, ring, charm].filter(func(i: String) -> bool: return i != "")
func room() -> int: return slots.count("")

## Best things first, then by kind, with the empty slots last.
func sort() -> void:
	slots.sort_custom(func(a: String, b: String) -> bool:
		if a == "" or b == "": return a != ""
		if Loot.rarity(a) != Loot.rarity(b): return Loot.rarity(a) > Loot.rarity(b)
		return a < b)
	changed.emit()

## What a thing turns into: worn and fine things become magic dust, rarer ones give gems too.
static func yields(item: String) -> Dictionary: return [{"dust": 1}, {"dust": 3}, {"dust": 6, "gem": 1}, {"dust": 12, "gem": 3}, {"dust": 30, "gem": 8}][Loot.rarity(item)]

## Refines one slot. Plain starting gear cannot be refined.
func refine(at: int) -> Dictionary:
	if slots[at] == "" or not "|" in slots[at]: return {}
	var got := yields(slots[at]); slots[at] = ""
	for k: String in got: stuff[k] = stuff.get(k, 0) + got[k]
	changed.emit(); return got

## Refines everything up to a rarity. Returns how many things went.
func refine_all(most := 1) -> int:
	var n := 0
	for i in SIZE: if slots[i] != "" and "|" in slots[i] and Loot.rarity(slots[i]) <= most: refine(i); n += 1
	return n

## Moves gold and materials home. Returns how much went.
func put_home() -> int:
	var n := gold; hoard.gold += gold; gold = 0
	for k: String in stuff: n += stuff[k]; hoard[k] = hoard.get(k, 0) + stuff[k]; stuff[k] = 0
	changed.emit(); return n

func save() -> void: var f := FileAccess.open(FILE, FileAccess.WRITE); if f: f.store_string(JSON.stringify({"slots": slots, "main": main, "off": off, "ring": ring, "charm": charm, "gold": gold, "stuff": stuff, "food": food, "hoard": hoard, "spells": Fighter.slots}))
func restore() -> bool:
	if not FileAccess.file_exists(FILE): return false
	var d: Variant = JSON.parse_string(FileAccess.get_file_as_string(FILE)); if not d is Dictionary or not d.has("slots") or d.slots.size() != SIZE: return false
	slots.assign(d.slots); for k: String in ["main", "off", "ring", "charm"]: set(k, d[k])
	gold = int(d.gold); for p: Array in [[stuff, d.stuff], [food, d.food], [hoard, d.hoard]]: for k: String in p[1]: p[0][k] = int(p[1][k])
	for i in 5: Fighter.slots[i] = clampi(int(d.spells[i]), 0, Fighter.SPELLS.size() - 1)
	changed.emit(); return true

func store(what: String, n := 1) -> void: stuff[what] = stuff.get(what, 0) + n; changed.emit()

func pick(what: String) -> void: food[what] = food.get(what, 0) + 1; changed.emit()
## Takes the best plant for what you need. Empty when there is none or you need nothing.
func eat(hungry: bool, dry: bool) -> String:
	for what: String in (["fish", "fowl", "carrot", "beet", "red", "blue"] if hungry else []) + (["herb"] if dry else []):
		if food.get(what, 0) > 0: food[what] -= 1; changed.emit(); return what
	return ""

func find(item: String) -> int: return slots.find(item)

func add(item: String) -> bool:
	var at := slots.find("")
	if at < 0: return false
	slots[at] = item; changed.emit(); return true

## Puts the item from a slot into your hands. What was there goes back into the bag.
func use(at: int) -> bool:
	var item := slots[at]
	if item == "": return false
	var k := Loot.kind(item)
	if k in ["ring", "charm"]: slots[at] = get(k); set(k, item); changed.emit(); return true
	var hands := hands_for(item); var new_main := main; var new_off := off; var back: Array[String] = []
	if hands == "both": back = [main, off]; new_main = item; new_off = ""
	else:
		if main != "" and hands_for(main) == "both": back.append(main); new_main = ""
		var to_off: bool = hands == "off" or (hands == "either" and new_main != "" and (new_off == "" or hands_for(new_main) == "either"))
		if to_off: back.append(new_off); new_off = item
		else: back.append(new_main); new_main = item
	back = back.filter(func(b: String) -> bool: return b != "")
	if slots.count("") + 1 < back.size(): return false
	slots[at] = ""; main = new_main; off = new_off
	for b in back: slots[at if slots[at] == "" else slots.find("")] = b
	changed.emit(); return true

## which is "main", "off", "ring" or "charm".
func put_away(which: String) -> bool:
	var item: String = get(which); var at := slots.find("")
	if item == "" or at < 0: return false
	slots[at] = item; set(which, ""); changed.emit(); return true
