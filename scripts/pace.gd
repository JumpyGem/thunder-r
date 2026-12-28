class_name Pace
extends RefCounted
## How much trouble there is. Air raids, attacks on outposts and surprises take turns, with peace and quiet in between.
## The commander picks the level in Settings. It is kept in the save as G.s.pace.

const NAMES := ["Calm: long quiet stretches", "Normal: a bit more action", "War: it never stops"]
const REST := [720.0, 360.0, 0.0]   # quiet time after something ends
const START := [600.0, 300.0, 0.0]  # and after you begin to play
const SLOWER := [3.0, 1.8, 1.0]     # how much longer each kind waits before it comes again
static var rest := 0.0

static func level() -> int: return 2 if G.s.has("arena") else clampi(int(G.s.get("pace", 0)), 0, 2)
static func start() -> void: rest = START[level()]
static func times() -> float: return SLOWER[level()]

static func raiding() -> bool: return G.s.ops.values().any(func(o): return o.kind == "attack")
static func trouble() -> bool: return raiding() or not G.s.get("front", {}).get("atk", {}).is_empty() or not G.s.get("surp", {}).is_empty()

## Host, twice a second.
static func tick(dt: float) -> void:
	if level() == 2: rest = 0.0
	elif trouble(): rest = REST[level()]
	else: rest = maxf(0.0, minf(rest, REST[level()]) - dt)

## May something new start by itself?
static func open() -> bool: return level() == 2 or rest <= 0.0 and not trouble()

## Is this aircraft on its way to bomb somebody?
static func raider(vid: String, live: Dictionary) -> bool:
	for id in live: if G.s.ops.has(id) and G.s.ops[id].kind == "attack" and vid in live[id].v: return true
	return false
