extends Control

const RESTOCK_COST_CENTS: int = 500

var clock_label: Label


func setup_clock_label() -> void:

	clock_label = Label.new()
	clock_label.name = "ClockLabel"
	clock_label.position = Vector2(982, 72)
	clock_label.size = Vector2(270, 36)
	clock_label.z_index = 10

	clock_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	clock_label.mouse_filter = Control.MOUSE_FILTER_IGNORE

	clock_label.add_theme_font_size_override(
		"font_size", 24
	)

	clock_label.add_theme_color_override(
		"font_color", Color.WHITE
	)

	clock_label.add_theme_color_override(
		"font_outline_color", Color.BLACK
	)

	clock_label.add_theme_constant_override(
		"outline_size", 4
	)

	add_child(clock_label)
	update_clock_label()


func update_clock_label() -> void:

	if clock_label != null:
		clock_label.text = GameClock.get_time_string()



# ==================================================
# DAY 0 TUTORIAL
# ==================================================

enum TutorialStep {
	RESTOCK,
	OPEN_STORE,
	FREE_EXPLORE
}

var tutorial_step: int = TutorialStep.RESTOCK


const STORE_WELCOME_TEXT = """Welcome to Co-Habitat! You're in charge of a little pet supply store.

First, tap a red ! above an empty shelf to restock it. Then click the sign on the doors to open your shop.

Restocking costs $5 per shelf and takes 5 in-game minutes, so spend wisely!

Customers walk to the counter, even while you're looking at another screen. A bell will appear once someone reaches the counter.

Help customers to earn money and discover animal-care clues. Your Critter Notebook keeps track of what you've learned!"""


const STORE_HELP_TEXT = """STORE BASICS

1. Tap a red ! to restock an empty shelf. Each shelf costs $5 and takes 5 in-game minutes.
2. Click the door sign to open or close your shop.
3. A customer may arrive while you're visiting another screen.
4. When a customer reaches the counter, a bell appears. Click the customer to complete the sale.
5. Sales earn money and may teach you something new for your Critter Notebook.

The balance in the top right shows the money available to your store."""


const CUSTOMER_HELP_TEXT = """Your first customer has reached the counter!

The bell appears only after someone finishes walking up. Tap the customer to complete their purchase.

You can explore your Notebook or Habitat while a customer is still walking. They'll keep approaching the counter in the background."""


@onready var tutorial_label: Label = $TutorialLabel


# ==================================================
# SAVE FILE
# ==================================================

const STORE_SAVE_PATH = "user://store_state.cfg"


# ==================================================
# STORE BUTTONS
# ==================================================

@onready var open_toggle: TextureButton = $OpenToggle
@onready var next_day_button: TextureButton = $NextDayButton


# ==================================================
# SHELF IMAGES
# ==================================================

@onready var shelf_1: TextureRect = $Shelf1
@onready var shelf_2: TextureRect = $Shelf2
@onready var shelf_3: TextureRect = $Shelf3
@onready var shelf_4: TextureRect = $Shelf4


# ==================================================
# SHELF RESTOCK BUTTONS
# ==================================================

@onready var shelf_1_button: TextureButton = $Shelf1RestockButton
@onready var shelf_2_button: TextureButton = $Shelf2RestockButton
@onready var shelf_3_button: TextureButton = $Shelf3RestockButton
@onready var shelf_4_button: TextureButton = $Shelf4RestockButton


# ==================================================
# DAY / NIGHT OVERLAYS
# ==================================================

@onready var night_overlay: TextureRect = $NightOverlay
@onready var night_windows: TextureRect = $NightWindows
@onready var lights_overlay: TextureRect = $LightsOverlay


# ==================================================
# MONEY DISPLAY
# ==================================================

@onready var balance_label: Label = $BalanceLabel


# ==================================================
# RESTOCK BUTTON TEXTURES
# ==================================================

var restock_day_texture = preload(
	"res://assets/ui/restock.png"
)

# ==================================================
# OPEN / CLOSED SIGN TEXTURES
# ==================================================

# Store OPEN = Player sees red CLOSED sign.
# Store CLOSED = Player sees green OPEN sign.

var open_sign_texture = preload(
	"res://assets/store/closed_sign.png"
)

var closed_sign_texture = preload(
	"res://assets/store/open_sign.png"
)

var open_sign_hover_texture = preload(
	"res://assets/store/closed_sign_selected.png"
)

var closed_sign_hover_texture  = preload(
	"res://assets/store/open_sign_selected.png"
)


# ==========================================
# CUSTOMER DISCOVERY POPUP
# ==========================================

const DISCOVERY_ANIMAL_NAMES = {
	"python": "Ball Pythons",
	"corn": "Corn Snakes",
	"gecko": "Crested Geckos",
	"chameleon": "Chameleons",
	"pacman": "Pac-Man Frogs",
	"treefrog": "Red-Eyed Tree Frogs"
}

var discovery_popup: AcceptDialog


# ==========================================
# CREATE DISCOVERY POPUP
# ==========================================

func setup_discovery_popup() -> void:

	discovery_popup = AcceptDialog.new()
	discovery_popup.add_to_group("clock_pause")
	
	discovery_popup.title = "New Discovery!"
	discovery_popup.ok_button_text = "Awesome!"

	add_child(discovery_popup)


# ==========================================
# SHOW DISCOVERY POPUP
# ==========================================

func show_discovery_popup(animal_id: String) -> void:

	var animal_name: String = str(
		DISCOVERY_ANIMAL_NAMES.get(animal_id, "an animal")
	)

	discovery_popup.dialog_text = (
		"Your customer bought $15.00 in supplies!\n\n"
		+ "You earned a clue about " + animal_name + "!\n\n"
		+ "Open the Critter Notebook. Yellow clue buttons mean "
		+ "a note is ready to reveal. Gray buttons mean "
		+ "you haven't discovered that note yet."
	)

	discovery_popup.popup_centered(Vector2i(580, 270))


# ==================================================
# DAY 0 SHOPPING CUSTOMERS
# ==================================================

const TUTORIAL_CUSTOMERS = [
	preload("res://assets/characters/Emma/Emma_Front.png"),
	preload("res://assets/characters/Claire/Claire_Front.png"),
	preload("res://assets/characters/Paige/Paige_Front.png"),
	preload("res://assets/characters/Zuri/Zuri_Front.png"),
	preload("res://assets/characters/Sophie/Sophie_Front.png"),
	preload("res://assets/characters/Elliot/Elliot_Front.png"),
	preload("res://assets/characters/Milo/Milo_Front.png"),
	preload("res://assets/characters/Damian/Damian_Front.png"),
	preload("res://assets/characters/Beckett/Beckett_Front.png"),
	preload("res://assets/characters/Grant/Grant_Front.png")
]

# Character names below are used to load the corresponding
# Front/Back/Walk images from assets/characters.
const TUTORIAL_CUSTOMER_NAMES = [
	"Emma",
	"Claire",
	"Paige",
	"Zuri",
	"Sophie",
	"Elliot",
	"Milo",
	"Damian",
	"Beckett",
	"Grant"
]

var tutorial_customer_index: int = -1
var tutorial_customer_served: bool = false
var tutorial_customer_announced: bool = false

@onready var customer_image: TextureRect = $CustomerImage
@onready var customer_interact_button: TextureButton = $CustomerInteractButton
@onready var bell_notification: TextureButton = $BellNotification

var bell_day_texture: Texture2D = preload("res://assets/ui/bell.png")

# ==================================================
# CUSTOMER WALKING ANIMATION
# ==================================================

# These are full-canvas TextureRect dimensions, not the visible
# character's bounding box. Keep the original counter size.
const CUSTOMER_COUNTER_POSITION = Vector2(64, 72)
const CUSTOMER_COUNTER_SIZE = Vector2(1152, 648)

# A small customer centered inside the glass doors.
const CUSTOMER_DOOR_POSITION = Vector2(467, 160)
const CUSTOMER_DOOR_SIZE = Vector2(346, 195)

const CUSTOMER_WALK_SECONDS = 1.8
const CUSTOMER_FRAME_SECONDS = 0.16
const CUSTOMER_AFTER_PURCHASE_DELAY = 1.0

enum CustomerMotion { NONE, ENTERING, WAITING, EXITING }

var customer_motion_state: int = CustomerMotion.NONE
var customer_move_tween: Tween
var walk_frame_elapsed: float = 0.0
var walk_frames: Array[Texture2D] = []

var tutorial_customer_walk_progress: float = 0.0

var tutorial_customer_exit_pending: bool = false
var tutorial_customer_exit_progress: float = 0.0

# ==================================================
# INITIALIZATION
# ==================================================

func _ready() -> void:

	# Connect game clock signals.
	if not GameClock.time_changed.is_connected(
		update_store_visuals
	):
		GameClock.time_changed.connect(
			update_store_visuals
		)

	if not GameClock.day_ended.is_connected(
		_on_day_ended
	):
		GameClock.day_ended.connect(
			_on_day_ended
		)

	# Load saved store information.
	load_store_state()
	
	setup_clock_label()

	# Resume automatic time for an already-open store.
	if open_toggle.button_pressed:
		GameClock.start_clock()

	# Update store appearance.
	update_store_visuals()
	update_next_day_button()

	# Connect the money system.
	if not MoneyManager.balance_changed.is_connected(
		update_balance_label
	):
		MoneyManager.balance_changed.connect(
			update_balance_label
		)

	update_balance_label()
	
	bell_notification.hide()

	CustomerAlerts.waiting_changed.connect(
		_on_customer_waiting_changed
	)

	# Restore tutorial progress.
	update_tutorial_hint()
	update_tutorial_customer()
	
	
	# Add help button and first-time welcome.
	TutorialGuide.add_help_button(
		self, "Store Guide", STORE_HELP_TEXT
	)

	if tutorial_step == TutorialStep.RESTOCK:
		TutorialGuide.show_once(
			self,
			"welcome_store",
			"Welcome to Co-Habitat!",
			STORE_WELCOME_TEXT
		)

	print("Current time: ", GameClock.get_time_string())
	
	# Prepare the discovery popup
	setup_discovery_popup()

func _exit_tree() -> void:
	if (
		customer_motion_state == CustomerMotion.ENTERING
		or customer_motion_state == CustomerMotion.EXITING
		or tutorial_customer_exit_pending
	):
		save_store_state()
		
# ==================================================
# NAVIGATION BUTTONS
# ==================================================

func _on_pause_button_pressed() -> void:
	SceneManager.go_to("res://pause.tscn")


func _on_settings_button_pressed() -> void:
	SceneManager.go_to("res://settings.tscn")


func _on_habitat_button_pressed() -> void:
	SceneManager.go_to("res://habitat.tscn")


func _on_notes_button_pressed() -> void:
	SceneManager.open_notebook()


# ==================================================
# SHELF RESTOCKING
# ==================================================

func _on_shelf_1_restock_button_pressed() -> void:
	try_restock_shelf(shelf_1, shelf_1_button)


func _on_shelf_2_restock_button_pressed() -> void:
	try_restock_shelf(shelf_2, shelf_2_button)


func _on_shelf_3_restock_button_pressed() -> void:
	try_restock_shelf(shelf_3, shelf_3_button)


func _on_shelf_4_restock_button_pressed() -> void:
	try_restock_shelf(shelf_4, shelf_4_button)


func try_restock_shelf(
	shelf: TextureRect,
	restock_button: TextureButton
) -> void:

	# Don't charge for an already stocked shelf.
	if shelf.visible:
		return

	# Try to purchase the supplies.
	if not MoneyManager.spend(RESTOCK_COST_CENTS):

		var dialog := AcceptDialog.new()
		dialog.title = "Not Enough Money!"
		dialog.dialog_text = (
			"Restocking this shelf costs "
			+ MoneyManager.format_money(RESTOCK_COST_CENTS)
			+ ".\n\nYour current balance is "
			+ MoneyManager.format_money(
				MoneyManager.balance_cents
			)
			+ "."
		)

		add_child(dialog)
		dialog.add_to_group("clock_pause")
		dialog.popup_hide.connect(dialog.queue_free)
		dialog.popup_centered(Vector2i(500, 200))
		return

	# The purchase succeeded!
	shelf.show()
	restock_button.hide()

	# Save shelf state and apply existing tutorial/time logic.
	tutorial_shelf_restocked()


# ==================================================
# OPEN / CLOSED STORE TOGGLE
# ==================================================

func _on_open_toggle_toggled(toggled_on: bool) -> void:

	update_open_toggle_appearance()
	# DAY 0: Prevent opening before restocking.
	if (
		GameClock.get_day() == 0
		and tutorial_step == TutorialStep.RESTOCK
		and toggled_on
	):
		# Immediately return the sign to CLOSED.
		# This does not trigger another toggle signal.
		open_toggle.set_pressed_no_signal(false)
		update_open_toggle_appearance()

		# Give the player a friendly reminder!
		tutorial_label.show()
		
		tutorial_label.text = (
		    "Stock a shelf first! Tap any red ! before opening."
		)


		print("Cannot open yet! Restock a shelf first.")

		update_next_day_button()
		save_store_state()
		return

	# Normal opening and closing behavior.
	if toggled_on:
		print("The store is now OPEN!")

		# Advance tutorial only when opening.
		if GameClock.get_day() == 0:
			if tutorial_step == TutorialStep.OPEN_STORE:
				tutorial_step = TutorialStep.FREE_EXPLORE

	else:
		print("The store is now CLOSED!")

	update_tutorial_hint()
	update_next_day_button()
	# Save before requesting an arrival: the autoload checks this file.
	
	save_store_state()

	# Start the automatic clock after the first opening.
	if toggled_on:
		GameClock.start_clock()

	update_tutorial_customer()



# ==================================================
# DAY / NIGHT VISUALS
# ==================================================

func update_store_visuals() -> void:

	var is_night = GameClock.is_night()

	# Environment layers.
	night_overlay.visible = is_night
	night_windows.visible = is_night
	lights_overlay.visible = is_night

	# OPEN / CLOSED sign.
	# Button pressed = Store OPEN = Red CLOSED sign.
	# Button normal = Store CLOSED = Green OPEN sign.

	update_open_toggle_appearance()

	# Check whether Next Day should be visible.
	update_next_day_button()
	
	update_clock_label()



func update_open_toggle_appearance() -> void:
	open_toggle.texture_normal = open_sign_texture
	open_toggle.texture_hover = open_sign_hover_texture

	if open_toggle.button_pressed and open_toggle.is_hovered():
		open_toggle.texture_pressed = closed_sign_hover_texture
	else:
		open_toggle.texture_pressed = closed_sign_texture


# ==================================================
# NEXT DAY BUTTON
# ==================================================

func update_next_day_button() -> void:

	next_day_button.visible = (
		GameClock.is_night()
		and not open_toggle.button_pressed
	)


func _on_next_day_button_pressed() -> void:

	GameClock.summary_day = GameClock.get_day()

	SceneManager.go_to(
		"res://end_of_day.tscn"
	)


func _on_day_ended(day_number: int) -> void:

	GameClock.summary_day = day_number

	SceneManager.go_to(
		"res://end_of_day.tscn"
	)


# ==================================================
# STORE BALANCE DISPLAY
# ==================================================

func update_balance_label() -> void:

	balance_label.text = MoneyManager.format_money(
		MoneyManager.balance_cents
	).replace("$", "")


# ==================================================
# TUTORIAL INSTRUCTIONS
# ==================================================


func update_tutorial_hint() -> void:

	# Only show introductory objectives on Day 0.
	if GameClock.get_day() != 0 or tutorial_customer_served:
		tutorial_label.hide()
		return

	tutorial_label.show()

	match tutorial_step:

		TutorialStep.RESTOCK:
			tutorial_label.text = (
				"DAY 0: Tap a red ! to restock an empty shelf."
			)

		TutorialStep.OPEN_STORE:
			tutorial_label.text = (
				"Great job! Now click the door sign to OPEN the shop."
			)

		TutorialStep.FREE_EXPLORE:

			if not open_toggle.button_pressed:
				tutorial_label.text = (
					"Store closed. Use the door sign when you're ready."
				)

			elif CustomerAlerts.customer_at_counter:
				tutorial_label.text = (
					"A customer is here! Click the green button above them to make a sale."
				)

			elif CustomerAlerts.customer_waiting:
				tutorial_label.text = (
					"A customer is coming! Wait for them to reach the counter."
				)

			else:
				tutorial_label.text = (
					"Store is open! Explore Habitat or Notebook while you wait."
				)


func tutorial_shelf_restocked() -> void:

	if GameClock.get_day() == 0:
		if tutorial_step == TutorialStep.RESTOCK:
			tutorial_step = TutorialStep.OPEN_STORE

	update_tutorial_hint()
	save_store_state()

	# Every restocked shelf costs 5 in-game minutes.
	GameClock.advance_time(5)


# ==================================================
# TUTORIAL SHOPPING CUSTOMER
# ==================================================


func tutorial_customer_is_eligible() -> bool:
	return (
		GameClock.get_day() == 0
		and tutorial_step == TutorialStep.FREE_EXPLORE
		and not tutorial_customer_served
		and open_toggle.button_pressed
	)


func update_tutorial_customer() -> void:
	# Do not interrupt an active exit animation.
	if customer_motion_state == CustomerMotion.EXITING:
		return

	# Resume a customer's unfinished departure.
	# This must happen BEFORE checking tutorial eligibility,
	# because a customer who purchased items is already served.
	if tutorial_customer_exit_pending:
		start_customer_walk_out()
		return

	if not tutorial_customer_is_eligible():
		cancel_tutorial_customer()
		return

	# Customer is already entering or waiting.
	if customer_motion_state != CustomerMotion.NONE:
		return


	if CustomerAlerts.customer_waiting:
		show_waiting_customer()
	else:

		# Choose the customer before they begin arriving
		# so their identity is saved across scene changes
		if tutorial_customer_index == -1:

			tutorial_customer_index = randi_range(
				0,
				TUTORIAL_CUSTOMER_NAMES.size() - 1
			)

			save_store_state()

		CustomerAlerts.request_arrival()



func cancel_tutorial_customer() -> void:
	customer_motion_state = CustomerMotion.NONE

	# Closing the shop/day ends the current arrival. A new arrival should
	# be allowed to walk in and announce itself next time.
	var needs_save: bool = (
		tutorial_customer_announced
		or tutorial_customer_walk_progress > 0.0
	)

	tutorial_customer_announced = false
	tutorial_customer_walk_progress = 0.0

	if needs_save:
		save_store_state()

	walk_frames.clear()

	if customer_move_tween != null and customer_move_tween.is_running():
		customer_move_tween.kill()

	customer_image.hide()
	customer_interact_button.hide()
	bell_notification.hide()
	CustomerAlerts.cancel_customer()


func show_waiting_customer() -> void:
	if customer_motion_state != CustomerMotion.NONE:
		return

	# Choose once and save: the same character remains after scene changes.
	if tutorial_customer_index == -1:
		tutorial_customer_index = randi_range(
			0, TUTORIAL_CUSTOMER_NAMES.size() - 1
		)
		save_store_state()

	if tutorial_customer_announced or CustomerAlerts.customer_at_counter:
		restore_customer_at_counter()
	else:
		start_customer_walk_in()


func restore_customer_at_counter() -> void:
	
	# Stop any unfinished visual walking animation
	if customer_move_tween != null and customer_move_tween.is_running():
		customer_move_tween.kill()

	# Remember that the customer is at the counter
	tutorial_customer_announced = true
	tutorial_customer_walk_progress = 1.0

	var customer_name: String = TUTORIAL_CUSTOMER_NAMES[tutorial_customer_index]

	customer_motion_state = CustomerMotion.WAITING
	customer_image.position = CUSTOMER_COUNTER_POSITION
	customer_image.size = CUSTOMER_COUNTER_SIZE
	customer_image.texture = get_customer_texture(customer_name, "Front")
	walk_frames.clear()
	customer_image.show()
	customer_interact_button.show()
	update_bell_visibility()
	
	
	update_tutorial_hint()

	TutorialGuide.show_once(
		self,
		"counter_customer",
		"Your First Customer!",
		CUSTOMER_HELP_TEXT
	)



func get_customer_texture(
	customer_name: String, direction: String, frame: int = 0
) -> Texture2D:
	var stem: String = "res://assets/characters/%s/%s_%s" % [
		customer_name, customer_name, direction
	]
	var path: String = stem + ".png"

	if frame != 0:
		path = "%s_Walk%d.png" % [stem, frame]

	var result: Texture2D = load(path) as Texture2D
	if result == null:
		push_error("Missing character texture: " + path)
	return result


func set_walk_frames(customer_name: String, direction: String) -> void:
	walk_frames.clear()
	walk_frames.append(get_customer_texture(customer_name, direction, 1))
	walk_frames.append(get_customer_texture(customer_name, direction, 0))
	walk_frames.append(get_customer_texture(customer_name, direction, 2))
	walk_frames.append(get_customer_texture(customer_name, direction, 0))
	walk_frame_elapsed = 0.0


func start_customer_walk_in() -> void:
	var customer_name: String = TUTORIAL_CUSTOMER_NAMES[tutorial_customer_index]

	customer_motion_state = CustomerMotion.ENTERING

	var progress: float = clampf(
		maxf(
			tutorial_customer_walk_progress,
			CustomerAlerts.get_walk_progress()
		),
		0.0,
		0.999
	)

	tutorial_customer_walk_progress = progress

	set_customer_entry_progress(progress)

	customer_image.texture = get_customer_texture(customer_name, "Front")
	set_walk_frames(customer_name, "Front")
	walk_frame_elapsed = progress * CUSTOMER_WALK_SECONDS

	customer_interact_button.hide()
	bell_notification.hide()
	customer_image.show()

	if customer_move_tween != null and customer_move_tween.is_running():
		customer_move_tween.kill()

	customer_move_tween = create_tween()
	customer_move_tween.set_trans(Tween.TRANS_LINEAR)

	customer_move_tween.tween_method(
		set_customer_entry_progress,
		progress,
		1.0,
		CUSTOMER_WALK_SECONDS * (1.0 - progress)
	)

	customer_move_tween.finished.connect(on_customer_walk_finished)


func set_customer_entry_progress(progress: float) -> void:
	tutorial_customer_walk_progress = progress

	# Preserve the original smooth walking transition.
	var eased_progress: float = (
		1.0 - cos(PI * progress)
	) / 2.0

	customer_image.position = CUSTOMER_DOOR_POSITION.lerp(
		CUSTOMER_COUNTER_POSITION,
		eased_progress
	)

	customer_image.size = CUSTOMER_DOOR_SIZE.lerp(
		CUSTOMER_COUNTER_SIZE,
		eased_progress
	)

func start_customer_walk_out() -> void:
	var customer_name: String = TUTORIAL_CUSTOMER_NAMES[tutorial_customer_index]

	customer_motion_state = CustomerMotion.EXITING
	tutorial_customer_exit_pending = true

	# Resume from the saved exit progress.
	var progress: float = clampf(
		tutorial_customer_exit_progress, 0.0, 0.999
	)

	tutorial_customer_exit_progress = progress

	# Restore the exact position and size.
	set_customer_exit_progress(progress)

	# Use the customer's back-facing walking frames.
	customer_image.texture = get_customer_texture(customer_name, "Back")
	set_walk_frames(customer_name, "Back")
	walk_frame_elapsed = progress * CUSTOMER_WALK_SECONDS

	customer_interact_button.hide()
	bell_notification.hide()
	customer_image.show()

	if customer_move_tween != null and customer_move_tween.is_running():
		customer_move_tween.kill()

	customer_move_tween = create_tween()
	customer_move_tween.set_trans(Tween.TRANS_LINEAR)

	customer_move_tween.tween_method(
		set_customer_exit_progress,
		progress,
		1.0,
		CUSTOMER_WALK_SECONDS * (1.0 - progress)
	)

	customer_move_tween.finished.connect(on_customer_walk_finished)


func set_customer_exit_progress(progress: float) -> void:
	tutorial_customer_exit_progress = progress

	# Match the smooth movement used when entering.
	var eased_progress: float = (
		1.0 - cos(PI * progress)
	) / 2.0

	# Move from counter to doors.
	customer_image.position = CUSTOMER_COUNTER_POSITION.lerp(
		CUSTOMER_DOOR_POSITION,
		eased_progress
	)

	# Shrink from counter size to door size.
	customer_image.size = CUSTOMER_COUNTER_SIZE.lerp(
		CUSTOMER_DOOR_SIZE,
		eased_progress
	)

func _process(delta: float) -> void:
	if (
		customer_motion_state != CustomerMotion.ENTERING
		and customer_motion_state != CustomerMotion.EXITING
	):
		return

	if walk_frames.is_empty():
		return

	walk_frame_elapsed += delta
	var frame_index: int = int(walk_frame_elapsed / CUSTOMER_FRAME_SECONDS) % walk_frames.size()
	if walk_frames[frame_index] != null:
		customer_image.texture = walk_frames[frame_index]


func on_customer_walk_finished() -> void:
	var customer_name: String = TUTORIAL_CUSTOMER_NAMES[tutorial_customer_index]

	if customer_motion_state == CustomerMotion.ENTERING:
		customer_motion_state = CustomerMotion.WAITING
		tutorial_customer_walk_progress = 1.0
		customer_image.position = CUSTOMER_COUNTER_POSITION
		customer_image.size = CUSTOMER_COUNTER_SIZE
		customer_image.texture = get_customer_texture(customer_name, "Front")
		customer_interact_button.show()
		update_bell_visibility()

		if not tutorial_customer_announced:
			tutorial_customer_announced = true
			# Save the fact that this arrival was announced across scene changes.
			save_store_state()
			print(customer_name, " arrived at the counter! Ring ring!")
	
		# Update the global customer state
		CustomerAlerts.mark_counter_reached()
		
		update_tutorial_hint()

		TutorialGuide.show_once(
			self,
			"counter_customer",
			"Your First Customer!",
			CUSTOMER_HELP_TEXT
		)


	elif customer_motion_state == CustomerMotion.EXITING:
		customer_motion_state = CustomerMotion.NONE

		# Customer has completely left the store.
		tutorial_customer_exit_pending = false
		tutorial_customer_exit_progress = 0.0

		customer_image.hide()
		customer_interact_button.hide()
		bell_notification.hide()

		print(customer_name, " walked back through the glass doors!")
		walk_frames.clear()

		# Save departure completion BEFORE advancing time.
		# This prevents duplicate time charges after scene changes.
		save_store_state()

		# Charge the 15 minutes exactly once.
		GameClock.advance_time(15)
		return

	walk_frames.clear()


func _on_customer_interact_button_pressed() -> void:
	if (
		not tutorial_customer_is_eligible()
		or customer_motion_state != CustomerMotion.WAITING
		or tutorial_customer_index == -1
	):
		return

	var customer_name: String = TUTORIAL_CUSTOMER_NAMES[tutorial_customer_index]
	customer_motion_state = CustomerMotion.EXITING

	# Remember that the customer needs to leave.
	tutorial_customer_exit_pending = true
	tutorial_customer_exit_progress = 0.0


	# Record the purchase exactly once, before any day transition.
	tutorial_customer_served = true
	MoneyManager.add_shopping_sale(1500)
	save_store_state()

	# ==========================================
	# AWARD ONE RANDOM ANIMAL CLUE
	# ==========================================

	var new_clue: Dictionary = NotebookClues.grant_random_clue()

	if not new_clue.is_empty():

		# Show the reward inside the actual game!
		show_discovery_popup(str(new_clue["animal"]))

	else:
		print("All animal clues have already been earned!")

	# ==========================================
	# FINISH CUSTOMER INTERACTION
	# ==========================================

	CustomerAlerts.cancel_customer()
	update_tutorial_hint()


	# Hide the purchase button immediately.
	customer_interact_button.hide()
	bell_notification.hide()

	print(customer_name, " purchased $15.00 of supplies!")

	# Let the customer linger before leaving.
	await get_tree().create_timer(
		CUSTOMER_AFTER_PURCHASE_DELAY
	).timeout

	if not is_inside_tree():
		return

	start_customer_walk_out()


# ==================================================
# SAVE STORE STATE
# ==================================================

func save_store_state() -> void:

	var config = ConfigFile.new()

	# Preserve any existing store data.
	config.load(STORE_SAVE_PATH)

	# OPEN / CLOSED status.
	config.set_value(
		"store", "open",
		open_toggle.button_pressed
	)

	# Shelf states.
	config.set_value("store", "shelf_1", shelf_1.visible)
	config.set_value("store", "shelf_2", shelf_2.visible)
	config.set_value("store", "shelf_3", shelf_3.visible)
	config.set_value("store", "shelf_4", shelf_4.visible)

	# Tutorial progress.
	config.set_value(
		"store", "tutorial_step",
		tutorial_step
	)

	# Tutorial customer.
	config.set_value(
		"store", "tutorial_customer_index",
		tutorial_customer_index
	)

	config.set_value(
		"store", "tutorial_customer_served",
		tutorial_customer_served
	)

	# Remember whether the customer already reached the counter.
	config.set_value(
		"store", "tutorial_customer_announced",
		tutorial_customer_announced
	)
	
	config.set_value(
		"store", "tutorial_customer_walk_progress",
		tutorial_customer_walk_progress
	)

	# Save whether the customer is still leaving.
	config.set_value(
		"store", "tutorial_customer_exit_pending",
		tutorial_customer_exit_pending
	)

	# Save how far the customer has walked toward the doors.
	config.set_value(
		"store", "tutorial_customer_exit_progress",
		tutorial_customer_exit_progress
	)

	# Save everything AFTER setting all values.
	var error = config.save(STORE_SAVE_PATH)

	if error == OK:
		print("Store state saved!")
	else:
		push_error("Could not save store state!")


# ==================================================
# LOAD STORE STATE
# ==================================================

func load_store_state() -> void:

	var config = ConfigFile.new()

	var error = config.load(STORE_SAVE_PATH)

	if error != OK:
		print("No saved store state found. Using defaults.")

	# Restore OPEN / CLOSED status.
	var is_open = config.get_value(
		"store", "open", false
	)

	open_toggle.set_pressed_no_signal(is_open)

	# Restore shelves.
	shelf_1.visible = config.get_value(
		"store", "shelf_1", false
	)

	shelf_2.visible = config.get_value(
		"store", "shelf_2", false
	)

	shelf_3.visible = config.get_value(
		"store", "shelf_3", false
	)

	shelf_4.visible = config.get_value(
		"store", "shelf_4", false
	)

	# Show restock buttons for empty shelves.
	shelf_1_button.visible = not shelf_1.visible
	shelf_2_button.visible = not shelf_2.visible
	shelf_3_button.visible = not shelf_3.visible
	shelf_4_button.visible = not shelf_4.visible

	# Restore tutorial progress.
	tutorial_step = int(
		config.get_value(
			"store", "tutorial_step",
			TutorialStep.RESTOCK
		)
	)

	# Restore tutorial customer.
	tutorial_customer_index = int(
		config.get_value(
			"store", "tutorial_customer_index",
			-1
		)
	)

	tutorial_customer_served = bool(
		config.get_value(
			"store", "tutorial_customer_served",
			false
		)
	)

	tutorial_customer_announced = bool(
		config.get_value(
			"store", "tutorial_customer_announced",
			false
		)
	)
	
	tutorial_customer_walk_progress = clampf(
		float(config.get_value(
			"store", "tutorial_customer_walk_progress", 0.0
		)),
		0.0,
		1.0
	)

	# Fix any old saves where the store was opened
	# before the Day 0 tutorial allowed it.
	if (
		GameClock.get_day() == 0
		and tutorial_step != TutorialStep.FREE_EXPLORE
		and open_toggle.button_pressed
	):
		open_toggle.set_pressed_no_signal(false)
		save_store_state()
	
	tutorial_customer_exit_pending = bool(
		config.get_value(
			"store", "tutorial_customer_exit_pending", false
		)
	)

	tutorial_customer_exit_progress = clampf(
		float(config.get_value(
			"store", "tutorial_customer_exit_progress", 0.0
		)),
		0.0,
		1.0
	)
	
	print("Store state loaded!")


# ==================================================
# TEMPORARY TIME TESTING
# ==================================================

# Press T to advance one in-game hour.
# Remove this when the actual gameplay actions
# control time.

func _input(event: InputEvent) -> void:

	if event is InputEventKey:

		if (
			event.pressed
			and not event.echo
			and event.keycode == KEY_T
		):

			GameClock.advance_time(60)

			print(GameClock.get_time_string())
			print("Is nighttime: ", GameClock.is_night())


# ==================================================
# TEMPORARY ECONOMY TESTING
# ==================================================

# 1 = Earn $15 from shopping.
# 2 = Earn $40 from habitat payment.
# 3 = Spend $12.

func _unhandled_key_input(event: InputEvent) -> void:

	if event is InputEventKey:

		if event.pressed and not event.echo:

			match event.keycode:

				KEY_1:
					MoneyManager.add_shopping_sale(1500)
					print("Shopping sale: +$15.00")

				KEY_2:
					MoneyManager.add_habitat_income(4000)
					print("Habitat payment and tip: +$40.00")

				KEY_3:
					if MoneyManager.spend(1200):
						print("Purchased supplies: -$12.00")



func update_bell_visibility() -> void:

	bell_notification.visible = (
		CustomerAlerts.customer_waiting
		and CustomerAlerts.customer_at_counter
		and customer_motion_state == CustomerMotion.WAITING
		and CustomerAlerts.notifications_enabled()
	)



func _on_bell_notification_pressed() -> void:
	if customer_image.visible:
		print("A customer is waiting at the counter!")
		customer_interact_button.grab_focus()
		

func _on_customer_waiting_changed(is_waiting: bool) -> void:
	
	update_tutorial_hint()

	if not is_waiting:
		bell_notification.hide()
		return

	if not tutorial_customer_is_eligible():
		return

	# Customer finished walking, even if we were away
	if CustomerAlerts.customer_at_counter:

		restore_customer_at_counter()

	# Customer has started entering
	elif customer_motion_state == CustomerMotion.NONE:

		show_waiting_customer()

	else:
		update_bell_visibility()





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


func _on_open_toggle_mouse_entered() -> void:
	update_open_toggle_appearance()


func _on_open_toggle_mouse_exited() -> void:
	update_open_toggle_appearance()
