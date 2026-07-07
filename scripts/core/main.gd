extends Node2D

@onready var _debug_label:    Label          = $DebugOverlay/DebugLabel
@onready var _marker_radial:  MarkerRadial   = $MarkerRadial
@onready var _deposit_cursor: DepositCursor  = $DepositCursor
@onready var _pheromone_field: PheromoneField = $PheromoneField

func _ready() -> void:
	InputScheme.phase_changed.connect(_on_state_changed)
	InputScheme.mode_changed.connect(_on_state_changed)
	InputScheme.slot_pressed.connect(_on_slot_pressed)
	_refresh_label()

	await get_tree().process_frame
	_wire_scene()

func _wire_scene() -> void:
	_marker_radial.set_cursor_ref(_deposit_cursor)
	_marker_radial.set_field_ref(_pheromone_field)

	var player := get_tree().get_first_node_in_group("player") as CreatureBody
	if player:
		GameState.possess(player)
		_marker_radial.set_player_ref(player)
		_deposit_cursor.set_player_ref(player)
		player.damaged.connect(_on_player_damaged)

	var colony_hub := get_tree().get_first_node_in_group("colony_hubs") as ColonyHub
	var rally_points: RallyPoints = colony_hub.get_rally_points() if colony_hub else null
	if colony_hub:
		_deposit_cursor.set_hive_ref(colony_hub)
	if rally_points:
		rally_points.set_cursor_ref(_deposit_cursor)

	for unit in get_tree().get_nodes_in_group("colony_units"):
		var ai := unit.get_node_or_null("InsectAI") as InsectAI
		if ai:
			ai.set_marker_radial(_marker_radial)
			ai.set_pheromone_field(_pheromone_field)
			ai.set_rally_points(rally_points)
			if colony_hub:
				ai.set_colony_origin(colony_hub.global_position)

	PhaseManager.refresh_node_refs()

func _on_state_changed(_v: int) -> void:
	_refresh_label()

func _on_slot_pressed(slot: int) -> void:
	if InputScheme.phase == InputScheme.Phase.COMBAT and InputScheme.mode == InputScheme.Mode.PRIMARY:
		var body := GameState.possessed_body as CreatureBody
		if body and body.move_set:
			body.move_set.execute(slot, _nearest_hostile(body))
	_debug_label.text = InputScheme.get_state_name() + "\nSlot %d" % slot

func _on_player_damaged(_amount: float, _source: String) -> void:
	if InputScheme.phase == InputScheme.Phase.STRATEGIC:
		InputScheme.force_phase(InputScheme.Phase.COMBAT)

func _nearest_hostile(body: CreatureBody) -> CreatureBody:
	var best: CreatureBody = null
	var min_d := INF
	for node in get_tree().get_nodes_in_group("hostile_units"):
		if node is CreatureBody:
			var d := body.global_position.distance_to(node.global_position)
			if d < min_d:
				min_d = d
				best = node
	return best

func _refresh_label() -> void:
	_debug_label.text = InputScheme.get_state_name()
