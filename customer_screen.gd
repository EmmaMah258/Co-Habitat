
extends Control

var order_clue_labels: Array[Label] = []

# ==================================================
# CUSTOMER ORDER SCREEN
# ==================================================

const SCREEN_BACKGROUND: Texture2D = preload(
	"res://assets/backgrounds/customer_screen.png"
)

const COUNTER_FOREGROUND: Texture2D = preload(
	"res://assets/backgrounds/customer_screen_counter.png"
)

# Existing scene nodes.
@onready var background: TextureRect = $Background
@onready var counter_foreground: TextureRect = $Counter
@onready var balance_label: Label = $BalanceLabel

# ==================================================
# INITIALIZATION
# ==================================================

func _ready() -> void:

	# Use the existing scene artwork instead of
	# adding duplicate full-screen images.
	setup_scene_art()

	# Keep navigation buttons and hovers above
	# all customer artwork.
	setup_navigation_hovers()

	var order: Dictionary = (
		HabitatRequests.get_active_request()
	)

	# This screen only opens for accepted orders.
	if order.is_empty():
		SceneManager.call_deferred(
			"go_to", "res://store.tscn"
		)
		return

	# Display the customers behind the counter.
	show_order_customers(order)

	# Display the animal and order information.
	show_animal_order(order)

	# ==================================================
	# BALANCE LABEL
	# ==================================================

	# Use the existing BalanceLabel from the scene.
	balance_label.show()

	# Display the player's current balance.
	balance_label.text = MoneyManager.format_money(
		MoneyManager.balance_cents
	).replace("$", "")

	# Keep the balance above background artwork.
	balance_label.z_as_relative = false
	balance_label.z_index = 50

# ==================================================
# BACKGROUND AND COUNTER LAYERS
# ==================================================

func setup_scene_art() -> void:

	# Background goes behind everything.
	background.texture = SCREEN_BACKGROUND
	background.position = Vector2.ZERO
	background.size = Vector2(1280, 720)
	background.stretch_mode = TextureRect.STRETCH_SCALE

	background.mouse_filter = (
		Control.MOUSE_FILTER_IGNORE
	)

	background.z_as_relative = false
	background.z_index = -10

	# The foreground counter sits in front of
	# the customer characters.
	counter_foreground.texture = COUNTER_FOREGROUND
	counter_foreground.position = Vector2.ZERO
	counter_foreground.size = Vector2(1280, 720)
	counter_foreground.stretch_mode = (
		TextureRect.STRETCH_SCALE
	)

	# IMPORTANT:
	# Never let this full-screen image block buttons.
	counter_foreground.mouse_filter = (
		Control.MOUSE_FILTER_IGNORE
	)

	counter_foreground.z_as_relative = false
	counter_foreground.z_index = 10


# ==================================================
# NAVIGATION HOVERS
# ==================================================

func setup_navigation_hovers() -> void:

	setup_navigation_button(
		$PauseButton,
		$PauseHover,
		Callable(self, "_go_to_pause")
	)

	setup_navigation_button(
		$SettingsButton,
		$SettingsHover,
		Callable(self, "_go_to_settings")
	)

	setup_navigation_button(
		$ShopButton,
		$ShopHover,
		Callable(self, "_go_to_store")
	)

	setup_navigation_button(
		$HabitatButton,
		$HabitatHover,
		Callable(self, "_go_to_habitat")
	)

	setup_navigation_button(
		$NotesButton,
		$NotesHover,
		Callable(self, "_go_to_notes")
	)


func setup_navigation_button(
	button: BaseButton,
	hover: TextureRect,
	action: Callable
) -> void:

	# Make sure the actual button receives input.
	button.mouse_filter = Control.MOUSE_FILTER_STOP
	button.mouse_default_cursor_shape = (
		Control.CURSOR_POINTING_HAND
	)

	# Buttons should be above the customer artwork.
	button.z_as_relative = false
	button.z_index = 70

	# Hover artwork appears above everything.
	hover.z_as_relative = false
	hover.z_index = 71

	# Hover images should NEVER block clicks.
	hover.mouse_filter = (
		Control.MOUSE_FILTER_IGNORE
	)

	hover.hide()

	# Connect directly to the existing hover image.
	var show_hover: Callable = Callable(hover, "show")
	var hide_hover: Callable = Callable(hover, "hide")

	if not button.mouse_entered.is_connected(show_hover):
		button.mouse_entered.connect(show_hover)

	if not button.mouse_exited.is_connected(hide_hover):
		button.mouse_exited.connect(hide_hover)

	# Preserve existing scene button connections.
	# Connect a navigation action only if none exists.
	if button.pressed.get_connections().is_empty():
		button.pressed.connect(action)


# ==================================================
# DISPLAY CUSTOMER CHARACTERS
# ==================================================

func show_order_customers(order: Dictionary) -> void:

	var people: Array = order.get("characters", [])

	for i in range(people.size()):

		var customer_name: String = str(people[i])

		var image_path: String = (
			"res://assets/characters/%s/%s_Front.png"
			% [customer_name, customer_name]
		)

		if not ResourceLoader.exists(image_path):
			push_warning(
				"Missing customer image: " + image_path
			)
			continue

		var character := Sprite2D.new()

		character.texture = (
			load(image_path) as Texture2D
		)

		# Characters appear behind the foreground counter.
		character.z_as_relative = false
		character.z_index = 0

		if people.size() == 2:

			# Day 0: Emma AND Grant side by side.
			character.position = Vector2(
				265 + i * 350, 350
			)

			character.scale = Vector2(0.88, 0.88)

		else:

			# Later orders: one special customer.
			character.position = Vector2(425, 350)
			character.scale = Vector2(1.0, 1.0)

		add_child(character)


# ==================================================
# DISPLAY ANIMAL AND REQUEST
# ==================================================

func show_animal_order(order: Dictionary) -> void:

	var animal_path: String = str(
		order.get("animal_texture", "")
	)

	if ResourceLoader.exists(animal_path):

		var animal := Sprite2D.new()

		animal.texture = (
			load(animal_path) as Texture2D
		)

		animal.position = Vector2(1070, 245)
		animal.scale = Vector2(0.46, 0.46)

		animal.z_as_relative = false
		animal.z_index = 20

		add_child(animal)

	var people: Array = order.get("characters", [])
	var customer_names: String = ""

	for person in people:

		if customer_names != "":
			customer_names += " & "

		customer_names += str(person)

	var animal_name: String = str(
		order.get("animal_name", "Animal")
	)

	var animal_type: String = str(
		order.get("animal_type", "")
	)

	var animal_type_names: Dictionary = {
		"Ball Python": "Ball Python",
		"Corn Snake": "Corn Snake",
		"Lizard": "Lizard",
		"Frog": "Frog"
	}

	var animal_species: String = str(
		animal_type_names.get(
			animal_type, "Animal"
		)
	)

	add_order_label(
		customer_names,
		Vector2(916, 340),
		Vector2(316, 34),
		22
	)

	add_order_label(
		animal_name + " - " + animal_species,
		Vector2(916, 374),
		Vector2(316, 34),
		18
	)

	show_order_clues(order)


# ==================================================
# CUSTOMER ORDER DESCRIPTIONS
# ==================================================

func get_order_description(order: Dictionary) -> String:

	if int(order.get("day", -1)) == 0:
		return (
			"We need a cozy home for Toni!\n\n"
			+ "He needs a safe hiding place, "
			+ "a water bowl, and a warm area."
		)

	match str(order.get("animal_type", "")):

		"Ball Python":
			return (
				"I need a comfortable home "
				+ "with a hide, water, and warmth."
			)

		"Corn Snake":
			return (
				"Please make a safe enclosure "
				+ "with places to hide and explore."
			)

		"Lizard":
			return (
				"I'd love a habitat with the "
				+ "right space and enrichment "
				+ "for my new lizard!"
			)

		"Frog":
			return (
				"Please make a comfortable "
				+ "habitat for my frog! Check "
				+ "your Notebook for care ideas."
			)

	return "I'd love a custom habitat!"


# ==================================================
# LABELS AND BUTTONS
# ==================================================

func add_order_label(
	message: String,
	label_position: Vector2,
	label_size: Vector2,
	font_size: int
) -> void:

	var label := Label.new()

	label.text = message
	label.position = label_position
	label.size = label_size

	label.autowrap_mode = (
		TextServer.AUTOWRAP_WORD_SMART
	)

	label.add_theme_font_size_override(
		"font_size", font_size
	)

	label.add_theme_color_override(
		"font_color", Color.BLACK
	)

	label.mouse_filter = (
		Control.MOUSE_FILTER_IGNORE
	)

	# Above the background and notebook artwork.
	label.z_as_relative = false
	label.z_index = 30

	add_child(label)

# ==================================================
# CUSTOMER ORDER CLUES
# ==================================================

func show_order_clues(order: Dictionary) -> void:

	var clues: Array[String] = (
		HabitatRequests.get_order_clues(order)
	)

	order_clue_labels.clear()

	add_order_label(
		"ORDER REQUIREMENTS",
		Vector2(920, 408),
		Vector2(300, 30),
		18
	)

	for i in range(clues.size()):

		var clue_label := Label.new()

		clue_label.text = "%d. %s" % [
			i + 1,
			clues[i]
		]

		clue_label.position = Vector2(
			920,
			445 + i * 43
		)

		clue_label.size = Vector2(306, 40)

		clue_label.autowrap_mode = (
			TextServer.AUTOWRAP_WORD_SMART
		)

		clue_label.add_theme_font_size_override(
			"font_size", 17
		)

		clue_label.add_theme_color_override(
			"font_color", Color.BLACK
		)

		clue_label.mouse_filter = (
			Control.MOUSE_FILTER_IGNORE
		)

		clue_label.z_as_relative = false
		clue_label.z_index = 30

		clue_label.hide()

		add_child(clue_label)

		order_clue_labels.append(clue_label)

	# Start revealing each requirement.
	animate_order_clues()


# ==================================================
# POP IN EACH CLUE
# ==================================================

func animate_order_clues() -> void:

	for clue_label in order_clue_labels:

		# Pause before revealing the next clue.
		await get_tree().create_timer(0.75).timeout

		if not is_inside_tree():
			return

		var final_position: Vector2 = (
			clue_label.position
		)

		# Start slightly lower and invisible.
		clue_label.position = (
			final_position + Vector2(0, 12)
		)

		clue_label.modulate = Color(
			1, 1, 1, 0
		)

		clue_label.show()

		# Animate the clue popping into place.
		var tween: Tween = create_tween()

		tween.set_parallel(true)

		tween.tween_property(
			clue_label,
			"position",
			final_position,
			0.28
		).set_trans(
			Tween.TRANS_BACK
		).set_ease(
			Tween.EASE_OUT
		)

		tween.tween_property(
			clue_label,
			"modulate",
			Color.WHITE,
			0.28
		)

# ==================================================
# NAVIGATION
# ==================================================

func _go_to_store() -> void:
	SceneManager.go_to("res://store.tscn")


func _go_to_habitat() -> void:
	SceneManager.go_to("res://habitat.tscn")


func _go_to_notes() -> void:
	SceneManager.open_notebook()


func _go_to_pause() -> void:
	SceneManager.go_to("res://pause.tscn")


func _go_to_settings() -> void:
	SceneManager.go_to("res://settings.tscn")


# ==================================================
# EXISTING SCENE BUTTON CONNECTIONS
# ==================================================

func _on_pause_button_pressed() -> void:
	_go_to_pause()


func _on_settings_button_pressed() -> void:
	_go_to_settings()


func _on_shop_button_pressed() -> void:
	_go_to_store()


func _on_habitat_button_pressed() -> void:
	_go_to_habitat()


func _on_notes_button_pressed() -> void:
	_go_to_notes()


func _on_next_day_button_pressed() -> void:

	GameClock.summary_day = GameClock.get_day()

	SceneManager.go_to(
		"res://end_of_day.tscn"
	)
