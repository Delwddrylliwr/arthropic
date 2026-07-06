class_name InsectAI
extends Node

enum State { IDLE, RECRUITED, COMBAT, REVERT }

const WANDER_RADIUS    := 80.0
const WANDER_INTERVAL  := 3.0
const ATTACK_RANGE     := 40.0
const DETECT_RANGE     := 120.0
const ATTACK_COOLDOWN  := 1.2

var _state: int = State.IDLE
var _attack_timer: float = 0.0
var _wander_target: Vector2 = Vector2.ZERO
var _wander_timer: float = 0.0
var _combat_target: CreatureBody = null

var _body: CreatureBody = null
var _move_set: MoveSet = null
var _colony_origin: Vector2 = Vector2.ZERO
var _marker_radial: MarkerRadial = null
var _rally_points: RallyPoints = null

func _ready() -> void:
	_body     = get_parent() as CreatureBody
	_move_set = _body.move_set if _body else null

func _physics_process(delta: float) -> void:
	_attack_timer = maxf(0.0, _attack_timer - delta)
	if not _body or _body.is_staggered():
		return
	match _state:
		State.IDLE:       _tick_idle(delta)
		State.RECRUITED:  _tick_recruited(delta)
		State.COMBAT:     _tick_combat(delta)
		State.REVERT:     _tick_revert(delta)

func set_colony_origin(pos: Vector2) -> void:
	_colony_origin = pos

func set_marker_radial(mr: MarkerRadial) -> void:
	_marker_radial = mr

func set_rally_points(rp: RallyPoints) -> void:
	_rally_points = rp

# Where this unit idles: a strategic pheromone bias if one is standing for
# its caste, otherwise the colony itself. Reversion ignores the bias.
func _home_position() -> Vector2:
	if _rally_points and _rally_points.has_bias(_body.caste_id):
		return _rally_points.get_caste_bias(_body.caste_id)
	return _colony_origin

func order_revert() -> void:
	_state = State.REVERT
	_combat_target = null

func _tick_idle(delta: float) -> void:
	_wander_timer += delta
	if _wander_timer >= WANDER_INTERVAL:
		_wander_timer = 0.0
		_wander_target = _home_position() + Vector2(randf_range(-WANDER_RADIUS, WANDER_RADIUS),
		                                             randf_range(-WANDER_RADIUS, WANDER_RADIUS))

	_move_toward(_wander_target, delta)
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
		if _move_set and _attack_timer <= 0.0:
			_attack_timer = ATTACK_COOLDOWN
			var best := _body.anatomy.strongest_move()
			if best < 0: best = CycleResolver.BITE
			_move_set.execute(best, _combat_target)

func _tick_revert(delta: float) -> void:
	_move_toward(_colony_origin, delta)
	if _body.global_position.distance_to(_colony_origin) < 20.0:
		_state = State.IDLE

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

func _move_toward(target: Vector2, _delta: float) -> void:
	if not _body:
		return
	var dir := (_body.global_position.direction_to(target))
	_body.velocity = dir * _body.speed
