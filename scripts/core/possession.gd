extends Node

signal possession_changed(new_body: Node)

func possess(body: Node) -> void:
	GameState.possess(body)
	emit_signal("possession_changed", body)

func release() -> void:
	GameState.release_possession()
	emit_signal("possession_changed", null)
