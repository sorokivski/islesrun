extends Node

signal inventory_changed

var items := {
	"wood": 0,
	"hammer": 0,
	"metal": 0
}

var required_for_boat := {
	"wood": 10,
	"hammer": 1,
	"metal": 6
}

func add_item(id: String, amount := 1):
	if not items.has(id):
		items[id] = 0
	print(" added item : ", id)
	items[id] += amount
	Telemetry.player_stats[id] += 1
	inventory_changed.emit()

func has_required_items() -> bool:
	for key in required_for_boat:
		if items.get(key, 0) < required_for_boat[key]:
			return false 
	return true

func consume_required_items():
	for key in Inventory.required_for_boat:
		Inventory.items[key] -= Inventory.required_for_boat[key]
	Inventory.inventory_changed.emit()
