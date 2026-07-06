class_name CasteSim
extends Node

const CASTE_COUNT  := 4
const BASE_UPKEEP  := 1.0
const BUFF_UPKEEP  := 0.5

var _caste_ratios:  Array[float] = [0.25, 0.25, 0.25, 0.25]
var _caste_counts:  Array[int]   = [0, 0, 0, 0]
var _total_population: int = 0

func get_upkeep_cost(anatomy_config: AnatomyConfig) -> float:
	var total := 0.0
	for c in range(CASTE_COUNT):
		var parts_assigned := 0
		for s in range(5):
			if anatomy_config.get_assignment(c, s) != null:
				parts_assigned += 1
		total += (BASE_UPKEEP + parts_assigned * BUFF_UPKEEP) * _caste_counts[c]
	return total

func set_ratio(caste_id: int, ratio: float) -> void:
	_caste_ratios[caste_id] = clampf(ratio, 0.0, 1.0)
	_normalise_ratios()

func get_ratio(caste_id: int) -> float:
	return _caste_ratios[caste_id]

func set_count(caste_id: int, count: int) -> void:
	_caste_counts[caste_id] = maxi(0, count)
	_total_population = 0
	for c in _caste_counts:
		_total_population += c

func get_count(caste_id: int) -> int:
	return _caste_counts[caste_id]

func get_total() -> int:
	return _total_population

func _normalise_ratios() -> void:
	var s := 0.0
	for r in _caste_ratios:
		s += r
	if s > 0.0:
		for i in range(_caste_ratios.size()):
			_caste_ratios[i] /= s
