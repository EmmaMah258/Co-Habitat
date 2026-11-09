
extends Node

# Notebook page to open when entering from the cover
var notebook_start_page: int = 0

# -1 means the notebook is closed
# Otherwise, remember the last open page
var notebook_last_page: int = -1

# Keeps track of previously visited screens.
var history: Array[String] = []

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
		
