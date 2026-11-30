extends RefCounted
## Loans between colonies, and between the player and the colonies.
## State lives in GameManager (loans, loan_requests, loan_news, next_loan_id) so it is saved.
## A loan: {id, lender, borrower, principal, rate, due, late}. lender and borrower are a
## colony id or "player". `due` counts missions (won or lost) until repayment.
## Repayment = principal x (1 + rate). A fallen colony cannot repay: the lender loses it.

const ColonyData := preload("res://data/colony_data.gd")
const PLAYER := "player"
const MAX_COLONY_LOANS := 8
const MAX_REQUESTS := 3
const REQUEST_LIFETIME := 3  # missions an unanswered request stays open
const BORROW_RATE := 0.10
const BORROW_TERM := 4
const LATE_RATE := 0.10
const LATE_TERM := 2
const LATE_PENALTY_POINTS := 20
const NEWS_LIMIT := 14


static func owed(loan: Dictionary) -> int:
	return int(round(float(loan["principal"]) * (1.0 + float(loan["rate"]))))


static func name_of(party: String) -> String:
	return "You" if party == PLAYER else ColonyData.colony_name(party)


## How much the player may still borrow: the rank sets the ceiling.
static func borrow_limit() -> int:
	return maxi(0, (GameManager.rank_index + 1) * 1000 - total_debt())


static func total_debt() -> int:
	var sum := 0
	for loan in GameManager.loans:
		if loan["borrower"] == PLAYER:
			sum += owed(loan)
	return sum


static func total_lent() -> int:
	var sum := 0
	for loan in GameManager.loans:
		if loan["lender"] == PLAYER:
			sum += owed(loan)
	return sum


static func standing_colonies() -> Array[String]:
	var result: Array[String] = []
	for id in ColonyData.ids():
		if id not in GameManager.fallen_colonies:
			result.append(id)
	return result


# --- Player actions ---

## Lend to a colony that asked. Returns an error text, or "" on success.
static func fund_request(request_id: int) -> String:
	for i in GameManager.loan_requests.size():
		var request: Dictionary = GameManager.loan_requests[i]
		if int(request["id"]) != request_id:
			continue
		if request["borrower"] in GameManager.fallen_colonies:
			GameManager.loan_requests.remove_at(i)
			return "That colony has fallen."
		if not GameManager.spend_qubits(int(request["amount"])):
			return "Not enough qubits."
		_add_loan(PLAYER, str(request["borrower"]), int(request["amount"]), float(request["rate"]), int(request["term"]))
		GameManager.loan_requests.remove_at(i)
		return ""
	return "That request is gone."


## Borrow from a standing colony, up to the rank ceiling.
static func borrow(colony_id: String, amount: int) -> String:
	if colony_id in GameManager.fallen_colonies:
		return "That colony has fallen."
	if amount <= 0:
		return "Pick an amount."
	if amount > borrow_limit():
		return "Over your limit (%d qubits)." % borrow_limit()
	GameManager.add_qubits(amount)
	_add_loan(colony_id, PLAYER, amount, BORROW_RATE, BORROW_TERM)
	return ""


## Pay a loan off early (the full amount owed).
static func repay(loan_id: int) -> String:
	for i in GameManager.loans.size():
		var loan: Dictionary = GameManager.loans[i]
		if int(loan["id"]) != loan_id or loan["borrower"] != PLAYER:
			continue
		if not GameManager.spend_qubits(owed(loan)):
			return "Not enough qubits."
		GameManager.loans.remove_at(i)
		_news("You repaid %s: %d qubits." % [name_of(loan["lender"]), owed(loan)])
		return ""
	return "Loan not found."


# --- Each mission ---

## Called after every mission. Ages loans, settles the ones that are due, and lets the
## colonies make new loans and requests among themselves.
static func tick() -> void:
	var still_open: Array[Dictionary] = []
	for loan in GameManager.loans:
		loan["due"] = int(loan["due"]) - 1
		if int(loan["due"]) > 0:
			still_open.append(loan)
		else:
			var rolled := _settle(loan)
			if not rolled.is_empty():
				still_open.append(rolled)
	GameManager.loans = still_open

	# Age and expire requests.
	var kept: Array[Dictionary] = []
	for request in GameManager.loan_requests:
		request["age"] = int(request["age"]) + 1
		if int(request["age"]) <= REQUEST_LIFETIME and request["borrower"] not in GameManager.fallen_colonies:
			kept.append(request)
	GameManager.loan_requests = kept

	_colony_deals()
	_new_requests()


## Returns a replacement loan if the debt rolls over, otherwise an empty dictionary.
static func _settle(loan: Dictionary) -> Dictionary:
	var due := owed(loan)
	var lender: String = loan["lender"]
	var borrower: String = loan["borrower"]
	if borrower == PLAYER:
		var paid := mini(GameManager.qubits, due)
		if paid > 0:
			GameManager.spend_qubits(paid)
		if paid >= due:
			_news("You repaid %s: %d qubits." % [name_of(lender), due])
			return {}
		var left := due - paid
		GameManager.remove_points(LATE_PENALTY_POINTS)
		GameManager.add_radio_entry("Debt overdue: %s" % name_of(lender),
			"You could not cover %d qubits owed to %s. %d was paid, the rest rolls over at a penalty rate, and the colonies noticed (-%d points)." % [due, name_of(lender), paid, LATE_PENALTY_POINTS])
		_news("Your debt to %s rolled over: %d qubits left." % [name_of(lender), left])
		return {"id": loan["id"], "lender": lender, "borrower": PLAYER, "principal": left, "rate": LATE_RATE, "due": LATE_TERM, "late": true}
	if borrower in GameManager.fallen_colonies:
		if lender == PLAYER:
			GameManager.add_radio_entry("Loan defaulted: %s" % name_of(borrower),
				"%s fell before it could repay your loan. %d qubits are lost unless you can win it back." % [name_of(borrower), due])
		_news("%s defaulted on a loan from %s (%d)." % [name_of(borrower), name_of(lender), due])
		return {}
	if lender == PLAYER:
		GameManager.add_qubits(due)
		GameManager.add_radio_entry("Loan repaid: %s" % name_of(borrower),
			"%s repaid %d qubits, including %d interest." % [name_of(borrower), due, due - int(loan["principal"])])
		_news("%s repaid you %d qubits." % [name_of(borrower), due])
	else:
		_news("%s repaid %s %d qubits." % [name_of(borrower), name_of(lender), due])
	return {}


static func _colony_deals() -> void:
	var colony_loans := 0
	for loan in GameManager.loans:
		if loan["lender"] != PLAYER and loan["borrower"] != PLAYER:
			colony_loans += 1
	if colony_loans >= MAX_COLONY_LOANS or randf() > 0.6:
		return
	var standing := standing_colonies()
	if standing.size() < 2:
		return
	standing.shuffle()
	var amount := 200 + 50 * (randi() % 27)
	var rate := 0.05 + 0.01 * (randi() % 11)
	var term := 3 + randi() % 4
	_add_loan(standing[0], standing[1], amount, rate, term)
	_news("%s lent %s %d qubits at %d%%." % [name_of(standing[0]), name_of(standing[1]), amount, int(round(rate * 100.0))])


static func _new_requests() -> void:
	var asking: Array[String] = []
	for request in GameManager.loan_requests:
		asking.append(str(request["borrower"]))
	var tries := 0
	while GameManager.loan_requests.size() < MAX_REQUESTS and tries < 6:
		tries += 1
		if randf() > 0.55:
			continue
		var standing := standing_colonies()
		standing.shuffle()
		for id in standing:
			if id in asking:
				continue
			asking.append(id)
			GameManager.loan_requests.append({
				"id": _next_id(), "borrower": id,
				"amount": 300 + 100 * (randi() % 16),
				"rate": 0.06 + 0.01 * (randi() % 10),
				"term": 3 + randi() % 3, "age": 0,
			})
			break


static func _add_loan(lender: String, borrower: String, amount: int, rate: float, term: int) -> void:
	GameManager.loans.append({"id": _next_id(), "lender": lender, "borrower": borrower,
		"principal": amount, "rate": rate, "due": term, "late": false})


static func _next_id() -> int:
	GameManager.next_loan_id += 1
	return GameManager.next_loan_id


static func _news(text: String) -> void:
	GameManager.loan_news.push_front(text)
	while GameManager.loan_news.size() > NEWS_LIMIT:
		GameManager.loan_news.pop_back()


# --- Save helpers (JSON turns ints into floats, so rebuild cleanly) ---

static func clean_loans(raw: Variant) -> Array[Dictionary]:
	var result: Array[Dictionary] = []
	if typeof(raw) != TYPE_ARRAY:
		return result
	for entry in raw:
		if typeof(entry) != TYPE_DICTIONARY:
			continue
		result.append({"id": int(entry.get("id", 0)), "lender": str(entry.get("lender", "")), "borrower": str(entry.get("borrower", "")),
			"principal": int(entry.get("principal", 0)), "rate": float(entry.get("rate", 0.1)),
			"due": int(entry.get("due", 1)), "late": bool(entry.get("late", false))})
	return result


static func clean_requests(raw: Variant) -> Array[Dictionary]:
	var result: Array[Dictionary] = []
	if typeof(raw) != TYPE_ARRAY:
		return result
	for entry in raw:
		if typeof(entry) != TYPE_DICTIONARY:
			continue
		result.append({"id": int(entry.get("id", 0)), "borrower": str(entry.get("borrower", "")),
			"amount": int(entry.get("amount", 0)), "rate": float(entry.get("rate", 0.1)),
			"term": int(entry.get("term", 3)), "age": int(entry.get("age", 0))})
	return result
