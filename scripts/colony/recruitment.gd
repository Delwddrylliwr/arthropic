class_name Recruitment
extends Node

const MAX_RANGE        := 800.0
const REVERT_CHECK_INTERVAL := 2.0

var _colony_origin: Vector2 = Vector2.ZERO
var _revert_timer: float = 0.0

func _ready() -> void:
	if get_parent().has_method("get_center"):
		_colony_origin = get_parent().get_center()

func _process(delta: float) -> void:
	_revert_timer += delta
	if _revert_timer >= REVERT_CHECK_INTERVAL:
		_revert_timer = 0.0
		_check_reversions()

func should_revert(unit: CreatureBody, distance_from_home: float) -> bool:
	var t := clampf(distance_from_home / MAX_RANGE, 0.0, 1.0)
	var prob := t * t  # quadratic falloff
	return randf() < prob

func trail_strength_at(pos: Vector2, trail_points: PackedVector2Array) -> float:
	if trail_points.is_empty():
		return 0.0
	var min_dist := INF
	for p in trail_points:
		var d := pos.distance_to(p)
		if d < min_dist:
			min_dist = d
	return clampf(1.0 - min_dist / 200.0, 0.0, 1.0)

func _check_reversions() -> void:
	for unit in get_tree().get_nodes_in_group("colony_units"):
		var cb := unit as CreatureBody
		if cb == null:
			continue
		var dist: float = cb.global_position.distance_to(_colony_origin)
		if should_revert(cb, dist):
			if cb.has_method("order_revert"):
				cb.order_revert()
