class_name CreatureBody
extends CharacterBody2D

signal damaged(amount: float, source: String)
signal healed(amount: float)
signal died()
signal telegraph_started(move: int)

@export var max_health: float = 100.0
@export var speed: float = 100.0
@export var caste_id: int = -1
# Anatomy this body hatches with, as .tres paths (hand-editable in scenes).
@export var innate_part_paths: PackedStringArray = PackedStringArray()

var innate_parts: Array[AnatomyPartResource] = []

var health: float
var anatomy: AnatomyParts = AnatomyParts.new()
var _current_action: int = -1
var _stagger_timer: float = 0.0
var _stagger_pinned: bool = false
var _poison_ticks: int = 0
var _poison_power: float = 0.0
var _poison_interval: float = 1.0
var _poison_timer: float = 0.0
var _action_flash: float = 0.0
var _telegraph_move: int = -1
var _telegraph_timer: float = 0.0
var is_channeling: bool = false

@onready var move_set: MoveSet = $MoveSet if has_node("MoveSet") else null

func _ready() -> void:
	health = max_health
	for path in innate_part_paths:
		var part := load(path) as AnatomyPartResource
		if part:
			innate_parts.append(part)
			anatomy.absorb(part)
	if move_set:
		move_set.anatomy = anatomy

func _physics_process(delta: float) -> void:
	_tick_stagger(delta)
	_tick_poison(delta)
	_action_flash = maxf(0.0, _action_flash - delta)
	if _telegraph_timer > 0.0:
		_telegraph_timer -= delta
		if _telegraph_timer <= 0.0:
			_telegraph_move = -1
	if not is_staggered():
		move_and_slide()

# Rebuild anatomy from colony config. Innate parts absorb first so they
# anchor the diminishing-returns stack; configured parts layer on top.
func set_configured_parts(configured: Array) -> void:
	anatomy = AnatomyParts.new()
	for part in innate_parts:
		anatomy.absorb(part)
	for part: AnatomyPartResource in configured:
		anatomy.absorb(part)
	if move_set:
		move_set.anatomy = anatomy

func take_damage(amount: float, source: String = "") -> void:
	health -= amount
	emit_signal("damaged", amount, source)
	if health <= 0.0:
		health = 0.0
		emit_signal("died")
		_on_death()

func heal(amount: float) -> void:
	var cap := max_health * 0.4
	var actual := minf(amount, minf(cap, max_health - health))
	health += actual
	if actual > 0.0:
		emit_signal("healed", actual)

func apply_stagger(duration: float, pinned: bool) -> void:
	_stagger_timer = duration
	_stagger_pinned = pinned
	velocity = Vector2.ZERO
	cancel_telegraph()

# Windup before an AI strike. The tell the player reads to pick a counter;
# staggering (or a correct counter, via MoveSet) cancels it.
func begin_telegraph(move: int, duration: float) -> void:
	_telegraph_move = move
	_telegraph_timer = duration
	emit_signal("telegraph_started", move)

func cancel_telegraph() -> void:
	_telegraph_move = -1
	_telegraph_timer = 0.0

func is_telegraphing() -> bool:
	return _telegraph_move >= 0 and _telegraph_timer > 0.0

func get_telegraph_move() -> int:
	return _telegraph_move

func apply_poison(power: float, ticks: int, interval: float) -> void:
	_poison_power    = power
	_poison_ticks    = ticks
	_poison_interval = interval
	_poison_timer    = 0.0

func is_staggered() -> bool:
	return _stagger_timer > 0.0

func is_pinned() -> bool:
	return _stagger_pinned and is_staggered()

func is_poisoned() -> bool:
	return _poison_ticks > 0

func get_action_flash() -> float:
	return _action_flash

func get_current_action() -> int:
	return _current_action

func set_current_action(action: int) -> void:
	_current_action = action
	_action_flash = 1.0

func _tick_stagger(delta: float) -> void:
	if _stagger_timer > 0.0:
		_stagger_timer -= delta
		if _stagger_timer <= 0.0:
			_stagger_timer  = 0.0
			_stagger_pinned = false

func _tick_poison(delta: float) -> void:
	if _poison_ticks <= 0:
		return
	_poison_timer += delta
	if _poison_timer >= _poison_interval:
		_poison_timer -= _poison_interval
		take_damage(_poison_power, "sting")
		_poison_ticks -= 1

func _on_death() -> void:
	queue_free()
