class_name ColonyHub
extends Node2D

signal unit_spawned(unit: CreatureBody)

const CASTE_SCENES: Array = [
	preload("res://scenes/creatures/caste_worker.tscn"),
	preload("res://scenes/creatures/caste_soldier.tscn"),
	preload("res://scenes/creatures/caste_forager.tscn"),
	preload("res://scenes/creatures/caste_guard.tscn"),
]

@export var colony_name: String = "Player Colony"
@export var initial_population: int = 12

@onready var _caste_sim:    CasteSim    = $CasteSim
@onready var _recruitment:  Recruitment = $Recruitment
@onready var _territory:    Territory   = $Territory
@onready var _rally_points: RallyPoints = $RallyPoints

func _ready() -> void:
	add_to_group("colony_hubs")
	GameState.player_colony = self
	queue_redraw()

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
