class_name PredatorAI
extends Node

const PATROL_RADIUS   := 200.0
const PATROL_INTERVAL := 5.0
const DETECT_RANGE    := 150.0
const ATTACK_RANGE    :=  40.0
const ATTACK_COOLDOWN := 1.2

enum State { PATROL, CHASE, ATTACK }

var _state: int = State.PATROL
var _attack_timer: float = 0.0
var _patrol_origin: Vector2 = Vector2.ZERO
var _patrol_target: Vector2 = Vector2.ZERO
var _patrol_timer: float = 0.0
var _target: CreatureBody = null

var _body: CreatureBody = null
var _move_set: MoveSet = null

func _ready() -> void:
	_body     = get_parent() as CreatureBody
	_move_set = _body.move_set if _body else null
	_patrol_origin = _body.global_position if _body else Vector2.ZERO
	_new_patrol_target()

func _physics_process(delta: float) -> void:
	_attack_timer = maxf(0.0, _attack_timer - delta)
	if not _body or _body.is_staggered():
		return
	match _state:
		State.PATROL: _tick_patrol(delta)
		State.CHASE:  _tick_chase(delta)
		State.ATTACK: _tick_attack(delta)

func _tick_patrol(delta: float) -> void:
	_patrol_timer += delta
	if _patrol_timer >= PATROL_INTERVAL:
		_patrol_timer = 0.0
		_new_patrol_target()
	_move_toward(_patrol_target, delta)
	_detect_prey()

func _tick_chase(delta: float) -> void:
	if not _target or not is_instance_valid(_target):
		_state = State.PATROL
		return
	_move_toward(_target.global_position, delta)
	if _body.global_position.distance_to(_target.global_position) < ATTACK_RANGE:
		_state = State.ATTACK
	_detect_prey()

func _tick_attack(delta: float) -> void:
	if not _target or not is_instance_valid(_target):
		_state = State.PATROL
		return
	_body.velocity = Vector2.ZERO
	if _move_set and _attack_timer <= 0.0:
		_attack_timer = ATTACK_COOLDOWN
		var best := _body.anatomy.strongest_move()
		if best < 0: best = CycleResolver.BITE
		_move_set.execute(best, _target)
	if _body.global_position.distance_to(_target.global_position) > ATTACK_RANGE:
		_state = State.CHASE

func _detect_prey() -> void:
	for node in get_tree().get_nodes_in_group("colony_units"):
		var prey := node as CreatureBody
		if prey == null:
			continue
		if _body.global_position.distance_to(prey.global_position) < DETECT_RANGE:
			_target = prey
			_state = State.CHASE
			return

func _move_toward(target: Vector2, _delta: float) -> void:
	if not _body:
		return
	var dir := _body.global_position.direction_to(target)
	_body.velocity = dir * _body.speed

func _new_patrol_target() -> void:
	_patrol_target = _patrol_origin + Vector2(
		randf_range(-PATROL_RADIUS, PATROL_RADIUS),
		randf_range(-PATROL_RADIUS, PATROL_RADIUS)
	)
