class_name Fighter
extends RefCounted
## Your health, mana and spell costs (D-44, D-56). Rules only, no graphics. Numbers are first guesses to tune by playing.

const BOLT_COST := 4.0
const BOLT_EVERY := 0.28
const BOLT_DAMAGE := 20.0
const BOLTS := 3              ## Bolts in one cast.
const BIG_START := 15.0       ## The big spell costs this to begin, then more while it grows.
const BIG_GROW := 22.5
const QUIET := 5.0            ## Seconds without a hit before health comes back.
const KILL_MANA := 0.4

var level := 1
var health := 100.0
var mana := 100.0
var hurt_ago := 99.0
var _wait := 0.0

func most_health() -> float: return 100.0 + (level - 1) * 6.0
func most_mana() -> float: return 100.0 + (level - 1) * 8.0
func mana_back() -> float: return 7.0 + (level - 1) * 0.35
func dead() -> bool: return health <= 0.0

func step(dt: float) -> void:
	if dead(): return
	hurt_ago += dt; _wait = maxf(0.0, _wait - dt)
	mana = minf(most_mana(), mana + mana_back() * dt)
	if hurt_ago > QUIET: health = minf(most_health(), health + most_health() * 0.08 * dt)

func bolt() -> bool:
	if dead() or _wait > 0.0 or mana < BOLT_COST: return false
	mana -= BOLT_COST; _wait = BOLT_EVERY; return true

func begin_big() -> bool:
	if dead() or mana < BIG_START: return false
	mana -= BIG_START; return true

## Feeds the growing spell. False once you run dry; it then stops growing but is not lost.
func feed_big(dt: float) -> bool:
	if dead() or mana < BIG_GROW * dt: return false
	mana -= BIG_GROW * dt; return true

func hit(damage: float) -> void:
	if damage <= 0.0 or dead(): return
	health = maxf(0.0, health - damage); hurt_ago = 0.0

func defeated(n: int) -> void: if not dead(): mana = minf(most_mana(), mana + n * KILL_MANA)
func stand_up() -> void: health = most_health(); mana = most_mana(); hurt_ago = 99.0; _wait = 0.0
