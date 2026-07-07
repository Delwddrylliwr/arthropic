class_name DepositCursor
extends Node2D

# A reticle that floats away from an anchor (the player in COMBAT, the hive in
# STRATEGIC) while a direction is held, then snaps back when released. The
# displacement grows logarithmically with hold time so nearby placement is
# precise while distant placement is still reachable by holding longer.

const MAX_REACH   := 420.0   # hard cap on offset distance (world units)
const LOG_SCALE   := 150.0   # multiplies the log term
const RATE        := 6.0     # how fast hold-time feeds the log curve
const SNAP_BACK    := 14.0   # how fast the cursor eases home on release
const DIR_SMOOTH   := 18.0    # input-direction smoothing rate

var _player_ref: Node2D = null
var _hive_ref: Node2D = null

var _hold_time: float = 0.0
var _dir: Vector2 = Vector2.ZERO
var _offset: Vector2 = Vector2.ZERO

func set_player_ref(body: Node2D) -> void:
	_player_ref = body

func set_hive_ref(hive: Node2D) -> void:
	_hive_ref = hive

func _process(delta: float) -> void:
	# Drive the cursor on unscaled time so bullet-time doesn't make it sluggish.
	var rdelta := delta / maxf(Engine.time_scale, 0.01)

	var active := InputScheme.is_deposit_mode()
	visible = active
	if not active:
		_hold_time = 0.0
		_dir = Vector2.ZERO
		_offset = Vector2.ZERO
		global_position = _anchor()
		return

	var raw := Input.get_vector("move_left", "move_right", "move_up", "move_down")
	if raw.length() > 0.05:
		_dir = _dir.lerp(raw.normalized(), clampf(DIR_SMOOTH * rdelta, 0.0, 1.0))
		_hold_time += rdelta
		var dist := minf(LOG_SCALE * log(1.0 + _hold_time * RATE), MAX_REACH)
		_offset = _dir * dist
	else:
		# No direction held: snap back toward the anchor.
		_hold_time = maxf(_hold_time - SNAP_BACK * rdelta, 0.0)
		_offset = _offset.lerp(Vector2.ZERO, clampf(SNAP_BACK * rdelta, 0.0, 1.0))
		if _offset.length() < 1.0:
			_offset = Vector2.ZERO

	global_position = _anchor() + _offset
	queue_redraw()

func get_deposit_position() -> Vector2:
	return _anchor() + _offset

func _anchor() -> Vector2:
	if InputScheme.phase == InputScheme.Phase.STRATEGIC:
		if _hive_ref and is_instance_valid(_hive_ref):
			return _hive_ref.global_position
	if _player_ref and is_instance_valid(_player_ref):
		return _player_ref.global_position
	return global_position

func _draw() -> void:
	if not InputScheme.is_deposit_mode():
		return
	# Line from the anchor back to the reticle, drawn in local space.
	var to_anchor := _anchor() - global_position
	draw_line(Vector2.ZERO, to_anchor, Color(1, 1, 1, 0.25), 2.0)
	# Reticle ring + crosshair.
	var col := Color(1.0, 0.9, 0.4, 0.9)
	draw_arc(Vector2.ZERO, 12.0, 0.0, TAU, 24, col, 2.0)
	draw_line(Vector2(-6, 0), Vector2(6, 0), col, 1.5)
	draw_line(Vector2(0, -6), Vector2(0, 6), col, 1.5)
