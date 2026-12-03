extends CanvasLayer

const GRADING = preload("res://habitat_grading.gd")
const CARE_ICONS: Texture2D = preload(
	"res://assets/ui/care_icons.png"
)

const INK: Color = Color("#2D241F")
const CREAM: Color = Color("#F3E9D6")
const PAPER: Color = Color("#FBF5EA")
const FOOTER: Color = Color("#E7D7BD")
const WANT_LIGHT: Color = Color("#FFF0CC")
const WANT_ACTIVE: Color = Color("#FFD783")
const NEED_LIGHT: Color = Color("#DDF6FB")
const NEED_ACTIVE: Color = Color("#8FE8FF")
const STYLE_LIGHT: Color = Color("#E4F4D6")
const STYLE_ACTIVE: Color = Color("#BCE68F")

var evaluation: Dictionary = {}
var order: Dictionary = {}
var before_tank_selection: bool = false
var detail_heading: Label
var detail_text: Label
var category_buttons: Dictionary = {}



func open_for_order(
	active_order: Dictionary,
	preview_before_selection: bool = false
) -> void:

	order = active_order.duplicate(true)
	before_tank_selection = preview_before_selection

	if order.is_empty():
		queue_free()
		return

	# Before choosing a tank, show requirements
	# without calculating a misleading grade.
	if before_tank_selection:
		evaluation = {}

	else:
		# Normal Check Habitat behavior.
		evaluation = GRADING.evaluate(order)

		if evaluation.is_empty():
			queue_free()
			return

	layer = 20
	_build_popup()
	_show_category("want")

	# Play when the Check Habitat popup opens.
	SoundPlayer.play_popup_open()




func _build_popup() -> void:
	var overlay := Control.new()
	overlay.name = "HabitatCheckOverlay"
	overlay.mouse_filter = Control.MOUSE_FILTER_STOP
	overlay.add_to_group("clock_pause")
	add_child(overlay)
	overlay.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)

	var shade := ColorRect.new()
	shade.color = Color(0, 0, 0, 0.68)
	shade.mouse_filter = Control.MOUSE_FILTER_STOP
	overlay.add_child(shade)
	shade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)

	var card := Panel.new()
	card.size = Vector2(850, 508)
	card.position = (get_viewport().get_visible_rect().size - card.size) / 2.0
	card.mouse_filter = Control.MOUSE_FILTER_STOP
	card.add_theme_stylebox_override("panel", _panel_style(CREAM, 4, 12))
	overlay.add_child(card)

	_add_label(card, "CHECK HABITAT", Vector2(26, 22),
		Vector2(500, 46), 28, INK)

	var animal_name: String = str(order.get("animal_name", "Your Animal"))
	var animal_type: String = str(
		order.get(
			"animal_species",
			order.get("animal_type", "")
		)
	)
	_add_label(card, "%s - %s" % [animal_name, animal_type],
		Vector2(28, 66), Vector2(380, 30), 18, Color("#51463F"))

	var helper := Label.new()
	helper.text = "Hover or click a category to explore your evaluation."
	helper.position = Vector2(370, 74)
	helper.size = Vector2(360, 24)
	helper.mouse_filter = Control.MOUSE_FILTER_IGNORE
	helper.add_theme_font_size_override("font_size", 14)
	helper.add_theme_color_override("font_color", Color("#6C6057"))
	card.add_child(helper)

	var close := Button.new()
	close.text = "X"
	close.position = Vector2(786, 16)
	close.size = Vector2(40, 40)
	close.focus_mode = Control.FOCUS_NONE
	close.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	close.add_theme_font_size_override("font_size", 20)
	close.add_theme_color_override("font_color", INK)
	close.add_theme_color_override("font_hover_color", INK)
	close.add_theme_stylebox_override("normal", _panel_style(FOOTER, 3, 10))
	close.add_theme_stylebox_override("hover", _panel_style(Color("#F8E7B8"), 3, 10))
	close.add_theme_stylebox_override("pressed", _panel_style(Color("#E6D3A7"), 3, 10))
	card.add_child(close)
	close.pressed.connect(SoundPlayer.play_button)
	close.pressed.connect(queue_free)


	# ==================================================
	# HIDE SCORES UNTIL THE HABITAT IS SUBMITTED
	# ==================================================

	# Before choosing a tank, these are information
	# categories. While building, all scores are secret.
	var score_text: String = (
		"INFO" if before_tank_selection else "???"
	)

	_add_score_button(
		card, "want", "WANT", score_text, 0
	)

	_add_score_button(
		card, "need", "NEED", score_text, 1
	)

	_add_score_button(
		card, "style", "STYLE", score_text, 2
	)

	var detail_panel := Panel.new()
	detail_panel.position = Vector2(350, 112)
	detail_panel.size = Vector2(470, 332)
	detail_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	detail_panel.add_theme_stylebox_override("panel", _panel_style(PAPER, 3, 10))
	card.add_child(detail_panel)

	detail_heading = _add_label(detail_panel, "", Vector2(20, 18),
		Vector2(430, 32), 18, INK)
	detail_text = _add_label(detail_panel, "", Vector2(20, 66),
		Vector2(430, 240), 17, INK)
	detail_text.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART

	var footer_panel := Panel.new()
	footer_panel.position = Vector2(28, 458)
	footer_panel.size = Vector2(792, 32)
	footer_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	footer_panel.add_theme_stylebox_override("panel", _panel_style(FOOTER, 2, 8))
	card.add_child(footer_panel)

	_add_label(footer_panel,
		(
			"Review the order before choosing your tank!"
			if before_tank_selection
			else "Preview only - your final grade stays hidden until you submit."
		),
		Vector2(16, 5), Vector2(760, 22), 15, INK)


func _add_score_button(
	parent: Control,
	category: String,
	heading: String,
	score_text: String,
	index: int
) -> void:
	var button := Button.new()
	button.position = Vector2(28, 112 + index * 108)
	button.size = Vector2(300, 92)
	button.focus_mode = Control.FOCUS_NONE
	button.mouse_filter = Control.MOUSE_FILTER_STOP
	button.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	button.tooltip_text = "Explore %s" % heading
	parent.add_child(button)
	category_buttons[category] = button

	var icon := TextureRect.new()

	icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	icon.mouse_filter = Control.MOUSE_FILTER_IGNORE

	icon.texture = _score_icon(category, index)

	button.add_child(icon)

	# Keep the icon compact and away from the text.
	icon.position = Vector2(14, 10)
	icon.size = Vector2(72, 72)

	var heading_label := _add_label(button, heading, Vector2(102, 15),
		Vector2(110, 24), 18, INK)
	heading_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT

	var score_label := _add_label(button, score_text, Vector2(102, 43),
		Vector2(150, 28), 23, INK)
	score_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT

	var arrow := _add_label(button, ">", Vector2(262, 31),
		Vector2(18, 24), 22, Color("#6A5B52"))
	arrow.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER

	button.mouse_entered.connect(_show_category.bind(category))
	button.pressed.connect(_show_category.bind(category))


func _score_icon(category: String, _index: int) -> Texture2D:
	var region: Rect2

	match category:
		"want":
			region = Rect2(211, 230, 243, 244)

		"need":
			region = Rect2(515, 230, 243, 244)

		"style":
			region = Rect2(819, 230, 243, 244)

		_:
			return null

	var icon := AtlasTexture.new()
	icon.atlas = CARE_ICONS
	icon.region = region

	return icon


func _show_category(category: String) -> void:
	for category_key in category_buttons.keys():
		var category_button: Button = category_buttons[category_key]
		var is_active: bool = category_key == category
		var fill: Color = _category_fill(String(category_key), is_active)
		category_button.add_theme_stylebox_override("normal", _panel_style(fill, 3, 10))
		category_button.add_theme_stylebox_override("hover", _panel_style(_hover_fill(fill), 3, 10))
		category_button.add_theme_stylebox_override("pressed", _panel_style(_hover_fill(fill), 3, 10))

	# Before tank selection, explain the customer's
	# request rather than calculating live scores.
	if before_tank_selection:
		_show_order_requirements(category)
		return

	match category:
		"want":
			detail_heading.text = "WANT - Customer Happiness"
			detail_heading.add_theme_color_override("font_color", Color("#B8502E"))
			detail_text.text = (
				"Budget: %s\n"
				+ "Habitat value: %s\n"
				+ "Customer preference: %s\n\n"
				+ "Stay on budget and meet customer requests!"
			) % [
				MoneyManager.format_money(int(evaluation.get("budget_cents", 0))),
				MoneyManager.format_money(int(evaluation.get("value_cents", 0))),
				str(evaluation.get("preference", "Any"))
			]

		"need":
			detail_heading.text = "NEED - Animal Happiness"
			detail_heading.add_theme_color_override("font_color", Color("#117AA7"))
			var clues: Array[String] = HabitatRequests.get_order_clues(order)
			var checks: Array = evaluation.get("care_checks", [])
			var lines: String = ""
			for i in range(mini(clues.size(), checks.size())):
				# Unknown care information stays hidden.
				if not HabitatRequests.is_order_requirement_known(
					order, i
				):
					lines += "???: Read the clue in Notes\n"
					continue
				var status: String = "OK" if bool(checks[i]) else "MISSING"
				
				if i == 0 and str(order.get("animal_type", "")) in ["Ball Python", "Corn Snake"]:
					status = "%d/%d hides" % [
						int(evaluation.get("hide_count", 0)),
						int(evaluation.get("hides_required", 2))
					]
				lines += "%s: %s\n" % [clues[i], status]
			detail_text.text = lines + (
				"\nUsable floor space: %d%%" % roundi(float(evaluation.get("free_ratio", 0.0)) * 100.0)
			)

		"style":
			detail_heading.text = "STYLE - Design Appeal"
			detail_heading.add_theme_color_override("font_color", Color("#4D8A31"))
			detail_text.text = (
				"Your design score is a secret!\n\n"
				+ "Try using matching or complementary colors, balancing decorations, and choosing a consistent theme.\n\n"
				+ "Your final results appear after submission."
			)


# ==================================================
# CUSTOMER REQUIREMENTS BEFORE TANK SELECTION
# ==================================================

func _show_order_requirements(category: String) -> void:

	var preference: String = (
		GRADING.get_preference(order)
	)

	var animal_type: String = str(
		order.get("animal_type", "")
	)

	match category:

		"want":
			detail_heading.text = (
				"WANT - Customer Happiness"
			)

			detail_heading.add_theme_color_override(
				"font_color",
				Color("#B8502E")
			)

			detail_text.text = (
				"Budget: %s\n"
				+ "Preferred style: %s\n\n"
				+ "Stay within the customer's budget "
				+ "and match their preferred theme.\n\n"
				+ "Finish promptly for the best "
				+ "customer happiness score!"
			) % [
				MoneyManager.format_money(
					GRADING.get_budget(order)
				),
				preference
			]

		"need":
			detail_heading.text = (
				"NEED - Animal Happiness"
			)

			detail_heading.add_theme_color_override(
				"font_color",
				Color("#117AA7")
			)

			var clues: Array[String] = (
				HabitatRequests.get_order_clues(order)
			)

			var requirements: String = (
				"Your animal needs:\n"
			)

			for i in range(clues.size()):
				requirements += (
					"%d. %s\n"
					% [i + 1, clues[i]]
				)


			var tank_advice: String = ""

			var animal_name: String = str(
				order.get("animal_name", "")
			)

			var species: String = str(
				order.get("animal_species", "")
			)

			match animal_type:

				"Ball Python", "Corn Snake":
					tank_advice = ( "Choose a LONG tank for full enclosure points.")

				"Lizard":
					if (
						species == "Chameleon"
						or animal_name in ["Rose", "Tito"]
					):
						tank_advice = (
							"Choose a TALL tank for full enclosure points."
						)
					else:
						tank_advice = (
							"Either LONG or TALL tank is accepted."
						)

				"Frog":
					if (
						species in [
							"Tree Frog",
							"Red-Eyed Tree Frog"
						]
						or animal_name == "Jewel"
					):
						tank_advice = (
							"Choose a TALL tank for full enclosure points."
						)
					else:
						tank_advice = (
							"Choose a LONG tank for full enclosure points."
						)


			detail_text.text = (
				requirements
				+ "\n"
				+ tank_advice
				+ "\n\nAdd substrate and leave "
				+ "enough usable floor space."
			)

		"style":
			detail_heading.text = (
				"STYLE - Design Appeal"
			)

			detail_heading.add_theme_color_override(
				"font_color",
				Color("#4D8A31")
			)

			var style_advice: String = ""

			match preference:

				"Natural":
					style_advice = (
						"Use greenery and warm wood tones."
					)

				"Rocky":
					style_advice = (
						"Try rocks, fossils, and stone colors."
					)

				"Lush":
					style_advice = (
						"Layer plants and hanging vines."
					)

				"Colorful":
					style_advice = (
						"Mix coordinated bright colors!"
					)

				"Woodland":
					style_advice = (
						"Use branches, stumps, and leaves."
					)

				"Fantasy":
					style_advice = (
						"Create magic with mushrooms and crystals!"
					)

				"Blue":
					style_advice = (
						"Use five blue items for full preference points."
					)

				"Purple":
					style_advice = (
						"Use five purple items for full preference points."
					)

				"Orange":
					style_advice = (
						"Use five orange items for full preference points."
					)

				"Natural":
					style_advice = (
						"Use greenery, wood, "
						+ "and coordinated earthy colors."
					)

				"Rocky":
					style_advice = (
						"Use rocks, fossils, "
						+ "and coordinated stone colors."
					)

				"Lush":
					style_advice = (
						"Use plenty of plants "
						+ "and coordinated greenery."
					)

				"Colorful":
					style_advice = (
						"Choose coordinated bright colors "
						+ "and one complementary pair."
					)

			detail_text.text = (
				"Customer preference: %s\n\n"
				+ style_advice
				+ "\n\nBalance decorations across "
				+ "the enclosure.\n\n"
				+ "Your final style score stays hidden!"
			) % preference

func _category_fill(category: String, active: bool) -> Color:
	match category:
		"want":
			return WANT_ACTIVE if active else WANT_LIGHT
		"need":
			return NEED_ACTIVE if active else NEED_LIGHT
		"style":
			return STYLE_ACTIVE if active else STYLE_LIGHT
	return PAPER


func _hover_fill(color: Color) -> Color:
	return Color(
		minf(color.r + 0.04, 1.0),
		minf(color.g + 0.04, 1.0),
		minf(color.b + 0.04, 1.0),
		color.a
	)


func _panel_style(fill: Color, border_width: int = 3, radius: int = 10) -> StyleBoxFlat:
	var style := StyleBoxFlat.new()
	style.bg_color = fill
	style.border_color = INK
	style.set_border_width_all(border_width)
	style.set_corner_radius_all(radius)
	return style


func _add_label(
	parent: Control,
	message: String,
	location: Vector2,
	area_size: Vector2,
	font_size: int,
	color: Color
) -> Label:
	var label := Label.new()
	label.text = message
	label.position = location
	label.size = area_size
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	label.add_theme_font_size_override("font_size", font_size)
	label.add_theme_color_override("font_color", color)
	parent.add_child(label)
	return label


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("ui_cancel"):
		get_viewport().set_input_as_handled()
		queue_free()
