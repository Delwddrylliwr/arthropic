class_name InsectAI
extends Node

enum State { IDLE, RECRUITED, COMBAT, REVERT, FORAGE, DEPOSIT }

const WANDER_RADIUS    := 80.0
const WANDER_INTERVAL  := 3.0
const ATTACK_RANGE     := 40.0
const DETECT_RANGE     := 120.0
const ATTACK_COOLDOWN  := 1.2
const TELEGRAPH_DURATION := 0.8
const FORAGER_CASTE    := 2
const FORAGE_SCAN_RANGE := 600.0
const HARVEST_RANGE    := 30.0
const HARVEST_INTERVAL := 1.0
const CARRY_CAPACITY   := 8.0

var _state: int = State.IDLE
var _attack_timer: float = 0.0
var _pending_move: int = -1
var _windup_timer: float = 0.0
var _wander_target: Vector2 = Vector2.ZERO
var _wander_timer: float = 0.0
var _combat_target: CreatureBody = null
var _forage_target: ResourceNode = null
var _harvest_timer: float = 0.0
var _carrying: float = 0.0
var _colony_hub: ColonyHub = null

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
		State.FORAGE:     _tick_forage(delta)
		State.DEPOSIT:    _tick_deposit(delta)

func set_colony_origin(pos: Vector2) -> void:
	_colony_origin = pos

func set_colony_hub(hub: ColonyHub) -> void:
	_colony_hub = hub
	if hub:
		_colony_origin = hub.get_center()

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
	_clear_windup()

func _clear_windup() -> void:
	_pending_move = -1
	if _body:
		_body.cancel_telegraph()

func _tick_idle(delta: float) -> void:
	_wander_timer += delta
	if _wander_timer >= WANDER_INTERVAL:
		_wander_timer = 0.0
		_wander_target = _home_position() + Vector2(randf_range(-WANDER_RADIUS, WANDER_RADIUS),
		                                             randf_range(-WANDER_RADIUS, WANDER_RADIUS))

	_move_toward(_wander_target, delta)
	_check_for_marker()
	_check_for_enemy()
	_check_for_forage()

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
		_clear_windup()
		return
	var dist := _body.global_position.distance_to(_combat_target.global_position)
	if dist > ATTACK_RANGE:
		_move_toward(_combat_target.global_position, delta)
		return
	_body.velocity = Vector2.ZERO
	if _pending_move >= 0:
		# Mid-windup. A cancelled telegraph (stagger or a correct counter)
		# forfeits the strike but still pays the cooldown.
		if not _body.is_telegraphing():
			_pending_move = -1
			_attack_timer = ATTACK_COOLDOWN
			return
		_windup_timer -= delta
		if _windup_timer <= 0.0:
			var move := _pending_move
			_pending_move = -1
			_body.cancel_telegraph()
			_attack_timer = ATTACK_COOLDOWN
			_move_set.execute(move, _combat_target)
	elif _move_set and _attack_timer <= 0.0:
		var best := _body.anatomy.strongest_move()
		if best < 0: best = CycleResolver.BITE
		_pending_move = best
		_windup_timer = TELEGRAPH_DURATION
		# Body telegraph runs slightly longer than the windup so it can't
		# expire a frame early and read as an interrupt.
		_body.begin_telegraph(best, TELEGRAPH_DURATION + 0.2)

func _tick_revert(delta: float) -> void:
	_move_toward(_colony_origin, delta)
	if _body.global_position.distance_to(_colony_origin) < 20.0:
		_state = State.IDLE

func _tick_forage(delta: float) -> void:
	if _forage_target == null or not is_instance_valid(_forage_target) or _forage_target.is_depleted():
		_state = State.DEPOSIT if _carrying > 0.0 else State.IDLE
		_forage_target = null
		return
	# Markers and enemies still outrank gathering.
	_check_for_marker()
	_check_for_enemy()
	if _state != State.FORAGE:
		return
	var dist := _body.global_position.distance_to(_forage_target.global_position)
	if dist > HARVEST_RANGE:
		_move_toward(_forage_target.global_position, delta)
		return
	_body.velocity = Vector2.ZERO
	_harvest_timer += delta
	if _harvest_timer >= HARVEST_INTERVAL:
		_harvest_timer = 0.0
		var best := _body.anatomy.strongest_move()
		if best < 0: best = CycleResolver.BITE
		var power: float = 10.0 * _body.anatomy.get_buff(best)
		_carrying += _forage_target.harvest(best, power)
		if _carrying >= CARRY_CAPACITY:
			_state = State.DEPOSIT

func _tick_deposit(delta: float) -> void:
	_move_toward(_colony_origin, delta)
	if _body.global_position.distance_to(_colony_origin) < HARVEST_RANGE:
		if _colony_hub:
			_colony_hub.deposit_food(_carrying)
		_carrying = 0.0
		_state = State.IDLE

func _check_for_forage() -> void:
	if _body.caste_id != FORAGER_CASTE:
		return
	var best_node: ResourceNode = null
	var best_dist := FORAGE_SCAN_RANGE
	for node in get_tree().get_nodes_in_group("resource_nodes"):
		var rn := node as ResourceNode
		if rn == null or rn.is_depleted():
			continue
		var d := _body.global_position.distance_to(rn.global_position)
		if d < best_dist:
			best_dist = d
			best_node = rn
	if best_node:
		_forage_target = best_node
		_state = State.FORAGE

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
