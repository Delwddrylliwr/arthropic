extends Node

signal possession_changed(new_body: Node)

var player_colony: Node = null
var possessed_body: Node = null

func possess(body: Node) -> void:
	possessed_body = body
	emit_signal("possession_changed", possessed_body)

func release_possession() -> void:
	possessed_body = null
	emit_signal("possession_changed", null)

func is_possessing() -> bool:
	return possessed_body != null

func reset() -> void:
	player_colony = null
	possessed_body = null
