extends Control
## Market, laid out like a store: a column of category buttons on the left and a grid of item
## cards (art, name, type, buy / sell prices, Buy, Sell and the auto-trade switch) beside it.
## Buy and sell everything with a chosen colony, and set up automated trades that run once
## after every mission. Fallen colonies pay less and charge less.

const ItemData := preload("res://data/item_data.gd")
const ColonyData := preload("res://data/colony_data.gd")
const MenuKit := preload("res://scenes/ui/menu_kit.gd")
const Icons := preload("res://scripts/icons.gd")
const TYPE_TITLES := {
	"raw": "RAW GOODS",
	"weapon": "WEAPONS",
	"defence": "LIGHTHOUSE DEFENCES",
	"crew": "CREW",
	"vehicle": "VEHICLES",
}
const TYPE_SHORT := {"raw": "RAW", "weapon": "ARMS", "defence": "DEF", "crew": "CREW", "vehicle": "VEH"}
const TYPE_COLOURS := {
	"raw": Color(0.25, 0.32, 0.2), "weapon": Color(0.32, 0.2, 0.42), "defence": Color(0.18, 0.3, 0.46),
	"crew": Color(0.42, 0.3, 0.18), "vehicle": Color(0.16, 0.4, 0.4),
}
const SECTION_ORDER: Array[String] = ["raw", "weapon", "defence", "crew", "vehicle"]

## Set before opening this scene to start on a given colony (docking from the air).
static var preselect := ""
## Scene the Back button returns to (a colony town sets this); empty means the lighthouse.
static var return_scene := ""
var _colony_ids: Array[String] = []
var _colony_pick: OptionButton
var _heading: Label
var _note: Label
var _log: Label
var _grid: GridContainer
var _categories: VBoxContainer
var _category := "raw"


func _ready() -> void:
	var content := MenuKit.chrome(self, "Market", _go_back)
	var root := VBoxContainer.new()
	root.add_theme_constant_override("separation", 8)
	content.add_child(root)

	var top := HBoxContainer.new()
	top.add_theme_constant_override("separation", 12)
	root.add_child(top)
	_heading = MenuKit.heading("", 30, Color(1, 1, 1))
	_heading.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	top.add_child(_heading)
	top.add_child(MenuKit.heading("Trade with", 18, Color(1, 1, 1, 0.7)))
	_colony_pick = OptionButton.new()
	_colony_pick.custom_minimum_size = Vector2(300, 44)
	_colony_ids = ColonyData.ids()
	_colony_pick.item_selected.connect(func(_i): _rebuild())
	top.add_child(_colony_pick)
	_fill_colonies()

	_note = MenuKit.heading("", 16, Color(1, 1, 1, 0.55))
	root.add_child(_note)

	var body := HBoxContainer.new()
	body.size_flags_vertical = Control.SIZE_EXPAND_FILL
	body.add_theme_constant_override("separation", 18)
	root.add_child(body)
	_categories = VBoxContainer.new()
	_categories.add_theme_constant_override("separation", 10)
	body.add_child(_categories)
	var scroll := ScrollContainer.new()
	scroll.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	body.add_child(scroll)
	_grid = GridContainer.new()
	_grid.columns = 5
	_grid.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_grid.add_theme_constant_override("h_separation", 12)
	_grid.add_theme_constant_override("v_separation", 12)
	scroll.add_child(_grid)

	_log = MenuKit.heading("", 15, Color(0.7, 0.85, 1.0))
	root.add_child(_log)
	_rebuild()


func _unhandled_input(event: InputEvent) -> void:
	if MenuKit.is_back(event):
		_go_back()


func _fill_colonies() -> void:
	_colony_pick.clear()
	for id in _colony_ids:
		var text := ColonyData.colony_name(id)
		if id in GameManager.fallen_colonies:
			text += " (fallen)"
		_colony_pick.add_item(text)
	if preselect != "":
		var index := _colony_ids.find(preselect)
		if index >= 0:
			_colony_pick.select(index)
		preselect = ""


func _colony() -> String:
	var index := maxi(0, _colony_pick.selected)
	return _colony_ids[index]


func _rebuild() -> void:
	MenuKit.refresh_chip(self)
	_heading.text = TYPE_TITLES[_category]
	_note.text = "%s   |   auto trades %d / %d   |   prices change with each colony; fallen ones pay less and charge less" % [
		GameManager.get_rank_name(), GameManager.trade_orders.size(), GameManager.MAX_TRADE_ORDERS,
	]
	_log.text = "\n".join(GameManager.last_trade_log) if not GameManager.last_trade_log.is_empty() else "Automated trades run once after each mission."
	for child in _categories.get_children():
		child.queue_free()
	for type in SECTION_ORDER:
		_categories.add_child(_category_button(type))
	for child in _grid.get_children():
		child.queue_free()
	var colony := _colony()
	for id in ItemData.ids_of_type(_category):
		_grid.add_child(_card(str(id), colony))


func _category_button(type: String) -> Button:
	var chosen := type == _category
	var button := Button.new()
	button.text = str(TYPE_SHORT[type])
	button.custom_minimum_size = Vector2(76, 76)
	button.add_theme_font_size_override("font_size", 17)
	button.add_theme_stylebox_override("normal", MenuKit.style(Color(1, 1, 1, 0.12) if chosen else Color(0, 0, 0, 0.4), Color(1, 1, 1, 0.95) if chosen else Color(1, 1, 1, 0.22), 2 if chosen else 1))
	button.add_theme_stylebox_override("hover", MenuKit.style(Color(1, 1, 1, 0.12), Color(1, 1, 1, 0.7)))
	button.add_theme_stylebox_override("pressed", MenuKit.style(Color(1, 1, 1, 0.14), Color(1, 1, 1, 0.95), 2))
	button.tooltip_text = str(TYPE_TITLES[type]).capitalize()
	button.pressed.connect(func():
		_category = type
		_rebuild())
	return button


func _card(id: String, colony: String) -> Control:
	var owned: int = GameManager.inventory.get(id, 0)
	var need := ItemData.min_rank(id)
	var type := str(ItemData.get_item(id)["type"])
	var locked := GameManager.rank_index < need
	var card := PanelContainer.new()
	card.custom_minimum_size = Vector2(196, 0)
	card.add_theme_stylebox_override("panel", MenuKit.style(Color(0, 0, 0, 0.45), Color(1, 1, 1, 0.22)))
	if locked:
		card.modulate = Color(1, 1, 1, 0.6)
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 6)
	card.add_child(box)

	var art := PanelContainer.new()
	art.custom_minimum_size = Vector2(0, 124)
	art.add_theme_stylebox_override("panel", MenuKit.style(TYPE_COLOURS[type], Color(0, 0, 0, 0), 0))
	var texture := Icons.get_icon(id)
	if texture != null:
		var icon := TextureRect.new()
		icon.texture = texture
		icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		icon.modulate = Color(1, 1, 1, 0.92)
		icon.custom_minimum_size = Vector2(0, 108)
		art.add_child(icon)
	else:
		var initial := MenuKit.heading(ItemData.item_name(id).left(1), 48, Color(1, 1, 1, 0.8))
		initial.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		initial.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		art.add_child(initial)
	box.add_child(art)

	var name_label := MenuKit.heading(ItemData.item_name(id), 18, Color(1, 1, 1))
	name_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	name_label.custom_minimum_size = Vector2(0, 46)
	box.add_child(name_label)
	var sub := "Owned x%d" % owned
	if locked:
		sub = "Use: %s" % GameManager.RANK_NAMES[need]
	box.add_child(MenuKit.heading(sub, 14, Color(1, 1, 1, 0.6)))
	box.add_child(MenuKit.heading("buy %d   sell %d" % [GameManager.buy_price(id, colony), GameManager.sell_price(id, colony)], 16, MenuKit.GOLD))

	var buttons := HBoxContainer.new()
	buttons.add_theme_constant_override("separation", 6)
	var buy := _small_button("Buy", _on_buy.bind(id, colony))
	buy.disabled = GameManager.qubits < GameManager.buy_price(id, colony)
	buttons.add_child(buy)
	var sell := _small_button("Sell", _on_sell.bind(id, colony))
	sell.disabled = owned <= 0
	buttons.add_child(sell)
	box.add_child(buttons)

	var order: Dictionary = GameManager.trade_orders.get(id, {})
	var mode: String = order.get("mode", "")
	var auto_text := "Auto: off"
	if mode == "buy":
		auto_text = "Auto buy: %s" % ColonyData.colony_name(order["colony"])
	elif mode == "sell":
		auto_text = "Auto sell: %s" % ColonyData.colony_name(order["colony"])
	var auto := _small_button(auto_text, _cycle_order.bind(id, mode, colony))
	auto.clip_text = true
	auto.add_theme_font_size_override("font_size", 14)
	box.add_child(auto)
	return card


func _on_buy(id: String, colony: String) -> void:
	GameManager.buy_item(id, colony)
	_rebuild()


func _on_sell(id: String, colony: String) -> void:
	GameManager.sell_item(id, colony)
	_rebuild()


## Off -> auto-buy -> auto-sell -> off, using the colony picked at the top.
func _cycle_order(id: String, mode: String, colony: String) -> void:
	var next := "buy" if mode == "" else ("sell" if mode == "buy" else "")
	if not GameManager.set_trade_order(id, next, colony):
		_log.text = "Auto trade list is full (%d). Turn one off first." % GameManager.MAX_TRADE_ORDERS
		return
	_rebuild()


func _small_button(text: String, action: Callable) -> Button:
	var button := Button.new()
	button.text = text
	button.custom_minimum_size = Vector2(0, 38)
	button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	button.pressed.connect(action)
	return button


func _go_back() -> void:
	var target := return_scene if return_scene != "" else "res://scenes/interior/lighthouse_interior.tscn"
	return_scene = ""
	SceneLoader.go(target)
