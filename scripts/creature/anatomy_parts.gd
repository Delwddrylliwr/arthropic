class_name AnatomyParts
extends RefCounted

const STACK_CAP := 3.0

var _buffs: Dictionary = {}

func absorb(part: AnatomyPartResource) -> void:
	var idx: int = part.move_slot
	if not _buffs.has(idx):
		_buffs[idx] = []
	(_buffs[idx] as Array).append(part.buff_value)

func get_buff(move_idx: int) -> float:
	var stack: Array = _buffs.get(move_idx, [])
	if stack.is_empty():
		return 1.0
	var total := 0.0
	var weight := 1.0
	for v: float in stack:
		total += v * weight
		weight *= 0.5
	return minf(total + 1.0, STACK_CAP)

func has_any_buff(move_idx: int) -> bool:
	return _buffs.has(move_idx) and not (_buffs[move_idx] as Array).is_empty()

func strongest_move() -> int:
	var best_idx := -1
	var best_val := 0.0
	for idx in _buffs:
		var v := get_buff(idx)
		if v > best_val:
			best_val = v
			best_idx = idx
	return best_idx

func clear_slot(move_idx: int) -> void:
	_buffs.erase(move_idx)

func clear() -> void:
	_buffs.clear()
