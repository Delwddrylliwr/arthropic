class_name Cocoon
extends Node

# Fly+Curl+Grapple chord: a committed, interruptible channel, then a molt
# window where the player reshapes their own anatomy from the unlocked
# part library. Not usable as a safe block - damage during the channel
# cancels it.

enum State { INACTIVE, CHANNEL, MOLT }

signal state_changed(state: int)

const CHANNEL_TIME := 3.0
const MOLT_TIME := 10.0

var _state: int = State.INACTIVE
var _timer := 0.0
var _player: CreatureBody = null
var _molt_choice: Array = [null, null, null, null, null]

func begin_channel(player: CreatureBody) -> void:
	if _state != State.INACTIVE or player == null:
		return
	_player = player
	_state = State.CHANNEL
	_timer = CHANNEL_TIME
	_player.is_channeling = true
	_player.velocity = Vector2.ZERO
	if not _player.damaged.is_connected(_on_player_damaged):
		_player.damaged.connect(_on_player_damaged)
	emit_signal("state_changed", _state)

func _process(delta: float) -> void:
	if _state == State.INACTIVE:
		return
	if _player == null or not is_instance_valid(_player):
		_end()
		return
	_timer -= delta
	if _timer <= 0.0:
		if _state == State.CHANNEL:
			_enter_molt()
		else:
			_finish_molt()

func is_active() -> bool:
	return _state != State.INACTIVE

func is_molting() -> bool:
	return _state == State.MOLT

# While molting, slot buttons cycle the chosen part for that move slot
# through the unlocked library (ending on none).
func handle_slot(slot: int) -> void:
	if _state != State.MOLT:
		return
	var available := AnatomyPartLib.get_parts_for_slot(slot)
	if available.is_empty():
		return
	var idx: int = available.find(_molt_choice[slot])
	var next := (idx + 1) % (available.size() + 1)
	_molt_choice[slot] = null if next >= available.size() else available[next]

func get_status_text() -> String:
	match _state:
		State.CHANNEL:
			return "COCOON: channeling %.1fs (damage cancels)" % _timer
		State.MOLT:
			var cells := PackedStringArray()
			for i in range(5):
				var p = _molt_choice[i]
				cells.append("[%d]%s: %s" % [i + 1, CycleResolver.move_name(i),
						p.display_name if p else "—"])
			return "MOLT %.0fs — slot keys cycle parts\n%s" % [_timer, " | ".join(cells)]
	return ""

func _enter_molt() -> void:
	_state = State.MOLT
	_timer = MOLT_TIME
	emit_signal("state_changed", _state)

func _finish_molt() -> void:
	var chosen: Array = []
	for part in _molt_choice:
		if part != null:
			chosen.append(part)
	if _player and is_instance_valid(_player):
		_player.set_configured_parts(chosen)
	_end()

func _on_player_damaged(_amount: float, _source: String) -> void:
	if _state == State.CHANNEL:
		_end()

func _end() -> void:
	if _player and is_instance_valid(_player):
		_player.is_channeling = false
	_state = State.INACTIVE
	_timer = 0.0
	emit_signal("state_changed", _state)
