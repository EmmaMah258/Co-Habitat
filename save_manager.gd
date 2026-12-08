
extends Node

const SLOT_COUNT: int = 3

const SAVE_FILES: Array[String] = [
	"clock_state.cfg",
	"money_state.cfg",
	"store_state.cfg",
	"customer_line_state.cfg",
	"habitat_state.cfg",
	"habitat_requests.cfg",
	"habitat_inventory.cfg",
	"notebook_state.cfg",
	"tutorial_guide_state.cfg",
	"game_stats.cfg"
]

# 0 means no save slot is currently selected.
var active_slot: int = 0

# Each save file remembers its own tutorial preference.
var tutorials_enabled: bool = true

func _enter_tree() -> void:

	var boot_directory: String = "user://saves/_boot"

	if not _make_directory(boot_directory):
		return

	# Remove temporary startup data.
	# Never touch the real save slots.
	for filename in SAVE_FILES:

		var file_path: String = (
			boot_directory + "/" + filename
		)

		if FileAccess.file_exists(file_path):

			var error: Error = DirAccess.remove_absolute(
				ProjectSettings.globalize_path(file_path)
			)

			if error != OK:
				push_warning(
					"Could not clear temporary data: "
					+ filename
				)



func _make_directory(directory: String) -> bool:
	var error: Error = DirAccess.make_dir_recursive_absolute(
		ProjectSettings.globalize_path(directory)
	)

	if error != OK:
		push_error("Could not create save directory: " + directory)
		return false

	return true


func slot_directory(slot_id: int) -> String:
	return "user://saves/slot_%d" % slot_id


func slot_path(slot_id: int, filename: String) -> String:
	return slot_directory(slot_id) + "/" + filename


# All gameplay scripts use this to find their save files.
func path(filename: String) -> String:
	if active_slot == 0:
		return "user://saves/_boot/" + filename

	return slot_path(active_slot, filename)


func slot_exists(slot_id: int) -> bool:
	if slot_id < 1 or slot_id > SLOT_COUNT:
		return false

	return FileAccess.file_exists(
		slot_path(slot_id, "slot_info.cfg")
	)


func slot_summary(slot_id: int) -> Dictionary:
	if not slot_exists(slot_id):
		return {"exists": false}

	var clock_config := ConfigFile.new()
	clock_config.load(
		slot_path(slot_id, "clock_state.cfg")
	)

	var money_config := ConfigFile.new()
	money_config.load(
		slot_path(slot_id, "money_state.cfg")
	)

	var requests_config := ConfigFile.new()
	requests_config.load(
		slot_path(slot_id, "habitat_requests.cfg")
	)

	var minutes: int = int(
		clock_config.get_value(
			"clock", "total_minutes", 420
		)
	)

	var completed: Array = requests_config.get_value(
		"requests", "completed_days", []
	)

	return {
		"exists": true,
		"day": int(float(minutes) / 1440.0),
		"balance": int(
			money_config.get_value(
				"money", "balance", 10000
			)
		),
		"habitats": completed.size()
	}


# ==================================================
# SELECT AND LOAD A SLOT
# ==================================================


func open_slot(
	slot_id: int,
	tutorials_for_new_slot: bool = true
) -> bool:
	if slot_id < 1 or slot_id > SLOT_COUNT:
		return false

	if not _make_directory(slot_directory(slot_id)):
		return false

	var is_new: bool = not slot_exists(slot_id)

	# Save the tutorial choice when creating a new slot.
	if is_new:
		var new_info := ConfigFile.new()

		new_info.set_value("slot", "created", true)
		new_info.set_value(
			"slot",
			"tutorials_enabled",
			tutorials_for_new_slot
		)

		if new_info.save(
			slot_path(slot_id, "slot_info.cfg")
		) != OK:
			push_error("Could not create save slot!")
			return false

	# Read the saved preference.
	# Older saves default to tutorials ON.
	var info := ConfigFile.new()

	if info.load(
		slot_path(slot_id, "slot_info.cfg")
	) != OK:
		return false

	var slot_tutorials_enabled: bool = bool(
		info.get_value(
			"slot",
			"tutorials_enabled",
			true
		)
	)

	if active_slot != slot_id:
		# Save the previous pet store before switching.
		if active_slot != 0:
			CustomerLine.save_line()

		active_slot = slot_id
		tutorials_enabled = slot_tutorials_enabled

		_reload_game_state()

	else:
		tutorials_enabled = slot_tutorials_enabled

	SceneManager.clear_history()
	get_tree().paused = false

	var error: Error = get_tree().change_scene_to_file(
		"res://store.tscn"
	)

	return error == OK

# ==================================================
# RELOAD AUTOLOADED GAME SYSTEMS
# ==================================================

func _reload_game_state() -> void:
	# Restore clock defaults before reading the slot.
	GameClock.total_minutes = GameClock.START_TIME
	GameClock.summary_day = 0
	GameClock.clock_started = false
	GameClock.seconds_accumulator = 0.0
	GameClock.load_clock()

	MoneyManager.reload_slot()
	HabitatInventory.load_data()
	NotebookClues.reload_slot()
	TutorialGuide.reload_slot()

	HabitatRequests.load_or_create_requests()

	CustomerAlerts.reload_slot()
	CustomerLine.reload_slot()

	# Clear temporary navigation and builder selections.
	SceneManager.notebook_start_page = 0
	SceneManager.notebook_last_page = -1
	SceneManager.pending_habitat_item.clear()
	SceneManager.habitat_items_variants.clear()
	SceneManager.habitat_items_category = 0
	SceneManager.habitat_items_index = 0
	SceneManager.habitat_items_scroll_index = 0
	SceneManager.gallery_from_results = false
	SceneManager.clear_history()


# ==================================================
# DELETE ONE SLOT ONLY
# ==================================================

func delete_slot(slot_id: int) -> bool:
	if not slot_exists(slot_id):
		return false

	# Stop using this slot before deleting its files.
	if active_slot == slot_id:
		active_slot = 0
		tutorials_enabled = true
		_reload_game_state()

	for filename in SAVE_FILES + ["slot_info.cfg"]:
		var file_path: String = slot_path(
			slot_id, filename
		)

		if not FileAccess.file_exists(file_path):
			continue

		var error: Error = DirAccess.remove_absolute(
			ProjectSettings.globalize_path(file_path)
		)

		if error != OK:
			push_error("Could not delete: " + file_path)
			return false

	return true
