class_name AnatomyConfig
extends Node

signal config_changed(caste_id: int, slot: int, part: AnatomyPartResource)
signal selection_changed(caste_id: int, slot: int)

const CASTE_COUNT := 4
const SLOT_COUNT  := 5

var _selected_caste: int = 0
var _selected_slot:  int = 0

# _assignments[caste_id][slot] = AnatomyPartResource or null
var _assignments: Array = []

func _ready() -> void:
	for _i in range(CASTE_COUNT):
		var slots: Array = []
		slots.resize(SLOT_COUNT)
		_assignments.append(slots)
	InputScheme.slot_pressed.connect(_on_slot_pressed)

func _on_slot_pressed(slot: int) -> void:
	if InputScheme.phase != InputScheme.Phase.STRATEGIC:
		return
	if InputScheme.mode != InputScheme.Mode.PRIMARY:
		return
	if slot < CASTE_COUNT:
		# Re-pressing the selected caste's button steps down the move rows;
		# any other caste button switches column. Button 5 edits the cell.
		if slot == _selected_caste:
			navigate_slot(1)
		else:
			_selected_caste = slot
			print("Anatomy config: caste %d selected" % slot)
		emit_signal("selection_changed", _selected_caste, _selected_slot)
	else:
		_cycle_part_for_selected()

func _cycle_part_for_selected() -> void:
	var available := AnatomyPartLib.get_parts_for_slot(_selected_slot)
	if available.is_empty():
		return
	var current = _assignments[_selected_caste][_selected_slot]
	var idx := available.find(current)
	var next_idx := (idx + 1) % (available.size() + 1)
	var next_part: AnatomyPartResource = null if next_idx >= available.size() else available[next_idx]
	_assignments[_selected_caste][_selected_slot] = next_part
	emit_signal("config_changed", _selected_caste, _selected_slot, next_part)
	print("Caste %d slot %d: %s" % [_selected_caste, _selected_slot,
	      next_part.display_name if next_part else "None"])

func get_assignment(caste_id: int, slot: int) -> AnatomyPartResource:
	return _assignments[caste_id][slot]

func build_anatomy_for_caste(caste_id: int) -> AnatomyParts:
	var parts := AnatomyParts.new()
	for slot in range(SLOT_COUNT):
		var part: AnatomyPartResource = _assignments[caste_id][slot]
		if part:
			parts.absorb(part)
	return parts

func navigate_slot(direction: int) -> void:
	_selected_slot = wrapi(_selected_slot + direction, 0, SLOT_COUNT)

func get_selected_caste() -> int:
	return _selected_caste

func get_selected_slot() -> int:
	return _selected_slot

func get_parts_for_caste(caste_id: int) -> Array:
	var parts: Array = []
	for slot in range(SLOT_COUNT):
		var part: AnatomyPartResource = _assignments[caste_id][slot]
		if part:
			parts.append(part)
	return parts
