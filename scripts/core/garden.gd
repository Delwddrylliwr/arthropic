extends Node2D

# Procedural backdrop: soil rectangle with a seeded scatter of grass tufts
# and pebbles, drawn once behind everything.

const WORLD_RECT := Rect2(-400, -300, 2200, 1400)
const SCATTER_SEED := 20260706
const TUFT_COUNT := 180
const PEBBLE_COUNT := 40

func _ready() -> void:
	z_index = -10
	queue_redraw()

func _draw() -> void:
	draw_rect(WORLD_RECT, Palette.SOIL)
	var rng := RandomNumberGenerator.new()
	rng.seed = SCATTER_SEED
	for _i in range(TUFT_COUNT):
		var p := Vector2(
			rng.randf_range(WORLD_RECT.position.x, WORLD_RECT.end.x),
			rng.randf_range(WORLD_RECT.position.y, WORLD_RECT.end.y))
		var g := Palette.GRASS
		g.a = rng.randf_range(0.4, 0.9)
		draw_circle(p, rng.randf_range(3.0, 9.0), g)
	for _i in range(PEBBLE_COUNT):
		var p := Vector2(
			rng.randf_range(WORLD_RECT.position.x, WORLD_RECT.end.x),
			rng.randf_range(WORLD_RECT.position.y, WORLD_RECT.end.y))
		draw_circle(p, rng.randf_range(2.0, 6.0), Palette.PEBBLE)
