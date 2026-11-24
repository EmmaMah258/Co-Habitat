
extends Control

const GAME_STATS = preload("res://game_stats.gd")

var clock_label: Label

@onready var balance_label: Label = $BalanceLabel
@onready var bell_notification: TextureButton = $BellNotification
@onready var notebook_background: TextureRect = $Background

var bell_texture: Texture2D = preload("res://assets/ui/bell.png")


const NOTEBOOK_PAGE_CARDS: Array[Dictionary] = [
	{
		"icon": "res://assets/ui/Notes/clueButtons/hide_clue.png",
		"title": "Gray = locked",
		"text": "Help customers to discover clues."
	},
	{
		"icon": "res://assets/ui/Notes/clueButtons/hide_clue_discovered.png",
		"title": "Yellow = ready",
		"text": "Tap to reveal your note."
	}
]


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

# Store the buttons, textures, and note nodes
var clue_widgets: Dictionary = {}

# Store references to the animal page Controls
var clue_page_nodes: Dictionary = {}

# ==========================================
# NOTEBOOK TABS
# ==========================================

# Pages each tab opens when clicked.
const TAB_START_PAGES = [1, 3, 5, 7, 8]

# Move the selected tab to the left immediately.
const TAB_FLIP_PAGES = [1, 3, 5, 7, 8]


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

var clue_tab_badges: Array[Label] = []

const CLUE_GROUP_NAMES: Array[String] = [
	"Snakes",
	"Lizards",
	"Frogs"
]

const CLUE_TAB_Y: Array[float] = [
	244.0,
	301.0,
	357.0
]

# ==========================================
# READY
# ==========================================

func _ready() -> void:

	BackgroundMusic.transition_to(2)
	
	CustomerAlerts.waiting_changed.connect(_on_customer_waiting_changed)
	CustomerLine.line_changed.connect(
		_on_regular_line_changed
	)
	GameClock.time_changed.connect(_on_time_changed)
	clock_label = GameClock.create_clock_label(self)
	update_balance_label()
	update_bell_appearance()
	_on_customer_waiting_changed(CustomerAlerts.customer_waiting)

	# Clear the discovery bell on entry.
	NotebookClues.acknowledge_notes_opened()

	# Create the existing tabs.
	create_notebook_tabs()

	# Add the new clue counters.
	_create_clue_tab_badges()

	# Set up all six animal pages
	setup_animal_clues()

	# Listen for newly earned or revealed clues
	NotebookClues.clues_changed.connect(
		_on_notebook_clues_changed
	)
	
	# The player is now looking at the closed notebook
	SceneManager.notebook_last_page = -1


	# ==========================================
	# OPEN NOTEBOOK AT REQUESTED PAGE
	# ==========================================

	# Get the page selected from the closed notebook
	current_page = clampi(
		SceneManager.notebook_start_page,
		0,
		NOTEBOOK_PAGES.size() - 1
	)

	# Reset the starting page for next time
	SceneManager.notebook_start_page = 0

	# Display the requested page
	show_current_page()

	TutorialGuide.add_visual_help_button(
		self,
		"Finding Clues",
		NOTEBOOK_PAGE_CARDS,
		"Tap page edges or tabs to explore."
	)

	TutorialGuide.show_once_any_day_visual(
		self,
		"notebook_pages_visual_v2",
		"Finding Clues",
		NOTEBOOK_PAGE_CARDS,
		"Tap page edges or tabs to explore."
	)

func _on_notebook_clues_changed(
	_animal_id: String
) -> void:

	update_animal_clues()
	_update_clue_tab_badges()
	
# ==========================================
# SET UP ALL ANIMAL CLUES
# ==========================================

func setup_animal_clues() -> void:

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

	# GRAY CLUE: Not earned yet.
	if not NotebookClues.is_earned(
		animal_id,
		clue_index
	):

		SoundPlayer.play_clue_locked()

		TutorialGuide.show_notice_toast(
			"Note not discovered",
			"Help customers to unlock this clue."
		)

		return

	# YELLOW CLUE: Reveal earned information.
	var revealed: bool = NotebookClues.reveal_clue(
		animal_id,
		clue_index
	)

	# Happy chime only for a newly revealed clue.
	if revealed:
		SoundPlayer.play_clue_success()

	update_animal_clues()

# ==========================================
# UPDATE ALL ANIMAL CLUE PAGES
# ==========================================

func update_animal_clues() -> void:

	# Show only the current animal's clue group
	for page_index in clue_page_nodes:

		var group: Control = clue_page_nodes[page_index]
		group.visible = current_page == page_index

	# Update all clue buttons and notes
	for animal_id in clue_widgets:

		var entries: Array = clue_widgets[animal_id]

		for i in range(entries.size()):

			var entry: Dictionary = entries[i]

			var button: TextureButton = entry["button"]
			var note: TextureRect = entry["note"]

			# Read saved progress from the Autoload
			var earned: bool = NotebookClues.is_earned(
				animal_id, i
			)

			var revealed: bool = NotebookClues.is_revealed(
				animal_id, i
			)

			# Revealed notes stay visible
			note.visible = revealed

			# Revealed buttons disappear
			button.visible = not revealed

			# Earned clues display yellow artwork
			if earned:

				button.texture_normal = entry["yellow"]
				button.texture_hover = entry["yellow_hover"]
				button.texture_pressed = entry["yellow_hover"]

			# Locked clues display gray artwork
			else:

				button.texture_normal = entry["gray"]
				button.texture_hover = entry["gray_hover"]
				button.texture_pressed = entry["gray_hover"]

# ==========================================
# NOTIFICATIONS
# ==========================================

func _on_customer_waiting_changed(is_waiting: bool) -> void:

	var tutorial_customer_ready: bool = (
		is_waiting
		and CustomerAlerts.customer_at_counter
	)

	var regular_customer_ready: bool = (
		CustomerLine.front_ready()
	)

	bell_notification.visible = (
		(tutorial_customer_ready or regular_customer_ready)
		and CustomerAlerts.notifications_enabled()
	)


func _on_regular_line_changed() -> void:
	_on_customer_waiting_changed(
		CustomerAlerts.customer_waiting
	)


func _on_time_changed() -> void:
	update_bell_appearance()

	if is_instance_valid(clock_label):
		clock_label.text = GameClock.get_time_string()


func update_bell_appearance() -> void:
	bell_notification.texture_normal = bell_texture
	bell_notification.texture_pressed = bell_texture
	bell_notification.texture_hover = bell_texture


func _on_bell_notification_pressed() -> void:
	SoundPlayer.play_button()
	SceneManager.go_to("res://store.tscn")


# ==========================================
# NAVIGATION BUTTONS
# ==========================================

func _on_pause_button_pressed() -> void:
	SoundPlayer.play_button()
	SceneManager.go_to("res://pause.tscn")


func _on_settings_button_pressed() -> void:
	SoundPlayer.play_button()
	SceneManager.go_to("res://settings.tscn")


func _on_shop_button_pressed() -> void:
	SoundPlayer.play_button()
	SceneManager.go_to("res://store.tscn")


func _on_habitat_button_pressed() -> void:
	SoundPlayer.play_button()
	SceneManager.go_to("res://habitat.tscn")


func _on_next_day_button_pressed() -> void:
	SoundPlayer.play_button()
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
		
	_update_clue_tab_badges()


# ==========================================
# COUNTERS ON OPEN NOTEBOOK TABS
# ==========================================

func _create_clue_tab_badges() -> void:

	for i in range(3):

		var badge := Label.new()

		badge.size = Vector2(28, 28)

		badge.horizontal_alignment = (
			HORIZONTAL_ALIGNMENT_CENTER
		)

		badge.vertical_alignment = (
			VERTICAL_ALIGNMENT_CENTER
		)

		badge.mouse_filter = (
			Control.MOUSE_FILTER_IGNORE
		)

		badge.z_as_relative = false
		badge.z_index = 55

		badge.add_theme_font_size_override(
			"font_size", 16
		)

		badge.add_theme_color_override(
			"font_color",
			Color("#29201C")
		)

		var style := StyleBoxFlat.new()

		style.bg_color = Color("#F5CE86")
		style.border_color = Color("#29201C")

		style.set_border_width_all(2)
		style.set_corner_radius_all(14)

		badge.add_theme_stylebox_override(
			"normal", style
		)

		add_child(badge)
		clue_tab_badges.append(badge)

	_update_clue_tab_badges()


func _update_clue_tab_badges() -> void:

	for i in range(clue_tab_badges.size()):

		var count: int = (
			NotebookClues.count_unrevealed_in_group(
				CLUE_GROUP_NAMES[i]
			)
		)

		# Follow the tab as it flips from
		# the right page to the left page.
		var on_left: bool = (
			current_page >= TAB_FLIP_PAGES[i]
		)

		clue_tab_badges[i].position = Vector2(
			70.0 if on_left else 1230.0,
			CLUE_TAB_Y[i]
		)

		# Hide the badge if no clues are waiting.
		clue_tab_badges[i].visible = count > 0
		clue_tab_badges[i].text = str(count)

# ==========================================
# CLICK NOTEBOOK TAB
# ==========================================


func on_notebook_tab_pressed(tab_index: int) -> void:

	var new_page: int = TAB_START_PAGES[tab_index]

	if current_page == new_page:
		return

	SoundPlayer.play_page_turn()

	current_page = new_page
	show_current_page()



# ==========================================
# NOTEBOOK PAGES
# ==========================================

func show_current_page() -> void:

	# Remember the page during this session
	SceneManager.notebook_last_page = current_page

	# Save the page permanently
	NotebookClues.set_last_page(current_page)

	# Display the correct notebook page
	notebook_background.texture = NOTEBOOK_PAGES[current_page]

	# Update notebook tabs
	update_notebook_tabs()

	# Update animal clue buttons and notes
	update_animal_clues()


func _on_right_page_pressed() -> void:

	if current_page < NOTEBOOK_PAGES.size() - 1:
		SoundPlayer.play_page_turn()
		current_page += 1
		GAME_STATS.add("pages_flipped")
		show_current_page()
	else:
		SoundPlayer.play_button()
		SceneManager.go_to("res://notebook.tscn")


func _on_left_page_pressed() -> void:

	if current_page > 0:
		SoundPlayer.play_page_turn()
		current_page -= 1
		GAME_STATS.add("pages_flipped")
		show_current_page()
	else:
		SoundPlayer.play_button()
		SceneManager.go_to("res://notebook.tscn")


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
