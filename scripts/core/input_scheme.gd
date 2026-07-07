extends Node

enum Phase { COMBAT, STRATEGIC }
enum Mode  { PRIMARY, SECONDARY }

signal phase_changed(new_phase: int)
signal mode_changed(new_mode: int)
signal slot_pressed(slot: int)

const HOLD_THRESHOLD := 0.35

var phase: int = Phase.COMBAT
var mode:  int = Mode.PRIMARY

var _cycle_pressed := false
var _cycle_fired   := false
var _hold_timer    := 0.0

func _process(delta: float) -> void:
	if _cycle_pressed and not _cycle_fired:
		_hold_timer += delta
		if _hold_timer >= HOLD_THRESHOLD:
			_cycle_fired = true
			_on_cycle_hold()

func _input(event: InputEvent) -> void:
	if event.is_action("cycle"):
		get_viewport().set_input_as_handled()
		if event.is_pressed() and not event.is_echo():
			_cycle_pressed = true
			_cycle_fired   = false
			_hold_timer    = 0.0
		elif not event.is_pressed():
			if _cycle_pressed and not _cycle_fired:
				_on_cycle_tap()
			_cycle_pressed = false
			_hold_timer    = 0.0

	for i in range(5):
		if event.is_action_pressed("slot_%d" % i):
			get_viewport().set_input_as_handled()
			_on_slot_button(i)

func _on_cycle_tap() -> void:
	mode = Mode.SECONDARY if mode == Mode.PRIMARY else Mode.PRIMARY
	emit_signal("mode_changed", mode)

func _on_cycle_hold() -> void:
	phase = Phase.STRATEGIC if phase == Phase.COMBAT else Phase.COMBAT
	mode  = Mode.PRIMARY
	emit_signal("phase_changed", phase)
	emit_signal("mode_changed", mode)

func force_phase(new_phase: int) -> void:
	if phase != new_phase:
		phase = new_phase
		mode  = Mode.PRIMARY
		emit_signal("phase_changed", phase)
		emit_signal("mode_changed", mode)

func _on_slot_button(slot: int) -> void:
	emit_signal("slot_pressed", slot)

func get_state_name() -> String:
	var p := "COMBAT"    if phase == Phase.COMBAT    else "STRATEGIC"
	var m := "PRIMARY"   if mode  == Mode.PRIMARY    else "SECONDARY"
	return "%s / %s" % [p, m]

# SECONDARY mode in either phase is a pheromone-deposit mode (cursor active).
func is_deposit_mode() -> bool:
	return mode == Mode.SECONDARY

# Time slows in every state except the moment-to-moment action state
# (COMBAT / PRIMARY). This covers both pheromone modes and the strategic
# hive-configuration screen (STRATEGIC / PRIMARY).
func is_slow_mode() -> bool:
	return not (phase == Phase.COMBAT and mode == Mode.PRIMARY)
