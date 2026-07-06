extends Node2D

const CAMERA_FOLLOW_RATE := 8.0
const PLAYER_ATTACK_RANGE := 90.0

@onready var _debug_label:    Label        = $DebugOverlay/DebugLabel
@onready var _game_over_label: Label       = $DebugOverlay/GameOverLabel
@onready var _marker_radial:  MarkerRadial = $MarkerRadial
@onready var _camera:         Camera2D     = $Camera2D
@onready var _anatomy_config: AnatomyConfig = $AnatomyConfig

var _colony_hub: ColonyHub = null
var _game_over := false

func _ready() -> void:
	InputScheme.phase_changed.connect(_on_state_changed)
	InputScheme.mode_changed.connect(_on_state_changed)
	InputScheme.slot_pressed.connect(_on_slot_pressed)
	_anatomy_config.config_changed.connect(_on_config_changed)
	_refresh_label()

	await get_tree().process_frame
	_wire_scene()

func _wire_scene() -> void:
	var player := get_tree().get_first_node_in_group("player") as CreatureBody
	if player:
		GameState.possess(player)
		_marker_radial.set_player_ref(player)
		player.damaged.connect(_on_player_damaged)
		player.died.connect(_end_game.bind(false))
		_camera.global_position = player.global_position
		_camera.zoom = Vector2.ONE

	for node in get_tree().get_nodes_in_group("hostile_units"):
		if node is CreatureBody:
			(node as CreatureBody).died.connect(_on_hostile_died)

	_colony_hub = get_tree().get_first_node_in_group("colony_hubs") as ColonyHub
	if _colony_hub:
		_colony_hub.set_anatomy_config(_anatomy_config)
		_colony_hub.get_recruitment().set_marker_radial(_marker_radial)
		_colony_hub.unit_spawned.connect(_wire_unit)
		_colony_hub.spawn_initial_population()
	for unit in get_tree().get_nodes_in_group("colony_units"):
		if unit is CreatureBody:
			_wire_unit(unit)

	PhaseManager.refresh_node_refs()

func _wire_unit(unit: CreatureBody) -> void:
	var ai := unit.get_node_or_null("InsectAI") as InsectAI
	if ai:
		ai.set_marker_radial(_marker_radial)
		if _colony_hub:
			ai.set_colony_hub(_colony_hub)
			ai.set_rally_points(_colony_hub.get_rally_points())
	if unit.caste_id >= 0:
		unit.set_configured_parts(_anatomy_config.get_parts_for_caste(unit.caste_id))

func _on_config_changed(caste_id: int, _slot: int, _part: AnatomyPartResource) -> void:
	for node in get_tree().get_nodes_in_group("colony_units"):
		var unit := node as CreatureBody
		if unit and unit.caste_id == caste_id:
			unit.set_configured_parts(_anatomy_config.get_parts_for_caste(caste_id))

func _process(delta: float) -> void:
	var body := GameState.possessed_body as Node2D
	if body and is_instance_valid(body):
		var t := 1.0 - exp(-CAMERA_FOLLOW_RATE * delta)
		_camera.global_position = _camera.global_position.lerp(body.global_position, t)

func _on_state_changed(_v: int) -> void:
	_refresh_label()

func _on_slot_pressed(slot: int) -> void:
	if _game_over:
		_restart()
		return
	if InputScheme.phase == InputScheme.Phase.COMBAT and InputScheme.mode == InputScheme.Mode.PRIMARY:
		var body := GameState.possessed_body as CreatureBody
		if body and body.move_set:
			body.move_set.execute(slot, _nearest_hostile(body))
	_debug_label.text = InputScheme.get_state_name() + "\nSlot %d" % slot

func _on_hostile_died() -> void:
	# The dying body leaves its group on free; check after that settles.
	_check_victory.call_deferred()

func _check_victory() -> void:
	if _game_over:
		return
	for node in get_tree().get_nodes_in_group("hostile_units"):
		if node is CreatureBody and not node.is_queued_for_deletion():
			return
	_end_game(true)

func _end_game(won: bool) -> void:
	if _game_over:
		return
	_game_over = true
	_game_over_label.text = ("VICTORY — the garden is yours\n" if won
			else "DEFEAT — your essence scatters\n") + "press any slot key to restart"
	_game_over_label.show()

func _restart() -> void:
	InputScheme.reset()
	GameState.reset()
	get_tree().reload_current_scene()

func _on_player_damaged(_amount: float, _source: String) -> void:
	if InputScheme.phase == InputScheme.Phase.STRATEGIC:
		InputScheme.force_phase(InputScheme.Phase.COMBAT)

func _nearest_hostile(body: CreatureBody) -> CreatureBody:
	var best: CreatureBody = null
	var min_d := INF
	for node in get_tree().get_nodes_in_group("hostile_units"):
		if node is CreatureBody:
			var d := body.global_position.distance_to(node.global_position)
			if d < min_d and d <= PLAYER_ATTACK_RANGE:
				min_d = d
				best = node
	return best

func _refresh_label() -> void:
	_debug_label.text = InputScheme.get_state_name()
