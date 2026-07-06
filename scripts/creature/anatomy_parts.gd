class_name AnatomyParts
extends RefCounted

const STACK_CAP := 3.0

# move_slot -> Array[AnatomyPartResource]. Parts are kept (not just their
# buff values) so anatomy can be rebuilt, inspected, or popped out again
# (essence transfer).
var _parts: Dictionary = {}

func absorb(part: AnatomyPartResource) -> void:
	var idx: int = part.move_slot
	if not _parts.has(idx):
		_parts[idx] = []
	(_parts[idx] as Array).append(part)

func get_buff(move_idx: int) -> float:
	var stack: Array = _parts.get(move_idx, [])
	if stack.is_empty():
		return 1.0
	var total := 0.0
	var weight := 1.0
	for part: AnatomyPartResource in stack:
		total += part.buff_value * weight
		weight *= 0.5
	return minf(total + 1.0, STACK_CAP)

func get_parts(move_idx: int) -> Array:
	return (_parts.get(move_idx, []) as Array).duplicate()

func pop_strongest_part() -> AnatomyPartResource:
	var best_slot := strongest_move()
	if best_slot < 0:
		return null
	var stack: Array = _parts[best_slot]
	var best_part: AnatomyPartResource = null
	for part: AnatomyPartResource in stack:
		if best_part == null or part.buff_value > best_part.buff_value:
			best_part = part
	stack.erase(best_part)
	if stack.is_empty():
		_parts.erase(best_slot)
	return best_part

func has_any_buff(move_idx: int) -> bool:
	return _parts.has(move_idx) and not (_parts[move_idx] as Array).is_empty()

func strongest_move() -> int:
	var best_idx := -1
	var best_val := 0.0
	for idx in _parts:
		var v := get_buff(idx)
		if v > best_val:
			best_val = v
			best_idx = idx
	return best_idx

func clear_slot(move_idx: int) -> void:
	_parts.erase(move_idx)

func clear() -> void:
	_parts.clear()
