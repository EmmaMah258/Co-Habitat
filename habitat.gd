extends Control

var clock_label: Label

@onready var balance_label: Label = $BalanceLabel
@onready var bell_notification: TextureButton = $BellNotification

@onready var habitat_interface: TextureRect = (
	$HabitatInterface
)

@onready var long_tank_button: TextureButton = $LongTankButton
@onready var tall_tank_button: TextureButton = $TallTankButton

var view_order_button: Button

var gallery_button: Button
var gallery_overlay: ColorRect

const EMPTY_HABITAT_TEXTURE: Texture2D = preload(
	"res://assets/backgrounds/empty_habitat.png"
)

const TANK_SELECT_TEXTURE: Texture2D = preload(
	"res://assets/backgrounds/tank_select_background.png"
)

const HABITAT_BUILD_UI = preload(
	"res://habitat_build_ui.gd"
)

const HABITAT_CHECK_POPUP = preload(
	"res://habitat_check_popup.gd"
)

const HABITAT_GRADING = preload(
	"res://habitat_grading.gd"
)

const HABITAT_GRADE_DISPLAY = preload(
	"res://habitat_grade_display.gd"
)

var submission_in_progress: bool = false

var build_ui: Control

const FIRST_SUBMIT_ORDER_CARDS: Array[Dictionary] = [
	{
		"icon": "res://assets/ui/hint.png",
		"title": "Check before you finish",
		"text": "Check Build lets you review your habitat without submitting it."
	},
	{
		"icon": "res://assets/ui/Habitat/Items_Selected.png",
		"title": "Submission is final!",
		"text": "Submitting delivers your habitat and reveals your grade. You can't edit it or retrieve placed items afterward."
	}
]

# ==================================================
# TANK SELECTION
# ==================================================

var HABITAT_SAVE_PATH: String:
	get:
		return SaveManager.path("habitat_state.cfg")

var selected_tank: String = ""
var pending_tank: String = ""

@onready var tank_confirmation_dialog: ConfirmationDialog = (
	$TankConfirmationDialog
)

func _ready() -> void:
	CustomerAlerts.waiting_changed.connect(_on_customer_waiting_changed)
	CustomerLine.line_changed.connect(
		_on_regular_line_changed
	)
	GameClock.time_changed.connect(_on_time_changed)
	clock_label = GameClock.create_clock_label(self)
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
	refresh_habitat_order_display()
	setup_order_notes_button()

	build_ui = HABITAT_BUILD_UI.new() as Control
	add_child(build_ui)
	build_ui.call("start", self)

	# Keep the habitat interface above the builder artwork.
	# The transparent center lets the tank remain visible.
	habitat_interface.z_as_relative = false
	habitat_interface.z_index = 40

	# Keep the money balance visible above the interface.
	balance_label.z_as_relative = false
	balance_label.z_index = 80
	balance_label.mouse_filter = Control.MOUSE_FILTER_IGNORE

	# Never block buttons or habitat interactions.
	habitat_interface.mouse_filter = Control.MOUSE_FILTER_IGNORE

	# Only show the interface after a tank is selected.
	habitat_interface.visible = build_ui.visible

	# The builder is on Z=25. Keep navigation hover art in front
	# AND let the real navigation buttons receive the mouse.
	for nav_name in ["Pause", "Settings", "Shop", "Habitat", "Notes"]:
		var navigation_button: Control = get_node(nav_name + "Button")
		var hover_image: TextureRect = get_node(nav_name + "Hover")
		navigation_button.z_as_relative = false
		navigation_button.z_index = 70
		navigation_button.mouse_filter = Control.MOUSE_FILTER_STOP
		hover_image.z_as_relative = false
		hover_image.z_index = 71
		hover_image.mouse_filter = Control.MOUSE_FILTER_IGNORE

	# ==================================================
	# KEEP NOTIFICATION BELLS ABOVE HABITAT
	# ==================================================

	for bell in [$BellNotification, $NotesDiscoveryBell]:

		# Make sure the bell receives clicks.
		bell.mouse_filter = Control.MOUSE_FILTER_STOP

		# Draw above the habitat builder.
		bell.z_as_relative = false
		bell.z_index = 100

		# Move after the builder in the scene tree,
		# so it gets priority for mouse input too.
		move_child(bell, get_child_count() - 1)


	TutorialGuide.add_visual_help_button(
		self,
		"Habitat Guide",
		[
			{
				"icon": "res://assets/ui/restock.png",
				"title": "Add substrate",
				"text": "Open your tank and tap Restock."
			},
			{
				"icon": "res://assets/ui/Habitat/Flip_Selected.png",
				"title": "Flip your tank",
				"text": "Open the building grid."
			},
			{
				"icon": "res://assets/ui/Habitat/Items_Selected.png",
				"title": "Choose items",
				"text": "Buy supplies and place them."
			}
		],
		"Use + and - to change height layers."
	)

	var help_button: Control = get_node(
		"TutorialHelpButton"
	)

	help_button.z_as_relative = false
	help_button.z_index = 90

	# Show a small instruction instead of
	# automatically opening a blocking popup.
	_show_habitat_entry_hint()
	_create_completed_gallery_button()
	
	# Transition to the shop music
	BackgroundMusic.transition_to(2)


# ==================================================
# NONBLOCKING HABITAT INSTRUCTIONS
# ==================================================

func _show_habitat_entry_hint() -> void:

	var order: Dictionary = (
		HabitatRequests.get_active_request()
	)

	# No instruction needed while building.
	if not order.is_empty() and selected_tank != "":
		return

	var hint := Label.new()

	hint.name = "HabitatEntryHint"

	if order.is_empty():
		hint.text = (
			"No habitat orders yet! Help a customer in Shop."
		)
	else:
		hint.text = (
			"Tap View Order to review the request, then choose a tank."
		)

	hint.position = Vector2(255, 105)
	hint.size = Vector2(770, 42)

	hint.horizontal_alignment = (
		HORIZONTAL_ALIGNMENT_CENTER
	)

	hint.add_theme_font_size_override(
		"font_size", 21
	)

	hint.add_theme_color_override(
		"font_color", Color("#29201C")
	)

	hint.mouse_filter = (
		Control.MOUSE_FILTER_IGNORE
	)

	hint.z_as_relative = false
	hint.z_index = 45

	add_child(hint)

# ==================================================
# SHOW CUSTOMER REQUEST BEFORE TANK SELECTION
# ==================================================

func _show_pre_tank_order_popup() -> void:

	# Only show this before a tank is selected.
	if selected_tank != "":
		return

	var order: Dictionary = (
		HabitatRequests.get_active_request()
	)

	if order.is_empty():
		return

	# Don't open duplicate popups.
	if has_node("PreTankOrderPopup"):
		return

	var popup: CanvasLayer = (
		HABITAT_CHECK_POPUP.new()
	)

	popup.name = "PreTankOrderPopup"
	add_child(popup)

	# True = show customer requirements,
	# not the unfinished habitat's score.
	popup.open_for_order(order, true)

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

	# Hide the customer bell while choosing a tank.
	# Show it normally once a tank is selected.
	bell_notification.visible = (
		selected_tank != ""
		and (tutorial_customer_ready or regular_customer_ready)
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

func _on_notes_button_pressed() -> void:
	SoundPlayer.play_button()
	SceneManager.open_notebook()
	
func _on_next_day_button_pressed() -> void:
	SoundPlayer.play_button()
	GameClock.summary_day = GameClock.get_day()
	SceneManager.go_to("res://end_of_day.tscn")

func update_balance_label() -> void:
	balance_label.text = MoneyManager.format_money(
		MoneyManager.balance_cents
	).replace("$", "")
	
func _on_long_tank_button_pressed() -> void:
	SoundPlayer.play_button()
	ask_to_confirm_tank("long")

func _on_tall_tank_button_pressed() -> void:
	SoundPlayer.play_button()
	ask_to_confirm_tank("tall")
	

func ask_to_confirm_tank(tank_type: String) -> void:

	if HabitatRequests.get_active_request().is_empty():
		return

	# Tank choice is permanent for this order.
	if selected_tank != "":
		return

	if tank_type not in ["long", "tall"]:
		return

	pending_tank = tank_type

	var tank_name: String = (
		"Long Enclosure"
		if tank_type == "long"
		else "Tall Enclosure"
	)

	var message: String = (
		"Do you want to build a %s?\n\n"
		+ "You cannot change enclosure types "
		+ "after confirming your choice."
	) % tank_name

	TutorialGuide.show_confirmation(
		self,
		"Choose Your Enclosure",
		message,
		"Choose " + tank_type.capitalize(),
		Callable(self, "_on_tank_selection_confirmed")
	)


func _on_tank_selection_confirmed() -> void:

	if selected_tank != "" or pending_tank == "":
		return

	selected_tank = pending_tank
	pending_tank = ""

	# Restore the customer bell after tank selection.
	_on_customer_waiting_changed(
		CustomerAlerts.customer_waiting
	)
	
	var entry_hint: Label = (
		get_node_or_null("HabitatEntryHint") as Label
	)

	if is_instance_valid(entry_hint):
		entry_hint.hide()
		
	save_tank_selection()
	update_tank_buttons()
	_position_view_order_button()
	_update_completed_gallery_button()
	
	if is_instance_valid(build_ui):
		build_ui.call("refresh")
		habitat_interface.visible = build_ui.visible
		build_ui.call_deferred("_show_day0_open_tank_popup")

	# Selecting and preparing the enclosure costs 10 minutes.
	GameClock.advance_time(10)


func save_tank_selection() -> void:
	var request: Dictionary = (
		HabitatRequests.get_active_request()
	)

	if request.is_empty():
		return

	var day: int = int(request["day"])

	var config := ConfigFile.new()
	config.load(HABITAT_SAVE_PATH)

	config.set_value(
		"habitat",
		"day_%d_selected_tank" % day,
		selected_tank
	)

	if config.save(HABITAT_SAVE_PATH) != OK:
		push_error("Could not save tank selection!")


func load_tank_selection() -> void:
	selected_tank = ""
	pending_tank = ""

	var request: Dictionary = (
		HabitatRequests.get_active_request()
	)

	if request.is_empty():
		update_tank_buttons()
		return

	var day: int = int(request["day"])
	var config := ConfigFile.new()

	if config.load(HABITAT_SAVE_PATH) == OK:
		selected_tank = str(config.get_value(
			"habitat",
			"day_%d_selected_tank" % day,
			""
		))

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
		

func refresh_habitat_order_display() -> void:
	var active_order: Dictionary = (
		HabitatRequests.get_active_request()
	)

	var has_order: bool = not active_order.is_empty()

	$Background.texture = (
		TANK_SELECT_TEXTURE
		if has_order
		else EMPTY_HABITAT_TEXTURE
	)

	long_tank_button.visible = has_order
	tall_tank_button.visible = has_order
	
	# Only show View Order before choosing a tank.
	if is_instance_valid(view_order_button):
		_position_view_order_button()

# ==================================================
# HABITAT BUTTON STYLE
# ==================================================

func style_habitat_action_button(
	button: Button,
	accent: bool = false
) -> void:

	button.focus_mode = Control.FOCUS_NONE
	button.mouse_default_cursor_shape = (
		Control.CURSOR_POINTING_HAND
	)

	button.add_theme_font_size_override(
		"font_size", 16
	)

	for state in ["normal", "hover", "pressed", "disabled"]:

		var style := StyleBoxFlat.new()

		match state:
			"normal":
				style.bg_color = (
					Color("#F5CE86")
					if accent
					else Color("#F1E6D1")
				)

			"hover":
				style.bg_color = Color("#FFF0B8")

			"pressed":
				style.bg_color = Color("#D5B978")

			"disabled":
				style.bg_color = Color("#9C9184")

		style.border_color = Color("#29201C")
		style.set_border_width_all(3)
		style.set_corner_radius_all(8)

		style.shadow_color = Color(0, 0, 0, 0.25)
		style.shadow_size = 2
		style.shadow_offset = Vector2(0, 2)

		button.add_theme_stylebox_override(
			state, style
		)

	button.add_theme_color_override(
		"font_color", Color("#29201C")
	)

	button.add_theme_color_override(
		"font_hover_color", Color("#29201C")
	)

	button.add_theme_color_override(
		"font_pressed_color", Color("#29201C")
	)

	button.add_theme_color_override(
		"font_disabled_color", Color("#605750")
	)
	
# ==================================================
# VIEW CUSTOMER HABITAT ORDER
# ==================================================

func setup_order_notes_button() -> void:

	view_order_button = Button.new()

	view_order_button.name = "ViewOrderButton"
	view_order_button.text = "View Order"
	view_order_button.size = Vector2(140, 46)

	view_order_button.tooltip_text = (
		"Review the customer's habitat request."
	)

	style_habitat_action_button(view_order_button)

	view_order_button.z_as_relative = false
	view_order_button.z_index = 50

	# Only show the button when there is an order.
	view_order_button.visible = (
		not HabitatRequests.get_active_request().is_empty()
	)

	add_child(view_order_button)

	_position_view_order_button()

	view_order_button.pressed.connect(
		_on_view_order_pressed
	)
	

func _position_view_order_button() -> void:

	if not is_instance_valid(view_order_button):
		return

	# View Order is ONLY available before
	# the player chooses an enclosure.
	var has_order: bool = (
		not HabitatRequests.get_active_request().is_empty()
	)

	view_order_button.visible = (
		has_order and selected_tank == ""
	)

	# No View Order button once a tank is chosen.
	if not view_order_button.visible:
		return

	view_order_button.size = Vector2(124, 46)
	view_order_button.position = Vector2(578, 160)

# ==================================================
# VIEW CUSTOMER HABITAT ORDER
# ==================================================

func _on_view_order_pressed() -> void:

	if HabitatRequests.get_active_request().is_empty():
		return

	# View Order is only available before
	# choosing a tank.
	if selected_tank != "":
		return

	SoundPlayer.play_button()
	_show_pre_tank_order_popup()


# ==================================================
# SUBMIT ORDER FROM THE FLIPPED BUILDER
# ==================================================


func _ask_to_submit_order() -> void:

	if submission_in_progress:
		return

	var order: Dictionary = (
		HabitatRequests.get_active_request()
	)

	if order.is_empty():
		return

	# Only submit from the flipped builder.
	if not is_instance_valid(build_ui):
		return

	if not bool(build_ui.get("is_flipped")):
		return

	# Keep existing submission requirements.
	var blocker: String = (
		HabitatRequests.get_submission_blocker()
	)

	if blocker != "":
		TutorialGuide.show_message(
			self,
			"Habitat Not Ready!",
			blocker
		)
		return

	# Explain final submission the first time.
	if not TutorialGuide._has_seen(
		"first_submit_order_tutorial_v1"
	):
		var opened: bool = (
			TutorialGuide.show_once_any_day_visual(
				self,
				"first_submit_order_tutorial_v1",
				"Ready to Deliver?",
				FIRST_SUBMIT_ORDER_CARDS,
				"You can still cancel at the confirmation screen.",
				Callable(self, "_ask_to_submit_order"),
				"Continue"
			)
		)

		if opened:
			return

		# Another popup may be active.
		# Don't open the confirmation over it.
		return

	var animal_name: String = str(
		order.get("animal_name", "the animal")
	)

	# Do NOT reveal care scores or grades
	# before the player submits the habitat.
	var message: String = (
		"Ready to turn in %s's habitat?\n\n"
		+ "Your customer will grade your habitat "
		+ "based on their preferences, animal care, "
		+ "and design style.\n\n"
		+ "Once submitted, you cannot change "
		+ "the habitat or retrieve placed items.\n\n"
		+ "Are you sure you're finished?"
	) % animal_name

	TutorialGuide.show_confirmation(
		self,
		"Submit Order?",
		message,
		"Submit Order",
		Callable(self, "_submit_order")
	)

# ==================================================
# ACTUALLY SUBMIT THE HABITAT
# ==================================================

func _submit_order() -> void:

	if submission_in_progress:
		return

	var result: Dictionary = (
		HabitatRequests.submit_active_request()
	)

	if result.is_empty():
		TutorialGuide.show_message(
			self,
			"Submission Failed",
			"The habitat could not be submitted. "
			+ "Your order is still active."
		)
		return

	submission_in_progress = true

	# Release a waiting habitat customer if needed.
	# Normally Let's Build! already does this.
	if (
		CustomerLine.front_is_habitat()
		and not CustomerLine.customers.is_empty()
	):

		var front: Dictionary = (
			CustomerLine.customers[0]
		)

		if int(front.get("request_day", -1)) == int(
			result.get("day", -2)
		):
			CustomerLine.serve_front()

	# Prevent clicking Submit Order again.
	if is_instance_valid(build_ui):
		var button: Button = (
			build_ui.get("submit_order_button") as Button
		)

		if is_instance_valid(button):
			button.disabled = true

	# Same grading screen as before.
	var display: Control = (
		HABITAT_GRADE_DISPLAY.new()
	)

	add_child(display)
	display.name = "HabitatGradeDisplay"

	display.show_report(
		result,
		false,
		Callable(self, "_on_grade_result_closed")
	)

	# Celebrate a successful habitat submission.
	SoundPlayer.play_habitat_complete()


# ==================================================
# CONTINUE -> STORE
# ==================================================

func _on_grade_result_closed() -> void:
	SceneManager.go_to("res://store.tscn")


# ==================================================
# COMPLETED HABITAT GALLERY BUTTON
# ==================================================

func _create_completed_gallery_button() -> void:

	gallery_button = Button.new()

	gallery_button.name = "CompletedHabitatGalleryButton"
	gallery_button.text = "Past Habitats"
	gallery_button.position = Vector2(1040, 160)
	gallery_button.size = Vector2(190, 46)

	gallery_button.tooltip_text = (
		"Revisit habitats you've already completed."
	)

	style_habitat_action_button(gallery_button)

	gallery_button.z_as_relative = false
	gallery_button.z_index = 60

	add_child(gallery_button)

	gallery_button.pressed.connect(SoundPlayer.play_button)

	gallery_button.pressed.connect(
		_open_completed_gallery
	)

	_update_completed_gallery_button()


func _update_completed_gallery_button() -> void:

	if not is_instance_valid(gallery_button):
		return

	# Available on the initial Habitat page,
	# but only after completing an order.
	gallery_button.visible = (
		selected_tank == ""
		and not HabitatRequests.completed_results.is_empty()
	)


# ==================================================
# OPEN COMPLETED HABITAT GALLERY
# ==================================================

func _open_completed_gallery() -> void:
	
	# No completed habitats in a fresh game.
	if HabitatRequests.completed_results.is_empty():
		return
		
	if is_instance_valid(gallery_overlay):
		return

	# Darken the current page and block clicks behind it.
	gallery_overlay = ColorRect.new()
	gallery_overlay.name = "CompletedHabitatGallery"
	gallery_overlay.color = Color(0.08, 0.06, 0.05, 0.76)
	gallery_overlay.position = Vector2.ZERO
	gallery_overlay.size = Vector2(1280, 720)

	gallery_overlay.mouse_filter = (
		Control.MOUSE_FILTER_STOP
	)

	gallery_overlay.z_as_relative = false
	gallery_overlay.z_index = 120

	# Pause the in-game clock while browsing.
	gallery_overlay.add_to_group("clock_pause")

	add_child(gallery_overlay)

	# Play when the completed habitats gallery opens.
	SoundPlayer.play_popup_open()


	# ==========================================
	# MAIN CREAM PANEL
	# ==========================================

	var panel := Panel.new()

	panel.position = Vector2(235, 100)
	panel.size = Vector2(810, 520)

	var panel_style := StyleBoxFlat.new()

	panel_style.bg_color = Color("#FFF2D9")
	panel_style.border_color = Color("#29201C")
	panel_style.set_border_width_all(4)
	panel_style.set_corner_radius_all(12)

	panel.add_theme_stylebox_override(
		"panel",
		panel_style
	)

	gallery_overlay.add_child(panel)

	# ==========================================
	# TITLE
	# ==========================================

	var title := Label.new()

	title.text = "My Completed Habitats"
	title.position = Vector2(30, 20)
	title.size = Vector2(680, 44)

	title.add_theme_font_size_override(
		"font_size", 30
	)

	title.add_theme_color_override(
		"font_color",
		Color("#29201C")
	)

	panel.add_child(title)

	var subtitle := Label.new()

	subtitle.text = (
		"Choose a habitat to revisit your creation!"
	)

	subtitle.position = Vector2(33, 66)
	subtitle.size = Vector2(700, 28)

	subtitle.add_theme_font_size_override(
		"font_size", 17
	)

	subtitle.add_theme_color_override(
		"font_color",
		Color("#605750")
	)

	panel.add_child(subtitle)

	# ==========================================
	# CLOSE BUTTON
	# ==========================================

	var close_button := Button.new()

	close_button.text = "X"
	close_button.position = Vector2(740, 20)
	close_button.size = Vector2(44, 44)
	
	# Only show X when visiting the gallery normally.
	close_button.visible = (
		not SceneManager.gallery_from_results
	)

	style_habitat_action_button(
		close_button,
		false
	)

	panel.add_child(close_button)

	close_button.pressed.connect(SoundPlayer.play_button)

	close_button.pressed.connect(
		_close_completed_gallery
	)

	# ==========================================
	# SCROLLABLE HABITAT LIST
	# ==========================================
	
	var scroll := ScrollContainer.new()

	scroll.position = Vector2(30, 115)

	# Shorter list when we need a Back button.
	scroll.size = Vector2(
		750,
		330 if SceneManager.gallery_from_results else 380
	)

	panel.add_child(scroll)

	var rows := VBoxContainer.new()

	rows.custom_minimum_size = Vector2(715, 0)

	rows.add_theme_constant_override(
		"separation", 12
	)

	scroll.add_child(rows)

	# Each saved result is one completed habitat.
	for result in HabitatRequests.completed_results:

		var day: int = int(
			result.get("day", -1)
		)
		
		var _completed_day: int = int(
			result.get("submitted_day", day)
		)

		var animal_name: String = str(
			result.get("animal_name", "Animal")
		)

		var animal_species: String = str(
			result.get("animal_type", "Animal")
		)

		# Use the specific species name from
		# the customer's original order.
		for order in HabitatRequests.requests:

			if int(order.get("day", -2)) == day:

				animal_species = str(
					order.get(
						"animal_species",
						animal_species
					)
				)

				break

		var grade: String = str(
			result.get("grade", "F")
		)

		var row_button := Button.new()

		row_button.text = (
			"Completed Day %d  |  %s (%s)  |  Grade %s"
			% [
				_completed_day,
				animal_name,
				animal_species,
				grade
			]
		)

		row_button.custom_minimum_size = (
			Vector2(715, 55)
		)

		row_button.size_flags_horizontal = (
			Control.SIZE_EXPAND_FILL
		)

		style_habitat_action_button(
			row_button,
			true
		)

		rows.add_child(row_button)

		row_button.pressed.connect(
			_show_past_habitat.bind(
				result.duplicate(true)
			)
		)

	# ==========================================
	# BACK TO RESULTS BUTTON
	# ==========================================

	if SceneManager.gallery_from_results:

		var back_button := Button.new()

		back_button.name = "BackToResultsButton"
		back_button.text = "Back to Results"

		back_button.position = Vector2(300, 460)
		back_button.size = Vector2(210, 46)

		style_habitat_action_button(
			back_button,
			false
		)

		panel.add_child(back_button)

		back_button.pressed.connect(SoundPlayer.play_button)

		back_button.pressed.connect(
			_close_completed_gallery
		)



# ==================================================
# CLOSE THE GALLERY
# ==================================================


func _close_completed_gallery() -> void:

	if is_instance_valid(gallery_overlay):
		gallery_overlay.queue_free()

	gallery_overlay = null

	# Only go back to Results if we opened
	# the gallery from the Win Screen.
	if SceneManager.gallery_from_results:
		SceneManager.return_to_win_results()



# ==================================================
# VIEW A COMPLETED HABITAT
# ==================================================

func _show_past_habitat(result: Dictionary) -> void:

	if not is_instance_valid(gallery_overlay):
		return

	SoundPlayer.play_button()

	# Temporarily hide the gallery list.
	gallery_overlay.hide()

	# Reuse the existing grading screen.
	# It already draws the saved enclosure,
	# items, animal, and original grade.
	var display: Control = (
		HABITAT_GRADE_DISPLAY.new()
	)

	add_child(display)

	display.name = "PastHabitatDisplay"

	display.show_report(
		result,
		false,
		Callable(
			self,
			"_return_to_completed_gallery"
		).bind(display),
		true
	)


# ==================================================
# RETURN TO THE GALLERY LIST
# ==================================================

func _return_to_completed_gallery(
	display: Control
) -> void:

	if is_instance_valid(display):
		display.queue_free()

	if is_instance_valid(gallery_overlay):
		gallery_overlay.show()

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
