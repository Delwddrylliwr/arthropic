class_name ColonyHub
extends Node2D

signal unit_spawned(unit: CreatureBody)
signal food_changed(amount: float)

const UPKEEP_INTERVAL   := 5.0
const UPKEEP_FOOD_SCALE := 0.05
const STARVATION_DAMAGE := 2.0
const RESPAWN_INTERVAL  := 10.0
const RESPAWN_FOOD_COST := 15.0

const CASTE_SCENES: Array = [
	preload("res://scenes/creatures/caste_worker.tscn"),
	preload("res://scenes/creatures/caste_soldier.tscn"),
	preload("res://scenes/creatures/caste_forager.tscn"),
	preload("res://scenes/creatures/caste_guard.tscn"),
]

@export var colony_name: String = "Player Colony"
@export var initial_population: int = 12
@export var food: float = 30.0

var _anatomy_config: AnatomyConfig = null
var _upkeep_timer: float = 0.0
var _respawn_timer: float = 0.0

@onready var _caste_sim:    CasteSim    = $CasteSim
@onready var _recruitment:  Recruitment = $Recruitment
@onready var _territory:    Territory   = $Territory
@onready var _rally_points: RallyPoints = $RallyPoints

func _ready() -> void:
	add_to_group("colony_hubs")
	GameState.player_colony = self
	queue_redraw()

func _process(delta: float) -> void:
	_upkeep_timer += delta
	if _upkeep_timer >= UPKEEP_INTERVAL:
		_upkeep_timer = 0.0
		_tick_upkeep()
	_respawn_timer += delta
	if _respawn_timer >= RESPAWN_INTERVAL:
		_respawn_timer = 0.0
		_tick_respawn()

func set_anatomy_config(cfg: AnatomyConfig) -> void:
	_anatomy_config = cfg

func deposit_food(amount: float) -> void:
	if amount <= 0.0:
		return
	food += amount
	emit_signal("food_changed", food)

func get_upkeep() -> float:
	if _anatomy_config == null:
		return 0.0
	return _caste_sim.get_upkeep_cost(_anatomy_config)

# Anatomy-laden castes cost more to sustain; an empty larder hurts a random
# unit each tick, so an over-built colony starves without foragers working.
func _tick_upkeep() -> void:
	var cost := get_upkeep() * UPKEEP_FOOD_SCALE
	food = maxf(0.0, food - cost)
	emit_signal("food_changed", food)
	if food <= 0.0:
		var units := get_tree().get_nodes_in_group("colony_units").filter(
			func(n: Node) -> bool: return n is CreatureBody and (n as CreatureBody).caste_id >= 0)
		if not units.is_empty():
			(units.pick_random() as CreatureBody).take_damage(STARVATION_DAMAGE, "starvation")

func _tick_respawn() -> void:
	if food < RESPAWN_FOOD_COST or _caste_sim.get_total() >= initial_population:
		return
	# Refill whichever caste is furthest below its target ratio.
	var best_caste := 0
	var best_deficit := -INF
	for c in range(CasteSim.CASTE_COUNT):
		var deficit := _caste_sim.get_ratio(c) * initial_population - _caste_sim.get_count(c)
		if deficit > best_deficit:
			best_deficit = deficit
			best_caste = c
	food -= RESPAWN_FOOD_COST
	emit_signal("food_changed", food)
	_spawn_unit(best_caste)

func spawn_initial_population() -> void:
	var remaining := initial_population
	for caste_id in range(CasteSim.CASTE_COUNT):
		var count := roundi(_caste_sim.get_ratio(caste_id) * initial_population)
		count = mini(count, remaining)
		for _i in range(count):
			_spawn_unit(caste_id)
		remaining -= count
	# Rounding remainder goes to workers.
	for _i in range(remaining):
		_spawn_unit(0)

func _spawn_unit(caste_id: int) -> CreatureBody:
	var unit: CreatureBody = CASTE_SCENES[caste_id].instantiate()
	var angle := randf() * TAU
	var dist := randf_range(60.0, 140.0)
	unit.position = position + Vector2.from_angle(angle) * dist
	get_parent().add_child(unit)
	_caste_sim.set_count(caste_id, _caste_sim.get_count(caste_id) + 1)
	unit.died.connect(func() -> void:
		_caste_sim.set_count(caste_id, _caste_sim.get_count(caste_id) - 1))
	emit_signal("unit_spawned", unit)
	return unit

func _draw() -> void:
	# Faint ring showing where distance-decay reversion maxes out.
	draw_arc(Vector2.ZERO, Recruitment.MAX_RANGE, 0.0, TAU, 64, Palette.NEST_RING, 6.0)
	draw_circle(Vector2.ZERO, 42.0, Palette.NEST_MOUND)
	draw_circle(Vector2.ZERO, 30.0, Palette.NEST_MOUND.lightened(0.15))
	draw_circle(Vector2(0, 6), 10.0, Palette.OUTLINE)

func get_center() -> Vector2:
	return global_position

func get_caste_sim() -> CasteSim:
	return _caste_sim

func get_recruitment() -> Recruitment:
	return _recruitment

func get_rally_points() -> RallyPoints:
	return _rally_points
