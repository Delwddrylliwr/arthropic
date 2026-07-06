class_name MoveBite
extends RefCounted

static func apply(actor: CreatureBody, target: CreatureBody, power: float) -> void:
	if target:
		target.take_damage(power, "bite")
