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

func get_center() -> Vector2:
	return global_position

func get_caste_sim() -> CasteSim:
	return _caste_sim

func get_rally_points() -> RallyPoints:
	return _rally_points
