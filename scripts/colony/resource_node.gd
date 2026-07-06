class_name ResourceNode
extends Node2D

@export var resource_type: String = "caterpillar"
@export var yield_amount: float = 10.0
@export var preferred_move: int = CycleResolver.STING
@export var capacity: float = 100.0

var _stored: float = 0.0

func _ready() -> void:
	_stored = capacity
	add_to_group("resource_nodes")

func harvest(move_used: int, power: float) -> float:
	var efficiency := 1.0
	if move_used == preferred_move:
		efficiency = 2.0
	var amount := minf(power * efficiency * 0.1, _stored)
	_stored -= amount
	return amount

func is_depleted() -> bool:
	return _stored <= 0.0
