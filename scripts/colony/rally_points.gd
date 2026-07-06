class_name RallyPoints
extends Node

signal strategic_marker_placed(slot: int, pos: Vector2)

const CASTE_COUNT := 4

var _strategic_markers: Dictionary = {}   # slot -> Node2D
var _dispersion_radius: float = 300.0

func _ready() -> void:
	InputScheme.slot_pressed.connect(_on_slot_pressed)

func _on_slot_pressed(slot: int) -> void:
	if InputScheme.phase != InputScheme.Phase.STRATEGIC:
		return
	if InputScheme.mode != InputScheme.Mode.SECONDARY:
		return
	drop_strategic(slot)

func drop_strategic(slot: int) -> void:
	var colony_hub := get_parent()
	var pos: Vector2
	if colony_hub and colony_hub.has_method("get_center"):
		pos = colony_hub.get_center()
	else:
		pos = Vector2.ZERO
	_strategic_markers[slot] = pos
	emit_signal("strategic_marker_placed", slot, pos)
	print("Strategic pheromone %d placed at %s" % [slot, pos])

func get_caste_bias(caste_id: int) -> Vector2:
	var pos = _strategic_markers.get(caste_id)
	return pos if pos != null else Vector2.ZERO

func get_dispersion_radius() -> float:
	return _dispersion_radius

func set_dispersion_radius(r: float) -> void:
	_dispersion_radius = r
