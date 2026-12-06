extends Control

# ==================================================
# HABITAT HANDOFF + GRADING SCREEN
# Uses the existing finished-screen art and a real
# display-only copy of the built habitat.
# ==================================================

const FINISHED_ART: Texture2D = preload(
	"res://assets/backgrounds/customer_screen_finished.png"
)
const COUNTER_ART: Texture2D = preload(
	"res://assets/backgrounds/customer_screen_finished_counter.png"
)
const HABITAT_BUILD_UI = preload("res://habitat_build_ui.gd")

const LONG_OPEN_EMPTY: Texture2D = preload(
	"res://assets/habitat/long/long_open_empty.png"
)

const LONG_OPEN_SUBSTRATE: Texture2D = preload(
	"res://assets/habitat/long/long_open_substrate.png"
)

const LONG_CLOSED: Texture2D = preload(
	"res://assets/habitat/long/long_closed.png"
)

const TALL_OPEN_EMPTY: Texture2D = preload(
	"res://assets/habitat/tall/tall_open_empty.png"
)

const TALL_OPEN_SUBSTRATE: Texture2D = preload(
	"res://assets/habitat/tall/tall_open_substrate.png"
)

const TALL_CLOSED: Texture2D = preload(
	"res://assets/habitat/tall/tall_closed.png"
)

var SAVE_PATH: String:
	get:
		return SaveManager.path("habitat_state.cfg")

const INK: Color = Color("#29201C")

const FIRST_GRADE_TUTORIAL_CARDS: Array[Dictionary] = [
	{
		"icon": "res://assets/ui/care_icons.png",
		"icon_region": Rect2(211, 230, 243, 244),
		"title": "WANT - 30 points",
		"text": "Meet your customer's preferences and stay within their budget."
	},
	{
		"icon": "res://assets/ui/care_icons.png",
		"icon_region": Rect2(515, 230, 243, 244),
		"title": "NEED - 50 points",
		"text": "Meet your animal's care requirements to keep them happy and healthy."
	},
	{
		"icon": "res://assets/ui/care_icons.png",
		"icon_region": Rect2(819, 230, 243, 244),
		"title": "STYLE - 20 points",
		"text": "Create an appealing habitat with coordinated colors and decorations."
	}
]

var report: Dictionary = {}
var preview_mode: bool = false
var gallery_mode: bool = false

var continue_action: Callable = Callable()
var detail_title: Label
var detail_body: Label


# ==================================================
# OPEN THE SCREEN
# ==================================================

func show_report(
	result: Dictionary,
	is_preview: bool,
	on_continue: Callable,
	is_gallery: bool = false
) -> void:
	
	report = result.duplicate(true)
	preview_mode = is_preview
	gallery_mode = is_gallery
	continue_action = on_continue

	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	z_as_relative = false
	z_index = 100
	add_to_group("clock_pause")

	_build_screen()
	_show_category("want")

	# Explain the grading system on the first
	# completed habitat, never on gallery previews.
	if not preview_mode and not gallery_mode:
		call_deferred("_show_first_grade_tutorial")

# ==================================================
# FIRST COMPLETED HABITAT GRADE TUTORIAL
# ==================================================

func _show_first_grade_tutorial() -> void:
	if not is_inside_tree():
		return

	# Only explain actual completed results.
	if preview_mode or gallery_mode:
		return

	TutorialGuide.show_once_any_day_visual(
		self,
		"first_habitat_grade_tutorial_v1",
		"Your Habitat Grade!",
		FIRST_GRADE_TUTORIAL_CARDS,
		"100 points possible! Tap WANT, NEED, or STYLE to explore your results.",
		Callable(),
		"See My Results!"
	)

# ==================================================
# BASIC SCREEN ELEMENTS
# ==================================================

func _picture(texture: Texture2D) -> TextureRect:
	var picture := TextureRect.new()
	picture.texture = texture
	picture.position = Vector2.ZERO
	picture.size = Vector2(1280, 720)
	picture.stretch_mode = TextureRect.STRETCH_SCALE
	picture.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(picture)
	return picture


func _add_label(
	message: String,
	area: Rect2,
	font_size: int,
	centered: bool = false
) -> Label:
	var label := Label.new()
	label.text = message
	label.position = area.position
	label.size = area.size
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	label.add_theme_font_size_override("font_size", font_size)
	label.add_theme_color_override("font_color", INK)
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE

	if centered:
		label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER

	add_child(label)
	return label


func _add_panel(area: Rect2) -> Panel:
	var panel := Panel.new()
	panel.position = area.position
	panel.size = area.size
	panel.mouse_filter = Control.MOUSE_FILTER_IGNORE

	var style := StyleBoxFlat.new()
	style.bg_color = Color("#F6EBD7")
	style.border_color = INK
	style.set_border_width_all(3)
	style.set_corner_radius_all(9)
	panel.add_theme_stylebox_override("panel", style)
	add_child(panel)
	return panel


# ==================================================
# CREATE THE CUSTOMER HANDOFF SCENE
# ==================================================

func _build_screen() -> void:
	_picture(FINISHED_ART)
	# The background has the money box artwork but not its value.
	_add_label(
		MoneyManager.format_money(MoneyManager.balance_cents).replace("$", ""),
		Rect2(1096, 8, 147, 43), 30
	)

	var order: Dictionary = _get_original_order()
	_add_customers(order)

	# The counter goes IN FRONT of the customers.
	# The miniature habitat goes IN FRONT of the counter.
	_picture(COUNTER_ART)
	_add_mini_habitat(order)

	var animal_name: String = str(report.get("animal_name", "Animal"))
	var animal_type: String = str(
		order.get(
			"animal_species",
			report.get("animal_type", "")
		)
	)
	var people: Array = order.get("characters", [])
	var names: String = ""
	for person in people:
		if not names.is_empty():
			names += " & "
		names += str(person)

	var heading: String = (
		"PAST HABITAT"
		if gallery_mode
		else (
			"HABITAT PREVIEW"
			if preview_mode
			else "HABITAT DELIVERED!"
		)
	)

	_add_label(
		heading,
		Rect2(42, 84, 780, 45),
		32
	)

	var description: String = "%s - %s" % [animal_name, animal_type]
	if not names.is_empty():
		description = "%s   |   %s" % [names, description]

	_add_label(description, Rect2(42, 135, 770, 40), 21)

	# A little note card, instead of the old giant report.
	_add_panel(Rect2(28, 183, 332, 178))
	detail_title = _add_label("", Rect2(45, 198, 300, 36), 20)
	detail_body = _add_label("", Rect2(45, 237, 300, 116), 16)

	var feedback: String = (
		"Keep building! Your final grade is still a mystery."
		if preview_mode else _get_grade_feedback()
	)
	_add_panel(Rect2(28, 617, 568, 88))
	_add_label(feedback, Rect2(45, 627, 535, 34), 18)

	var amount: String = (
		"Current habitat value: %s" % MoneyManager.format_money(
			int(report.get("value_cents", 0))
		)
		if preview_mode else
		"Customer payment: %s" % MoneyManager.format_money(
			int(report.get("payment_cents", 0))
		)
	)
	_add_label(amount, Rect2(45, 666, 520, 32), 19)

	# Keep all three existing score positions and icons.
	var grade_text: String = (
		"IN PROGRESS" if preview_mode
		else "GRADE: %s" % str(report.get("grade", "F"))
	)
	_add_label(grade_text, Rect2(897, 106, 350, 66), 30, true)

	# Hide Want and Need scores during previews.
	# Reveal actual scores only after submission.

	var want_score_text: String = (
		"???"
		if preview_mode
		else "%d / 30" % int(report.get("want", 0))
	)

	var need_score_text: String = (
		"???"
		if preview_mode
		else "%d / 50" % int(report.get("need", 0))
	)

	_add_label(
		want_score_text,
		Rect2(1063, 284, 188, 42),
		25,
		true
	)

	_add_label(
		need_score_text,
		Rect2(1063, 426, 188, 42),
		25,
		true
	)

	# Hide the style score during previews,
	# but reveal it once the habitat is delivered.
	var style_text: String = (
		"???"
		if preview_mode
		else "%d / 20" % int(report.get("style", 0))
	)

	_add_label(
		style_text,
		Rect2(1063, 567, 188, 42),
		25,
		true
	)

	_make_icon_button(
		Rect2(884, 238, 370, 130),
		"want", "Customer Happiness"
	)
	_make_icon_button(
		Rect2(884, 379, 370, 130),
		"need", "Animal Happiness"
	)
	_make_icon_button(
		Rect2(884, 520, 370, 130),
		"style", "Design and Style"
	)

	_add_continue_button()

	# Keep the navigation hover artwork
	# above the finished grading screen.
	_add_grade_navigation_hovers()



# ==================================================
# GET THE CUSTOMER EVEN AFTER THE ORDER IS COMPLETE
# ==================================================

func _get_original_order() -> Dictionary:
	var day: int = int(report.get("day", -1))
	for request in HabitatRequests.requests:
		if int(request.get("day", -2)) == day:
			return request.duplicate(true)
	return {}


# ==================================================
# CUSTOMERS BEHIND THE COUNTER
# ==================================================

func _add_customers(order: Dictionary) -> void:
	var people: Array = order.get("characters", [])

	for i in range(people.size()):
		var person_name: String = str(people[i])
		var path: String = (
			"res://assets/characters/%s/%s_Front.png"
			% [person_name, person_name]
		)
		if not ResourceLoader.exists(path):
			push_warning("Customer art not found: " + path)
			continue

		var person := Sprite2D.new()
		person.texture = load(path) as Texture2D
		person.centered = true
		if people.size() > 1:
			# Keep Emma and Grant's existing layout.
			person.position = Vector2(485 + i * 225, 360)
			person.scale = Vector2(0.65, 0.65)
		else:
			person.position = Vector2(700, 375)
			person.scale = Vector2(0.58, 0.58)

		add_child(person)


# ==================================================
# BUILD A MINIATURE OF THE REAL SAVED HABITAT
# ==================================================

func _add_mini_habitat(order: Dictionary) -> void:
	var day: int = int(report.get("day", -1))
	var config := ConfigFile.new()
	if config.load(SAVE_PATH) != OK:
		_add_label("No habitat has been built yet.",
			Rect2(425, 455, 410, 36), 20, true)
		return

	var tank: String = str(config.get_value(
		"habitat", "day_%d_selected_tank" % day, ""
	))
	if tank not in ["long", "tall"]:
		_add_label("Choose an enclosure to see it here!",
			Rect2(425, 455, 410, 36), 20, true)
		return

	var has_substrate: bool = bool(config.get_value(
		"habitat", "day_%d_substrate" % day, false
	))
	var saved_items: Array = config.get_value(
		"habitat", "day_%d_placed_items" % day, []
	)

	var source_region: Rect2
	var screen_position: Vector2
	var miniature_scale: float

	if tank == "long":
		source_region = Rect2(127, 86, 1026, 549)
		screen_position = Vector2(28, 342)
		miniature_scale = 0.47

	else:
		source_region = Rect2(394, 72, 492, 578)
		screen_position = Vector2(370, 335)
		miniature_scale = 0.46

	# Transparent artwork makes the old
	# rectangular clipping mask unnecessary.

	var window := Control.new()
	window.position = screen_position
	window.size = source_region.size * miniature_scale

	window.clip_contents = true

	window.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(window)
	
	# Create a canvas for the miniature habitat.
	# Everything inside scales down together.
	var canvas := Control.new()

	canvas.position = (
		-source_region.position * miniature_scale
	)

	canvas.scale = Vector2.ONE * miniature_scale
	canvas.size = Vector2(1280, 720)

	canvas.mouse_filter = Control.MOUSE_FILTER_IGNORE

	window.add_child(canvas)
	
	var base := TextureRect.new()
	if tank == "long":
		base.texture = (
			LONG_OPEN_SUBSTRATE if has_substrate else LONG_OPEN_EMPTY
		)
	else:
		base.texture = (
			TALL_OPEN_SUBSTRATE if has_substrate else TALL_OPEN_EMPTY
		)
	base.size = Vector2(1280, 720)
	base.mouse_filter = Control.MOUSE_FILTER_IGNORE
	canvas.add_child(base)

	# Reuse the SAME item positioning and front-view
	# drawing code as the playable habitat builder.
	# Never call start(): this is display-only.
	var items: Control = HABITAT_BUILD_UI.new()
	items.set("grade_preview_only", true)
	items.set("tank_type", tank)
	items.set("grid_size", (
		Vector3i(8, 4, 4) if tank == "long"
		else Vector3i(4, 4, 6)
	))
	items.set("has_substrate", has_substrate)
	items.set("is_open", true) # Skip built-in door overlay.
	items.set("is_flipped", false)

	var copied: Array[Dictionary] = []
	for entry in saved_items:
		if entry is Dictionary:
			copied.append(entry.duplicate(true))
	items.set("placed_items", copied)
	items.size = Vector2(1280, 720)
	items.mouse_filter = Control.MOUSE_FILTER_IGNORE
	canvas.add_child(items)


	# ==================================================
	# ANIMAL DISPLAY IN COMPLETED HABITATS
	# ==================================================

	# Place the animal AFTER the items,
	# but BEFORE the glass doors.
	var animal_path: String = str(
		order.get("animal_texture", "")
	)

	if ResourceLoader.exists(animal_path):

		var animal := Sprite2D.new()
		animal.texture = load(animal_path) as Texture2D

		# Keep existing tank positioning.
		if tank == "tall":
			animal.position = Vector2(645, 520)
		else:
			animal.position = Vector2(645, 420)

		# Pacman Frogs need to appear smaller
		# than the other habitat animals.
		var species: String = str(
			order.get("animal_species", "")
		)

		if species == "Pacman Frog":
			animal.scale = Vector2(0.26, 0.26)
		else:
			animal.scale = Vector2(0.36, 0.36)

		canvas.add_child(animal)


	# Finally close the glass doors over the pet and items.
	var doors := TextureRect.new()
	doors.texture = LONG_CLOSED if tank == "long" else TALL_CLOSED
	doors.size = Vector2(1280, 720)
	doors.mouse_filter = Control.MOUSE_FILTER_IGNORE
	canvas.add_child(doors)
  

# ==================================================
# CONTINUE / BACK BUTTON
# ==================================================

func _add_continue_button() -> void:
	var button := Button.new()
	button.text = (
		"Back to Gallery"
		if gallery_mode
		else (
			"Back to Order"
			if preview_mode
			else "Continue"
		)
	)
	button.position = Vector2(614, 649)
	button.size = Vector2(204, 55)
	button.focus_mode = Control.FOCUS_NONE
	button.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	button.add_theme_font_size_override("font_size", 21)

	var normal := StyleBoxFlat.new()
	normal.bg_color = Color("#F1E6D1")
	normal.border_color = INK
	normal.set_border_width_all(3)
	normal.set_corner_radius_all(9)
	button.add_theme_stylebox_override("normal", normal)

	var hover := normal.duplicate() as StyleBoxFlat
	hover.bg_color = Color("#FFE6A0")
	button.add_theme_stylebox_override("hover", hover)

	for state in ["font_color", "font_hover_color", "font_pressed_color"]:
		button.add_theme_color_override(state, INK)

	add_child(button)
	button.pressed.connect(_on_continue_pressed)


# ==================================================
# CLICK THE SCORE ICONS FOR DETAILS
# ==================================================

func _make_icon_button(
	area: Rect2,
	category: String,
	description: String
) -> void:
	var button := Button.new()
	button.position = area.position
	button.size = area.size
	button.flat = true
	button.focus_mode = Control.FOCUS_NONE
	button.tooltip_text = "View " + description
	button.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	add_child(button)
	button.mouse_entered.connect(_show_category.bind(category))
	button.pressed.connect(_show_category.bind(category))


func _show_category(category: String) -> void:
	match category:
		"want":
			detail_title.text = "WANT - Customer Happiness"
			detail_title.add_theme_color_override(
				"font_color", Color("#B94B36")
			)
			detail_body.text = (
				"Budget: %s\n"
				+ "Habitat value: %s\n"
				+ "Preference: %s\n"
				+ "Stay on budget and meet requests!"
			) % [
				MoneyManager.format_money(int(report.get("budget_cents", 0))),
				MoneyManager.format_money(int(report.get("value_cents", 0))),
				str(report.get("preference", "Any"))
			]

		"need":
			detail_title.text = "NEED - Animal Happiness"
			detail_title.add_theme_color_override(
				"font_color", Color("#147DAB")
			)
		
			var clues: Array[String] = HabitatRequests.get_order_clues({
				"animal_type": str(report.get("animal_type", "")),
				"animal_name": str(report.get("animal_name", "")),
				"animal_species": str(report.get("animal_species", ""))
			})

			var checks: Array = report.get("care_checks", [])
			var result_text: String = ""
			for i in range(mini(clues.size(), checks.size())):
				var status: String = "OK" if bool(checks[i]) else "MISSING"
				if (
					i == 0 and str(report.get("animal_type", ""))
					in ["Ball Python", "Corn Snake"]
				):
					status = "%d/%d hides" % [
						int(report.get("hide_count", 0)),
						int(report.get("hides_required", 2))
					]
				result_text += "%s: %s\n" % [clues[i], status]
			result_text += "Usable floor space: %d%%" % roundi(
				float(report.get("free_ratio", 0.0)) * 100.0
			)
			detail_body.text = result_text

		"style":
			detail_title.text = "STYLE - Design Appeal"
			detail_title.add_theme_color_override(
				"font_color", Color("#478F37")
			)

			if preview_mode:
				detail_body.text = (
					"Your style score is a mystery!\n"
					+ "Try matching colors and balancing "
					+ "the decorations.\n"
					+ "Design feedback comes after submission."
				)
			else:
				detail_body.text = (
					"Style Score: %d / 20\n\n"
					+ str(report.get(
						"style_hint",
						"Try a cohesive design."
					))
				) % int(report.get("style", 0))


func _get_grade_feedback() -> String:
	match str(report.get("grade", "F")):
		"A":
			return "Outstanding! The customer loves their new habitat!"
		"B":
			return "Great job! The customer is very happy."
		"C":
			return "Good work, but there's room for improvement."
		"D":
			return "The customer expected a little more."
		_:
			return "This habitat needs significant improvements."


func _on_continue_pressed() -> void:
	SoundPlayer.play_button()

	if continue_action.is_valid():
		continue_action.call()
	else:
		queue_free()


# ==================================================
# GRADING SCREEN NAVIGATION HOVERS
# ==================================================

func _add_grade_navigation_hovers() -> void:

	_make_grade_navigation_button(
		Rect2(33, 4, 58, 54),
		"res://assets/ui/Other/Pause_Selected.png",
		"res://pause.tscn"
	)

	_make_grade_navigation_button(
		Rect2(96, 4, 58, 54),
		"res://assets/ui/Other/Settings_Selected.png",
		"res://settings.tscn"
	)

	_make_grade_navigation_button(
		Rect2(308, 3, 204, 54),
		"res://assets/ui/Shop/Shop_Selected.png",
		"res://store.tscn"
	)

	_make_grade_navigation_button(
		Rect2(526, 3, 204, 54),
		"res://assets/ui/Habitat/Habitat_Selected.png",
		"res://habitat.tscn"
	)

	_make_grade_navigation_button(
		Rect2(745, 3, 204, 54),
		"res://assets/ui/Notes/Notes_Selected.png",
		"notes"
	)


func _make_grade_navigation_button(
	area: Rect2,
	hover_path: String,
	destination: String
) -> void:

	# Use the original full-size hover artwork.
	var hover := TextureRect.new()

	hover.texture = load(hover_path) as Texture2D
	hover.position = Vector2.ZERO
	hover.size = Vector2(1280, 720)
	hover.stretch_mode = TextureRect.STRETCH_SCALE

	# Never allow the artwork to block clicks.
	hover.mouse_filter = Control.MOUSE_FILTER_IGNORE
	hover.hide()

	add_child(hover)

	# Invisible button directly over the existing
	# navigation artwork on the grading screen.
	var button := Button.new()

	button.position = area.position
	button.size = area.size
	button.flat = true
	button.focus_mode = Control.FOCUS_NONE
	button.mouse_filter = Control.MOUSE_FILTER_STOP

	button.mouse_default_cursor_shape = (
		Control.CURSOR_POINTING_HAND
	)

	add_child(button)

	# Show and hide the original hover artwork.
	button.mouse_entered.connect(
		Callable(hover, "show")
	)

	button.mouse_exited.connect(
		Callable(hover, "hide")
	)

	# Keep the navigation functional too.
	button.pressed.connect(
		Callable(
			self,
			"_on_grade_navigation_pressed"
		).bind(destination)
	)


func _on_grade_navigation_pressed(
	destination: String
) -> void:
	SoundPlayer.play_button()

	if destination == "notes":
		SceneManager.open_notebook()
	else:
		SceneManager.go_to(destination)
