class_name InsectAI
extends Node

enum State { IDLE, RECRUITED, COMBAT, REVERT, FORAGE, RETURN, FLEE }

const WANDER_RADIUS    := 80.0    # fallback when no colony dispersion is set
const WANDER_INTERVAL  := 3.0
const ATTACK_RANGE     := 40.0
const DETECT_RANGE     := 120.0

const FORAGER_CASTE    := 2
const FORAGE_SENSE     := 260.0   # how far a forager will notice a resource
const HARVEST_RANGE    := 22.0
const HOME_RANGE       := 20.0
const FLEE_HEALTH_FRAC := 0.35    # flee when health drops below this fraction

const DEPOSIT_INTERVAL := 0.25
const TRAIL_INTENSITY  := 0.4
const FOOD_INTENSITY   := 1.2
const ALARM_INTENSITY  := 1.6

const FOOD_FOLLOW_BIAS := 0.5     # how strongly idle foragers track food trails

var _state: int = State.IDLE
var _wander_target: Vector2 = Vector2.ZERO
var _wander_timer: float = 0.0
var _combat_target: CreatureBody = null

var _body: CreatureBody = null
var _move_set: MoveSet = null
var _colony_origin: Vector2 = Vector2.ZERO
var _marker_radial: MarkerRadial = null
var _field: PheromoneField = null
var _rally_points: RallyPoints = null

var _carrying_food: bool = false
var _target_resource: ResourceNode = null
var _deposit_timer: float = 0.0

func _ready() -> void:
	_body     = get_parent() as CreatureBody
	_move_set = _body.move_set if _body else null
	if _body:
		_body.damaged.connect(_on_body_damaged)

func _physics_process(delta: float) -> void:
	if not _body or _body.is_staggered():
		return
	match _state:
		State.IDLE:       _tick_idle(delta)
		State.RECRUITED:  _tick_recruited(delta)
		State.COMBAT:     _tick_combat(delta)
		State.REVERT:     _tick_revert(delta)
		State.FORAGE:     _tick_forage(delta)
		State.RETURN:     _tick_return(delta)
		State.FLEE:       _tick_flee(delta)
	_deposit_pheromone(delta)

func set_colony_origin(pos: Vector2) -> void:
	_colony_origin = pos

func set_marker_radial(mr: MarkerRadial) -> void:
	_marker_radial = mr

func set_pheromone_field(field: PheromoneField) -> void:
	_field = field

func set_rally_points(rp: RallyPoints) -> void:
	_rally_points = rp

func order_revert() -> void:
	if _state == State.FLEE or _state == State.RETURN:
		return
	_state = State.REVERT
	_combat_target = null

func _tick_idle(delta: float) -> void:
	# Foragers hunt for food, and preferentially follow existing food trails.
	if _body.caste_id == FORAGER_CASTE and not _carrying_food:
		var res := _nearest_resource()
		if res:
			_target_resource = res
			_state = State.FORAGE
			return

	_wander_timer += delta
	if _wander_timer >= WANDER_INTERVAL:
		_wander_timer = 0.0
		_wander_target = _colony_origin + Vector2(randf_range(-_rove_radius(), _rove_radius()),
		                                           randf_range(-_rove_radius(), _rove_radius()))

	var target := _wander_target
	# Blend in the local food-trail gradient so idle foragers reinforce paths.
	if _field and _body.caste_id == FORAGER_CASTE:
		var grad := _field.gradient_at(_body.global_position, PheromoneField.Kind.FOOD)
		if grad != Vector2.ZERO:
			target = _body.global_position + grad * _rove_radius()
			target = _wander_target.lerp(target, FOOD_FOLLOW_BIAS)

	_move_toward(target, delta)
	_check_for_marker()
	_check_for_enemy()

func _tick_recruited(delta: float) -> void:
	if not _marker_radial or not _marker_radial.has_caste_marker(_body.caste_id):
		_state = State.IDLE
		return
	var target_pos := _marker_radial.get_caste_marker_pos(_body.caste_id)
	_move_toward(target_pos, delta)
	_check_for_enemy()

func _tick_combat(delta: float) -> void:
	if not _combat_target or not is_instance_valid(_combat_target):
		_state = State.IDLE
		_combat_target = null
		return
	var dist := _body.global_position.distance_to(_combat_target.global_position)
	if dist > ATTACK_RANGE:
		_move_toward(_combat_target.global_position, delta)
	else:
		_body.velocity = Vector2.ZERO
		if _move_set:
			var best := _body.anatomy.strongest_move()
			if best < 0: best = CycleResolver.BITE
			_move_set.execute(best, _combat_target)

func _tick_revert(delta: float) -> void:
	_move_toward(_colony_origin, delta)
	if _body.global_position.distance_to(_colony_origin) < HOME_RANGE:
		_state = State.IDLE

func _tick_forage(delta: float) -> void:
	if not _target_resource or not is_instance_valid(_target_resource) or _target_resource.is_depleted():
		_target_resource = null
		_state = State.IDLE
		return
	var rpos := _target_resource.global_position
	if _body.global_position.distance_to(rpos) > HARVEST_RANGE:
		_move_toward(rpos, delta)
	else:
		_body.velocity = Vector2.ZERO
		var best := _body.anatomy.strongest_move()
		if best < 0: best = CycleResolver.STING
		var power := _move_set.get_move_power(best) if _move_set else 5.0
		_target_resource.harvest(best, power)
		_carrying_food = true
		_state = State.RETURN

func _tick_return(delta: float) -> void:
	_move_toward(_colony_origin, delta)
	if _body.global_position.distance_to(_colony_origin) < HOME_RANGE:
		_carrying_food = false
		_deliver_food()
		_state = State.IDLE

func _tick_flee(delta: float) -> void:
	# Retreat to the hive (safety), laying an alarm trail on the way.
	_move_toward(_colony_origin, delta)
	if _body.global_position.distance_to(_colony_origin) < HOME_RANGE:
		_state = State.IDLE

func _deposit_pheromone(delta: float) -> void:
	if not _field:
		return
	if _body.velocity.length() < 1.0:
		return
	_deposit_timer += delta
	if _deposit_timer < DEPOSIT_INTERVAL:
		return
	_deposit_timer = 0.0
	var intensity := TRAIL_INTENSITY
	var kind := PheromoneField.Kind.TRAIL
	if _state == State.FLEE:
		intensity = ALARM_INTENSITY
		kind = PheromoneField.Kind.ALARM
	elif _state == State.RETURN and _carrying_food:
		intensity = FOOD_INTENSITY
		kind = PheromoneField.Kind.FOOD
	_field.deposit(_body.global_position, intensity, kind)

func _deliver_food() -> void:
	# Hook point: the colony has no food store yet, so delivery currently just
	# completes the forage loop (the forager returns idle and heads out again).
	# When an economy sink exists, credit it here via the colony hub.
	pass

func _nearest_resource() -> ResourceNode:
	var best: ResourceNode = null
	var min_d := FORAGE_SENSE
	for node in get_tree().get_nodes_in_group("resource_nodes"):
		var res := node as ResourceNode
		if res == null or res.is_depleted():
			continue
		var d := _body.global_position.distance_to(res.global_position)
		if d < min_d:
			min_d = d
			best = res
	return best

func _check_for_marker() -> void:
	if not _marker_radial:
		return
	if _marker_radial.has_caste_marker(_body.caste_id):
		var mpos := _marker_radial.get_caste_marker_pos(_body.caste_id)
		if _body.global_position.distance_to(mpos) < MarkerRadial.RECRUIT_RADIUS:
			_state = State.RECRUITED

func _check_for_enemy() -> void:
	for node in get_tree().get_nodes_in_group("hostile_units"):
		var enemy := node as CreatureBody
		if enemy == null:
			continue
		if _body.global_position.distance_to(enemy.global_position) < DETECT_RANGE:
			_combat_target = enemy
			_state = State.COMBAT
			return

func _on_body_damaged(_amount: float, _source: String) -> void:
	if not _body:
		return
	# When badly hurt, break off and flee home, dropping an alarm trail.
	if _body.health <= _body.max_health * FLEE_HEALTH_FRAC:
		_state = State.FLEE
		_combat_target = null

func _rove_radius() -> float:
	if _rally_points:
		return _rally_points.get_dispersion_radius()
	return WANDER_RADIUS

func _move_toward(target: Vector2, _delta: float) -> void:
	if not _body:
		return
	var dir := (_body.global_position.direction_to(target))
	_body.velocity = dir * _body.speed
