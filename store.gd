extends Control

const GAME_STATS = preload("res://game_stats.gd")
const WIN_SCREEN = preload("res://win_screen.gd")

const RESTOCK_COST_CENTS: int = 500
const PHONE_CALL_COST_CENTS: int = 500
var phone_call_in_progress: bool = false

const SHELF_CAPACITY: int = 8

# Remaining items on each of the four shelves.
var shelf_stock: Array[int] = [0, 0, 0, 0]
var shelf_stock_labels: Array[Label] = []

# Register display
var register_sale_label: Label
var last_sale_amount_cents: int = -1

const REGULAR_CUSTOMER_CLUE_CHANCE: float = 0.25

const EXIT_BEHIND_LINE_PROGRESS: float = 0.42

var clock_label: Label

var customer_patience_label: Label

const RESTOCK_TUTORIAL_IMAGE: String = (
	"res://assets/ui/restock.png"
)

const BELL_TUTORIAL_IMAGE: String = (
	"res://assets/ui/bell.png"
)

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
	
	# Transition to the shop music
	BackgroundMusic.transition_to(2)

	# Load saved store information.
	load_store_state()
	
	setup_shelf_stock_labels()
	
	# Synchronize regular customers with the saved shop.
	CustomerLine.set_tutorial_completed(
		tutorial_customer_served
		and not tutorial_customer_exit_pending
	)
	CustomerLine.set_shop_open(open_toggle.button_pressed)
	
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

	# Recover the first customer if the game was
	# closed while they were arriving or waiting.
	restore_first_customer_after_restart()

	update_tutorial_customer()

	# Create the regular checkout line.
	setup_regular_customer_line()
	setup_habitat_pair_sprites()
	
	setup_customer_patience_label()

	habitat_build_button.hide()

	habitat_build_button.pressed.connect(
		_on_habitat_build_button_pressed
	)

	CustomerLine.line_changed.connect(
		_on_regular_customer_line_changed
	)

	
	# Picture-led Store help.
	TutorialGuide.add_visual_help_button(
		self,
		"Store Guide",
		[
			{
				"icon": "res://assets/ui/restock.png",
				"title": "Restock",
				"text": "Tap the red ! above an empty shelf."
			},
			{
				"icon": "res://assets/store/open_sign.png",
				"title": "Open / close",
				"text": "Tap the sign on the doors."
			},
			{
				"icon": "res://assets/ui/bell.png",
				"title": "Customers",
				"text": "Tap a customer when the bell appears."
			},
			{
				"icon": "res://assets/store/phone.png",
				"title": "Call Next Customer",
				"text": "Use the phone to skip ahead to the next customer for $5. The shop must be open and no customers can be waiting."
			}
		]
	)

	# Explain the game before the first tutorial objective.
	if GameClock.get_day() == 0:
		match tutorial_step:
			TutorialStep.RESTOCK:
				var opened: bool = TutorialGuide.show_once_visual(
					self,
					"day0_game_introduction_v1",
					"Welcome to Co-Habitat!",
					STORE_GAME_INTRO_CARDS,
					"Need help? Tap the gray ? next to your money in the top-right corner to open the guide!",
					Callable(self, "_show_day0_restock_popup"),
					"Let's Play!"
				)

				if not opened:
					_show_day0_restock_popup()

			TutorialStep.OPEN_STORE:
				_show_day0_open_store_popup()

	# Apply the store drawing order after
	# all customer layers have been created.
	setup_store_draw_order()

	# ==========================================
	# CALL NEXT CUSTOMER PHONE
	# ==========================================

	phone_button.pressed.connect(
		_on_phone_pressed
	)
	
	phone_button.mouse_default_cursor_shape = (
		Control.CURSOR_POINTING_HAND
	)

	# Keep the phone above the counter artwork.
	phone_button.z_as_relative = false
	phone_button.z_index = 34
	
	habitat_build_button.z_as_relative = false
	habitat_build_button.z_index = 50

	setup_register_sale_label()
		
	# Also show the introduction if Emma and Grant
	# reached the counter while we were away.
	call_deferred(
		"_show_day0_habitat_customer_intro"
	)

	# Show Notebook celebrations before the Win Screen.
	if not NotebookClues.pending_completed_pages.is_empty():

		NotebookClues.call_deferred(
			"show_pending_page_completions",
			self,
			Callable(self, "_maybe_show_win_screen")
		)

	else:
		call_deferred("_maybe_show_win_screen")


func _exit_tree() -> void:
	if (
		customer_motion_state == CustomerMotion.ENTERING
		or customer_motion_state == CustomerMotion.EXITING
		or tutorial_customer_exit_pending
	):
		save_store_state()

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
# TWO-LANE CUSTOMER MOVEMENT
# ==================================================

const LINE_POSITIONS = [
	Vector2(64, 72),
	Vector2(370, 128),
	Vector2(470, 126),
	Vector2(530, 139),
	Vector2(520, 160)
]

const LINE_SIZES = [
	Vector2(1152, 648),
	Vector2(780, 439),
	Vector2(560, 315),
	Vector2(420, 236),
	Vector2(346, 195)
]

const EXIT_SIDE_POSITION = Vector2(20, 110)
const EXIT_SIDE_SIZE = Vector2(1000, 563)

const EXIT_DOOR_POSITION = Vector2(420, 160)
const EXIT_DOOR_SIZE = Vector2(346, 195)

var regular_line_layer: Control
var regular_exit_layer: Control
var regular_counter_layer: Control

var regular_line_sprites: Array[TextureRect] = []
var regular_exit_sprites: Array[TextureRect] = []

var regular_texture_cache: Dictionary = {}
var generated_texture_cache: Dictionary = {}

var habitat_partner_line: TextureRect
var habitat_partner_exit: TextureRect

# ==================================================
# CREATE THE TWO VISUAL LAYERS
# ==================================================


func setup_regular_customer_line() -> void:

	# ==========================================
	# INCOMING AND WAITING CUSTOMERS
	# ==========================================

	regular_line_layer = Control.new()
	regular_line_layer.name = "RegularCustomerLine"
	regular_line_layer.mouse_filter = Control.MOUSE_FILTER_IGNORE

	add_child(regular_line_layer)

	for i in range(CustomerLine.MAX_CUSTOMERS - 1, -1, -1):

		var sprite := TextureRect.new()
		sprite.name = "LineCustomer%d" % i
		sprite.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		sprite.stretch_mode = TextureRect.STRETCH_SCALE
		sprite.mouse_filter = Control.MOUSE_FILTER_IGNORE

		regular_line_layer.add_child(sprite)
		regular_line_sprites.insert(0, sprite)

	# ==========================================
	# DEPARTING CUSTOMERS
	# ==========================================

	regular_exit_layer = Control.new()
	regular_exit_layer.name = "RegularCustomerExits"
	regular_exit_layer.mouse_filter = Control.MOUSE_FILTER_IGNORE

	add_child(regular_exit_layer)

	for i in range(CustomerLine.MAX_CUSTOMERS):

		var sprite := TextureRect.new()
		sprite.name = "ExitingCustomer%d" % i
		sprite.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		sprite.stretch_mode = TextureRect.STRETCH_SCALE
		sprite.mouse_filter = Control.MOUSE_FILTER_IGNORE

		regular_exit_layer.add_child(sprite)
		regular_exit_sprites.append(sprite)

	
	# ==========================================
	# CHECKOUT CUSTOMER LAYER
	# ==========================================

	regular_counter_layer = Control.new()
	regular_counter_layer.name = "RegularCounterCustomer"
	regular_counter_layer.mouse_filter = Control.MOUSE_FILTER_IGNORE

	add_child(regular_counter_layer)


# ==================================================
# CHARACTER TEXTURES
# ==================================================

func get_regular_customer_texture(
	customer_name: String,
	direction: String,
	frame: int
) -> Texture2D:

	var key: String = "%s_%s_%d" % [
		customer_name,
		direction,
		frame
	]

	if not regular_texture_cache.has(key):
		regular_texture_cache[key] = get_customer_texture(
			customer_name,
			direction,
			frame
		)

	return regular_texture_cache[key]


# ==================================================
# NAMED OR GENERATED CUSTOMER TEXTURE
# ==================================================

func get_display_customer_texture(
	entry: Dictionary,
	direction: String,
	frame: int
) -> Texture2D:

	# Original named characters use their own art.
	if not entry.has("generated_appearance"):

		return get_regular_customer_texture(
			str(entry.get("name", "")),
			direction,
			frame
		)

	# Generated characters use layered artwork.
	var generated_id: String = str(
		entry.get("generated_id", "")
	)

	if generated_id.is_empty():
		return null

	var appearance: Dictionary = (
		entry["generated_appearance"]
	)

	var cache_key: String = "%s|%s|%d" % [
		generated_id,
		direction,
		frame
	]

	if not generated_texture_cache.has(cache_key):

		generated_texture_cache[cache_key] = (
			GeneratedCustomer.build_shop_frame_texture(
				appearance,
				direction,
				frame
			)
		)

	return generated_texture_cache[cache_key] as Texture2D


# ==================================================
# CLEAN UP UNUSED GENERATED TEXTURES
# ==================================================

func prune_generated_texture_cache() -> void:

	var active_ids: Dictionary = {}

	var customer_groups: Array = [
		CustomerLine.customers,
		CustomerLine.leaving_customers,
		CustomerLine.closing_customers
	]

	for group in customer_groups:

		for item in group:

			var entry: Dictionary = item

			if entry.has("generated_id"):

				var generated_id: String = str(
					entry["generated_id"]
				)

				active_ids[generated_id] = true

	for key in generated_texture_cache.keys():

		var generated_id: String = (
			str(key).get_slice("|", 0)
		)

		if not active_ids.has(generated_id):
			generated_texture_cache.erase(key)

# ==================================================
# SMOOTH QUEUE POSITIONING
# ==================================================

func get_line_transform(depth: float) -> Dictionary:

	depth = clampf(depth, 0.0, 4.0)

	var index: int = clampi(
		int(floor(depth)),
		0,
		LINE_POSITIONS.size() - 2
	)

	var fraction: float = depth - float(index)

	return {
		"position": LINE_POSITIONS[index].lerp(
			LINE_POSITIONS[index + 1],
			fraction
		),
		"size": LINE_SIZES[index].lerp(
			LINE_SIZES[index + 1],
			fraction
		)
	}


# ==================================================
# GET A CUSTOMER'S ACTUAL QUEUE POSITION
# ==================================================

func get_regular_customer_start_transform(
	entry: Dictionary
) -> Dictionary:

	var depth: float = float(
		entry.get("depth", 4.0)
	)

	# Direct customers follow the door-to-counter route.
	if bool(entry.get("direct_to_counter", false)):

		var progress: float = clampf(
			1.0 - depth / 4.0, 0.0, 1.0
		)

		var eased: float = (
			1.0 - cos(PI * progress)
		) / 2.0

		return {
			"position": CUSTOMER_DOOR_POSITION.lerp(
				CUSTOMER_COUNTER_POSITION, eased
			),
			"size": CUSTOMER_DOOR_SIZE.lerp(
				CUSTOMER_COUNTER_SIZE, eased
			)
		}

	return get_line_transform(depth)


# ==================================================
# WALK OUT FROM WHERE THE CUSTOMER WAS STANDING
# ==================================================

func get_closing_customer_transform(
	entry: Dictionary
) -> Dictionary:

	var starting: Dictionary = get_regular_customer_start_transform(
		entry
	)

	var progress: float = clampf(
		float(entry.get("exit_progress", 0.0)),
		0.0,
		1.0
	)

	var eased: float = (
		1.0 - cos(PI * progress)
	) / 2.0

	var start_position: Vector2 = starting["position"]
	var start_size: Vector2 = starting["size"]

	return {
		"position": start_position.lerp(
			EXIT_DOOR_POSITION, eased
		),
		"size": start_size.lerp(
			EXIT_DOOR_SIZE, eased
		)
	}


# ==================================================
# LEFT-SIDE EXIT PATH
# ==================================================

func get_exit_transform(progress: float) -> Dictionary:

	progress = clampf(progress, 0.0, 1.0)

	var position_now: Vector2
	var size_now: Vector2

	# First, step left away from the checkout line.
	if progress < 0.22:

		var side_fraction: float = progress / 0.22

		position_now = CUSTOMER_COUNTER_POSITION.lerp(
			EXIT_SIDE_POSITION,
			side_fraction
		)

		size_now = CUSTOMER_COUNTER_SIZE.lerp(
			EXIT_SIDE_SIZE,
			side_fraction
		)

	# Then walk straight back toward the doors.
	else:

		var walk_fraction: float = (
			progress - 0.22
		) / 0.78

		position_now = EXIT_SIDE_POSITION.lerp(
			EXIT_DOOR_POSITION,
			walk_fraction
		)

		size_now = EXIT_SIDE_SIZE.lerp(
			EXIT_DOOR_SIZE,
			walk_fraction
		)

	return {
		"position": position_now,
		"size": size_now
	}

# ==================================================
# QUEUE NOTIFICATIONS
# ==================================================


func _on_regular_customer_line_changed() -> void:
	prune_generated_texture_cache()
	update_regular_customer_visuals()


	# Check whether the Day 0 habitat customers
	# have reached the counter.
	call_deferred(
		"_show_day0_habitat_customer_intro"
	)


# ==========================================
# FIRST HABITAT CUSTOMER POPUP
# ==========================================

func _show_day0_habitat_customer_intro() -> void:

	if not is_inside_tree():
		return

	# Only show for Toni's Day 0 order.
	if GameClock.get_day() != 0:
		return

	# Wait until the customers reach the counter.
	if not CustomerLine.front_is_habitat():
		return

	if CustomerLine.customers.is_empty():
		return

	var front: Dictionary = CustomerLine.customers[0]

	if int(front.get("request_day", -1)) != 0:
		return

	# Don't overlap another illustrated tutorial.
	if has_node("TutorialVisualCard"):
		return

	# Show the same style as the first customer popup.
	TutorialGuide.show_once_visual(
		self,
		"day0_habitat_counter_intro_v1",
		"Your First Habitat Order!",
		DAY0_HABITAT_CUSTOMER_CARDS
	)



# ==================================================
# DRAW BOTH CUSTOMER LANES
# ==================================================


func get_regular_walk_frame() -> int:

	var step: int = int(
		Time.get_ticks_msec() / 160.0
	) % 4

	match step:
		0:
			return 1  # Walk1
		2:
			return 2  # Walk2
		_:
			return 0  # Standing frame


func update_regular_customer_visuals() -> void:

	if not is_instance_valid(regular_line_layer):
		return

	if is_instance_valid(habitat_partner_line):
		habitat_partner_line.hide()

	if is_instance_valid(habitat_partner_exit):
		habitat_partner_exit.hide()

	var regular_mode: bool = (
		(GameClock.get_day() > 0 or CustomerLine.tutorial_completed)
		and not tutorial_customer_exit_pending
		and customer_motion_state != CustomerMotion.EXITING
	)
	
	var displaying_closing: bool = not CustomerLine.closing_customers.is_empty()

	var display_customers: Array[Dictionary] = (
		CustomerLine.closing_customers
		if displaying_closing
		else CustomerLine.customers
	)
	
	# ==========================================
	# CHECKOUT CUSTOMER DRAWING ORDER
	# ==========================================

	if not regular_line_sprites.is_empty():

		var front_sprite: TextureRect = regular_line_sprites[0]

		var target_layer: Control = regular_line_layer

		if regular_mode and CustomerLine.front_ready():
			target_layer = regular_counter_layer

		# Only switch parents when needed.
		if front_sprite.get_parent() != target_layer:
			front_sprite.reparent(target_layer, false)
	
	
	# ==========================================
	# CLOSE-ONLY CUSTOMER DRAWING ORDER
	# ==========================================

	# When closing, customers are stored in
	# door-first order so they can leave first.
	# Visually, we want the opposite:
	# counter customer in front, door customer behind.

	var customer_draw_order: Array[TextureRect] = (
		regular_line_sprites.duplicate()
	)

	# During normal gameplay, keep the original order.
	if not displaying_closing:
		customer_draw_order.reverse()

	# Rearrange the actual sprites, not the customers.
	var next_draw_index: int = 0

	for sprite in customer_draw_order:

		if sprite.get_parent() != regular_line_layer:
			continue

		if sprite.get_index() != next_draw_index:
			regular_line_layer.move_child(
				sprite,
				next_draw_index
			)

		next_draw_index += 1

	# ==========================================
	# DYNAMIC CUSTOMER LAYER ORDER
	# ==========================================

	# By default, the exit layer stays behind the line.
	var leaving_should_be_in_front: bool = false

	if (
		not displaying_closing
		and not CustomerLine.leaving_customers.is_empty()
	):

		var exit_progress: float = float(
			CustomerLine.leaving_customers[0].get(
				"progress", 0.0
			)
		)

		# Keep them in front until they pass our
		# chosen point along the exit path.
		leaving_should_be_in_front = (
			exit_progress < EXIT_BEHIND_LINE_PROGRESS
		)

	# Check the current drawing order.
	var exit_is_in_front: bool = (
		regular_exit_layer.get_index()
		> regular_line_layer.get_index()
	)

	# Only reorder when the desired order changes.
	if leaving_should_be_in_front != exit_is_in_front:

		move_child(
			regular_exit_layer,
			regular_line_layer.get_index()
		)

	
	# ==========================================
	# WAITING / CLOSING CUSTOMERS
	# ==========================================

	for i in range(regular_line_sprites.size()):

		var sprite: TextureRect = regular_line_sprites[i]

		if (
			not regular_mode
			or i >= display_customers.size()
		):
			sprite.hide()
			continue

		var entry: Dictionary = display_customers[i]
		var depth: float = float(entry.get("depth", 4.0))

		var transform_data: Dictionary
		var frame: int = 0
		var direction: String = "Front"

		if displaying_closing:

			# Everybody immediately turns around.
			direction = "Back"

			if i == 0:

				# Only the first person walks.
				transform_data = get_closing_customer_transform(
					entry
				)

				if float(entry.get("exit_progress", 0.0)) > 0.0:
					frame = get_regular_walk_frame()

			else:

				# Everyone else stays where they are.
				transform_data = get_regular_customer_start_transform(
					entry
				)

		else:

			# Existing normal queue movement.
			transform_data = get_regular_customer_start_transform(
				entry
			)

			var target_depth: float = float(
				entry.get("target_depth", float(i))
			)

			if abs(depth - target_depth) > 0.01:
				frame = get_regular_walk_frame()

		sprite.position = transform_data["position"]
		sprite.size = transform_data["size"]

		sprite.texture = get_display_customer_texture(
			entry,
			direction,
			frame
		)


		sprite.show()


		# Day 0 habitat order: Emma and Grant together.
		if (
			str(entry.get("kind", "shop")) == "habitat"
			and int(entry.get("request_day", -1)) == 0
		):
			var original_position: Vector2 = sprite.position
			var pair_spacing: float = sprite.size.x * 0.12

			# Emma on the left.
			sprite.position = (
				original_position - Vector2(pair_spacing, 0)
			)

			# Grant on the right, using the same animation.
			var target_parent: Control = (
				sprite.get_parent() as Control
			)

			if habitat_partner_line.get_parent() != target_parent:
				habitat_partner_line.reparent(
					target_parent, false
				)

			habitat_partner_line.position = (
				original_position + Vector2(pair_spacing, 0)
			)

			habitat_partner_line.size = sprite.size

			habitat_partner_line.texture = (
				get_regular_customer_texture(
					"Grant", direction, frame
				)
			)

			habitat_partner_line.show()


	# ==========================================
	# DEPARTING CUSTOMERS
	# ==========================================

	for i in range(regular_exit_sprites.size()):

		var sprite: TextureRect = regular_exit_sprites[i]

		if (
			not regular_mode
			or i >= CustomerLine.leaving_customers.size()
		):
			sprite.hide()
			continue

		var entry: Dictionary = CustomerLine.leaving_customers[i]

		var progress: float = float(
			entry.get("progress", 0.0)
		)

		var transform_data: Dictionary = get_exit_transform(
			progress
		)

		var frame: int = 0

		if float(entry.get("wait", 0.0)) <= 0.0:
			frame = get_regular_walk_frame()

		sprite.position = transform_data["position"]
		sprite.size = transform_data["size"]

		sprite.texture = get_display_customer_texture(
			entry,
			"Back",
			frame
		)


		sprite.show()

		# Keep Emma and Grant together when leaving.
		if (
			str(entry.get("kind", "shop")) == "habitat"
			and int(entry.get("request_day", -1)) == 0
		):
			var original_position: Vector2 = sprite.position
			var pair_spacing: float = sprite.size.x * 0.12

			sprite.position = (
				original_position - Vector2(pair_spacing, 0)
			)

			habitat_partner_exit.position = (
				original_position + Vector2(pair_spacing, 0)
			)

			habitat_partner_exit.size = sprite.size

			habitat_partner_exit.texture = (
				get_regular_customer_texture(
					"Grant", "Back", frame
				)
			)

			habitat_partner_exit.show()


	# ==========================================
	# CHECKOUT BUTTON AND BELL
	# ==========================================

	if regular_mode:

		var customer_ready: bool = CustomerLine.front_ready()

		var habitat_ready: bool = (
			customer_ready
			and CustomerLine.front_is_habitat()
		)

		# Shopping customers use BUY.
		customer_interact_button.visible = (
			customer_ready and not habitat_ready
		)

		# Habitat customers use CREATE.
		habitat_build_button.visible = habitat_ready

		bell_notification.hide()

	else:
		habitat_build_button.hide()

# ==================================================
# DAY 0 TUTORIAL
# ==================================================

enum TutorialStep {
	RESTOCK,
	OPEN_STORE,
	FREE_EXPLORE
}

var tutorial_step: int = TutorialStep.RESTOCK


const STORE_GAME_INTRO_CARDS: Array[Dictionary] = [
	{
		"icon": "res://assets/ui/Shop/here_shop.png",
		"title": "Shop",
		"text": "Restock shelves, open the store, and help customers."
	},
	{
		"icon": "res://assets/ui/Habitat/here_habitat.png",
		"title": "Habitat",
		"text": "Build safe, creative habitats that meet each pet's needs."
	},
	{
		"icon": "res://assets/ui/Notes/here_notes.png",
		"title": "Notes",
		"text": "Use your Critter Notebook to discover animal clues."
	}
]


const STORE_RESTOCK_CARDS: Array[Dictionary] = [
	{
		"icon": "res://assets/ui/restock.png",
		"title": "Restock a shelf",
		"text": "Tap a red ! above an empty shelf. Each restock costs $5."
	}
]


const STORE_OPEN_CARDS: Array[Dictionary] = [
	{
		"icon": "res://assets/store/open_sign.png",
		"title": "Open your shop",
		"text": "Great job! Tap the sign on the door to open the shop."
	}
]


const STORE_EXPLORE_CARDS: Array[Dictionary] = [
	{
		"icon": "res://assets/ui/Habitat/Habitat_Selected.png",
		"title": "Explore while you wait",
		"text": "Check Habitat or Notes while customers arrive."
	},
	{
		"icon": "res://assets/ui/buy.png",
		"title": "Keep an eye on the shop",
		"text": "Return when a customer is ready for help."
	}
]


const STORE_CUSTOMER_CARDS: Array[Dictionary] = [
	{
		"icon": "res://assets/ui/buy.png",
		"title": "A customer is ready!",
		"text": "Tap the green $ above the customer to help them."
	}
]


func _show_day0_restock_popup() -> void:
	if not is_inside_tree() or tutorial_step != TutorialStep.RESTOCK:
		return

	TutorialGuide.show_once_visual(
		self, "day0_restock_instruction_v1",
		"Let's Stock the Shelves!", STORE_RESTOCK_CARDS
	)


func _show_day0_open_store_popup() -> void:
	if not is_inside_tree() or tutorial_step != TutorialStep.OPEN_STORE:
		return

	TutorialGuide.show_once_visual(
		self, "day0_open_shop_instruction_v1",
		"Time to Open!", STORE_OPEN_CARDS
	)


func _show_day0_explore_popup() -> void:
	if not is_inside_tree() or tutorial_step != TutorialStep.FREE_EXPLORE:
		return

	TutorialGuide.show_once_visual(
		self, "day0_shop_open_instruction_v1",
		"Your Shop Is Open!", STORE_EXPLORE_CARDS
	)

# ==========================================
# DAY 0 HABITAT ORDER TUTORIAL
# ==========================================

const DAY0_HABITAT_CUSTOMER_CARDS: Array[Dictionary] = [
	{
		"icon": "res://assets/ui/create.png",
		"title": "Accept the order",
		"text": "Tap the blue paw above them to get started!"
	}
]

# ==================================================
# SAVE FILE
# ==================================================

var STORE_SAVE_PATH: String:
	get:
		return SaveManager.path("store_state.cfg")

# ==================================================
# STORE BUTTONS
# ==================================================

@onready var open_toggle: TextureButton = $OpenToggle
@onready var next_day_button: TextureButton = $NextDayButton
@onready var phone_button: TextureButton = $Phone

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

# Tracks the one-time all-clues celebration.
var all_clues_message_seen: bool = false

# ==========================================
# SHOW DISCOVERY POPUP
# ==========================================


func show_discovery_popup(
	_animal_id: String,
	_amount_cents: int = 1500
) -> void:

	# Clue notifications now appear automatically
	# through TutorialGuide's toast system.
	# Keep this function so older calls still work.
	return

func all_animal_clues_collected() -> bool:

	for animal_id in NotebookClues.ANIMAL_IDS:
		for i in range(NotebookClues.CLUES_PER_ANIMAL):

			if not NotebookClues.is_earned(animal_id, i):
				return false

	return true
	

# ==================================================
# ALL NOTEBOOK CLUES EARNED CELEBRATION
# ==================================================

func _show_all_clues_card(message: String) -> void:

	TutorialGuide.show_visual(
		self,
		"All Clues Collected!",
		[
			{
				"icon": "res://assets/ui/Notes/clueButtons/hide_clue_discovered.png",
				"title": "All 18 Clues Earned!",
				"text": message
			}
		],
		"Remember: Click yellow clues in Notes to learn them.",
		Callable(
			self,
			"_after_all_clues_card_closed"
		)
	)


func _after_all_clues_card_closed() -> void:

	if not is_inside_tree():
		return

	# Show completed Notebook page celebrations
	# after the previous card has closed.
	if not NotebookClues.pending_completed_pages.is_empty():
		NotebookClues.show_pending_page_completions(
			self
		)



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
@onready var habitat_build_button: TextureButton = $HabitatBuildButton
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
const CUSTOMER_DOOR_POSITION = Vector2(520, 160)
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

var tutorial_closing_departure: bool = false
var tutorial_exit_origin_position: Vector2 = CUSTOMER_COUNTER_POSITION
var tutorial_exit_origin_size: Vector2 = CUSTOMER_COUNTER_SIZE

# ==================================================
# NAVIGATION BUTTONS
# ==================================================

func _on_pause_button_pressed() -> void:
	SoundPlayer.play_button()
	SceneManager.go_to("res://pause.tscn")


func _on_settings_button_pressed() -> void:
	SoundPlayer.play_button()
	SceneManager.go_to("res://settings.tscn")


func _on_habitat_button_pressed() -> void:
	SoundPlayer.play_button()
	SceneManager.go_to("res://habitat.tscn")


func _on_notes_button_pressed() -> void:
	SoundPlayer.play_button()
	SceneManager.open_notebook()


# ==================================================
# SHELF INVENTORY
# ==================================================

func get_shelf_images() -> Array[TextureRect]:
	return [shelf_1, shelf_2, shelf_3, shelf_4]


func get_restock_buttons() -> Array[TextureButton]:
	return [
		shelf_1_button,
		shelf_2_button,
		shelf_3_button,
		shelf_4_button
	]


func setup_shelf_stock_labels() -> void:
	var buttons: Array[TextureButton] = get_restock_buttons()
	
	# Horizontal adjustments for each shelf's stock label.
	var shelf_label_x_adjustments: Array[float] = [
		0.0,   # Shelf 1 - stay
		35.0,  # Shelf 2 - move RIGHT
		-55.0, # Shelf 3 - move LEFT
		0.0    # Shelf 4 - stay
	]
	
	# Y positions just underneath each shelf.
	var shelf_label_y: Array[float] = [
		408.0, # Shelf 1
		458.0, # Shelf 2
		460.0, # Shelf 3
		408.0  # Shelf 4
	]

	for i in range(4):
		var stock_label := Label.new()
		stock_label.name = "Shelf%dStockLabel" % [i + 1]
		stock_label.position = Vector2(
			buttons[i].position.x + shelf_label_x_adjustments[i],
			shelf_label_y[i]
		)
		stock_label.size = Vector2(120, 32)
		stock_label.horizontal_alignment = (
			HORIZONTAL_ALIGNMENT_CENTER
		)
		stock_label.mouse_filter = (
			Control.MOUSE_FILTER_IGNORE
		)
		stock_label.z_as_relative = false
		stock_label.z_index = 29

		stock_label.add_theme_font_size_override(
			"font_size", 20
		)
		stock_label.add_theme_color_override(
			"font_color", Color.WHITE
		)
		stock_label.add_theme_color_override(
			"font_outline_color", Color.BLACK
		)
		stock_label.add_theme_constant_override(
			"outline_size", 4
		)

		add_child(stock_label)
		shelf_stock_labels.append(stock_label)

	refresh_shelf_visuals()


func refresh_shelf_visuals() -> void:
	var shelves: Array[TextureRect] = get_shelf_images()
	var buttons: Array[TextureButton] = get_restock_buttons()

	for i in range(4):
		var has_stock: bool = shelf_stock[i] > 0

		shelves[i].visible = has_stock
		buttons[i].visible = not has_stock

		if i < shelf_stock_labels.size():
			shelf_stock_labels[i].visible = has_stock
			shelf_stock_labels[i].text = "%d/%d" % [
				shelf_stock[i],
				SHELF_CAPACITY
			]


func take_one_item_from_stock() -> bool:
	var available_shelves: Array[int] = []

	for i in range(4):
		if shelf_stock[i] > 0:
			available_shelves.append(i)

	if available_shelves.is_empty():
		return false

	var index: int = available_shelves.pick_random()

	shelf_stock[index] -= 1

	refresh_shelf_visuals()
	save_store_state()

	return true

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
	_restock_button: TextureButton
) -> void:
	
	var shelf_index: int = get_shelf_images().find(shelf)

	# Only allow empty shelves to be restocked.
	if shelf_index == -1 or shelf_stock[shelf_index] > 0:
		return


	
	# Try to purchase the supplies.
	if not MoneyManager.spend(RESTOCK_COST_CENTS):

		TutorialGuide.show_visual(
			self,
			"Not Enough Money!",
			[
				{
					"icon": "res://assets/ui/restock.png",
					"title": "Can't Restock Yet!",
					"text": (
						"Restocking costs %s.\n\n"
						+ "Your current balance is %s."
					) % [
						MoneyManager.format_money(
							RESTOCK_COST_CENTS
						),
						MoneyManager.format_money(
							MoneyManager.balance_cents
						)
					]
				}
			]
		)

		return

	# Play the sound effect
	SoundPlayer.play_cash()
	
	# The shelf is now completely restocked.
	shelf_stock[shelf_index] = SHELF_CAPACITY
	refresh_shelf_visuals()
	# Count each successful shelf restock.
	GAME_STATS.add("shelves_restocked")

	# Save shelf state and apply existing tutorial/time logic.
	tutorial_shelf_restocked()


# ==========================================
# PREVENT CLOSING THROUGH CUSTOMERS
# ==========================================

func _counter_customer_is_waiting() -> bool:

	# Day 0 tutorial customer.
	var tutorial_customer_ready: bool = (
		GameClock.get_day() == 0
		and not tutorial_customer_served
		and customer_motion_state == CustomerMotion.WAITING
		and customer_image.visible
	)

	# Regular customers and habitat-order customers.
	return (
		tutorial_customer_ready
		or CustomerLine.front_ready()
	)


func _update_open_toggle_clickability() -> void:

	# Don't let clicks pass through a waiting
	# customer and activate the store sign.
	open_toggle.mouse_filter = (
		Control.MOUSE_FILTER_IGNORE
		if _counter_customer_is_waiting()
		else Control.MOUSE_FILTER_STOP
	)

# ==================================================
# OPEN / CLOSED STORE TOGGLE
# ==================================================

func _on_open_toggle_toggled(toggled_on: bool) -> void:
	SoundPlayer.play_store_close()

	# Do not close the store while someone
	# is waiting at the counter.
	if not toggled_on and _counter_customer_is_waiting():

		open_toggle.set_pressed_no_signal(true)
		update_open_toggle_appearance()

		return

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

		update_next_day_button()
		save_store_state()
		return

	# Normal opening and closing behavior.
	if toggled_on:
		# Advance tutorial only when opening.
		if GameClock.get_day() == 0:
			if tutorial_step == TutorialStep.OPEN_STORE:
				tutorial_step = TutorialStep.FREE_EXPLORE

	else:
		if (
			GameClock.get_day() == 0
			and not tutorial_customer_served
			and tutorial_customer_index >= 0
			and customer_image.visible
			and customer_motion_state in [
				CustomerMotion.ENTERING,
				CustomerMotion.WAITING
			]
		):
			tutorial_closing_departure = true
			tutorial_exit_origin_position = customer_image.position
			tutorial_exit_origin_size = customer_image.size
			tutorial_customer_exit_progress = 0.0

			CustomerAlerts.cancel_customer()
			start_customer_walk_out()

	update_tutorial_hint()
	update_next_day_button()
	# Save before requesting an arrival: the autoload checks this file.
	

	save_store_state()

	# Start or stop regular customer arrivals.
	CustomerLine.set_shop_open(toggled_on)

	# Start the automatic clock after the first opening.

	if toggled_on:
		GameClock.start_clock()

		if GameClock.get_day() == 0:
			_show_day0_explore_popup()

	update_tutorial_customer()


# ==================================================
# STORE DRAWING ORDER
# ==================================================

func setup_store_draw_order() -> void:

	# Night windows sit behind store objects.
	night_windows.z_as_relative = false
	night_windows.z_index = 1

	# Shelf items stay behind customers.
	for shelf in [shelf_1, shelf_2, shelf_3, shelf_4]:
		shelf.z_as_relative = false
		shelf.z_index = 2

	# Walking, waiting, and departing customers.
	# Keep both at the same Z so move_child()
	# can still control who appears in front.
	regular_line_layer.z_as_relative = false
	regular_line_layer.z_index = 30

	regular_exit_layer.z_as_relative = false
	regular_exit_layer.z_index = 30
	
	# Door sign should be in front of the window art,
	# but still under the night darkening overlay.
	open_toggle.z_as_relative = false
	open_toggle.z_index = 10

	# Checkout customers stay in front of the queue,
	# but BEHIND the counter and night overlay.
	regular_counter_layer.z_as_relative = false
	regular_counter_layer.z_index = 31

	# Day 0 tutorial customer.
	customer_image.z_as_relative = false
	customer_image.z_index = 31

	# Front counter stays in front of all customers.
	$FrontCounter.z_as_relative = false
	$FrontCounter.z_index = 32

	# Night darkness covers customers AND counter.
	night_overlay.z_as_relative = false
	night_overlay.z_index = 35
	night_overlay.mouse_filter = Control.MOUSE_FILTER_IGNORE

	# Lights appear ABOVE the darkness.
	lights_overlay.z_as_relative = false
	lights_overlay.z_index = 40
	lights_overlay.mouse_filter = Control.MOUSE_FILTER_IGNORE

	night_windows.mouse_filter = Control.MOUSE_FILTER_IGNORE

	# ALL notifications and interactive alert buttons
	# appear ABOVE BOTH overlays.
	for candidate in find_children(
		"*", "CanvasItem", true, false
	):
		var visual := candidate as CanvasItem
		var node_name := str(visual.name).to_lower()
		node_name = node_name.replace("_", "")
		node_name = node_name.replace(" ", "")
		node_name = node_name.replace("-", "")

		if (
			node_name.contains("notification")
			or node_name.contains("bell")
			or node_name.contains("interactbutton")
			or node_name == "nextdaybutton"
		):
			visual.z_as_relative = false
			visual.z_index = 50

	# Restock icons should be behind customers,
	# but still in front of the shelves.
	for button in get_restock_buttons():
		button.z_as_relative = false
		button.z_index = 29

	# Keep the clock and balance readable at night.
	clock_label.z_as_relative = false
	clock_label.z_index = 50

	balance_label.z_as_relative = false
	balance_label.z_index = 50


# ==================================================
# DAY / NIGHT VISUALS
# ==================================================

func update_store_visuals() -> void:

	var is_night = GameClock.is_night()

	# Environment layers.
	night_overlay.visible = is_night
	night_windows.visible = is_night
	lights_overlay.visible = is_night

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
# END DAY BUTTON VISIBILITY
# ==================================================

func update_next_day_button() -> void:

	# Day 0 requires completing the first
	# shopping customer tutorial.
	var tutorial_ready: bool = (
		tutorial_customer_served
		and not tutorial_customer_exit_pending
	)

	# The shop must be closed before ending the day.
	var shop_is_closed: bool = (
		not open_toggle.button_pressed
	)

	# Day 1+ can end whenever the shop is closed.
	# Day 0 requires finishing the shopping tutorial.
	next_day_button.visible = (
		shop_is_closed
		and not _counter_customer_is_waiting()
		and (
			GameClock.get_day() > 0
			or tutorial_ready
		)
	)


# ==================================================
# CALL NEXT CUSTOMER PHONE
# ==================================================

func _phone_call_issue() -> String:
	
	if phone_call_in_progress:
		return "The phone call is already in progress!"
		
	if not open_toggle.button_pressed:
		return "Open your store before calling customers!"

	if GameClock.is_night():
		return "It's too late to call customers today!"

	# Protect the Day 0 tutorial customer.
	if not CustomerLine.can_receive_customers():
		return (
			"Finish helping your first customer "
			+ "before using the phone!"
		)

	if (
		CustomerAlerts.customer_waiting
		or CustomerAlerts.arrival_pending
		or tutorial_customer_exit_pending
	):
		return (
			"Wait until your current customer "
			+ "has finished!"
		)

	# Never summon a customer into an existing line.
	if not CustomerLine.customers.is_empty():
		return "Help your waiting customers first!"

	# Let previous customers finish leaving.
	if (
		not CustomerLine.leaving_customers.is_empty()
		or not CustomerLine.closing_customers.is_empty()
	):
		return "Wait for the customers to leave first!"

	if MoneyManager.balance_cents < PHONE_CALL_COST_CENTS:
		return "You need $5.00 to call a customer!"

	return ""


func _phone_minutes_to_skip() -> int:

	# Use the EXISTING customer arrival timer.
	# This keeps habitat arrivals in their
	# normal order.

	var seconds_left: float = maxf(
		0.0,
		CustomerLine.arrival_seconds_left
	)

	var minutes_to_skip: int = maxi(
		1,
		ceili(
			seconds_left
			/ GameClock.SECONDS_PER_GAME_MINUTE
		)
	)

	return minutes_to_skip


# ==================================================
# PHONE BUTTON PRESSED
# ==================================================

func _on_phone_pressed() -> void:

	SoundPlayer.play_button()

	var issue: String = _phone_call_issue()

	if not issue.is_empty():
		TutorialGuide.show_message(
			self,
			"Cannot Call Customer",
			issue
		)
		return

	# The next arrival should normally already
	# be scheduled. Initialize it if necessary.
	if CustomerLine.arrival_seconds_left < 0.0:
		CustomerLine.schedule_next_customer()

	var minutes_to_skip: int = (
		_phone_minutes_to_skip()
	)

	# Never jump into nighttime.
	if (
		GameClock.get_minutes_today() + minutes_to_skip
		>= GameClock.EVENING_START
	):
		TutorialGuide.show_message(
			self,
			"Too Late to Call!",
			"The next customer would arrive after closing time. "
			+ "Try again tomorrow!"
		)
		return

	# Only confirm the purchase here.
	# No money or time changes until confirmation.
	TutorialGuide.show_confirmation(
		self,
		"Call Next Customer?",
		"Spend $5.00 to fast-forward to your "
		+ "next scheduled customer?\n\n"
		+ "The customer will enter the shop "
		+ "and walk to the counter normally.",
		"Call for $5",
		Callable(self, "_confirm_phone_call"),
		"res://assets/store/phone.png"
	)


# ==================================================
# CONFIRM PHONE CALL
# ==================================================

func _confirm_phone_call() -> void:

	if not is_inside_tree():
		return

	# Make sure calling is still allowed.
	var issue: String = _phone_call_issue()

	if not issue.is_empty():
		TutorialGuide.show_message(
			self,
			"Call Unavailable",
			issue
		)
		return

	if CustomerLine.arrival_seconds_left < 0.0:
		CustomerLine.schedule_next_customer()

	var minutes_to_skip: int = (
		_phone_minutes_to_skip()
	)

	# Don't skip into nighttime.
	if (
		GameClock.get_minutes_today() + minutes_to_skip
		>= GameClock.EVENING_START
	):
		TutorialGuide.show_message(
			self,
			"Too Late to Call!",
			"The next customer would arrive after closing time!"
		)
		return

	# Charge the player before making the call.
	if not MoneyManager.spend(
		PHONE_CALL_COST_CENTS
	):
		TutorialGuide.show_message(
			self,
			"Not Enough Money",
			"You need $5.00 to call a customer!"
		)
		return

	phone_call_in_progress = true

	update_balance_label()

	# ==========================================
	# PAUSE CLOCK AND CUSTOMER ARRIVALS
	# ==========================================

	# Invisible overlay prevents other clicks
	# while the telephone is ringing.
	var phone_pause := Control.new()
	phone_pause.name = "PhoneCallPause"

	phone_pause.mouse_filter = (
		Control.MOUSE_FILTER_STOP
	)

	phone_pause.z_as_relative = false
	phone_pause.z_index = 120

	add_child(phone_pause)

	phone_pause.set_anchors_and_offsets_preset(
		Control.PRESET_FULL_RECT
	)

	# Both GameClock and CustomerLine already
	# respect this group.
	phone_pause.add_to_group("clock_pause")

	# ==========================================
	# STEP 1: PHONE RINGS
	# ==========================================

	SoundPlayer.play_phone_ring()

	var ring_player: AudioStreamPlayer = (
		SoundPlayer.get_node("PhoneRing")
		as AudioStreamPlayer
	)

	# Wait for the actual sound to finish.
	# This adapts automatically if you
	# replace the audio later.
	if ring_player.playing:
		await ring_player.finished

	if not is_inside_tree():
		return

	# ==========================================
	# STEP 2: SHORT PAUSE
	# ==========================================

	await get_tree().create_timer(0.5).timeout

	if not is_inside_tree():
		return

	# ==========================================
	# STEP 3: ADVANCE THE CLOCK
	# ==========================================

	GameClock.advance_time(minutes_to_skip)

	# ==========================================
	# STEP 4: CUSTOMER ARRIVES
	# ==========================================

	# The existing customer system handles
	# the entrance animation and doorbell.
	CustomerLine.add_random_customer()

	# Resume normal customer scheduling.
	CustomerLine.schedule_next_customer()
	CustomerLine.save_line()

	# ==========================================
	# STEP 5: RESUME NORMAL GAMEPLAY
	# ==========================================

	phone_pause.queue_free()
	phone_call_in_progress = false

	update_balance_label()
	update_clock_label()

# ==================================================
# ASK TO END THE DAY
# ==================================================

func _on_next_day_button_pressed() -> void:

	# Never end the day while the shop is open.
	if not next_day_button.visible:
		return

	SoundPlayer.play_button()

	TutorialGuide.show_confirmation(
		self,
		"End the Day?",
		"Ready to call it a day?\n\n"
		+ "You won't earn any more shop income today.\n\n"
		+ "Unfinished habitat orders will move "
		+ "one day closer to their deadlines.\n\n"
		+ "An order reaching its deadline "
		+ "will be submitted automatically.",
		"End Day",
		Callable(self, "_confirm_end_day"),
		"res://assets/ui/next_day.png"
	)


# ==================================================
# CONFIRM END DAY
# ==================================================

func _confirm_end_day() -> void:

	if not is_inside_tree():
		return

	# Safety check before leaving the Store.
	if open_toggle.button_pressed:
		return

	# Save the current day's progress.
	save_store_state()

	# The existing End of Day screen needs to know
	# which day we're finishing.
	GameClock.summary_day = GameClock.get_day()

	# Reuse the existing End of Day summary.
	SceneManager.go_to(
		"res://end_of_day.tscn"
	)



func _on_day_ended(day_number: int) -> void:

	# Close the visible Shop sign without triggering
	# the normal open/close callback again.
	open_toggle.set_pressed_no_signal(false)
	update_open_toggle_appearance()

	# Keep customer arrivals closed.
	CustomerLine.set_shop_open(false)

	# Save the closed sign before leaving this scene.
	save_store_state()

	# Display the correct completed day.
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
# CREAM TUTORIAL OBJECTIVE CARD
# ==================================================

func update_tutorial_hint() -> void:
	pass

func tutorial_shelf_restocked() -> void:

	if GameClock.get_day() == 0:
		if tutorial_step == TutorialStep.RESTOCK:
			tutorial_step = TutorialStep.OPEN_STORE

	update_tutorial_hint()
	save_store_state()

	# Every restocked shelf costs 5 in-game minutes.
	GameClock.advance_time(5)

	if GameClock.get_day() == 0:
		_show_day0_open_store_popup()
		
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

		if tutorial_customer_index == -1:

			tutorial_customer_index = randi_range(
				1,
				TUTORIAL_CUSTOMER_NAMES.size() - 2
			)

			# Save who the first customer is immediately.
			# Restarting the game won't select someone new.
			save_store_state()

		CustomerAlerts.request_arrival()

# ==================================================
# RESTORE FIRST CUSTOMER AFTER RESTART
# ==================================================

func restore_first_customer_after_restart() -> void:

	# Only restore Day 0's shopping customer.
	if not tutorial_customer_is_eligible():
		return

	# A customer must already have been chosen.
	if tutorial_customer_index < 0:
		return

	# Never bring back someone who already purchased.
	if tutorial_customer_served:
		return

	# Did the customer previously reach the counter?
	var reached_counter: bool = (
		tutorial_customer_announced
		or tutorial_customer_walk_progress >= 0.999
	)

	# If the customer was walking or waiting,
	# but the alert state was lost, restore it.
	if not CustomerAlerts.customer_waiting:

		if (
			tutorial_customer_walk_progress > 0.0
			or reached_counter
		):
			CustomerAlerts.set_waiting(true)

	# Restore their counter position and notification.
	if (
		CustomerAlerts.customer_waiting
		and reached_counter
		and not CustomerAlerts.customer_at_counter
	):
		CustomerAlerts.mark_counter_reached()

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
			1, TUTORIAL_CUSTOMER_NAMES.size() - 2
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

	TutorialGuide.show_once_visual(
		self,
		"counter_customer_visual_v2",
		"Your First Customer!",
		STORE_CUSTOMER_CARDS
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
	
	if tutorial_closing_departure and progress <= 0.001:
		customer_move_tween.tween_interval(0.25)

	customer_move_tween.tween_method(
		set_customer_exit_progress,
		progress,
		1.0,
		CUSTOMER_WALK_SECONDS * (1.0 - progress)
	)

	customer_move_tween.finished.connect(on_customer_walk_finished)



func set_customer_exit_progress(progress: float) -> void:

	tutorial_customer_exit_progress = progress

	var eased_progress: float = (
		1.0 - cos(PI * progress)
	) / 2.0

	if tutorial_closing_departure:

		customer_image.position = tutorial_exit_origin_position.lerp(
			EXIT_DOOR_POSITION,
			eased_progress
		)

		customer_image.size = tutorial_exit_origin_size.lerp(
			EXIT_DOOR_SIZE,
			eased_progress
		)

	else:

		var transform_data: Dictionary = get_exit_transform(
			eased_progress
		)

		customer_image.position = transform_data["position"]
		customer_image.size = transform_data["size"]


func _process(delta: float) -> void:
		
	update_regular_customer_visuals()
	update_customer_patience_label()
	_update_open_toggle_clickability()
	
	if (
		customer_motion_state != CustomerMotion.ENTERING
		and customer_motion_state != CustomerMotion.EXITING
	):
		return
		
	# Face away while pausing before walking out.
	if tutorial_closing_departure and tutorial_customer_exit_progress <= 0.0:
		if tutorial_customer_index >= 0:
			customer_image.texture = get_customer_texture(
				TUTORIAL_CUSTOMER_NAMES[tutorial_customer_index],
				"Back"
			)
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
	
		# Update the global customer state
		CustomerAlerts.mark_counter_reached()
		
		update_tutorial_hint()

		TutorialGuide.show_once_visual(
			self,
			"counter_customer_visual_v2",
			"Your First Customer!",
			STORE_CUSTOMER_CARDS
		)


	elif customer_motion_state == CustomerMotion.EXITING:
		customer_motion_state = CustomerMotion.NONE
		
		var left_due_to_closing: bool = tutorial_closing_departure
		tutorial_closing_departure = false

		if left_due_to_closing:
			tutorial_customer_index = -1
			tutorial_customer_announced = false
			tutorial_customer_walk_progress = 0.0

		# Customer has completely left the store.
		tutorial_customer_exit_pending = false
		tutorial_customer_exit_progress = 0.0

		customer_image.hide()
		customer_interact_button.hide()
		bell_notification.hide()

		walk_frames.clear()

		# Save departure completion BEFORE advancing time.
		save_store_state()

		# The first tutorial customer must fully leave
		# before regular customers can begin arriving.
		if GameClock.get_day() == 0 and tutorial_customer_served:
			CustomerLine.set_tutorial_completed(true)

		# Update the checkout visuals.
		update_regular_customer_visuals()

		# Leaving because the store closed is not a sale.
		if left_due_to_closing:
			update_tutorial_hint()

			if open_toggle.button_pressed:
				update_tutorial_customer()

			return

		# Only a completed purchase costs 15 minutes.
		GameClock.advance_time(60)
		return

	walk_frames.clear()


# ==================================================
# CUSTOMER CHECKOUT
# ==================================================

func _on_customer_interact_button_pressed() -> void:

	# Don't allow checkout while the tutorial customer
	# is still walking out of the store.
	if (
		tutorial_customer_exit_pending
		or customer_motion_state == CustomerMotion.EXITING
	):
		return

	# Regular customers use our new checkout system.
	if GameClock.get_day() > 0 or tutorial_customer_served:
		if CustomerLine.front_ready():
			checkout_regular_customer()
		return

	# Make sure our tutorial customer is ready.
	if (
		not tutorial_customer_is_eligible()
		or customer_motion_state != CustomerMotion.WAITING
		or tutorial_customer_index == -1
	):
		return

	var _customer_name: String = TUTORIAL_CUSTOMER_NAMES[
		tutorial_customer_index
	]

	# ==========================================
	# PROCESS THE TUTORIAL PURCHASE
	# ==========================================
	

	if not take_one_item_from_stock():

		TutorialGuide.show_visual(
			self,
			"Out of Stock!",
			[
				{
					"icon": "res://assets/ui/restock.png",
					"title": "Empty Shelves!",
					"text": (
						"Your customer needs supplies!\n\n"
						+ "Restock an empty shelf before "
						+ "serving them."
					)
				}
			]
		)

		return

	# Mark the customer as leaving immediately.
	customer_motion_state = CustomerMotion.EXITING
	tutorial_customer_exit_pending = true
	tutorial_customer_exit_progress = 0.0

	
	tutorial_customer_served = true

	MoneyManager.add_shopping_sale(1500)

	# Display the tutorial purchase on the register!
	show_purchase_amount(1500)


	# ==========================================
	# AWARD AN ANIMAL CLUE
	# ==========================================

	# The first tutorial clue should be for the Ball Python.
	# Start with the cozy hiding place clue.

	var new_clue: Dictionary = {}

	for clue_index in range(NotebookClues.CLUES_PER_ANIMAL):
		if NotebookClues.grant_clue("python", clue_index):
			new_clue = {
				"animal": "python",
				"index": clue_index
			}
			break

	# If all Ball Python clues are already collected,
	# give another random clue instead.
	if new_clue.is_empty():
		new_clue = NotebookClues.grant_random_clue()

	# ==========================================
	# FINISH THE TUTORIAL CHECKOUT
	# ==========================================

	# Remove the tutorial notification.
	CustomerAlerts.cancel_customer()
	update_tutorial_hint()

	# Prevent another purchase during departure.
	customer_interact_button.hide()
	bell_notification.hide()

	# Let the customer linger at the counter briefly.
	await get_tree().create_timer(
		CUSTOMER_AFTER_PURCHASE_DELAY
	).timeout

	if not is_inside_tree():
		return

	# Finally, begin walking back toward the doors!
	start_customer_walk_out()


# ==================================================
# CUSTOM HABITAT ORDER
# ==================================================

func _on_habitat_build_button_pressed() -> void:

	# Only open orders for a customer at the counter.
	if not CustomerLine.front_is_habitat():
		return

	var front: Dictionary = (
		CustomerLine.customers[0]
	)

	var request_day: int = int(
		front.get("request_day", -1)
	)

	# ==========================================
	# ORDER ALREADY ACCEPTED
	# ==========================================

	# The player may have returned to the Shop
	# without clicking Let's Build yet.
	var active: Dictionary = (
		HabitatRequests.get_active_request()
	)

	if not active.is_empty():


		if int(active.get("day", -2)) == request_day:

			SoundPlayer.play_button()

			SceneManager.go_to(
				"res://customer_screen.tscn"
			)


		return

	# ==========================================
	# ACCEPT NEW ORDER
	# ==========================================

	var pending: Dictionary = (
		HabitatRequests.get_pending_request()
	)

	if pending.is_empty():
		return

	if int(pending.get("day", -2)) != request_day:
		return

	var accepted: Dictionary = (
		HabitatRequests.accept_pending_request()
	)

	if accepted.is_empty():
		push_error("Could not accept habitat order!")
		return

	# IMPORTANT:
	# Do not serve the customer yet!
	# Emma and Grant stay at the counter until
	# the player actually starts building.
	
	SoundPlayer.play_button()

	habitat_build_button.hide()

	SceneManager.go_to(
		"res://customer_screen.tscn"
	)
	
# ==================================================
# REGULAR CUSTOMER CHECKOUT
# ==================================================

func checkout_regular_customer() -> void:

	# Only serve someone who has reached the counter.
	if not CustomerLine.front_ready():
		return

	var customer: Dictionary = CustomerLine.serve_front()

	if customer.is_empty():
		return

	var customer_name: String = str(customer["name"])
	var purchase_amount: int = int(
		customer["amount_cents"]
	)

	# ==========================================
	# RANDOMIZED PURCHASE
	# ==========================================


	if not take_one_item_from_stock():

		TutorialGuide.show_visual(
			self,
			"Out of Stock!",
			[
				{
					"icon": "res://assets/ui/restock.png",
					"title": "No Supplies Left!",
					"text": (
						"All your shelves are empty!\n\n"
						+ "%s left without making "
						+ "a purchase."
					) % customer_name
				}
			]
		)

		update_regular_customer_visuals()
		GameClock.advance_time(15)
		return

	MoneyManager.add_shopping_sale(purchase_amount)
	show_purchase_amount(purchase_amount)

	# ==========================================
	# RANDOM ANIMAL CLUE
	# ==========================================

	var new_clue: Dictionary = {}

	if (
		not all_animal_clues_collected()
		and randf() < REGULAR_CUSTOMER_CLUE_CHANCE
	):
		new_clue = NotebookClues.grant_random_clue()


	if not new_clue.is_empty():

		# Was this the final animal clue?
		if all_animal_clues_collected():

			all_clues_message_seen = true
			save_store_state()

			_show_all_clues_card(
				"Congratulations!\n\n"
				+ "You've earned all 18 animal-care clues!\n\n"
				+ "Visit Notes and click any yellow clues "
				+ "you haven't read yet."
			)

		else:
			show_discovery_popup(
				str(new_clue["animal"]),
				purchase_amount
			)

	# Existing saves may already have all the clues.
	# Display this message once, then never again.
	elif (
		all_animal_clues_collected()
		and not all_clues_message_seen
	):

		all_clues_message_seen = true
		save_store_state()

		_show_all_clues_card(
			"You've earned all 18 animal-care clues!\n\n"
			+ "Customers will continue purchasing supplies, "
			+ "but there are no more clues to earn.\n\n"
			+ "Visit Notes to read any yellow clues "
			+ "you haven't revealed yet."
		)

	# Otherwise, there is no clue popup.
	# The customer still pays their random amount.

	# Play cash sound effect
	SoundPlayer.play_cash()

	# Update checkout and customer line visuals.
	update_regular_customer_visuals()

	# Every purchase takes 15 in-game minutes.
	GameClock.advance_time(15)


# ==================================================
# REGISTER PURCHASE DISPLAY
# ==================================================

func setup_register_sale_label() -> void:
	register_sale_label = Label.new()
	register_sale_label.name = "RegisterSaleLabel"

	# Position inside the register screen.
	register_sale_label.position = Vector2(970, 496)
	register_sale_label.size = Vector2(78, 34)

	register_sale_label.horizontal_alignment = (
		HORIZONTAL_ALIGNMENT_CENTER
	)
	register_sale_label.vertical_alignment = (
		VERTICAL_ALIGNMENT_CENTER
	)

	register_sale_label.mouse_filter = (
		Control.MOUSE_FILTER_IGNORE
	)

	# Keep the amount visible over the counter.
	register_sale_label.z_as_relative = false
	register_sale_label.z_index = 50

	register_sale_label.add_theme_font_size_override(
		"font_size", 18
	)

	register_sale_label.add_theme_color_override(
		"font_color", Color.BLACK
	)

	add_child(register_sale_label)

	# Restore the most recent purchase.
	if last_sale_amount_cents >= 0:
		register_sale_label.text = (
			MoneyManager.format_money(last_sale_amount_cents)
		)
	else:
		register_sale_label.text = "--"


func show_purchase_amount(amount_cents: int) -> void:
	last_sale_amount_cents = amount_cents

	if is_instance_valid(register_sale_label):
		register_sale_label.text = (
			MoneyManager.format_money(amount_cents)
		)

	# Remember the amount between scene changes.
	save_store_state()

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

	# Save numerical inventory for every shelf.
	for i in range(4):
		var stock_key: String = "shelf_%d_stock" % [i + 1]
		var old_key: String = "shelf_%d" % [i + 1]

		config.set_value(
			"store", stock_key, shelf_stock[i]
		)

		# Keep the old values for compatibility.
		config.set_value(
			"store", old_key, shelf_stock[i] > 0
		)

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
	
	config.set_value(
		"store", "tutorial_closing_departure",
		tutorial_closing_departure
	)

	config.set_value(
		"store", "tutorial_exit_origin_position",
		tutorial_exit_origin_position
	)

	config.set_value(
		"store", "tutorial_exit_origin_size",
		tutorial_exit_origin_size
	)

	config.set_value(
		"store",
		"all_clues_message_seen",
		all_clues_message_seen
	)
	
	
	# Save the last purchase shown on the register.
	config.set_value(
		"store",
		"last_sale_amount_cents",
		last_sale_amount_cents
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
	
	
	# Restore the register's previous purchase.
	last_sale_amount_cents = int(
		config.get_value(
			"store",
			"last_sale_amount_cents",
			-1
		)
	)


	if error != OK:
		print("No saved store state found. Using defaults.")

	# Restore OPEN / CLOSED status.
	var is_open = config.get_value(
		"store", "open", false
	)

	open_toggle.set_pressed_no_signal(is_open)

	
	# Restore inventory, including compatibility
	# with old saves using true/false shelf values.
	for i in range(4):
		var old_key: String = "shelf_%d" % [i + 1]
		var stock_key: String = "shelf_%d_stock" % [i + 1]

		var was_stocked: bool = bool(
			config.get_value("store", old_key, false)
		)

		var default_stock: int = (
			SHELF_CAPACITY if was_stocked else 0
		)

		shelf_stock[i] = clampi(
			int(config.get_value(
				"store",
				stock_key,
				default_stock
			)),
			0,
			SHELF_CAPACITY
		)

	refresh_shelf_visuals()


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
	
	tutorial_closing_departure = bool(config.get_value(
		"store", "tutorial_closing_departure", false
	))

	tutorial_exit_origin_position = config.get_value(
		"store", "tutorial_exit_origin_position",
		CUSTOMER_COUNTER_POSITION
	)

	tutorial_exit_origin_size = config.get_value(
		"store", "tutorial_exit_origin_size",
		CUSTOMER_COUNTER_SIZE
	)

	all_clues_message_seen = bool(
		config.get_value(
			"store",
			"all_clues_message_seen",
			false
		)
	)

	print("Store state loaded!")

func update_bell_visibility() -> void:
	bell_notification.hide()


func _on_bell_notification_pressed() -> void:
	SoundPlayer.play_button()
	if customer_image.visible:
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


func make_habitat_partner_sprite(
	parent_layer: Control
) -> TextureRect:

	var sprite := TextureRect.new()

	sprite.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	sprite.stretch_mode = TextureRect.STRETCH_SCALE
	sprite.mouse_filter = Control.MOUSE_FILTER_IGNORE

	parent_layer.add_child(sprite)
	sprite.hide()

	return sprite


func setup_habitat_pair_sprites() -> void:

	habitat_partner_line = make_habitat_partner_sprite(
		regular_line_layer
	)

	habitat_partner_exit = make_habitat_partner_sprite(
		regular_exit_layer
	)


# ==================================================
# SHOW WIN SCREEN AFTER ALL SIX HABITATS
# ==================================================

func _maybe_show_win_screen() -> void:

	if not is_inside_tree():
		return

	# Toni and all five future orders must be finished.
	if not GAME_STATS.game_is_complete():
		return

	# Do not interrupt every visit to the Store.
	if GAME_STATS.win_was_shown():
		return

	GAME_STATS.mark_win_shown()

	var win_screen := WIN_SCREEN.new()

	add_child(win_screen)


# ==================================================
# CUSTOMER PATIENCE DISPLAY
# ==================================================

func setup_customer_patience_label() -> void:

	customer_patience_label = Label.new()
	customer_patience_label.name = "CustomerPatienceLabel"

	# Beside the customer interaction button.
	customer_patience_label.position = (
		customer_interact_button.position
		+ Vector2(125, 40)
	)

	customer_patience_label.size = Vector2(100, 40)

	customer_patience_label.mouse_filter = (
		Control.MOUSE_FILTER_IGNORE
	)

	customer_patience_label.z_as_relative = false
	customer_patience_label.z_index = 55

	customer_patience_label.add_theme_font_size_override(
		"font_size", 24
	)

	customer_patience_label.add_theme_color_override(
		"font_color",
		Color("#FFF2D9")
	)

	customer_patience_label.add_theme_color_override(
		"font_outline_color",
		Color("#34261F")
	)

	customer_patience_label.add_theme_constant_override(
		"outline_size", 4
	)

	add_child(customer_patience_label)
	customer_patience_label.hide()


func update_customer_patience_label() -> void:

	if not is_instance_valid(customer_patience_label):
		return

	var seconds_left: float = (
		CustomerLine.get_front_patience_seconds()
	)

	# Hide for habitat customers or an empty counter.
	if seconds_left < 0.0:
		customer_patience_label.hide()
		return

	customer_patience_label.text = (
		"%ds" % ceili(seconds_left)
	)

	# Warn the player during the final five seconds.
	if seconds_left <= 5.0:
		customer_patience_label.add_theme_color_override(
			"font_color", Color("#FF7777")
		)
	else:
		customer_patience_label.add_theme_color_override(
			"font_color", Color("#FFF2D9")
		)

	customer_patience_label.show()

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
