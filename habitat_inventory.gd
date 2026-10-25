
extends Node

# ==================================================
# HABITAT ITEM INVENTORY
# ==================================================

signal inventory_changed

const SAVE_PATH: String = "user://habitat_inventory.cfg"

# Example:
# "stick_bound.png|pink": 2
# "plant_heart.png|purple": 1

var quantities: Dictionary = {}


# ==================================================
# INITIALIZATION
# ==================================================

func _ready() -> void:
	load_data()


# ==================================================
# ITEM KEY
# ==================================================

func _item_key(
	filename: String,
	variant: String
) -> String:

	return filename + "|" + variant


# ==================================================
# GET OWNED QUANTITY
# ==================================================

func get_quantity(
	filename: String,
	variant: String = "default"
) -> int:

	var key: String = _item_key(
		filename,
		variant
	)

	return int(quantities.get(key, 0))


# ==================================================
# ADD PURCHASED ITEM
# ==================================================

func add_item(
	filename: String,
	variant: String = "default"
) -> bool:

	if filename.is_empty() or variant.is_empty():
		return false

	var key: String = _item_key(
		filename,
		variant
	)

	var previous: int = get_quantity(
		filename,
		variant
	)

	quantities[key] = previous + 1

	if not save_data():
		if previous == 0:
			quantities.erase(key)
		else:
			quantities[key] = previous

		return false

	inventory_changed.emit()
	return true


# ==================================================
# REMOVE ONE ITEM
# ==================================================

# We'll use this later when placing something
# into a habitat.

func remove_item(
	filename: String,
	variant: String = "default"
) -> bool:

	var previous: int = get_quantity(
		filename,
		variant
	)

	if previous <= 0:
		return false

	var key: String = _item_key(
		filename,
		variant
	)

	if previous == 1:
		quantities.erase(key)
	else:
		quantities[key] = previous - 1

	if not save_data():
		quantities[key] = previous
		return false

	inventory_changed.emit()
	return true


# ==================================================
# SAVE INVENTORY
# ==================================================

func save_data() -> bool:

	var config := ConfigFile.new()

	config.set_value(
		"inventory",
		"quantities",
		quantities
	)

	var error: Error = config.save(SAVE_PATH)

	if error != OK:
		push_error("Could not save habitat inventory!")
		return false

	return true


# ==================================================
# LOAD INVENTORY
# ==================================================

func load_data() -> void:

	quantities.clear()

	var config := ConfigFile.new()

	if config.load(SAVE_PATH) != OK:
		return

	var saved: Variant = config.get_value(
		"inventory",
		"quantities",
		{}
	)

	if saved is Dictionary:
		quantities = saved


# ==================================================
# RESET FOR A NEW GAME
# ==================================================

func reset_for_new_game() -> void:

	quantities.clear()
	save_data()
	inventory_changed.emit()
