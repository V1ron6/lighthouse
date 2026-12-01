extends Control
## Loans desk. Colonies lend to each other (shown in the ledger) and ask the player for
## loans; the player can also borrow. Repayment is principal plus interest, due in missions.

const LoanSystem := preload("res://scripts/loan_system.gd")
const ColonyData := preload("res://data/colony_data.gd")
const MenuBackdrop := preload("res://scenes/ui/menu_backdrop.gd")
const Icons := preload("res://scripts/icons.gd")
const BACK_SCENE := "res://scenes/interior/lighthouse_interior.tscn"

var _header: Label
var _message: Label
var _list: VBoxContainer
var _colony_pick: OptionButton
var _amount: HSlider
var _amount_label: Label
var _colony_ids: Array[String] = []


func _ready() -> void:
	MenuBackdrop.add_to(self)
	var margin := MarginContainer.new()
	margin.set_anchors_preset(Control.PRESET_FULL_RECT)
	for side in ["left", "right", "top", "bottom"]:
		margin.add_theme_constant_override("margin_" + side, 24)
	add_child(margin)
	var root := VBoxContainer.new()
	root.add_theme_constant_override("separation", 10)
	margin.add_child(root)

	_header = Label.new()
	_header.add_theme_font_size_override("font_size", 26)
	root.add_child(_header)

	var scroll := ScrollContainer.new()
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	root.add_child(scroll)
	_list = VBoxContainer.new()
	_list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_list.add_theme_constant_override("separation", 8)
	scroll.add_child(_list)

	_message = Label.new()
	_message.modulate = Color(1.0, 0.8, 0.4)
	root.add_child(_message)
	var back := Button.new()
	back.text = "Back"
	back.icon = Icons.get_icon("back")
	back.custom_minimum_size = Vector2(0, 64)
	back.pressed.connect(func(): get_tree().change_scene_to_file(BACK_SCENE))
	root.add_child(back)

	EventBus.qubits_changed.connect(func(_q): _refresh())
	_refresh()


func _refresh() -> void:
	_header.text = "LOANS   |   %d qubits   |   You owe %d   |   Owed to you %d   |   Borrow limit %d" % [
		GameManager.qubits, LoanSystem.total_debt(), LoanSystem.total_lent(), LoanSystem.borrow_limit()]
	for child in _list.get_children():
		child.queue_free()

	_section("LOAN REQUESTS  (a colony asks you for a loan)")
	if GameManager.loan_requests.is_empty():
		_note("No requests right now. New ones arrive after each mission.")
	for request in GameManager.loan_requests:
		var repay := int(round(float(request["amount"]) * (1.0 + float(request["rate"]))))
		var text := "%s asks for %d qubits at %d%% interest, repaying %d after %d missions." % [
			ColonyData.colony_name(request["borrower"]), request["amount"], int(round(float(request["rate"]) * 100.0)), repay, request["term"]]
		var id := int(request["id"])
		_row(text, "Lend", func(): _act(LoanSystem.fund_request(id)))

	_section("YOUR LOANS")
	var mine := 0
	for loan in GameManager.loans:
		if loan["lender"] == LoanSystem.PLAYER:
			mine += 1
			_note("You lent %s %d qubits. They repay %d in %d missions." % [
				LoanSystem.name_of(loan["borrower"]), loan["principal"], LoanSystem.owed(loan), loan["due"]])
		elif loan["borrower"] == LoanSystem.PLAYER:
			mine += 1
			var id := int(loan["id"])
			var late := " (OVERDUE, penalty rate)" if loan["late"] else ""
			_row("You owe %s %d qubits, due in %d missions%s." % [
				LoanSystem.name_of(loan["lender"]), LoanSystem.owed(loan), loan["due"], late], "Repay now", func(): _act(LoanSystem.repay(id)))
	if mine == 0:
		_note("You have no loans.")

	_section("BORROW FROM A COLONY  (%d%% interest, due in %d missions)" % [int(round(LoanSystem.BORROW_RATE * 100.0)), LoanSystem.BORROW_TERM])
	_borrow_row()

	_section("COLONY LEDGER  (loans between colonies)")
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
		_section("RECENT NEWS")
		for line in GameManager.loan_news:
			_note(line)


func _borrow_row() -> void:
	var box := HBoxContainer.new()
	box.add_theme_constant_override("separation", 12)
	_list.add_child(box)
	_colony_pick = OptionButton.new()
	_colony_ids.clear()
	for id in LoanSystem.standing_colonies():
		_colony_pick.add_item(ColonyData.colony_name(id))
		_colony_ids.append(id)
	_colony_pick.custom_minimum_size = Vector2(220, 48)
	box.add_child(_colony_pick)
	var limit := LoanSystem.borrow_limit()
	_amount = HSlider.new()
	_amount.min_value = 100
	_amount.max_value = maxi(100, limit)
	_amount.step = 50
	_amount.value = mini(500, maxi(100, limit))
	_amount.custom_minimum_size = Vector2(300, 24)
	_amount.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	box.add_child(_amount)
	_amount_label = Label.new()
	_amount_label.custom_minimum_size = Vector2(300, 0)
	box.add_child(_amount_label)
	_amount.value_changed.connect(func(_v): _update_amount_label())
	_update_amount_label()
	var button := Button.new()
	button.text = "Borrow"
	button.custom_minimum_size = Vector2(140, 48)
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


func _section(text: String) -> void:
	var label := Label.new()
	label.text = text
	label.add_theme_font_size_override("font_size", 24)
	label.modulate = Color(0.3, 0.88, 1.0)
	_list.add_child(label)


func _note(text: String) -> void:
	var label := Label.new()
	label.text = text
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	label.add_theme_font_size_override("font_size", 19)
	_list.add_child(label)


func _row(text: String, button_text: String, action: Callable) -> void:
	var box := HBoxContainer.new()
	box.add_theme_constant_override("separation", 12)
	_list.add_child(box)
	var label := Label.new()
	label.text = text
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	label.add_theme_font_size_override("font_size", 19)
	box.add_child(label)
	var button := Button.new()
	button.text = button_text
	button.custom_minimum_size = Vector2(150, 48)
	button.pressed.connect(action)
	box.add_child(button)
