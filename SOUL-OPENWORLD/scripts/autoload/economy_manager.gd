extends Node

signal balance_changed(new_balance: int)
signal transaction_recorded(entry: Dictionary)

const STARTING_COINS: int = 500
const MAX_HISTORY: int = 100

var soul_coins: int = STARTING_COINS
var total_earned: int = STARTING_COINS
var total_spent: int = 0
var transactions: Array = []

func reset() -> void:
	soul_coins = STARTING_COINS
	total_earned = STARTING_COINS
	total_spent = 0
	transactions.clear()
	_record_tx("income", STARTING_COINS, "Welcome Grant", "Day 1")
	balance_changed.emit(soul_coins)

func can_afford(amount: int) -> bool:
	return amount >= 0 and soul_coins >= amount

func add_money(amount: int, reason: String, day_label: String = "") -> void:
	if amount <= 0:
		return
	soul_coins += amount
	total_earned += amount
	_record_tx("income", amount, reason, day_label)
	balance_changed.emit(soul_coins)
	MissionManager.record_event("earn_total", str(total_earned), total_earned)

func spend_money(amount: int, reason: String, day_label: String = "") -> bool:
	if amount < 0:
		return false
	if amount == 0:
		return true
	if not can_afford(amount):
		return false
	soul_coins -= amount
	total_spent += amount
	_record_tx("expense", amount, reason, day_label)
	balance_changed.emit(soul_coins)
	return true

func _record_tx(tx_type: String, amount: int, reason: String, day_label: String) -> void:
	var entry := {
		"type": tx_type,
		"amount": amount,
		"reason": reason,
		"time": day_label
	}
	transactions.push_front(entry)
	if transactions.size() > MAX_HISTORY:
		transactions.resize(MAX_HISTORY)
	transaction_recorded.emit(entry)

func serialize() -> Dictionary:
	return {
		"soul_coins": soul_coins,
		"total_earned": total_earned,
		"total_spent": total_spent,
		"transactions": transactions.duplicate(true)
	}

func deserialize(data: Dictionary) -> void:
	soul_coins = int(data.get("soul_coins", STARTING_COINS))
	total_earned = int(data.get("total_earned", STARTING_COINS))
	total_spent = int(data.get("total_spent", 0))
	var tx_list: Variant = data.get("transactions", [])
	transactions = tx_list.duplicate(true) if tx_list is Array else []
	balance_changed.emit(soul_coins)
