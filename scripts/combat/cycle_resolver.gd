class_name CycleResolver
extends RefCounted

const BITE    := 0
const GRAPPLE := 1
const FLY     := 2
const STING   := 3
const CURL    := 4

const MOVE_NAMES := ["Bite", "Grapple", "Fly", "Sting", "Curl"]

# Overcoming cycle: BITE > GRAPPLE > FLY > STING > CURL > BITE
# OVERCOME_IDX[i] = the move that i overcomes
const OVERCOME_IDX := [GRAPPLE, FLY, STING, CURL, BITE]

# Generating cycle: BITE -> FLY -> CURL -> GRAPPLE -> STING -> BITE
# GENERATE_NEXT[i] = the move that i empowers
const GENERATE_NEXT: Dictionary = {
	0: 2,  # BITE    empowers FLY
	2: 4,  # FLY     empowers CURL
	4: 1,  # CURL    empowers GRAPPLE
	1: 3,  # GRAPPLE empowers STING
	3: 0,  # STING   empowers BITE
}

static func overcomes(attacker: int, defender: int) -> bool:
	if attacker < 0 or attacker >= OVERCOME_IDX.size():
		return false
	return OVERCOME_IDX[attacker] == defender

static func generates(prev: int, current: int) -> bool:
	return GENERATE_NEXT.get(prev, -1) == current

static func move_name(idx: int) -> String:
	return MOVE_NAMES[idx] if idx >= 0 and idx < MOVE_NAMES.size() else "None"
