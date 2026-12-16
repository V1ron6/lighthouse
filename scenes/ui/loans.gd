extends Control
## Loans desk, in the same frame as the Market: a summary column on the left (your qubits, what
## you owe, what you are owed, your borrow limit) and cards on the right: requests from colonies,
## your own loans, borrowing, the ledger between colonies and the news. Repayment is principal plus
## interest, due in missions.

const LoanSystem := preload("res://scripts/loan_system.gd")
const ColonyData := preload("res://data/colony_data.gd")
const MenuKit := preload("res://scenes/ui/menu_kit.gd")
const BACK_SCENE := "res://scenes/interior/lighthouse_interior.tscn"
const RED := Color(1.0, 0.45, 0.35)
const GREEN := Color(0.55, 1.0, 0.65)

var _message: Label
var _list: VBoxContainer
var _tiles := {}  # name -> value Label
var _colony_pick: OptionButton
var _amount: HSlider
var _amount_label: Label
var _colony_ids: Array[String] = []


func _ready() -> void:
	var content := MenuKit.chrome(self, "Loans", _go_back)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 24)
	content.add_child(row)

	var left := VBoxContainer.new()
	left.custom_minimum_size = Vector2(250, 0)
	left.add_theme_constant_override("separation", 10)
	row.add_child(left)
	left.add_child(MenuKit.heading("LOANS", 32, Color(1, 1, 1)))
	left.add_child(MenuKit.heading("Colonies lend to each other and to you.", 15, Color(1, 1, 1, 0.55)))
	for tile in ["Qubits", "You owe", "Owed to you", "Borrow limit"]:
		left.add_child(_stat_tile(tile))
	_message = MenuKit.heading("", 17, Color(1.0, 0.8, 0.4))
	_message.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	left.add_child(_message)

	var scroll := ScrollContainer.new()
	scroll.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	row.add_child(scroll)
	_list = VBoxContainer.new()
	_list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_list.add_theme_constant_override("separation", 8)
	scroll.add_child(_list)

	EventBus.qubits_changed.connect(func(_q): _refresh())
	_refresh()


func _stat_tile(title: String) -> Control:
	var panel := PanelContainer.new()
	panel.add_theme_stylebox_override("panel", MenuKit.style(Color(0, 0, 0, 0.4), Color(1, 1, 1, 0.2), 1))
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 0)
	panel.add_child(box)
	box.add_child(MenuKit.heading(title.to_upper(), 13, Color(1, 1, 1, 0.55)))
	var value := MenuKit.heading("0", 26, Color(1, 1, 1))
	box.add_child(value)
	_tiles[title] = value
	return panel


func _refresh() -> void:
	MenuKit.refresh_chip(self)
	var owe := LoanSystem.total_debt()
	(_tiles["Qubits"] as Label).text = str(GameManager.qubits)
	(_tiles["You owe"] as Label).text = str(owe)
	(_tiles["You owe"] as Label).modulate = RED if owe > 0 else Color(1, 1, 1)
	(_tiles["Owed to you"] as Label).text = str(LoanSystem.total_lent())
	(_tiles["Borrow limit"] as Label).text = str(LoanSystem.borrow_limit())
	for child in _list.get_children():
		child.queue_free()

	_section("LOAN REQUESTS", "A colony asks you for a loan")
	if GameManager.loan_requests.is_empty():
		_note("No requests right now. New ones arrive after each mission.")
	for request in GameManager.loan_requests:
		var repay := int(round(float(request["amount"]) * (1.0 + float(request["rate"]))))
		var id := int(request["id"])
		_card("%s asks for %d qubits" % [ColonyData.colony_name(request["borrower"]), request["amount"]],
			"%d%% interest. They repay %d after %d missions." % [int(round(float(request["rate"]) * 100.0)), repay, request["term"]],
			MenuKit.CYAN, "Lend", func(): _act(LoanSystem.fund_request(id)))

	_section("YOUR LOANS", "What you lent and what you owe")
	var mine := 0
	for loan in GameManager.loans:
		if loan["lender"] == LoanSystem.PLAYER:
			mine += 1
			_card("Lent to %s: %d qubits" % [LoanSystem.name_of(loan["borrower"]), loan["principal"]],
				"They repay %d in %d missions." % [LoanSystem.owed(loan), loan["due"]], GREEN)
		elif loan["borrower"] == LoanSystem.PLAYER:
			mine += 1
			var id := int(loan["id"])
			var late := "  OVERDUE, penalty rate." if loan["late"] else ""
			_card("You owe %s %d qubits" % [LoanSystem.name_of(loan["lender"]), LoanSystem.owed(loan)],
				"Due in %d missions.%s" % [loan["due"], late], RED, "Repay now", func(): _act(LoanSystem.repay(id)))
	if mine == 0:
		_note("You have no loans.")

	_section("BORROW", "%d%% interest, due in %d missions" % [int(round(LoanSystem.BORROW_RATE * 100.0)), LoanSystem.BORROW_TERM])
	_borrow_card()

	_section("COLONY LEDGER", "Loans between colonies")
	var shown := 0
	for loan in GameManager.loans:
		if loan["lender"] != LoanSystem.PLAYER and loan["borrower"] != LoanSystem.PLAYER:
			shown += 1
			_note("%s lent %s %d at %d%%, due in %d missions." % [
				LoanSystem.name_of(loan["lender"]), LoanSystem.name_of(loan["borrower"]),
				loan["principal"], int(round(float(loan["rate"]) * 100.0)), loan["due"]])
	if shown == 0:
		_note("No loans between colonies at the moment.")
	if not GameManager.loan_news.is_empty():
		_section("RECENT NEWS", "")
		for line in GameManager.loan_news:
			_note(line)


func _borrow_card() -> void:
	var panel := PanelContainer.new()
	panel.add_theme_stylebox_override("panel", MenuKit.style(Color(0, 0, 0, 0.4), Color(1, 1, 1, 0.2), 1))
	_list.add_child(panel)
	var box := HBoxContainer.new()
	box.add_theme_constant_override("separation", 14)
	panel.add_child(box)
	_colony_pick = OptionButton.new()
	_colony_ids.clear()
	for id in LoanSystem.standing_colonies():
		_colony_pick.add_item(ColonyData.colony_name(id))
		_colony_ids.append(id)
	_colony_pick.custom_minimum_size = Vector2(200, 44)
	box.add_child(_colony_pick)
	var limit := LoanSystem.borrow_limit()
	_amount = HSlider.new()
	_amount.min_value = 100
	_amount.max_value = maxi(100, limit)
	_amount.step = 50
	_amount.value = mini(500, maxi(100, limit))
	_amount.custom_minimum_size = Vector2(240, 24)
	_amount.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_amount.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	box.add_child(_amount)
	_amount_label = MenuKit.heading("", 17, Color(1, 1, 1, 0.85))
	_amount_label.custom_minimum_size = Vector2(210, 0)
	box.add_child(_amount_label)
	_amount.value_changed.connect(func(_v): _update_amount_label())
	_update_amount_label()
	var button := _button("Borrow")
	button.disabled = limit < 100 or _colony_ids.is_empty()
	button.pressed.connect(func():
		if _colony_pick.selected >= 0:
			_act(LoanSystem.borrow(_colony_ids[_colony_pick.selected], int(_amount.value))))
	box.add_child(button)


func _update_amount_label() -> void:
	var amount := int(_amount.value)
	_amount_label.text = "%d qubits, repay %d" % [amount, int(round(amount * (1.0 + LoanSystem.BORROW_RATE)))]


func _act(error: String) -> void:
	_message.text = error
	if error == "":
		GameManager.save_game()
	_refresh()


func _section(text: String, sub: String) -> void:
	var gap := Control.new()
	gap.custom_minimum_size = Vector2(0, 6)
	_list.add_child(gap)
	var box := HBoxContainer.new()
	box.add_theme_constant_override("separation", 12)
	_list.add_child(box)
	box.add_child(MenuKit.heading(text, 22, Color(1, 1, 1)))
	if sub != "":
		var note := MenuKit.heading(sub, 15, Color(1, 1, 1, 0.5))
		note.size_flags_vertical = Control.SIZE_SHRINK_END
		box.add_child(note)


func _note(text: String) -> void:
	var label := MenuKit.heading(text, 16, Color(1, 1, 1, 0.65))
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_list.add_child(label)


func _button(text: String) -> Button:
	var button := Button.new()
	button.text = text
	button.custom_minimum_size = Vector2(130, 44)
	button.add_theme_font_size_override("font_size", 18)
	button.add_theme_stylebox_override("normal", MenuKit.style(Color(1, 1, 1, 0.08), Color(1, 1, 1, 0.55), 1))
	button.add_theme_stylebox_override("hover", MenuKit.style(Color(1, 1, 1, 0.2), Color(1, 1, 1, 0.95), 2))
	button.add_theme_stylebox_override("pressed", MenuKit.style(Color(1, 1, 1, 0.3), Color(1, 1, 1, 1.0), 2))
	return button


## A loan card: coloured stripe, title and detail, and an optional button on the right.
func _card(title: String, detail: String, stripe: Color, button_text: String = "", action: Callable = Callable()) -> void:
	var panel := PanelContainer.new()
	var style := MenuKit.style(Color(0, 0, 0, 0.4), Color(1, 1, 1, 0.2), 1)
	style.border_width_left = 6
	style.border_color = stripe
	panel.add_theme_stylebox_override("panel", style)
	_list.add_child(panel)
	var box := HBoxContainer.new()
	box.add_theme_constant_override("separation", 12)
	panel.add_child(box)
	var text := VBoxContainer.new()
	text.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	text.add_theme_constant_override("separation", 2)
	box.add_child(text)
	text.add_child(MenuKit.heading(title, 20, Color(1, 1, 1)))
	var sub := MenuKit.heading(detail, 15, Color(1, 1, 1, 0.65))
	sub.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	text.add_child(sub)
	if button_text != "":
		var button := _button(button_text)
		button.pressed.connect(action)
		box.add_child(button)


func _go_back() -> void:
	SceneLoader.go(BACK_SCENE)


func _unhandled_input(event: InputEvent) -> void:
	if MenuKit.is_back(event):
		get_viewport().set_input_as_handled()
		_go_back()
