class_name CreatureVisual
extends Node2D

# Procedural placeholder body: colored disc + heading notch + health arc,
# with state overlays (stagger, pin, poison, curl flash) read from the
# parent CreatureBody every frame.

@export var body_color: Color = Color.WHITE
@export var radius: float = 12.0
@export var is_player: bool = false

var _body: CreatureBody = null
var _time: float = 0.0

func _ready() -> void:
	_body = get_parent() as CreatureBody

func _process(delta: float) -> void:
	_time += delta
	queue_redraw()

func _draw() -> void:
	if is_player:
		draw_circle(Vector2.ZERO, radius * 1.8, Palette.PLAYER_HALO)

	draw_circle(Vector2.ZERO, radius, body_color)
	draw_arc(Vector2.ZERO, radius, 0.0, TAU, 24, Palette.OUTLINE, 2.0)

	if _body == null:
		return

	# Heading notch from current velocity.
	if _body.velocity.length_squared() > 1.0:
		var dir := _body.velocity.normalized()
		draw_line(dir * radius * 0.4, dir * radius * 1.3, Palette.OUTLINE, 3.0)

	# Health arc along the top of the body.
	var frac: float = clampf(_body.health / _body.max_health, 0.0, 1.0)
	if frac < 1.0:
		draw_arc(Vector2.ZERO, radius + 4.0, -PI / 2.0 - PI * frac,
				-PI / 2.0 + PI * frac, 16, Palette.HEALTH_ARC, 2.5)

	# Telegraph tell: fast-pulsing ring + glyph dot in the incoming move's
	# color, so the player can pick the counter before the strike lands.
	if _body.is_telegraphing():
		var move: int = _body.get_telegraph_move()
		if move >= 0 and move < Palette.MOVE_COLORS.size():
			var tell: Color = Palette.MOVE_COLORS[move]
			tell.a = 0.4 + 0.6 * (0.5 + 0.5 * sin(_time * 16.0))
			draw_arc(Vector2.ZERO, radius + 6.0, 0.0, TAU, 24, tell, 3.5)
			draw_circle(Vector2(0, -radius - 12.0), 5.0, tell)

	# Cocoon shell while channeling/molting.
	if _body.is_channeling:
		draw_arc(Vector2.ZERO, radius * 0.8, 0.0, TAU, 20, Palette.CURL_RING, 5.0)

	if _body.is_staggered():
		draw_circle(Vector2.ZERO, radius, Palette.STAGGER_WASH)
	if _body.is_pinned():
		var r := radius * 0.7
		draw_line(Vector2(-r, -r), Vector2(r, r), Palette.PIN_MARK, 3.0)
		draw_line(Vector2(-r, r), Vector2(r, -r), Palette.PIN_MARK, 3.0)
	if _body.is_poisoned():
		var pulse := 0.5 + 0.5 * sin(_time * 8.0)
		var rim := Palette.POISON_RIM
		rim.a = 0.3 + 0.5 * pulse
		draw_arc(Vector2.ZERO, radius + 2.0, 0.0, TAU, 24, rim, 3.0)

	# Brief flash after acting; Curl reads as a shell ring, others tint.
	var flash: float = _body.get_action_flash()
	if flash > 0.0:
		var action: int = _body.get_current_action()
		if action == CycleResolver.CURL:
			var ring := Palette.CURL_RING
			ring.a = flash
			draw_arc(Vector2.ZERO, radius * 0.7, 0.0, TAU, 20, ring, 4.0)
		elif action >= 0 and action < Palette.MOVE_COLORS.size():
			var tint: Color = Palette.MOVE_COLORS[action]
			tint.a = flash * 0.6
			draw_circle(Vector2.ZERO, radius * 0.6, tint)
