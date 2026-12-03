extends Node

signal inventory_changed

# Dictionary of item_id -> quantity (int)
var owned_items: Dictionary = {}

func reset() -> void:
	owned_items.clear()
	inventory_changed.emit()

func add_item(item_id: String, qty: int = 1) -> void:
	if qty <= 0:
		return
	owned_items[item_id] = int(owned_items.get(item_id, 0)) + qty
	inventory_changed.emit()

func remove_item(item_id: String, qty: int = 1) -> bool:
	var current: int = int(owned_items.get(item_id, 0))
	if current < qty:
		return false
	var next_qty := current - qty
	if next_qty <= 0:
		owned_items.erase(item_id)
	else:
		owned_items[item_id] = next_qty
	inventory_changed.emit()
	return true

func get_quantity(item_id: String) -> int:
	return int(owned_items.get(item_id, 0))

func has_item(item_id: String) -> bool:
	return get_quantity(item_id) > 0

func get_items_by_category(category: String) -> Array:
	var result: Array = []
	for item_id in owned_items.keys():
		var info := GameData.get_item_by_id(item_id)
		if info.is_empty():
			continue
		if category == "" or info.get("category", "") == category:
			var entry := info.duplicate()
			entry["quantity"] = owned_items[item_id]
			result.append(entry)
	return result

func serialize() -> Dictionary:
	return {"owned_items": owned_items.duplicate(true)}

func deserialize(data: Dictionary) -> void:
	var raw: Variant = data.get("owned_items", {})
	owned_items = raw.duplicate(true) if raw is Dictionary else {}
	inventory_changed.emit()
