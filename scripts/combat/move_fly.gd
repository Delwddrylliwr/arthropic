class_name MoveFly
extends RefCounted

const STAGGER_DURATION := 1.5

static func apply(actor: CreatureBody, target: CreatureBody, power: float) -> void:
	if target:
		target.apply_stagger(STAGGER_DURATION, false)
	# Reposition actor away from target (burst evasive movement)
	if actor and target:
		var away := (actor.global_position - target.global_position).normalized()
		actor.velocity = away * 200.0
