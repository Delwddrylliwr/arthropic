class_name RallyPoints
extends Node

signal strategic_marker_placed(slot: int, pos: Vector2)
signal dispersion_changed(radius: float)

const CASTE_COUNT := 4
const ROVE_TOGGLE_SLOT := 4
const ROVE_WIDTHS: Array[float] = [140.0, 300.0, 520.0]  # tight / medium / wide

var _strategic_markers: Dictionary = {}   # slot -> Vector2
var _dispersion_radius: float = ROVE_WIDTHS[1]
var _rove_index: int = 1

var _cursor_ref: DepositCursor = null

func _ready() -> void:
	InputScheme.slot_pressed.connect(_on_slot_pressed)

func set_cursor_ref(cursor: DepositCursor) -> void:
	_cursor_ref = cursor

func _on_slot_pressed(slot: int) -> void:
	if InputScheme.phase != InputScheme.Phase.STRATEGIC:
		return
	if InputScheme.mode != InputScheme.Mode.SECONDARY:
		return
	# Slot 4 is the strategic counterpart of the tactical player-trail toggle:
	# it cycles how widely colony members rove around the hive.
	if slot == ROVE_TOGGLE_SLOT:
		cycle_rove_width()
	else:
		drop_strategic(slot)

func drop_strategic(slot: int) -> void:
	var pos: Vector2
	if _cursor_ref and is_instance_valid(_cursor_ref):
		pos = _cursor_ref.get_deposit_position()
	else:
		var colony_hub := get_parent()
		pos = colony_hub.get_center() if (colony_hub and colony_hub.has_method("get_center")) else Vector2.ZERO
	_strategic_markers[slot] = pos
	emit_signal("strategic_marker_placed", slot, pos)
	print("Strategic pheromone %d placed at %s" % [slot, pos])

func cycle_rove_width() -> void:
	_rove_index = (_rove_index + 1) % ROVE_WIDTHS.size()
	set_dispersion_radius(ROVE_WIDTHS[_rove_index])
	print("Colony rove width -> %.0f" % _dispersion_radius)

func get_caste_bias(caste_id: int) -> Vector2:
	var pos = _strategic_markers.get(caste_id)
	return pos if pos != null else Vector2.ZERO

func get_dispersion_radius() -> float:
	return _dispersion_radius

func set_dispersion_radius(r: float) -> void:
	_dispersion_radius = r
	emit_signal("dispersion_changed", r)
