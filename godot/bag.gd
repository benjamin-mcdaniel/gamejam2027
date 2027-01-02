class_name Bag
extends RefCounted
## What you carry and what is in your hands. Rules only, no graphics.

const SIZE := 24
signal changed
var slots: Array[String] = []
var main := ""
var off := ""
var ring := ""
var charm := ""
var gold := 0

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

## Turns everything worn-out into gold.
func melt() -> int:
	var got := 0
	for i in SIZE: if slots[i] != "" and Loot.rarity(slots[i]) == 0 and "|" in slots[i]: got += Loot.worth(slots[i]); slots[i] = ""
	gold += got; changed.emit(); return got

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
