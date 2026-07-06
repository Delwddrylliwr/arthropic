class_name RallyPoints
extends Node

# Strategic-phase pheromones (STRATEGIC/SECONDARY slot buttons): standing
# per-caste home biases. A biased caste wanders around the marker instead
# of the nest; reversion still returns units to the true colony center, so
# distance decay keeps capping force projection.

signal strategic_marker_placed(slot: int, pos: Vector2)
signal strategic_markers_cleared()

const CASTE_COUNT := 4

var _strategic_markers: Dictionary = {}   # caste_id -> Node2D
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
	if slot >= CASTE_COUNT:
		clear_all()
		return
	var pos := _drop_position()
	var existing = _strategic_markers.get(slot)
	if existing and is_instance_valid(existing):
		existing.global_position = pos
	else:
		var marker := _make_marker_node(slot, pos)
		get_tree().current_scene.add_child(marker)
		_strategic_markers[slot] = marker
	emit_signal("strategic_marker_placed", slot, pos)
	print("Strategic pheromone %d placed at %s" % [slot, pos])

func clear_all() -> void:
	for marker in _strategic_markers.values():
		if is_instance_valid(marker):
			marker.queue_free()
	_strategic_markers.clear()
	emit_signal("strategic_markers_cleared")
	print("Strategic pheromones cleared")

func has_bias(caste_id: int) -> bool:
	var m = _strategic_markers.get(caste_id)
	return m != null and is_instance_valid(m)

func get_caste_bias(caste_id: int) -> Vector2:
	var m = _strategic_markers.get(caste_id)
	if m and is_instance_valid(m):
		return m.global_position
	return Vector2.ZERO

func get_dispersion_radius() -> float:
	return _dispersion_radius

func set_dispersion_radius(r: float) -> void:
	_dispersion_radius = r

func _drop_position() -> Vector2:
	var body := GameState.possessed_body as Node2D
	if body and is_instance_valid(body):
		return body.global_position
	var colony_hub := get_parent()
	if colony_hub and colony_hub.has_method("get_center"):
		return colony_hub.get_center()
	return Vector2.ZERO

func _make_marker_node(caste_id: int, pos: Vector2) -> Node2D:
	var node := Node2D.new()
	node.name = "StrategicMarker_%d" % caste_id
	node.global_position = pos
	node.add_to_group("strategic_markers")
	node.set_meta("caste_id", caste_id)
	var visual := MarkerVisual.new()
	visual.style = MarkerVisual.Style.STRATEGIC_DIAMOND
	visual.caste_color = Palette.caste_color(caste_id)
	visual.radius = _dispersion_radius * 0.3
	node.add_child(visual)
	return node
