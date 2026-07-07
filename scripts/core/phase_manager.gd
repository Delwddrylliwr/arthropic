extends Node

const SLOW_SCALE := 0.2

var _camera: Camera2D = null
var _hud_field: CanvasLayer = null
var _hud_strategic: CanvasLayer = null

func _ready() -> void:
	InputScheme.phase_changed.connect(_on_phase_changed)
	InputScheme.mode_changed.connect(_on_mode_changed)
	await get_tree().process_frame
	_find_nodes()
	_refresh_time_scale()

func _find_nodes() -> void:
	_camera        = get_tree().get_first_node_in_group("main_camera")
	_hud_field     = get_tree().get_first_node_in_group("hud_field")
	_hud_strategic = get_tree().get_first_node_in_group("hud_strategic")

func _on_phase_changed(new_phase: int) -> void:
	if new_phase == InputScheme.Phase.STRATEGIC:
		_zoom_camera(Vector2(0.3, 0.3), 0.5)
		if _hud_field:     _hud_field.hide()
		if _hud_strategic: _hud_strategic.show()
	else:
		_zoom_camera(Vector2(1.0, 1.0), 0.3)
		if _hud_field:     _hud_field.show()
		if _hud_strategic: _hud_strategic.hide()
	_refresh_time_scale()

func _on_mode_changed(_new_mode: int) -> void:
	_refresh_time_scale()

# Snap the global clock rather than tweening it: a tween's own delta is scaled
# by Engine.time_scale, so tweening the scale fights itself.
func _refresh_time_scale() -> void:
	var slow := InputScheme.is_slow_mode()
	Engine.time_scale = SLOW_SCALE if slow else 1.0
	if _hud_field:
		var label := _hud_field.get_node_or_null("SlowLabel") as Label
		if label:
			label.text = "◱ SLOW-MO" if slow else ""

func _zoom_camera(target_zoom: Vector2, duration: float) -> void:
	if not _camera:
		return
	var tw := create_tween()
	tw.tween_property(_camera, "zoom", target_zoom, duration).set_trans(Tween.TRANS_SINE)

func refresh_node_refs() -> void:
	_find_nodes()
