extends Control

@onready var balance_label: Label = $BalanceLabel
@onready var bell_notification: TextureButton = $BellNotification


@onready var long_tank_button: TextureButton = $LongTankButton
@onready var tall_tank_button: TextureButton = $TallTankButton

# ==================================================
# TANK SELECTION
# ==================================================

const HABITAT_SAVE_PATH = "user://habitat_state.cfg"


const HABITAT_HELP_TEXT = """HABITAT BUILDER

Different animals need different living spaces, so choosing an enclosure is an important first step.

You can choose a long or tall tank. Read the confirmation carefully: once you confirm a tank, that choice is saved and cannot be changed for this habitat.

Need animal-care ideas? Visit the Critter Notebook to learn about hides, water, heat, plants, and other needs. 

More habitat-building features will be added as the game grows."""


var selected_tank: String = ""
var pending_tank: String = ""

@onready var tank_confirmation_dialog: ConfirmationDialog = (
	$TankConfirmationDialog
)

func setup_tank_click_mask(button: TextureButton) -> void:
	var mask := BitMap.new()

	mask.create_from_image_alpha(
		button.texture_normal.get_image()
	)

	button.texture_click_mask = mask


var bell_texture: Texture2D = preload("res://assets/ui/bell.png")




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

func update_bell_appearance() -> void:
	bell_notification.texture_normal = bell_texture
	bell_notification.texture_pressed = bell_texture
	bell_notification.texture_hover = bell_texture
	
func _on_bell_notification_pressed() -> void:
	SceneManager.go_to("res://store.tscn")

func _on_pause_button_pressed() -> void:
	SceneManager.go_to("res://pause.tscn")

func _on_settings_button_pressed() -> void:
	SceneManager.go_to("res://settings.tscn")
	
func _on_shop_button_pressed() -> void:
	SceneManager.go_to("res://store.tscn")

func _on_notes_button_pressed() -> void:
	SceneManager.open_notebook()
	
func _on_next_day_button_pressed() -> void:
	GameClock.summary_day = GameClock.get_day()
	SceneManager.go_to("res://end_of_day.tscn")

func update_balance_label() -> void:
	balance_label.text = MoneyManager.format_money(
		MoneyManager.balance_cents
	).replace("$", "")
	
func _on_long_tank_button_pressed() -> void:
	ask_to_confirm_tank("long")

func _on_tall_tank_button_pressed() -> void:
	ask_to_confirm_tank("tall")
	
func ask_to_confirm_tank(tank_type: String) -> void:

	# Do not allow changes after confirmation.
	if selected_tank != "":
		return

	pending_tank = tank_type

	var tank_name = (
		"Long Enclosure"
		if tank_type == "long"
		else "Tall Enclosure"
	)

	tank_confirmation_dialog.dialog_text = (
		"Are you sure you want the "
		+ tank_name
		+ "?\n\nThis choice cannot be changed "
		+ "for this habitat."
	)

	tank_confirmation_dialog.popup_centered()
	

func _on_tank_selection_confirmed() -> void:

	if selected_tank != "" or pending_tank == "":
		return

	selected_tank = pending_tank
	pending_tank = ""

	
	save_tank_selection()
	update_tank_buttons()

	# Selecting and preparing the enclosure costs 10 minutes.
	GameClock.advance_time(10)


	print("Confirmed tank: ", selected_tank)


func save_tank_selection() -> void:

	var config = ConfigFile.new()
	config.load(HABITAT_SAVE_PATH)

	config.set_value(
		"habitat",
		"selected_tank",
		selected_tank
	)

	config.save(HABITAT_SAVE_PATH)


func load_tank_selection() -> void:

	var config = ConfigFile.new()

	if config.load(HABITAT_SAVE_PATH) == OK:
		selected_tank = config.get_value(
			"habitat",
			"selected_tank",
		    ""
		)

	update_tank_buttons()


func update_tank_buttons() -> void:

	var is_confirmed = selected_tank != ""

	long_tank_button.disabled = is_confirmed
	tall_tank_button.disabled = is_confirmed

	# Keep the red outline on the chosen tank.
	if selected_tank == "long":
		long_tank_button.texture_disabled = (
			long_tank_button.texture_pressed
		)
		tall_tank_button.texture_disabled = (
			tall_tank_button.texture_normal
		)

	elif selected_tank == "tall":
		tall_tank_button.texture_disabled = (
			tall_tank_button.texture_pressed
		)
		long_tank_button.texture_disabled = (
			long_tank_button.texture_normal
		)
		
func _ready() -> void:
	CustomerAlerts.waiting_changed.connect(_on_customer_waiting_changed)
	CustomerLine.line_changed.connect(
		_on_regular_line_changed
	)
	GameClock.time_changed.connect(_on_time_changed)
	tank_confirmation_dialog.add_to_group("clock_pause")
	update_balance_label()
	update_bell_appearance()
	_on_customer_waiting_changed(CustomerAlerts.customer_waiting)
	setup_tank_click_mask(long_tank_button)
	setup_tank_click_mask(tall_tank_button)
	tank_confirmation_dialog.confirmed.connect(
		_on_tank_selection_confirmed
	)

	load_tank_selection()
	
	
	TutorialGuide.add_help_button(
		self,
		"Habitat Guide",
		HABITAT_HELP_TEXT
	)

	TutorialGuide.show_once(
		self,
		"first_habitat",
		"Welcome to the Habitat!",
		HABITAT_HELP_TEXT
	)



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
