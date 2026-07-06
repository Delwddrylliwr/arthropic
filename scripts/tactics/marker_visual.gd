class_name MarkerVisual
extends Node2D

# Pulsing ground marker for pheromones. Tactical caste markers render as a
# ring sized to the recruit radius; strategic biases render as a diamond.

enum Style { TACTICAL_RING, STRATEGIC_DIAMOND }

@export var style: int = Style.TACTICAL_RING
@export var caste_color: Color = Color.WHITE
@export var radius: float = 150.0

var _time: float = 0.0

func _process(delta: float) -> void:
	_time += delta
	queue_redraw()

func _draw() -> void:
	var pulse := 0.5 + 0.5 * sin(_time * 3.0)
	var col := caste_color
	if style == Style.TACTICAL_RING:
		col.a = 0.25 + 0.35 * pulse
		draw_arc(Vector2.ZERO, radius, 0.0, TAU, 48, col, 3.0)
		col.a = 0.9
		draw_circle(Vector2.ZERO, 6.0, col)
	else:
		col.a = 0.35 + 0.25 * pulse
		var r := 14.0
		var pts := PackedVector2Array([
			Vector2(0, -r), Vector2(r, 0), Vector2(0, r), Vector2(-r, 0)])
		draw_colored_polygon(pts, col)
		draw_arc(Vector2.ZERO, radius, 0.0, TAU, 48, Color(col, 0.12), 2.0)
