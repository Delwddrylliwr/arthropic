extends Node

var _camera: Camera2D = null
var _hud_field: CanvasLayer = null
var _hud_strategic: CanvasLayer = null

func _ready() -> void:
	InputScheme.phase_changed.connect(_on_phase_changed)
	InputScheme.mode_changed.connect(_on_mode_changed)
	await get_tree().process_frame
	_find_nodes()

# Tactical pheromone mode slows time rather than pausing it: hostiles and
# telegraphs stay live, so marker work is never a safe timeout.
func _on_mode_changed(_new_mode: int) -> void:
	_update_time_scale()

func _update_time_scale() -> void:
	var tactical: bool = (InputScheme.phase == InputScheme.Phase.COMBAT
			and InputScheme.mode == InputScheme.Mode.SECONDARY)
	Engine.time_scale = 0.5 if tactical else 1.0

func _find_nodes() -> void:
	_camera        = get_tree().get_first_node_in_group("main_camera")
	_hud_field     = get_tree().get_first_node_in_group("hud_field")
	_hud_strategic = get_tree().get_first_node_in_group("hud_strategic")

func _on_phase_changed(new_phase: int) -> void:
	_update_time_scale()
	if new_phase == InputScheme.Phase.STRATEGIC:
		_zoom_camera(Vector2(0.3, 0.3), 0.5)
		if _hud_field:     _hud_field.hide()
		if _hud_strategic: _hud_strategic.show()
	else:
		_zoom_camera(Vector2(1.0, 1.0), 0.3)
		if _hud_field:     _hud_field.show()
		if _hud_strategic: _hud_strategic.hide()

func _zoom_camera(target_zoom: Vector2, duration: float) -> void:
	if not _camera:
		return
	var tw := create_tween()
	tw.tween_property(_camera, "zoom", target_zoom, duration).set_trans(Tween.TRANS_SINE)

func refresh_node_refs() -> void:
	_find_nodes()
