class_name MoveSting
extends RefCounted

const TICK_COUNT    := 5
const TICK_INTERVAL := 1.0

static func apply(actor: CreatureBody, target: CreatureBody, power: float) -> void:
	if target:
		target.apply_poison(power, TICK_COUNT, TICK_INTERVAL)
