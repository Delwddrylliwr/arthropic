class_name MarkerRadial
extends Node

signal caste_marker_placed(caste_id: int, pos: Vector2)
signal trail_toggled(active: bool)

const CASTE_COUNT := 4
const RECRUIT_RADIUS := 150.0

var _caste_markers: Dictionary = {}  # caste_id -> Node2D
var _trail_active: bool = false
var _trail_points: PackedVector2Array = PackedVector2Array()

var _player_ref: Node2D = null
var _cursor_ref: DepositCursor = null
var _field_ref: PheromoneField = null

func _ready() -> void:
	InputScheme.slot_pressed.connect(_on_slot_pressed)

func set_player_ref(body: Node2D) -> void:
	_player_ref = body

func set_cursor_ref(cursor: DepositCursor) -> void:
	_cursor_ref = cursor

func set_field_ref(field: PheromoneField) -> void:
	_field_ref = field

func _process(_delta: float) -> void:
	if _trail_active and _player_ref:
		var pos := _player_ref.global_position
		if _trail_points.is_empty() or pos.distance_to(_trail_points[-1]) > 8.0:
			_trail_points.append(pos)
			if _field_ref:
				_field_ref.deposit(pos, 0.6, PheromoneField.Kind.TRAIL)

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
	var pos: Vector2
	if _cursor_ref and is_instance_valid(_cursor_ref):
		pos = _cursor_ref.get_deposit_position()
	elif _player_ref:
		pos = _player_ref.global_position
	else:
		return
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
	return node
