class_name Bag
extends RefCounted
## What you carry and what is in your hands. Rules only, no graphics.

const SIZE := 24
const ITEMS := {
	"staff": {"name": "Oak staff", "hands": "both", "note": "Needs both hands"},
	"sword": {"name": "Iron sword", "hands": "main", "note": "Main hand"},
	"shield": {"name": "Round shield", "hands": "off", "note": "Off hand"},
	"ember": {"name": "Ember", "hands": "either", "note": "A spell held in one hand"},
	"frost": {"name": "Frost", "hands": "either", "note": "A spell held in one hand"},
}
signal changed
var slots: Array[String] = []
var main := ""
var off := ""

func _init() -> void:
	slots.resize(SIZE)

func find(item: String) -> int: return slots.find(item)

func add(item: String) -> bool:
	var at := slots.find("")
	if at < 0: return false
	slots[at] = item; changed.emit(); return true

## Puts the item from a slot into your hands. What was there goes back into the bag.
func use(at: int) -> bool:
	var item := slots[at]
	if item == "": return false
	var hands: String = ITEMS[item].hands; var new_main := main; var new_off := off; var back: Array[String] = []
	if hands == "both": back = [main, off]; new_main = item; new_off = ""
	else:
		if main != "" and ITEMS[main].hands == "both": back.append(main); new_main = ""
		var to_off: bool = hands == "off" or (hands == "either" and new_main != "" and (new_off == "" or ITEMS[new_main].hands == "either"))
		if to_off: back.append(new_off); new_off = item
		else: back.append(new_main); new_main = item
	back = back.filter(func(b: String) -> bool: return b != "")
	if slots.count("") + 1 < back.size(): return false
	slots[at] = ""; main = new_main; off = new_off
	for b in back: slots[at if slots[at] == "" else slots.find("")] = b
	changed.emit(); return true

func put_away(which_main: bool) -> bool:
	var item := main if which_main else off; var at := slots.find("")
	if item == "" or at < 0: return false
	slots[at] = item
	if which_main: main = ""
	else: off = ""
	changed.emit(); return true
