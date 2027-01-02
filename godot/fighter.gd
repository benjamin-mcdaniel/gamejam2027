class_name Fighter
extends RefCounted
## Your health, mana and spell costs (D-44, D-56). Rules only, no graphics. Numbers are first guesses to tune by playing.

const BOLT_COST := 1.33       ## For each missile. Holding the button makes them up to half again as dear.
const BOLT_EVERY := 0.28
const BOLT_DAMAGE := 20.0
const BOLTS := 3              ## Missiles in the first round.
const BOLTS_MOST := 12        ## And in every round once you have held the button for a while.
const BUILD := 2.6            ## Seconds of holding to get there.
const FLOAT := 5.0            ## Levitating costs this much a second, and nothing comes back meanwhile.
const FLOAT_LEAST := 10.0
const BIG_START := 15.0       ## The big spell costs this to begin, then more while it grows.
const BIG_GROW := 22.5
const QUIET := 5.0            ## Seconds without a hit before health comes back.
const KILL_MANA := 0.4

## The number keys (D-102). Name, mana, seconds until you can cast it again. The fifth is the big spell, which you hold.
const SPELLS := [["Magic missiles", 12.0, 1.6], ["Fireball", 18.0, 4.0], ["Frost ring", 20.0, 9.0], ["Blink", 10.0, 6.0], ["Starfall", BIG_START, 0.0], ["Black hole", 32.0, 14.0], ["Chain lightning", 14.0, 3.0]]
const STAR := 4               ## The one you hold.
static var slots: Array[int] = [0, 1, 2, 3, 4]   ## Which spell lies on each number key.
const CHAIN := 34.0
const HOLE_WIDE := 14.0
const FIRE := 45.0            ## Damage in the middle of a fireball.
const FIRE_WIDE := 6.0
const FROST := 12.0
const FROST_WIDE := 12.0
const BLINK := 15.0           ## Yards.
var cool: Array[float] = [0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0]
var mods := {}                ## Everything you wear, added up. See Loot.STATS.
var shield := false
var level := 1
var health := 100.0
var mana := 100.0
var hurt_ago := 99.0
var held := 0.0               ## 0 to 1: how far the missiles have built up.
var floating := false
var _wait := 0.0
var poison := 0.0             ## Seconds left.
var slow := 0.0
var blocking := false         ## Right button. A shield stops nearly all of a blow, bare hands or a staff half of it.

func most_health() -> float: return 100.0 + (level - 1) * 6.0 + mods.get("health", 0)
func most_mana() -> float: return 100.0 + (level - 1) * 8.0 + mods.get("mana", 0)
func mana_back() -> float: return (7.0 + (level - 1) * 0.35) * (1.0 + mods.get("flow", 0) / 100.0)
func damage(base: float) -> float: return base * (1.0 + mods.get("power", 0) / 100.0)
func wear(items: Dictionary, with_shield: bool) -> void: mods = items; shield = with_shield; health = minf(health, most_health()); mana = minf(mana, most_mana())
func dead() -> bool: return health <= 0.0

func step(dt: float) -> void:
	if dead(): return
	hurt_ago += dt; _wait = maxf(0.0, _wait - dt)
	for i in cool.size(): cool[i] = maxf(0.0, cool[i] - dt)
	if floating: mana = maxf(0.0, mana - FLOAT * dt)
	else: mana = minf(most_mana(), mana + mana_back() * dt)
	slow = maxf(0.0, slow - dt)
	if poison > 0.0: poison -= dt; health = maxf(1.0, health - 3.0 * dt); return   # Poison alone does not kill.
	if hurt_ago > QUIET: health = minf(most_health(), health + most_health() * 0.08 * dt)

## Call every frame while the button is down or up. Returns how many missiles leave now.
func bolt(holding: bool, dt: float) -> int:
	held = minf(1.0, held + dt / BUILD) if holding and not dead() else 0.0
	if not holding or dead() or _wait > 0.0: return 0
	var n := roundi(lerpf(BOLTS, BOLTS_MOST + mods.get("missiles", 0), held)); var each := BOLT_COST * (1.0 + held * 0.5)
	n = mini(n, int(mana / each))
	if n < 1: held = 0.0; return 0
	mana -= n * each; _wait = BOLT_EVERY / (1.0 + mods.get("haste", 0) / 100.0); return n

## Why a spell will not go: "", "wait" or "mana".
func ready_for(i: int) -> String: return "wait" if dead() or cool[i] > 0.0 else "mana" if mana < SPELLS[i][1] else ""
func cast(i: int) -> String:
	var no := ready_for(i)
	if no == "": mana -= SPELLS[i][1]; cool[i] = SPELLS[i][2] / (1.0 + mods.get("haste", 0) / 100.0)
	return no

## Food: berries and roots give health, herbs give mana.
func eat(what: String) -> void:
	if what == "herb": mana = minf(most_mana(), mana + 30.0)
	else: health = minf(most_health(), health + {"red": 12.0, "blue": 12.0, "fish": 40.0, "fowl": 40.0}.get(what, 22.0))

func begin_big() -> bool:
	if dead() or mana < BIG_START: return false
	mana -= BIG_START; return true

## Feeds the growing spell. False once you run dry; it then stops growing but is not lost.
func feed_big(dt: float) -> bool:
	if dead() or mana < BIG_GROW * dt: return false
	mana -= BIG_GROW * dt; return true

func hit(blow: float) -> void:
	if blow <= 0.0 or dead(): return
	health = maxf(0.0, health - blow * ((0.12 if shield else 0.5) if blocking else 0.67 if shield else 1.0)); hurt_ago = 0.0

func suffer(gift: String) -> void:
	if blocking and shield: return
	if gift == "poison": poison = 4.0
	else: slow = 2.2

func defeated(n: int) -> void: if not dead(): mana = minf(most_mana(), mana + n * KILL_MANA)
func stand_up() -> void: health = most_health(); mana = most_mana(); hurt_ago = 99.0; poison = 0.0; slow = 0.0; _wait = 0.0; cool.fill(0.0)
