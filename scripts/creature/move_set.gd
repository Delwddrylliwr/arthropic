class_name MoveSet
extends Node

# Base power per move: BITE, GRAPPLE, FLY, STING, CURL
const BASE_POWER := [10.0, 0.0, 0.0, 5.0, 20.0]

const COUNTER_MULT := 1.5
const CHAIN_MULT   := 1.3

var anatomy: AnatomyParts = null
var last_move: int = -1

func _ready() -> void:
	if anatomy == null:
		anatomy = AnatomyParts.new()

func get_move_power(move: int) -> float:
	var base: float = BASE_POWER[move] if move >= 0 and move < BASE_POWER.size() else 0.0
	return base * anatomy.get_buff(move)

func execute(slot: int, target: CreatureBody = null) -> void:
	var actor := get_parent() as CreatureBody
	if actor:
		actor.set_current_action(slot)

	var power  := get_move_power(slot)
	var counter := false
	var chain   := false

	# Countering a live telegraph both punishes and interrupts the windup;
	# otherwise fall back to countering the last action. Never both.
	if target and target.is_telegraphing() and CycleResolver.overcomes(slot, target.get_telegraph_move()):
		power   *= COUNTER_MULT
		counter  = true
		target.cancel_telegraph()
	elif target and CycleResolver.overcomes(slot, target.get_current_action()):
		power   *= COUNTER_MULT
		counter  = true

	if CycleResolver.generates(last_move, slot):
		power  *= CHAIN_MULT
		chain   = true

	_dispatch(slot, power, target, actor)
	last_move = slot
	_log(slot, power, counter, chain)

func _dispatch(move: int, power: float, target: CreatureBody, actor: CreatureBody) -> void:
	match move:
		CycleResolver.BITE:    MoveBite.apply(actor, target, power)
		CycleResolver.GRAPPLE: MoveGrapple.apply(actor, target, power)
		CycleResolver.FLY:     MoveFly.apply(actor, target, power)
		CycleResolver.STING:   MoveSting.apply(actor, target, power)
		CycleResolver.CURL:    MoveCurl.apply(actor, target, power)

func _log(slot: int, power: float, counter: bool, chain: bool) -> void:
	var msg := "[%s] %.1f" % [CycleResolver.move_name(slot), power]
	if counter: msg += "  COUNTER"
	if chain:   msg += "  CHAIN"
	print(msg)
