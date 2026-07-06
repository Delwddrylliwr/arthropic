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
	queue_redraw()

func _draw() -> void:
	var frac: float = clampf(_stored / capacity, 0.0, 1.0)
	var col: Color = Palette.BERRY if frac > 0.0 else Palette.BERRY_EMPTY
	draw_circle(Vector2.ZERO, 8.0 + 14.0 * frac, col)
	draw_arc(Vector2.ZERO, 8.0 + 14.0 * frac, 0.0, TAU, 20, Palette.OUTLINE, 1.5)
	# Hint which move harvests this node best.
	draw_circle(Vector2(0, -4), 4.0, Palette.MOVE_COLORS[preferred_move])

func harvest(move_used: int, power: float) -> float:
	var efficiency := 1.0
	if move_used == preferred_move:
		efficiency = 2.0
	var amount := minf(power * efficiency * 0.1, _stored)
	_stored -= amount
	queue_redraw()
	return amount

func is_depleted() -> bool:
	return _stored <= 0.0
