class_name Palette
extends RefCounted

# Shared placeholder-art colors. All procedural drawing (creatures, markers,
# HUD accents) pulls from here so the prototype reads as one system.

const CASTE_COLORS: Array[Color] = [
	Color(0.90, 0.68, 0.20),  # 0 worker  - amber
	Color(0.85, 0.30, 0.25),  # 1 soldier - red
	Color(0.40, 0.75, 0.35),  # 2 forager - green
	Color(0.35, 0.55, 0.90),  # 3 guard   - blue
]

const PLAYER       := Color(0.95, 0.95, 0.90)
const PLAYER_HALO  := Color(0.40, 0.90, 0.95, 0.35)
const HOSTILE      := Color(0.85, 0.25, 0.75)

const MOVE_COLORS: Array[Color] = [
	Color(0.95, 0.55, 0.20),  # Bite    - orange
	Color(0.75, 0.40, 0.85),  # Grapple - purple
	Color(0.45, 0.85, 0.95),  # Fly     - sky
	Color(0.55, 0.90, 0.35),  # Sting   - venom green
	Color(0.80, 0.75, 0.55),  # Curl    - shell tan
]

const OUTLINE       := Color(0.10, 0.08, 0.06)
const HEALTH_ARC    := Color(0.30, 0.90, 0.40, 0.9)
const STAGGER_WASH  := Color(0.55, 0.55, 0.55, 0.55)
const PIN_MARK      := Color(0.95, 0.20, 0.15)
const POISON_RIM    := Color(0.45, 0.95, 0.30)
const CURL_RING     := Color(0.90, 0.85, 0.60)

const MARKER_TACTICAL  := Color(1.0, 1.0, 1.0, 0.9)
const MARKER_STRATEGIC := Color(1.0, 1.0, 1.0, 0.55)
const TRAIL            := Color(0.40, 0.90, 0.95, 0.5)

const NEST_MOUND   := Color(0.45, 0.32, 0.20)
const NEST_RING    := Color(0.45, 0.32, 0.20, 0.06)
const RIVAL_MOUND  := Color(0.45, 0.22, 0.50)
const BERRY        := Color(0.80, 0.20, 0.35)
const BERRY_EMPTY  := Color(0.45, 0.42, 0.40)
const SOIL         := Color(0.24, 0.19, 0.13)
const GRASS        := Color(0.22, 0.34, 0.16)
const PEBBLE       := Color(0.42, 0.40, 0.37)

static func caste_color(caste_id: int) -> Color:
	if caste_id >= 0 and caste_id < CASTE_COLORS.size():
		return CASTE_COLORS[caste_id]
	return PLAYER
