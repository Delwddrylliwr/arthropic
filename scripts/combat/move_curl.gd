class_name MoveCurl
extends RefCounted

static func apply(actor: CreatureBody, _target: CreatureBody, power: float) -> void:
	if actor:
		actor.heal(power)
