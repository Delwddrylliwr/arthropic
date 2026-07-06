extends CanvasLayer

# Combat HUD: the five slot labels follow the current mode (moves in
# Primary, pheromone tools in Secondary) and a readout tracks player HP.

const MOVE_LABELS: Array[String] = [
	"[1] Bite", "[2] Grapple", "[3] Fly", "[4] Sting", "[5] Curl"]
const MARKER_LABELS: Array[String] = [
	"[1] Worker mark", "[2] Soldier mark", "[3] Forager mark",
	"[4] Guard mark", "[5] Trail on/off"]

@onready var _slots: Array[Label] = [
	$MoveBar/Slot0, $MoveBar/Slot1, $MoveBar/Slot2, $MoveBar/Slot3, $MoveBar/Slot4]
@onready var _hp_label: Label = $HpLabel
@onready var _food_label: Label = $FoodLabel

func _ready() -> void:
	InputScheme.mode_changed.connect(_on_mode_changed)
	_on_mode_changed(InputScheme.mode)

func _process(_delta: float) -> void:
	var body := GameState.possessed_body as CreatureBody
	if body and is_instance_valid(body):
		_hp_label.text = "HP %d / %d" % [ceili(body.health), ceili(body.max_health)]
	else:
		_hp_label.text = ""
	var hub := GameState.player_colony
	if hub and is_instance_valid(hub) and "food" in hub:
		_food_label.text = "Food %.0f | Upkeep %.1f" % [hub.food, hub.get_upkeep()]
	else:
		_food_label.text = ""

func _on_mode_changed(mode: int) -> void:
	var labels := MOVE_LABELS if mode == InputScheme.Mode.PRIMARY else MARKER_LABELS
	for i in range(_slots.size()):
		_slots[i].text = labels[i]
