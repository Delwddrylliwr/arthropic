extends Node

func _physics_process(_delta: float) -> void:
	var body := GameState.possessed_body as CreatureBody
	if not body:
		return
	# Only free-move in COMBAT / PRIMARY. In SECONDARY the direction keys float
	# the deposit cursor instead, and STRATEGIC has no player movement.
	if InputScheme.phase != InputScheme.Phase.COMBAT or InputScheme.mode != InputScheme.Mode.PRIMARY:
		body.velocity = Vector2.ZERO
		return
	if body.is_pinned():
		return
	var dir := Input.get_vector("move_left", "move_right", "move_up", "move_down")
	body.velocity = dir * body.speed
