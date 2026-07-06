class_name ColonyHub
extends Node2D

@export var colony_name: String = "Player Colony"

@onready var _caste_sim:    CasteSim    = $CasteSim
@onready var _recruitment:  Recruitment = $Recruitment
@onready var _territory:    Territory   = $Territory
@onready var _rally_points: RallyPoints = $RallyPoints

func _ready() -> void:
	add_to_group("colony_hubs")
	GameState.player_colony = self
	queue_redraw()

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
