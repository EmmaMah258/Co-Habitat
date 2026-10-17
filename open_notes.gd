
extends Control

@onready var balance_label: Label = $BalanceLabel
@onready var bell_notification: TextureButton = $BellNotification
@onready var notebook_background: TextureRect = $Background

var bell_texture: Texture2D = preload("res://assets/ui/bell.png")


# ==========================================
# NOTEBOOK PAGES
# ==========================================

const NOTEBOOK_PAGES = [
	preload("res://assets/notes/page1.png"),
	preload("res://assets/notes/page2.png"),
	preload("res://assets/notes/page3.png"),
	preload("res://assets/notes/page4.png"),
	preload("res://assets/notes/page5.png"),
	preload("res://assets/notes/page6.png"),
	preload("res://assets/notes/page7.png"),
	preload("res://assets/notes/page8.png"),
	preload("res://assets/notes/page9.png"),
	preload("res://assets/notes/page10.png")
]

var current_page: int = 0


# ==========================================
# SHARED ANIMAL CLUE SYSTEM
# ==========================================

# Every animal's page, node, and three clue buttons
const ANIMAL_CLUES = {
	1: {
		"id": "python",
		"node": "BallPython",
		"name": "Ball Pythons",
		"buttons": ["Hide", "Bowl", "Heat"]
	},

	2: {
		"id": "corn",
		"node": "CornSnake",
		"name": "Corn Snakes",
		"buttons": ["Hide", "Stick", "Heat"]
	},

	3: {
		"id": "gecko",
		"node": "CrestedGecko",
		"name": "Crested Geckos",
		"buttons": ["Hide", "Decor", "Bowl"]
	},

	4: {
		"id": "chameleon",
		"node": "Chameleon",
		"name": "Chameleons",
		"buttons": ["Plant", "Bowl", "Stick"]
	},

	5: {
		"id": "pacman",
		"node": "PacManFrog",
		"name": "Pac-Man Frogs",
		"buttons": ["Hide", "Bowl", "Plant"]
	},

	6: {
		"id": "treefrog",
		"node": "TreeFrog",
		"name": "Red-Eyed Tree Frogs",
		"buttons": ["Plant", "Bowl", "Decor"]
	}
}

const CLUE_BUTTON_FOLDER = "res://assets/ui/Notes/clueButtons/"

# One save file for every animal
const CLUE_SAVE_PATH = "user://notebook_clues.json"

# Store all earned and revealed clues
var clue_progress: Dictionary = {}

# Store the buttons, textures, and note nodes
var clue_widgets: Dictionary = {}

# Store references to the animal page Controls
var clue_page_nodes: Dictionary = {}

# Shared popup for undiscovered notes
var clue_dialog: AcceptDialog

# ==========================================
# NOTEBOOK TABS
# ==========================================

# Pages each tab should open
# Pages each tab opens when clicked
const TAB_START_PAGES = [1, 3, 5, 7, 8]

# Pages where each tab flips to the left
const TAB_FLIP_PAGES = [2, 4, 6, 8, 9]


# Names for the tabs
const TAB_NAMES = [
	"Snakes",
	"Lizards",
	"Frogs",
	"Tips",
	"Other"
]

# Left-side tab images
const TAB_LEFT_TEXTURES = [
	preload("res://assets/ui/Notes/Tabs/snake_left.png"),
	preload("res://assets/ui/Notes/Tabs/lizard_left.png"),
	preload("res://assets/ui/Notes/Tabs/frog_left.png"),
	preload("res://assets/ui/Notes/Tabs/star_left.png"),
	preload("res://assets/ui/Notes/Tabs/paw_left.png")
]

# Right-side tab images
const TAB_RIGHT_TEXTURES = [
	preload("res://assets/ui/Notes/Tabs/snake_right.png"),
	preload("res://assets/ui/Notes/Tabs/lizard_right.png"),
	preload("res://assets/ui/Notes/Tabs/frog_right.png"),
	preload("res://assets/ui/Notes/Tabs/star_right.png"),
	preload("res://assets/ui/Notes/Tabs/paw_right.png")
]


# Left-side selected tab images
const TAB_LEFT_SELECTED_TEXTURES = [
	preload("res://assets/ui/Notes/Tabs/snake_left_selected.png"),
	preload("res://assets/ui/Notes/Tabs/lizard_left_selected.png"),
	preload("res://assets/ui/Notes/Tabs/frog_left_selected.png"),
	preload("res://assets/ui/Notes/Tabs/star_left_selected.png"),
	preload("res://assets/ui/Notes/Tabs/paw_left_selected.png")
]

# Right-side selected tab images
const TAB_RIGHT_SELECTED_TEXTURES = [
	preload("res://assets/ui/Notes/Tabs/snake_right_selected.png"),
	preload("res://assets/ui/Notes/Tabs/lizard_right_selected.png"),
	preload("res://assets/ui/Notes/Tabs/frog_right_selected.png"),
	preload("res://assets/ui/Notes/Tabs/star_right_selected.png"),
	preload("res://assets/ui/Notes/Tabs/paw_right_selected.png")
]

# Store our tab buttons and their clickable masks
var tab_buttons: Array[TextureButton] = []
var tab_left_masks: Array[BitMap] = []
var tab_right_masks: Array[BitMap] = []


# ==========================================
# SET UP ALL ANIMAL CLUES
# ==========================================

func setup_animal_clues() -> void:

	# One popup shared by every animal
	clue_dialog = AcceptDialog.new()
	clue_dialog.title = "Undiscovered Note"
	add_child(clue_dialog)

	for page_index in ANIMAL_CLUES:

		var config: Dictionary = ANIMAL_CLUES[page_index]
		var animal_id: String = str(config["id"])

		# Find the animal's Control node
		var group: Control = get_node_or_null(
			NodePath(str(config["node"]))
		) as Control

		# Skip animal pages that haven't been added yet
		if group == null:
			continue

		group.mouse_filter = Control.MOUSE_FILTER_IGNORE

		var entries: Array = []
		var clue_types: Array = config["buttons"]
		var complete: bool = true

		for i in range(3):

			var clue_name: String = str(clue_types[i])
			var clue_type: String = clue_name.to_lower()

			# Find the existing button and handwritten note
			var button: TextureButton = group.get_node_or_null(
				NodePath(clue_name + "Button")
			) as TextureButton

			var note: TextureRect = group.get_node_or_null(
				NodePath("ClueSet" + str(i + 1))
			) as TextureRect

			# Skip unfinished animal groups
			if button == null or note == null:
				complete = false
				break

			# ----------------------------------
			# LOAD BUTTON ARTWORK
			# ----------------------------------

			var base_path: String = (
				CLUE_BUTTON_FOLDER + clue_type + "_clue"
			)

			var gray: Texture2D = load(
				base_path + ".png"
			) as Texture2D

			var gray_hover: Texture2D = load(
				base_path + "_selected.png"
			) as Texture2D

			var yellow: Texture2D = load(
				base_path + "_discovered.png"
			) as Texture2D

			var yellow_hover: Texture2D = load(
				base_path + "_discovered_selected.png"
			) as Texture2D

			if gray == null or gray_hover == null:
				push_error("Missing gray clue art: " + base_path)
				complete = false
				break

			if yellow == null or yellow_hover == null:
				push_error("Missing yellow clue art: " + base_path)
				complete = false
				break

			# ----------------------------------
			# SET UP THE HANDWRITTEN NOTE
			# ----------------------------------

			note.position = Vector2.ZERO
			note.size = Vector2(1280, 720)
			note.stretch_mode = TextureRect.STRETCH_KEEP
			note.mouse_filter = Control.MOUSE_FILTER_IGNORE

			# ----------------------------------
			# SET UP THE BUTTON
			# ----------------------------------

			button.mouse_filter = Control.MOUSE_FILTER_STOP
			button.focus_mode = Control.FOCUS_NONE

			button.mouse_default_cursor_shape = (
				Control.CURSOR_POINTING_HAND
			)

			# Only visible button pixels receive clicks
			var click_mask := BitMap.new()

			click_mask.create_from_image_alpha(
				gray.get_image(),
				0.2
			)

			button.texture_click_mask = click_mask

			# Connect this button to its animal and clue
			button.pressed.connect(
				on_animal_clue_pressed.bind(animal_id, i)
			)

			# Save references to the existing scene nodes
			entries.append({
				"button": button,
				"note": note,
				"gray": gray,
				"gray_hover": gray_hover,
				"yellow": yellow,
				"yellow_hover": yellow_hover
			})

		if complete and entries.size() == 3:

			clue_widgets[animal_id] = entries
			clue_page_nodes[page_index] = group

		else:
			# Keep unfinished groups hidden
			group.hide()


# ==========================================
# CLICK ANY ANIMAL CLUE
# ==========================================

func on_animal_clue_pressed(
	animal_id: String,
	clue_index: int
) -> void:

	var progress: Dictionary = clue_progress[animal_id]

	var earned: Array = progress["earned"]
	var revealed: Array = progress["revealed"]

	# Gray button: undiscovered clue
	if not earned[clue_index]:

		var animal_name: String = animal_id

		for page_index in ANIMAL_CLUES:
			var config: Dictionary = ANIMAL_CLUES[page_index]

			if str(config["id"]) == animal_id:
				animal_name = str(config["name"])
				break

		clue_dialog.dialog_text = (
			"You haven't discovered this note yet!\n"
			+ "Help customers to learn more about "
			+ animal_name + "!"
		)

		clue_dialog.popup_centered()
		return

	# Already added to notebook
	if revealed[clue_index]:
		return

	# Add the handwritten note
	revealed[clue_index] = true

	# Save all progress
	save_all_clues()

	# Refresh the notebook
	update_animal_clues()


# ==========================================
# UPDATE ALL ANIMAL CLUE PAGES
# ==========================================

func update_animal_clues() -> void:

	# Only the current animal's group should be visible
	for page_index in clue_page_nodes:

		var group: Control = clue_page_nodes[page_index]
		group.visible = current_page == page_index

	# Refresh every animal's buttons and notes
	for animal_id in clue_widgets:

		var progress: Dictionary = clue_progress[animal_id]

		var earned: Array = progress["earned"]
		var revealed: Array = progress["revealed"]

		var entries: Array = clue_widgets[animal_id]

		for i in range(entries.size()):

			var entry: Dictionary = entries[i]

			var button: TextureButton = entry["button"]
			var note: TextureRect = entry["note"]

			# Hide button after adding its note
			button.visible = not revealed[i]

			# Show handwritten note after revealing
			note.visible = revealed[i]

			# Pick the correct gray or yellow artwork
			if earned[i]:

				button.texture_normal = entry["yellow"]
				button.texture_hover = entry["yellow_hover"]
				button.texture_pressed = entry["yellow_hover"]

			else:

				button.texture_normal = entry["gray"]
				button.texture_hover = entry["gray_hover"]
				button.texture_pressed = entry["gray_hover"]


# ==========================================
# AWARD A CLUE TO ANY ANIMAL
# ==========================================

func grant_animal_clue(
	animal_id: String,
	clue_index: int
) -> void:

	# Make sure the animal and clue exist
	if not clue_progress.has(animal_id):
		return

	if clue_index < 0 or clue_index >= 3:
		return

	var progress: Dictionary = clue_progress[animal_id]
	var earned: Array = progress["earned"]

	# Don't award duplicate clues
	if earned[clue_index]:
		return

	# Mark this clue as earned
	earned[clue_index] = true

	save_all_clues()
	update_animal_clues()


# ==========================================
# READY
# ==========================================

func _ready() -> void:

	CustomerAlerts.waiting_changed.connect(_on_customer_waiting_changed)
	GameClock.time_changed.connect(_on_time_changed)

	update_balance_label()
	update_bell_appearance()
	_on_customer_waiting_changed(CustomerAlerts.customer_waiting)

	# Load progress for all six animals
	load_all_clues()

	# Create our existing notebook tabs
	create_notebook_tabs()

	# Set up every animal clue page that's ready
	setup_animal_clues()

	# Display the current notebook page
	show_current_page()

# ==========================================
# NOTIFICATIONS
# ==========================================

func _on_customer_waiting_changed(is_waiting: bool) -> void:
	bell_notification.visible = is_waiting and CustomerAlerts.notifications_enabled()


func _on_time_changed() -> void:
	update_bell_appearance()


func update_bell_appearance() -> void:
	bell_notification.texture_normal = bell_texture
	bell_notification.texture_pressed = bell_texture
	bell_notification.texture_hover = bell_texture


func _on_bell_notification_pressed() -> void:
	SceneManager.go_to("res://store.tscn")


# ==========================================
# NAVIGATION BUTTONS
# ==========================================

func _on_pause_button_pressed() -> void:
	SceneManager.go_to("res://pause.tscn")


func _on_settings_button_pressed() -> void:
	SceneManager.go_to("res://settings.tscn")


func _on_shop_button_pressed() -> void:
	SceneManager.go_to("res://store.tscn")


func _on_habitat_button_pressed() -> void:
	SceneManager.go_to("res://habitat.tscn")


func _on_next_day_button_pressed() -> void:
	GameClock.summary_day = GameClock.get_day()
	SceneManager.go_to("res://end_of_day.tscn")


func update_balance_label() -> void:
	balance_label.text = MoneyManager.format_money(
		MoneyManager.balance_cents
	).replace("$", "")


# ==========================================
# CREATE NOTEBOOK TABS
# ==========================================

func create_notebook_tabs() -> void:
	for tab_index in range(TAB_START_PAGES.size()):

		# Create a button for this tab
		var tab_button := TextureButton.new()

		tab_button.name = "NotebookTab_" + TAB_NAMES[tab_index]

		# Keep the PNG exactly where it was designed
		tab_button.position = Vector2.ZERO
		tab_button.size = Vector2(1280, 720)

		# Do not stretch or move the artwork
		tab_button.stretch_mode = TextureButton.STRETCH_KEEP

		# Mouse settings
		tab_button.mouse_filter = Control.MOUSE_FILTER_STOP
		tab_button.focus_mode = Control.FOCUS_NONE
		tab_button.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
		tab_button.tooltip_text = TAB_NAMES[tab_index]

		# Create clickable mask for LEFT PNG
		var left_mask := BitMap.new()
		left_mask.create_from_image_alpha(
			TAB_LEFT_TEXTURES[tab_index].get_image(),
			0.2
		)

		tab_left_masks.append(left_mask)

		# Create clickable mask for RIGHT PNG
		var right_mask := BitMap.new()
		right_mask.create_from_image_alpha(
			TAB_RIGHT_TEXTURES[tab_index].get_image(),
			0.2
		)

		tab_right_masks.append(right_mask)

		# Connect the tab to its notebook page
		tab_button.pressed.connect(
			on_notebook_tab_pressed.bind(tab_index)
		)

		# Add button to the scene
		add_child(tab_button)

		# Save button reference
		tab_buttons.append(tab_button)


# ==========================================
# UPDATE NOTEBOOK TABS
# ==========================================


func update_notebook_tabs() -> void:
	for tab_index in range(tab_buttons.size()):

		var tab_button: TextureButton = tab_buttons[tab_index]

		# Check whether this section is on the left or right
		var on_left: bool = current_page >= TAB_FLIP_PAGES[tab_index]

		if on_left:
			# Normal appearance
			tab_button.texture_normal = TAB_LEFT_TEXTURES[tab_index]

			# White border when hovering
			tab_button.texture_hover = TAB_LEFT_SELECTED_TEXTURES[tab_index]

			# White border when clicking
			tab_button.texture_pressed = TAB_LEFT_SELECTED_TEXTURES[tab_index]

			# Only visible pixels are clickable
			tab_button.texture_click_mask = tab_left_masks[tab_index]

		else:
			# Normal appearance
			tab_button.texture_normal = TAB_RIGHT_TEXTURES[tab_index]

			# White border when hovering
			tab_button.texture_hover = TAB_RIGHT_SELECTED_TEXTURES[tab_index]

			# White border when clicking
			tab_button.texture_pressed = TAB_RIGHT_SELECTED_TEXTURES[tab_index]

			# Only visible pixels are clickable
			tab_button.texture_click_mask = tab_right_masks[tab_index]

		# Keep original PNG alignment
		tab_button.position = Vector2.ZERO


# ==========================================
# CLICK NOTEBOOK TAB
# ==========================================

func on_notebook_tab_pressed(tab_index: int) -> void:

	# Jump directly to the selected section
	current_page = TAB_START_PAGES[tab_index]

	# Update the notebook image and tabs
	show_current_page()


# ==========================================
# NOTEBOOK PAGES
# ==========================================


func show_current_page() -> void:

	# Display the correct notebook page
	notebook_background.texture = NOTEBOOK_PAGES[current_page]

	# Update the notebook tabs
	update_notebook_tabs()

	# Update the currently visible animal's clues
	update_animal_clues()


func _on_right_page_pressed() -> void:
	if current_page < NOTEBOOK_PAGES.size() - 1:
		current_page += 1
		show_current_page()
	else:
		SceneManager.go_to("res://notebook.tscn")


func _on_left_page_pressed() -> void:
	if current_page > 0:
		current_page -= 1
		show_current_page()
	else:
		SceneManager.go_to("res://notebook.tscn")


# ==========================================
# READ A CLUE SAVE FILE
# ==========================================

func read_clue_file(path: String) -> Variant:

	if not FileAccess.file_exists(path):
		return null

	var file := FileAccess.open(path, FileAccess.READ)

	if file == null:
		return null

	return JSON.parse_string(file.get_as_text())


# ==========================================
# APPLY SAVED ANIMAL PROGRESS
# ==========================================

func apply_saved_clues(
	animal_id: String,
	saved_data: Variant
) -> void:

	if not clue_progress.has(animal_id):
		return

	if not saved_data is Dictionary:
		return

	var earned_raw: Variant = saved_data.get("earned", [])
	var revealed_raw: Variant = saved_data.get("revealed", [])

	var earned: Array = [false, false, false]
	var revealed: Array = [false, false, false]

	for i in range(3):

		if earned_raw is Array and i < earned_raw.size():
			earned[i] = earned_raw[i] == true

		if revealed_raw is Array and i < revealed_raw.size():
			revealed[i] = revealed_raw[i] == true

		# Revealed always means earned
		if revealed[i]:
			earned[i] = true

	clue_progress[animal_id] = {
		"earned": earned,
		"revealed": revealed
	}


# ==========================================
# LOAD ALL ANIMAL CLUES
# ==========================================

func load_all_clues() -> void:

	# Prepare empty progress for all six animals
	for page_index in ANIMAL_CLUES:

		var animal_id: String = str(
			ANIMAL_CLUES[page_index]["id"]
		)

		clue_progress[animal_id] = {
			"earned": [false, false, false],
			"revealed": [false, false, false]
		}

	# Try loading the new combined save
	var saved: Variant = read_clue_file(CLUE_SAVE_PATH)

	if saved is Dictionary:

		for animal_id in clue_progress:

			if saved.has(animal_id):
				apply_saved_clues(animal_id, saved[animal_id])

		return

	# ----------------------------------
	# IMPORT EXISTING OLD SAVE FILES
	# ----------------------------------

	var old_python: Variant = read_clue_file(
		"user://python_clues.json"
	)

	var old_corn: Variant = read_clue_file(
		"user://corn_clues.json"
	)

	apply_saved_clues("python", old_python)
	apply_saved_clues("corn", old_corn)

	# Save imported progress in the new format
	save_all_clues()


# ==========================================
# SAVE ALL ANIMAL CLUES
# ==========================================

func save_all_clues() -> void:

	var file := FileAccess.open(
		CLUE_SAVE_PATH,
		FileAccess.WRITE
	)

	if file == null:
		push_error("Could not save notebook clues!")
		return

	file.store_string(JSON.stringify(clue_progress))



# ==========================================
# BUTTON HOVER EFFECTS
# ==========================================

func _on_pause_button_mouse_entered() -> void:
	$PauseHover.show()


func _on_pause_button_mouse_exited() -> void:
	$PauseHover.hide()


func _on_settings_button_mouse_entered() -> void:
	$SettingsHover.show()


func _on_settings_button_mouse_exited() -> void:
	$SettingsHover.hide()


func _on_shop_button_mouse_entered() -> void:
	$ShopHover.show()


func _on_shop_button_mouse_exited() -> void:
	$ShopHover.hide()


func _on_habitat_button_mouse_entered() -> void:
	$HabitatHover.show()


func _on_habitat_button_mouse_exited() -> void:
	$HabitatHover.hide()


func _on_notes_button_mouse_entered() -> void:
	$NotesHover.show()


func _on_notes_button_mouse_exited() -> void:
	$NotesHover.hide()
