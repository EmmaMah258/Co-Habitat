
extends Control

const HABITAT_GRADING = preload(
	"res://habitat_grading.gd"
)

var order_clue_labels: Array[Label] = []

const FIRST_ORDER_TUTORIAL: String = """Emma: Hi! This is Toni, our ball python! We'd love a cozy little home for him.

Grant: He needs a good hiding place, fresh water, and somewhere safe to stay warm.

Here's how custom habitats work:

1. Read the customer's three requirements.
2. Choose a long or tall tank. Your choice is permanent!
3. Open the tank and use Restock to add substrate.
4. Click Flip to place hides, bowls, heating, and other supplies.
5. Check your Notebook if you need animal-care clues!

You can come back and review this order anytime.

Ready? Let's build Toni's home!"""


const ORDER_HELP_TEXT: String = """CUSTOM HABITAT ORDERS

Every customer has three habitat requirements.

Read their order carefully before building!

Choose a tank, add substrate, then use Flip and Items to arrange their supplies.

Your Notebook has animal-care clues if you need help.

You can return to this order screen anytime."""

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

var submit_dialog: ConfirmationDialog
var grading_result_dialog: AcceptDialog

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

	# Add our interactive notebook buttons.
	setup_order_action_buttons()

	# Explain habitat orders automatically once on Day 0.
	TutorialGuide.show_once(
		self,
		"first_customer_habitat_order",
		"Your First Habitat Order!",
		FIRST_ORDER_TUTORIAL
	)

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

	var animal_species: String = animal_type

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
# ORDER BUTTON STYLING
# ==================================================

func _make_order_button_style(
	background_color: Color
) -> StyleBoxFlat:

	var style := StyleBoxFlat.new()

	style.bg_color = background_color
	style.border_color = Color("#29201C")
	style.set_border_width_all(3)
	style.set_corner_radius_all(8)

	style.shadow_color = Color(0, 0, 0, 0.25)
	style.shadow_size = 2

	return style


func _style_order_button(
	button: Button,
	golden: bool = false
) -> void:

	button.focus_mode = Control.FOCUS_NONE
	button.mouse_filter = Control.MOUSE_FILTER_STOP
	button.mouse_default_cursor_shape = (
		Control.CURSOR_POINTING_HAND
	)

	button.add_theme_font_size_override(
		"font_size", 19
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

	button.add_theme_stylebox_override(
		"normal",
		_make_order_button_style(
			Color("#F5CE86") if golden
			else Color("#F1E6D1")
		)
	)

	button.add_theme_stylebox_override(
		"hover",
		_make_order_button_style(Color("#FFF0B8"))
	)

	button.add_theme_stylebox_override(
		"pressed",
		_make_order_button_style(Color("#D5B978"))
	)

	button.z_as_relative = false
	button.z_index = 60


# ==================================================
# CREATE CUSTOMER ORDER ACTION BUTTONS
# ==================================================

func setup_order_action_buttons() -> void:

	# Small help button on the notebook page.
	var help_button := Button.new()

	help_button.name = "OrderHelpButton"
	help_button.text = "?"
	help_button.position = Vector2(928, 598)
	help_button.size = Vector2(44, 46)
	help_button.tooltip_text = "How do habitat orders work?"

	_style_order_button(help_button)

	add_child(help_button)

	help_button.pressed.connect(
		_show_order_help
	)

	# Main button to begin building.
	var build_button := Button.new()

	build_button.name = "StartBuildingButton"
	build_button.text = "Let's Build!"
	build_button.position = Vector2(982, 598)
	build_button.size = Vector2(230, 46)

	build_button.tooltip_text = (
		"Start building this customer's habitat!"
	)

	_style_order_button(build_button, true)

	add_child(build_button)

	build_button.pressed.connect(
		_on_start_building_pressed
	)

	# ==================================================
	# REVIEW HABITAT EVALUATION
	# ==================================================

	var evaluation_button := Button.new()

	evaluation_button.name = "EvaluationButton"
	evaluation_button.text = "Check Habitat"

	# Beneath the existing Help and Build buttons.
	evaluation_button.position = Vector2(904, 658)
	evaluation_button.size = Vector2(170, 53)

	evaluation_button.tooltip_text = (
		"Check customer happiness and animal care progress."
	)

	_style_order_button(evaluation_button)

	add_child(evaluation_button)

	evaluation_button.pressed.connect(
		_show_habitat_evaluation
	)

# ==================================================
# SUBMIT HABITAT BUTTON
# ==================================================

	var submit_button := Button.new()

	submit_button.name = "SubmitHabitatButton"
	submit_button.text = "Submit Habitat"
	submit_button.position = Vector2(1080, 658)
	submit_button.size = Vector2(172, 53)

	submit_button.tooltip_text = (
		"Turn in this habitat and reveal the final grade."
	)

	_style_order_button(submit_button, true)

	add_child(submit_button)

	submit_button.pressed.connect(
		_ask_to_submit_habitat
	)

	# ==================================================
	# SUBMISSION CONFIRMATION
	# ==================================================

	submit_dialog = ConfirmationDialog.new()

	submit_dialog.title = "Submit Habitat?"
	submit_dialog.ok_button_text = "Submit Habitat"

	submit_dialog.add_to_group("clock_pause")
	add_child(submit_dialog)

	submit_dialog.confirmed.connect(
		_submit_habitat
	)

	# ==================================================
	# FINAL GRADE POPUP
	# ==================================================

	grading_result_dialog = AcceptDialog.new()

	grading_result_dialog.title = "Habitat Evaluation"
	grading_result_dialog.ok_button_text = "Continue"

	grading_result_dialog.add_to_group("clock_pause")
	add_child(grading_result_dialog)

	grading_result_dialog.confirmed.connect(
		_on_grade_result_closed
	)

# ==================================================
# REOPEN ORDER TUTORIAL
# ==================================================

func _show_order_help() -> void:

	var order: Dictionary = (
		HabitatRequests.get_active_request()
	)

	if int(order.get("day", -1)) == 0:
		TutorialGuide.show_message(
			self,
			"Your First Habitat Order!",
			FIRST_ORDER_TUTORIAL
		)
	else:
		TutorialGuide.show_message(
			self,
			"How Habitat Orders Work",
			ORDER_HELP_TEXT
		)

# ==================================================
# SHOW HABITAT EVALUATION PREVIEW
# ==================================================

func _show_habitat_evaluation() -> void:

	var order: Dictionary = (
		HabitatRequests.get_active_request()
	)

	if order.is_empty():
		return

	var result: Dictionary = (
		HABITAT_GRADING.evaluate(order)
	)

	if result.is_empty():
		return

	var budget: int = int(result["budget_cents"])
	var value: int = int(result["value_cents"])

	var budget_status: String = "Within budget!"

	if value > budget:
		budget_status = (
			"Over budget by %s"
			% MoneyManager.format_money(value - budget)
		)

	# ==========================================
	# ANIMAL CARE CHECKLIST
	# ==========================================

	var clues: Array[String] = (
		HabitatRequests.get_order_clues(order)
	)

	var checks: Array = result.get(
		"care_checks", []
	)

	var care_text: String = ""

	for i in range(mini(clues.size(), checks.size())):

		var animal_type: String = str(
			order.get("animal_type", "")
		)

		var is_two_hide_animal: bool = (
			animal_type == "Ball Python"
			or animal_type == "Corn Snake"
		)

		# For Ball Pythons and Corn Snakes,
		# the first requirement shows hide progress.
		if i == 0 and is_two_hide_animal:

			var hide_count: int = int(
				result.get("hide_count", 0)
			)

			var hides_required: int = int(
				result.get("hides_required", 2)
			)

			hide_count = mini(hide_count, hides_required)

			care_text += "%s: %d/%d\n" % [
				clues[i],
				hide_count,
				hides_required
			]

			continue

		var marker: String = (
			"[OK]" if bool(checks[i]) else "[MISSING]"
		)

		care_text += "%s %s\n" % [
			marker,
			clues[i]
		]

	# ==========================================
	# BUILD PLAYER-FACING REPORT
	# ==========================================

	var message: String = (
		"WANT - CUSTOMER HAPPINESS: %d/30\n"
		% int(result["want"])
	)

	message += (
		"Budget: %s\n"
		% MoneyManager.format_money(budget)
	)

	message += (
		"Habitat value: %s\n"
		% MoneyManager.format_money(value)
	)

	message += budget_status + "\n"

	message += (
		"Customer preference: %s\n\n"
		% str(result["preference"])
	)

	message += (
		"NEED - ANIMAL HAPPINESS: %d/50\n"
		% int(result["need"])
	)

	message += care_text

	message += (
		"Usable floor space: %d%%\n\n"
		% roundi(float(result["free_ratio"]) * 100.0)
	)

	message += (
		"STYLE - DESIGN APPEAL: ??? / 20\n"
		+ "Colors, themes, and thoughtful arrangements "
		+ "all matter.\n"
		+ "The exact style score is a mystery!\n\n"
	)

	message += (
		"The final letter grade will be revealed "
		+ "when the habitat is submitted."
	)

	TutorialGuide.show_message(
		self,
		"Habitat Evaluation",
		message
	)

# ==================================================
# RELEASE HABITAT CUSTOMER AFTER STARTING
# ==================================================

func _release_waiting_habitat_customer(
	order_day: int
) -> void:

	if not CustomerLine.front_is_habitat():
		return

	if CustomerLine.customers.is_empty():
		return

	var front: Dictionary = (
		CustomerLine.customers[0]
	)

	if int(front.get("request_day", -1)) != order_day:
		return

	# Uses the existing departure animation.
	# Day 0 automatically draws Emma and Grant
	# walking out together.
	CustomerLine.serve_front()
	
# ==================================================
# START BUILDING
# ==================================================

func _on_start_building_pressed() -> void:

	var order: Dictionary = (
		HabitatRequests.get_active_request()
	)

	if order.is_empty():
		return

	# Now the customer can leave the Shop.
	_release_waiting_habitat_customer(
		int(order.get("day", -1))
	)

	SceneManager.go_to("res://habitat.tscn")
	
# ==================================================
# ASK BEFORE SUBMITTING
# ==================================================

func _ask_to_submit_habitat() -> void:

	var order: Dictionary = (
		HabitatRequests.get_active_request()
	)

	if order.is_empty():
		return

	var evaluation: Dictionary = (
		HABITAT_GRADING.evaluate(order)
	)

	if evaluation.is_empty():
		return

	submit_dialog.dialog_text = (
		"Turn in %s's habitat?\n\n"
		+ "Care requirements met: %d/3\n"
		+ "Habitat value: %s\n\n"
		+ "The customer will grade the habitat "
		+ "as it is now.\n\n"
		+ "You cannot change or retrieve placed "
		+ "items after submitting.\n\n"
		+ "Submit even if it is unfinished?"
	) % [
		str(order.get("animal_name", "the animal")),
		int(evaluation.get("care_met", 0)),
		MoneyManager.format_money(
			int(evaluation.get("value_cents", 0))
		)
	]

	submit_dialog.popup_centered(
		Vector2i(610, 300)
	)


# ==================================================
# SUBMIT AND REVEAL THE GRADE
# ==================================================

func _submit_habitat() -> void:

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

	# If the player submits without ever clicking
	# Let's Build, release the waiting customer now.
	_release_waiting_habitat_customer(
		int(result.get("day", -1))
	)

	# Prevent another submission on this screen.
	for button_name in [
		"StartBuildingButton",
		"EvaluationButton",
		"SubmitHabitatButton"
	]:

		var button := (
			get_node_or_null(button_name) as Button
		)

		if button != null:
			button.disabled = true

	# Update money shown in the header.
	balance_label.text = MoneyManager.format_money(
		MoneyManager.balance_cents
	).replace("$", "")

	var grade: String = str(result["grade"])

	var feedback: String = ""

	match grade:
		"A":
			feedback = "Outstanding work! The customer loves it!"
		"B":
			feedback = "Great job! The customer is very happy."
		"C":
			feedback = "A good start, but there is room to improve."
		"D":
			feedback = "The customer expected a little more."
		_:
			feedback = "This habitat needs significant improvements."

	grading_result_dialog.title = (
		"Habitat Grade: " + grade
	)

	grading_result_dialog.dialog_text = (
		"%s's Habitat\n\n"
		+ "FINAL GRADE: %s\n\n"
		+ "WANT - Customer Happiness: %d/30\n"
		+ "NEED - Animal Happiness: %d/50\n"
		+ "STYLE - Design Appeal: Secret!\n\n"
		+ "%s\n\n"
		+ "Design feedback:\n%s\n\n"
		+ "Customer payment: %s"
	) % [
		str(result.get("animal_name", "Animal")),
		grade,
		int(result["want"]),
		int(result["need"]),
		feedback,
		str(result["style_hint"]),
		MoneyManager.format_money(
			int(result["payment_cents"])
		)
	]

	grading_result_dialog.popup_centered(
		Vector2i(650, 350)
	)


# ==================================================
# FINISH THE CUSTOMER ORDER
# ==================================================

func _on_grade_result_closed() -> void:

	SceneManager.go_to("res://store.tscn")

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
