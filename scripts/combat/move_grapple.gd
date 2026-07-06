class_name MoveGrapple
extends RefCounted

const STAGGER_DURATION := 2.0

static func apply(actor: CreatureBody, target: CreatureBody, power: float) -> void:
	if target:
		target.apply_stagger(STAGGER_DURATION, true)
