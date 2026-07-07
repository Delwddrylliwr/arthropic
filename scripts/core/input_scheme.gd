extends Node

enum Phase { COMBAT, STRATEGIC }
enum Mode  { PRIMARY, SECONDARY }

signal phase_changed(new_phase: int)
signal mode_changed(new_mode: int)
signal slot_pressed(slot: int)
signal chord_pressed(slots: Array)

const HOLD_THRESHOLD := 0.35
const CHORD_WINDOW   := 0.25
# Essence Transfer (Bite+Sting), Cocoon (Grapple+Fly+Curl),
# Rally Burst (Fly+Sting+Curl). Chords fire in addition to the individual
# slot_pressed signals - single-press behavior is unchanged.
const CHORDS: Array = [[0, 3], [1, 2, 4], [2, 3, 4]]

var phase: int = Phase.COMBAT
var mode:  int = Mode.PRIMARY

var _cycle_pressed := false
var _cycle_fired   := false
var _hold_timer    := 0.0
var _held_slots: Dictionary = {}      # slot -> press time (seconds)
var _last_chord_fired: Array = []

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
			_held_slots[i] = Time.get_ticks_msec() / 1000.0
			_on_slot_button(i)
			_check_chord()
		elif event.is_action_released("slot_%d" % i):
			_held_slots.erase(i)
			if _last_chord_fired.has(i):
				_last_chord_fired = []

func _on_cycle_tap() -> void:
	mode = Mode.SECONDARY if mode == Mode.PRIMARY else Mode.PRIMARY
	emit_signal("mode_changed", mode)

func _on_cycle_hold() -> void:
	phase = Phase.STRATEGIC if phase == Phase.COMBAT else Phase.COMBAT
	mode  = Mode.PRIMARY
	emit_signal("phase_changed", phase)
	emit_signal("mode_changed", mode)

# Full reset for scene reloads: autoloads survive them, so stale
# phase/mode/hold state must not leak into the fresh run.
func reset() -> void:
	phase = Phase.COMBAT
	mode  = Mode.PRIMARY
	_cycle_pressed = false
	_cycle_fired   = false
	_hold_timer    = 0.0
	_held_slots.clear()
	_last_chord_fired = []
	Engine.time_scale = 1.0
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

func _check_chord() -> void:
	var now := Time.get_ticks_msec() / 1000.0
	var recent: Array = []
	for slot in _held_slots:
		if now - _held_slots[slot] <= CHORD_WINDOW:
			recent.append(slot)
	recent.sort()
	if recent.size() < 2:
		return
	for chord in CHORDS:
		if recent == chord and _last_chord_fired != chord:
			_last_chord_fired = (chord as Array).duplicate()
			emit_signal("chord_pressed", (chord as Array).duplicate())
			return

func get_state_name() -> String:
	var p := "COMBAT"    if phase == Phase.COMBAT    else "STRATEGIC"
	var m := "PRIMARY"   if mode  == Mode.PRIMARY    else "SECONDARY"
	return "%s / %s" % [p, m]
