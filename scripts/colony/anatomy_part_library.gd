extends Node

# The weaker secondary parts are available from the start; primary parts
# must be won through Essence Transfer on beaten rivals.
const STARTING_UNLOCKS: Array = [
	"jaw_muscle.tres", "extra_limb_pairs.tres", "spring_hindlegs.tres",
	"secretory_glands.tres", "carapace_density.tres",
]

var _parts_by_slot: Dictionary = {}
var _unlocked: Dictionary = {}   # resource_path -> true

func _ready() -> void:
	_load_parts()

func unlock(part: AnatomyPartResource) -> void:
	if part:
		_unlocked[part.resource_path] = true

func is_unlocked(part: AnatomyPartResource) -> bool:
	return part != null and _unlocked.has(part.resource_path)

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
				if fname in STARTING_UNLOCKS:
					_unlocked[part.resource_path] = true
		fname = dir.get_next()
	dir.list_dir_end()

func get_parts_for_slot(slot: int) -> Array:
	var result: Array = []
	for part in _parts_by_slot.get(slot, []):
		if is_unlocked(part):
			result.append(part)
	return result

func all_parts() -> Array:
	var result: Array = []
	for parts in _parts_by_slot.values():
		result.append_array(parts)
	return result
