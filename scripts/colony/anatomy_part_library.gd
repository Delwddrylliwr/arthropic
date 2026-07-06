extends Node

var _parts_by_slot: Dictionary = {}

func _ready() -> void:
	_load_parts()

func _load_parts() -> void:
	var dir := DirAccess.open("res://resources/anatomy_parts/")
	if not dir:
		push_warning("AnatomyPartLib: resources/anatomy_parts/ not found")
		return
	dir.list_dir_begin()
	var fname := dir.get_next()
	while fname != "":
		if fname.ends_with(".tres"):
			var part := load("res://resources/anatomy_parts/" + fname) as AnatomyPartResource
			if part:
				if not _parts_by_slot.has(part.move_slot):
					_parts_by_slot[part.move_slot] = []
				_parts_by_slot[part.move_slot].append(part)
		fname = dir.get_next()
	dir.list_dir_end()

func get_parts_for_slot(slot: int) -> Array:
	return _parts_by_slot.get(slot, [])

func all_parts() -> Array:
	var result: Array = []
	for parts in _parts_by_slot.values():
		result.append_array(parts)
	return result
