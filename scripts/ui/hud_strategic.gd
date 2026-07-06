extends CanvasLayer

# Live view of the 4-caste x 5-slot anatomy grid. Cells populate from
# AnatomyConfig and the cursor tracks its caste/slot selection.

const ROW_NAMES: Array[String] = ["Bite", "Grapple", "Fly", "Sting", "Curl"]
const COLOR_CURSOR   := Color(1.0, 0.9, 0.3)
const COLOR_ASSIGNED := Color(0.7, 0.95, 0.7)
const COLOR_EMPTY    := Color(0.6, 0.6, 0.6)

var _config: AnatomyConfig = null
var _status_timer := 0.0

@onready var _grid: GridContainer = $Panel/VBox/CasteGrid
@onready var _status: Label = $Panel/VBox/StatusLabel

func _ready() -> void:
	# AnatomyConfig lives under Main; both are ready before the first frame.
	await get_tree().process_frame
	_config = get_tree().get_first_node_in_group("anatomy_config") as AnatomyConfig
	if _config:
		_config.config_changed.connect(_on_config_changed)
		_config.selection_changed.connect(func(_c: int, _s: int) -> void: _refresh_all())
	_refresh_all()

func _process(delta: float) -> void:
	if not visible:
		return
	_status_timer += delta
	if _status_timer >= 0.5:
		_status_timer = 0.0
		_refresh_status()

func _on_config_changed(_caste: int, _slot: int, _part: AnatomyPartResource) -> void:
	_refresh_all()

func _refresh_all() -> void:
	if _config == null:
		return
	for slot in range(AnatomyConfig.SLOT_COUNT):
		for caste in range(AnatomyConfig.CASTE_COUNT):
			var cell := _cell(slot, caste)
			if cell == null:
				continue
			var part := _config.get_assignment(caste, slot)
			cell.text = part.display_name if part else "—"
			var is_cursor: bool = (caste == _config.get_selected_caste()
					and slot == _config.get_selected_slot())
			if is_cursor:
				cell.add_theme_color_override("font_color", COLOR_CURSOR)
				cell.text = "> " + cell.text
			else:
				cell.add_theme_color_override("font_color",
						COLOR_ASSIGNED if part else COLOR_EMPTY)
	_refresh_status()

func _refresh_status() -> void:
	if _status == null:
		return
	var hub := GameState.player_colony
	if hub == null or not hub.has_method("get_caste_sim"):
		_status.text = ""
		return
	var sim: CasteSim = hub.get_caste_sim()
	var parts := PackedStringArray()
	var names := ["Workers", "Soldiers", "Foragers", "Guards"]
	for c in range(CasteSim.CASTE_COUNT):
		parts.append("%s: %d" % [names[c], sim.get_count(c)])
	var line := " | ".join(parts)
	if "food" in hub:
		line += "  ||  Food: %.0f" % hub.food
	_status.text = line

func _cell(slot: int, caste: int) -> Label:
	return _grid.get_node_or_null("%sC%d" % [ROW_NAMES[slot], caste]) as Label
