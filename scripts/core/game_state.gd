extends Node

var player_colony: Node = null
var possessed_body: Node = null

func possess(body: Node) -> void:
	possessed_body = body

func release_possession() -> void:
	possessed_body = null

func is_possessing() -> bool:
	return possessed_body != null
