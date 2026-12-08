
extends Node

const GAMEPLAY_SCENES = [
	"res://store.tscn",
	"res://habitat.tscn",
	"res://habitat_items.tscn",
	"res://notebook.tscn",
	"res://open_notes.tscn",
	"res://customer_screen.tscn"
]


func is_gameplay_scene(scene_path: String) -> bool:
	return GAMEPLAY_SCENES.has(scene_path)


# Notebook page to open when entering from the cover
var notebook_start_page: int = 0

# -1 means the notebook is closed
# Otherwise, remember the last open page
var notebook_last_page: int = -1

# Keeps track of previously visited screens.
var history: Array[String] = []

# ==================================================
# RETURN TO RESULTS AFTER VIEWING OLD HABITATS
# ==================================================

const WIN_SCREEN = preload("res://win_screen.gd")

var gallery_from_results: bool = false
var gallery_return_scene: String = "res://main_menu.tscn"

# ==================================================
# REMEMBER HABITAT ITEM STORE
# ==================================================

var habitat_items_category: int = 0
var habitat_items_index: int = 0
var habitat_items_variants: Dictionary = {}
var habitat_items_scroll_index: int = 0

# ==================================================
# ITEM WAITING TO BE PLACED
# ==================================================

var pending_habitat_item: Dictionary = {}

# Opens a new screen and remembers the current one.
func go_to(scene_path: String) -> void:
	var current = get_tree().current_scene

	if current != null:
		history.append(current.scene_file_path)

	var error = get_tree().change_scene_to_file(scene_path)

	if error != OK:
		if not history.is_empty():
			history.pop_back()
		push_error("Could not open scene: " + scene_path)


# Returns to the previously visited screen.
func go_back() -> void:
	if history.is_empty():
		get_tree().change_scene_to_file("res://main_menu.tscn")
		return

	var previous_scene = history.pop_back()
	get_tree().change_scene_to_file(previous_scene)


# Clears navigation history when starting a new game.
func clear_history() -> void:
	history.clear()

# ==========================================
# OPEN LAST VISITED NOTEBOOK PAGE
# ==========================================

func open_notebook() -> void:

	# Get the saved page from NotebookClues
	notebook_last_page = NotebookClues.last_page

	# If the notebook was closed, show the cover
	if notebook_last_page == -1:

		notebook_start_page = 0

		go_to("res://notebook.tscn")

	else:

		# Reopen the exact page the player last visited
		notebook_start_page = notebook_last_page

		go_to("res://open_notes.tscn")
		


# ==================================================
# OPEN COMPLETED HABITAT GALLERY DIRECTLY
# ==================================================


func open_completed_gallery(
	from_results: bool = false
) -> void:

	gallery_from_results = from_results

	# Remember whether we came from Store or Main Menu.
	if from_results:

		var current: Node = get_tree().current_scene

		if is_instance_valid(current):
			if current.scene_file_path != "":
				gallery_return_scene = current.scene_file_path

	# Open the Habitat screen.
	go_to("res://habitat.tscn")

	await get_tree().scene_changed

	var habitat_scene: Node = get_tree().current_scene

	if not is_instance_valid(habitat_scene):
		return

	# Open the gallery automatically.
	if habitat_scene.has_method("_open_completed_gallery"):
		habitat_scene.call_deferred(
			"_open_completed_gallery"
	)
	else:
		push_warning(
			"Completed habitat gallery was not found!"
	)

# ==================================================
# BACK TO WIN SCREEN FROM THE GALLERY
# ==================================================

func return_to_win_results() -> void:

	if not gallery_from_results:
		return

	gallery_from_results = false

	# Return to whichever screen held the results.
	var destination: String = gallery_return_scene

	go_to(destination)

	await get_tree().scene_changed

	var destination_scene: Node = (
		get_tree().current_scene
	)

	if not is_instance_valid(destination_scene):
		return

	# Reopen the original Win Screen.
	var results := WIN_SCREEN.new()

	destination_scene.add_child(results)

# ==================================================
# START A COMPLETELY NEW GAME
# ==================================================

func start_fresh_game() -> void:

	# Leave the current scene first so it cannot
	# write its old state back during _exit_tree().
	var error: Error = get_tree().change_scene_to_file(
		"res://main_menu.tscn"
	)

	if error != OK:
		push_error("Could not open Main Menu!")
		return

	# Wait until Main Menu is fully loaded.
	await get_tree().scene_changed

	# Preserve settings.cfg so the player's
	# audio and notification preferences remain.
	var save_files: Array[String] = [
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

	for filename in save_files:

		var path: String = SaveManager.path(filename)

		if FileAccess.file_exists(path):

			var remove_error: Error = (
				DirAccess.remove_absolute(
					ProjectSettings.globalize_path(path)
				)
			)

			if remove_error != OK:
				push_error(
					"Could not reset save: " + filename
				)
				return

	# Clear in-memory customer state.
	CustomerAlerts.arrival_token += 1
	CustomerAlerts.arrival_pending = false
	CustomerAlerts.customer_waiting = false
	CustomerAlerts.customer_at_counter = false
	CustomerAlerts.walk_started_msec = 0

	CustomerLine.shop_open = false
	CustomerLine.tutorial_completed = false
	CustomerLine.saved_day = -1
	CustomerLine.recent_customer_names.clear()
	CustomerLine.clear_line()

	# Reset the autoloads and create fresh saves.
	GameClock.reset_clock()
	MoneyManager.reset_for_new_game()
	HabitatInventory.reset_for_new_game()
	NotebookClues.reset_for_new_game()

	TutorialGuide.seen_explanations.clear()

	HabitatRequests.load_or_create_requests()

	# Clear navigation and item-shop state.
	history.clear()

	# A new game must not remember that we were
	# viewing the previous playthrough's results.
	gallery_from_results = false
	gallery_return_scene = "res://main_menu.tscn"

	notebook_start_page = 0
	notebook_last_page = -1

	habitat_items_category = 0
	habitat_items_index = 0
	habitat_items_scroll_index = 0

	habitat_items_variants.clear()
	pending_habitat_item.clear()

	print("New Co-Habitat game started!")

	# Reopen Main Menu using the fresh save data.
	# This also removes the old View Results button.
	var refresh_error: Error = (
		get_tree().change_scene_to_file(
			"res://main_menu.tscn"
		)
	)

	if refresh_error != OK:
		push_error(
			"Could not refresh Main Menu after reset!"
		)
