extends Control

var clock_label: Label

var closed_clue_badges: Array[Label] = []

const CLUE_GROUP_NAMES: Array[String] = [
	"Snakes",
	"Lizards",
	"Frogs"
]

const CLOSED_BADGE_Y: Array[float] = [
	180.0,
	258.0,
	333.0
]

@onready var balance_label: Label = $BalanceLabel

@onready var bell_notification: TextureButton = $BellNotification

var bell_texture: Texture2D = preload("res://assets/ui/bell.png")


const NOTEBOOK_COVER_CARDS: Array[Dictionary] = [
	{
		"icon": "res://assets/ui/Notes/Tabs/closed/snake_closed.png",
		"title": "Explore your notebook",
		"text": "Tap the cover or an animal tab."
	},
	{
		"icon": "res://assets/ui/bell.png",
		"title": "New clue!",
		"text": "A bell by Notes means something new."
	}
]


# ==========================================
# CLOSED NOTEBOOK TABS
# ==========================================

# Pages each tab should open
const CLOSED_TAB_PAGES = [1, 3, 5, 7, 8]

# Names for the tabs
const CLOSED_TAB_NAMES = [
	"Snakes",
	"Lizards",
	"Frogs",
	"Tips",
	"Other"
]

# Normal closed-tab images
const CLOSED_TAB_TEXTURES = [
	preload("res://assets/ui/Notes/Tabs/closed/snake_closed.png"),
	preload("res://assets/ui/Notes/Tabs/closed/lizard_closed.png"),
	preload("res://assets/ui/Notes/Tabs/closed/frog_closed.png"),
	preload("res://assets/ui/Notes/Tabs/closed/star_closed.png"),
	preload("res://assets/ui/Notes/Tabs/closed/paw_closed.png")
]

# Hover and pressed images
const CLOSED_TAB_SELECTED_TEXTURES = [
	preload("res://assets/ui/Notes/Tabs/closed/snake_closed_selected.png"),
	preload("res://assets/ui/Notes/Tabs/closed/lizard_closed_selected.png"),
	preload("res://assets/ui/Notes/Tabs/closed/frog_closed_selected.png"),
	preload("res://assets/ui/Notes/Tabs/closed/star_closed_selected.png"),
	preload("res://assets/ui/Notes/Tabs/closed/paw_closed_selected.png")
]

# Store the clickable tab buttons
var closed_tab_buttons: Array[TextureButton] = []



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

	# Acknowledge the notification without
	# removing any discovered clues.
	NotebookClues.acknowledge_notes_opened()

	# Add the existing clickable notebook tabs.
	create_closed_notebook_tabs()

	# Add counters above the snake, lizard,
	# and frog tabs.
	_create_closed_clue_badges()

	NotebookClues.clues_changed.connect(
		_on_closed_clues_changed
	)

	# Remember that the notebook is closed
	SceneManager.notebook_last_page = -1

	# Save the closed cover as the last visited location
	NotebookClues.set_last_page(-1)
	
	TutorialGuide.add_visual_help_button(
		self,
		"Your Critter Notebook",
		NOTEBOOK_COVER_CARDS
	)

	TutorialGuide.show_once_any_day_visual(
		self,
		"notebook_cover_visual_v2",
		"Your Critter Notebook",
		NOTEBOOK_COVER_CARDS
	)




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
# CREATE CLOSED NOTEBOOK TABS
# ==========================================

func create_closed_notebook_tabs() -> void:

	for tab_index in range(CLOSED_TAB_PAGES.size()):

		# Create a clickable tab
		var tab_button := TextureButton.new()

		tab_button.name = (
			"ClosedTab_" + CLOSED_TAB_NAMES[tab_index]
		)

		# Keep full-screen artwork at (0, 0)
		tab_button.position = Vector2.ZERO
		tab_button.size = Vector2(1280, 720)

		tab_button.stretch_mode = TextureButton.STRETCH_KEEP

		# Mouse settings
		tab_button.mouse_filter = Control.MOUSE_FILTER_STOP
		tab_button.focus_mode = Control.FOCUS_NONE

		tab_button.mouse_default_cursor_shape = (
			Control.CURSOR_POINTING_HAND
		)

		tab_button.tooltip_text = CLOSED_TAB_NAMES[tab_index]

		# Normal artwork
		tab_button.texture_normal = CLOSED_TAB_TEXTURES[tab_index]

		# White border on hover
		tab_button.texture_hover = (
			CLOSED_TAB_SELECTED_TEXTURES[tab_index]
		)

		# White border when pressed
		tab_button.texture_pressed = (
			CLOSED_TAB_SELECTED_TEXTURES[tab_index]
		)

		# ----------------------------------
		# TRANSPARENT CLICK MASK
		# ----------------------------------

		var click_mask := BitMap.new()

		click_mask.create_from_image_alpha(
			CLOSED_TAB_TEXTURES[tab_index].get_image(),
			0.2
		)

		tab_button.texture_click_mask = click_mask

		# Connect the tab
		tab_button.pressed.connect(
			on_closed_notebook_tab_pressed.bind(tab_index)
		)

		# Add tab above the notebook cover
		add_child(tab_button)

		closed_tab_buttons.append(tab_button)


# ==========================================
# COUNTERS ON CLOSED NOTEBOOK TABS
# ==========================================

func _create_closed_clue_badges() -> void:

	for i in range(3):

		var badge := Label.new()

		badge.position = Vector2(
			1124,
			CLOSED_BADGE_Y[i]
		)

		badge.size = Vector2(28, 28)

		badge.horizontal_alignment = (
			HORIZONTAL_ALIGNMENT_CENTER
		)

		badge.vertical_alignment = (
			VERTICAL_ALIGNMENT_CENTER
		)

		# Don't interfere with clicking the tab.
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

		# Gold circle with dark outline.
		var style := StyleBoxFlat.new()

		style.bg_color = Color("#F5CE86")
		style.border_color = Color("#29201C")

		style.set_border_width_all(2)
		style.set_corner_radius_all(14)

		badge.add_theme_stylebox_override(
			"normal", style
		)

		add_child(badge)
		closed_clue_badges.append(badge)

	_update_closed_clue_badges()


func _on_closed_clues_changed(
	_animal_id: String
) -> void:
	_update_closed_clue_badges()


func _update_closed_clue_badges() -> void:

	for i in range(closed_clue_badges.size()):

		var count: int = (
			NotebookClues.count_unrevealed_in_group(
				CLUE_GROUP_NAMES[i]
			)
		)

		closed_clue_badges[i].visible = count > 0
		closed_clue_badges[i].text = str(count)

# ==========================================
# CLICK CLOSED NOTEBOOK TAB
# ==========================================

func on_closed_notebook_tab_pressed(tab_index: int) -> void:

	# Remember which page this tab opens
	SceneManager.notebook_start_page = CLOSED_TAB_PAGES[tab_index]

	# Open the notebook
	SceneManager.go_to("res://open_notes.tscn")


func _on_open_notebook_button_pressed() -> void:

	SoundPlayer.play_button()

	# Clicking the notebook cover starts at Page 1
	SceneManager.notebook_start_page = 0

	SceneManager.go_to("res://open_notes.tscn")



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
