class_name Territory
extends Node

signal contact_resolved(friendly_count: int, hostile_count: int, friendly_losses: int, hostile_losses: int)

const CONTACT_CHECK_INTERVAL := 3.0

var _contact_timer: float = 0.0

func _process(delta: float) -> void:
	_contact_timer += delta
	if _contact_timer >= CONTACT_CHECK_INTERVAL:
		_contact_timer = 0.0
		_resolve_contacts()

func _resolve_contacts() -> void:
	var friendlies := get_tree().get_nodes_in_group("colony_units")
	var hostiles   := get_tree().get_nodes_in_group("hostile_units")

	for f_node in friendlies:
		var f := f_node as CreatureBody
		if f == null:
			continue
		for h_node in hostiles:
			var h := h_node as CreatureBody
			if h == null:
				continue
			if f.global_position.distance_to(h.global_position) < 60.0:
				_resolve_pair(f, h)

func _resolve_pair(friendly: CreatureBody, hostile: CreatureBody) -> void:
	var f_move := friendly.anatomy.strongest_move()
	var h_move := hostile.anatomy.strongest_move()

	if f_move < 0: f_move = 0
	if h_move < 0: h_move = 0

	var f_power := friendly.move_set.get_move_power(f_move) if friendly.move_set else 5.0
	var h_power := hostile.move_set.get_move_power(h_move) if hostile.move_set else 5.0

	if CycleResolver.overcomes(f_move, h_move):
		f_power *= 1.5
	elif CycleResolver.overcomes(h_move, f_move):
		h_power *= 1.5

	hostile.take_damage(f_power * 0.5, "territory")
	friendly.take_damage(h_power * 0.5, "territory")
