class_name MarkerRadial
extends Node

signal caste_marker_placed(caste_id: int, pos: Vector2)
signal trail_toggled(active: bool)

const CASTE_COUNT := 4
const RECRUIT_RADIUS := 150.0
const BURST_DURATION := 10.0
const BURST_MULTIPLIER := 2.0
const TRAIL_WIDTH := 6.0

var _caste_markers: Dictionary = {}  # caste_id -> Node2D
var _trail_active: bool = false
var _trail_points: PackedVector2Array = PackedVector2Array()

var _player_ref: Node2D = null
var _trail_line: Line2D = null
var _boost_timer: float = 0.0

func _ready() -> void:
	InputScheme.slot_pressed.connect(_on_slot_pressed)

func set_player_ref(body: Node2D) -> void:
	_player_ref = body

func _process(delta: float) -> void:
	if _trail_active and _player_ref:
		var pos := _player_ref.global_position
		if _trail_points.is_empty() or pos.distance_to(_trail_points[-1]) > 8.0:
			_trail_points.append(pos)
			_get_trail_line().points = _trail_points
	if _boost_timer > 0.0:
		_boost_timer -= delta
		if _boost_timer <= 0.0 and _trail_line and is_instance_valid(_trail_line):
			_trail_line.width = TRAIL_WIDTH
			_trail_line.default_color = Palette.TRAIL

# Rally Burst chord: a short spike to trail strength and reach. Boosts the
# trail only - distance-decay reversion still rolls, so distant allies can
# still break off.
func rally_burst() -> void:
	_boost_timer = BURST_DURATION
	var line := _get_trail_line()
	line.width = TRAIL_WIDTH * 1.8
	line.default_color = Color(Palette.TRAIL, 0.9)

func get_trail_multiplier() -> float:
	return BURST_MULTIPLIER if _boost_timer > 0.0 else 1.0

func _get_trail_line() -> Line2D:
	if _trail_line == null or not is_instance_valid(_trail_line):
		_trail_line = Line2D.new()
		_trail_line.name = "TrailPheromone"
		_trail_line.width = 6.0
		_trail_line.default_color = Palette.TRAIL
		_trail_line.z_index = -5
		get_tree().current_scene.add_child(_trail_line)
	return _trail_line

func _on_slot_pressed(slot: int) -> void:
	if InputScheme.phase != InputScheme.Phase.COMBAT:
		return
	if InputScheme.mode != InputScheme.Mode.SECONDARY:
		return
	if slot < CASTE_COUNT:
		drop_caste_marker(slot)
	else:
		toggle_trail()

func drop_caste_marker(caste_id: int) -> void:
	if not _player_ref:
		return
	var pos := _player_ref.global_position
	var existing = _caste_markers.get(caste_id)
	if existing and is_instance_valid(existing):
		existing.global_position = pos
	else:
		var marker := _make_marker_node(caste_id, pos)
		get_tree().current_scene.add_child(marker)
		_caste_markers[caste_id] = marker
	emit_signal("caste_marker_placed", caste_id, pos)

func toggle_trail() -> void:
	_trail_active = not _trail_active
	if not _trail_active:
		_trail_points.clear()
		if _trail_line and is_instance_valid(_trail_line):
			_trail_line.clear_points()
	emit_signal("trail_toggled", _trail_active)

func get_trail_points() -> PackedVector2Array:
	return _trail_points

func get_caste_marker_pos(caste_id: int) -> Vector2:
	var m = _caste_markers.get(caste_id)
	if m and is_instance_valid(m):
		return m.global_position
	return Vector2.ZERO

func has_caste_marker(caste_id: int) -> bool:
	var m = _caste_markers.get(caste_id)
	return m != null and is_instance_valid(m)

func _make_marker_node(caste_id: int, pos: Vector2) -> Node2D:
	var node := Node2D.new()
	node.name = "CasteMarker_%d" % caste_id
	node.global_position = pos
	node.add_to_group("caste_markers")
	node.set_meta("caste_id", caste_id)
	var visual := MarkerVisual.new()
	visual.style = MarkerVisual.Style.TACTICAL_RING
	visual.caste_color = Palette.caste_color(caste_id)
	visual.radius = RECRUIT_RADIUS
	node.add_child(visual)
	return node
