extends Node2D

# Visual-only nest for the hostile cluster; rivals patrol around it but it
# has no colony sim of its own (see build plan decision D2).

func _ready() -> void:
	add_to_group("rival_nests")
	queue_redraw()

func _draw() -> void:
	draw_circle(Vector2.ZERO, 38.0, Palette.RIVAL_MOUND)
	draw_circle(Vector2.ZERO, 26.0, Palette.RIVAL_MOUND.lightened(0.15))
	draw_circle(Vector2(0, 6), 9.0, Palette.OUTLINE)
