# Headless boot + wiring smoke test. Run from the project root with a
# local Godot 4 binary:
#
#   godot --headless -s tools/smoke_test.gd
#
# Loads the main scene, steps the tree, and asserts the core-loop wiring
# from the prototype build plan. Exits 0 on success, 1 on any failure.
extends SceneTree

var _failures: PackedStringArray = []

func _initialize() -> void:
	var main_scene: PackedScene = load("res://scenes/main.tscn")
	var main := main_scene.instantiate()
	root.add_child(main)
	current_scene = main
	_run.call_deferred()

func _run() -> void:
	# Let main._wire_scene (deferred a frame) and spawning settle.
	for _i in range(10):
		await process_frame

	var colony_units := get_nodes_in_group("colony_units")
	var hostiles := get_nodes_in_group("hostile_units")
	_check(colony_units.size() == 13,
		"expected 13 colony_units (player + 12 spawned), got %d" % colony_units.size())
	_check(hostiles.size() == 4,
		"expected 4 hostile_units, got %d" % hostiles.size())

	var hub := get_first_node_in_group("colony_hubs") as ColonyHub
	_check(hub != null, "no colony hub found")
	if hub:
		_check(hub.get_caste_sim().get_total() == 12,
			"CasteSim total should be 12, got %d" % hub.get_caste_sim().get_total())

	var player := get_first_node_in_group("player") as CreatureBody
	_check(player != null, "no player found")
	_check(GameState.possessed_body == player, "player not possessed")

	var camera := get_first_node_in_group("main_camera") as Camera2D
	if camera and player:
		_check(camera.global_position.distance_to(player.global_position) < 5.0,
			"camera not snapped to player")

	_check(get_nodes_in_group("resource_nodes").size() == 5,
		"expected 5 resource nodes, got %d" % get_nodes_in_group("resource_nodes").size())

	# Anatomy config drive-through: select caste 1, step to row 2 (Fly),
	# cycle a part in, and confirm a live soldier picked it up.
	var config := get_first_node_in_group("anatomy_config") as AnatomyConfig
	_check(config != null, "no anatomy config found")
	if config:
		InputScheme.force_phase(InputScheme.Phase.STRATEGIC)
		InputScheme._on_slot_button(1)  # select soldier caste
		InputScheme._on_slot_button(1)  # re-press: row -> Grapple
		InputScheme._on_slot_button(1)  # re-press: row -> Fly
		InputScheme._on_slot_button(4)  # cycle part into (soldier, Fly)
		_check(config.get_assignment(1, 2) != null, "part not assigned to caste 1 slot 2")
		await process_frame
		for node in get_nodes_in_group("colony_units"):
			var unit := node as CreatureBody
			if unit and unit.caste_id == 1:
				_check(unit.anatomy.get_buff(2) > 1.0,
					"soldier Fly buff not applied (got %f)" % unit.anatomy.get_buff(2))
				break
		InputScheme.force_phase(InputScheme.Phase.COMBAT)

	# Food economy: deposit and confirm the signal-backed counter moves.
	if hub:
		var before: float = hub.food
		hub.deposit_food(5.0)
		_check(hub.food == before + 5.0, "deposit_food did not raise food")

	# Stretch A: telegraph lifecycle + counter-interrupt.
	var rival: CreatureBody = null
	for node in get_nodes_in_group("hostile_units"):
		if node is CreatureBody:
			rival = node
			break
	if rival and player:
		rival.begin_telegraph(CycleResolver.GRAPPLE, 2.0)
		_check(rival.is_telegraphing(), "begin_telegraph did not register")
		_check(rival.get_telegraph_move() == CycleResolver.GRAPPLE,
			"telegraph move mismatch")
		# Bite overcomes Grapple: countering must interrupt the windup.
		player.move_set.execute(CycleResolver.BITE, rival)
		_check(not rival.is_telegraphing(), "correct counter did not interrupt telegraph")
		# Stagger must also cancel a telegraph.
		rival.begin_telegraph(CycleResolver.STING, 2.0)
		rival.apply_stagger(0.5, false)
		_check(not rival.is_telegraphing(), "stagger did not cancel telegraph")

	# Stretch B: chord detection.
	var chords_seen: Array = []
	InputScheme.chord_pressed.connect(func(slots: Array) -> void: chords_seen.append(slots))
	var now := Time.get_ticks_msec() / 1000.0
	InputScheme._held_slots = {0: now, 3: now}
	InputScheme._check_chord()
	_check(chords_seen == [[0, 3]], "Bite+Sting chord did not fire (got %s)" % [chords_seen])
	InputScheme._held_slots.clear()
	InputScheme._last_chord_fired = []

	# Stretch B: library unlock gating.
	var slot0_names: Array = AnatomyPartLib.get_parts_for_slot(0).map(
		func(p: AnatomyPartResource) -> String: return p.display_name)
	_check(not "Mandibles" in slot0_names,
		"Mandibles should start locked (got %s)" % [slot0_names])
	var mandibles := load("res://resources/anatomy_parts/mandibles.tres") as AnatomyPartResource
	AnatomyPartLib.unlock(mandibles)
	slot0_names = AnatomyPartLib.get_parts_for_slot(0).map(
		func(p: AnatomyPartResource) -> String: return p.display_name)
	_check("Mandibles" in slot0_names, "unlock() did not surface Mandibles")

	# Stretch B: tactical slow-mo.
	InputScheme.force_phase(InputScheme.Phase.COMBAT)
	InputScheme._on_cycle_tap()  # -> COMBAT/SECONDARY
	_check(is_equal_approx(Engine.time_scale, 0.5),
		"tactical mode should slow time to 0.5 (got %f)" % Engine.time_scale)
	InputScheme.reset()
	_check(is_equal_approx(Engine.time_scale, 1.0),
		"reset should restore time scale (got %f)" % Engine.time_scale)

	if _failures.is_empty():
		print("SMOKE TEST PASSED")
		quit(0)
	else:
		for f in _failures:
			push_error("SMOKE FAIL: " + f)
		print("SMOKE TEST FAILED (%d)" % _failures.size())
		quit(1)

func _check(cond: bool, msg: String) -> void:
	if not cond:
		_failures.append(msg)
