
extends Control

# ==================================================
# HABITAT GRADE DISPLAY
# Uses customer_screen_finished.png
# ==================================================

const FINISHED_ART = preload(
	"res://assets/backgrounds/customer_screen_finished.png"
)

var report: Dictionary = {}
var preview_mode: bool = false
var continue_action: Callable = Callable()

var detail_title: Label
var detail_body: Label


# ==================================================
# OPEN REPORT
# ==================================================

func show_report(
	result: Dictionary,
	is_preview: bool,
	on_continue: Callable
) -> void:

	report = result.duplicate(true)
	preview_mode = is_preview
	continue_action = on_continue

	set_anchors_and_offsets_preset(
		Control.PRESET_FULL_RECT
	)

	mouse_filter = Control.MOUSE_FILTER_STOP
	z_as_relative = false
	z_index = 100

	# Pause the clock while reading.
	add_to_group("clock_pause")

	_create_report_ui()
	_show_category("want")


# ==================================================
# LABEL HELPER
# ==================================================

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

	label.autowrap_mode = (
		TextServer.AUTOWRAP_WORD_SMART
	)

	label.add_theme_font_size_override(
		"font_size", font_size
	)

	label.add_theme_color_override(
		"font_color", Color("#29201C")
	)

	if centered:
		label.horizontal_alignment = (
			HORIZONTAL_ALIGNMENT_CENTER
		)
		label.vertical_alignment = (
			VERTICAL_ALIGNMENT_CENTER
		)

	label.mouse_filter = Control.MOUSE_FILTER_IGNORE

	add_child(label)
	return label


# ==================================================
# CREATE VISUAL REPORT
# ==================================================

func _create_report_ui() -> void:

	# Full-screen illustration.
	var background := TextureRect.new()

	background.texture = FINISHED_ART
	background.position = Vector2.ZERO
	background.size = Vector2(1280, 720)

	background.stretch_mode = (
		TextureRect.STRETCH_SCALE
	)

	background.mouse_filter = (
		Control.MOUSE_FILTER_IGNORE
	)

	add_child(background)

	var animal_name: String = str(
		report.get("animal_name", "Animal")
	)

	var animal_type: String = str(
		report.get("animal_type", "")
	)

	# ==========================================
	# LEFT SIDE: CUSTOMER FEEDBACK
	# ==========================================

	_add_label(
		"HABITAT EVALUATION",
		Rect2(65, 108, 730, 48),
		33
	)

	_add_label(
		animal_name + " - " + animal_type,
		Rect2(65, 165, 730, 38),
		24
	)

	var payment_text: String

	if preview_mode:
		payment_text = (
			"Current habitat value: %s"
			% MoneyManager.format_money(
				int(report.get("value_cents", 0))
			)
		)
	else:
		payment_text = (
			"Customer payment: %s"
			% MoneyManager.format_money(
				int(report.get("payment_cents", 0))
			)
		)

	_add_label(
		payment_text,
		Rect2(65, 216, 730, 40),
		23
	)

	var feedback: String = (
		"Keep building! Your final grade will "
		+ "be revealed when you submit."
		if preview_mode
		else _get_grade_feedback()
	)

	_add_label(
		feedback,
		Rect2(65, 263, 730, 58),
		20
	)

	_add_label(
		"Click an icon to explore your evaluation:",
		Rect2(65, 324, 735, 27),
		18
	)

	detail_title = _add_label(
		"",
		Rect2(65, 356, 735, 32),
		24
	)

	detail_body = _add_label(
		"",
		Rect2(65, 392, 735, 112),
		18
	)

	# ==========================================
	# RIGHT SIDE: GRADE AND SCORES
	# ==========================================

	var grade_text: String = (
		"IN PROGRESS"
		if preview_mode
		else "GRADE: %s" % str(
			report.get("grade", "F")
		)
	)

	_add_label(
		grade_text,
		Rect2(897, 106, 350, 66),
		30,
		true
	)

	_add_label(
		"%d / 30" % int(report.get("want", 0)),
		Rect2(1063, 284, 188, 42),
		25,
		true
	)

	_add_label(
		"%d / 50" % int(report.get("need", 0)),
		Rect2(1063, 426, 188, 42),
		25,
		true
	)

	# Style is deliberately hidden.
	_add_label(
		"???",
		Rect2(1063, 567, 188, 42),
		28,
		true
	)

	# ==========================================
	# CLICKABLE ICONS
	# ==========================================

	_make_icon_button(
		Rect2(884, 238, 370, 130),
		"want",
		"Customer Happiness"
	)

	_make_icon_button(
		Rect2(884, 379, 370, 130),
		"need",
		"Animal Happiness"
	)

	_make_icon_button(
		Rect2(884, 520, 370, 130),
		"style",
		"Design and Style"
	)

	# ==========================================
	# CONTINUE BUTTON
	# ==========================================

	var continue_button := Button.new()

	continue_button.text = (
		"Back to Order"
		if preview_mode
		else "Continue"
	)

	continue_button.position = Vector2(585, 650)
	continue_button.size = Vector2(220, 56)

	continue_button.focus_mode = Control.FOCUS_NONE
	continue_button.mouse_default_cursor_shape = (
		Control.CURSOR_POINTING_HAND
	)

	continue_button.add_theme_font_size_override(
		"font_size", 23
	)

	var style := StyleBoxFlat.new()
	style.bg_color = Color("#F1E6D1")
	style.border_color = Color("#29201C")
	style.set_border_width_all(3)
	style.set_corner_radius_all(9)

	continue_button.add_theme_stylebox_override(
		"normal", style
	)

	var hover_style := style.duplicate() as StyleBoxFlat
	hover_style.bg_color = Color("#FFE6A0")

	continue_button.add_theme_stylebox_override(
		"hover", hover_style
	)

	add_child(continue_button)

	continue_button.pressed.connect(
		_on_continue_pressed
	)


# ==================================================
# CLICKABLE GRADING ICON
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

	button.tooltip_text = (
		"View " + description
	)

	button.mouse_default_cursor_shape = (
		Control.CURSOR_POINTING_HAND
	)

	add_child(button)

	button.pressed.connect(
		_show_category.bind(category)
	)


# ==================================================
# DISPLAY SELECTED CATEGORY
# ==================================================

func _show_category(category: String) -> void:

	match category:

		"want":

			detail_title.text = (
				"WANT - Customer Happiness"
			)

			detail_title.add_theme_color_override(
				"font_color", Color("#B94B36")
			)

			detail_body.text = (
				"Budget: %s\n"
				+ "Habitat value: %s\n"
				+ "Customer preference: %s\n"
				+ "Stay on budget and meet customer requests!"
			) % [
				MoneyManager.format_money(
					int(report.get("budget_cents", 0))
				),
				MoneyManager.format_money(
					int(report.get("value_cents", 0))
				),
				str(report.get("preference", "Any"))
			]

		"need":

			detail_title.text = (
				"NEED - Animal Happiness"
			)

			detail_title.add_theme_color_override(
				"font_color", Color("#147DAB")
			)

			var clues: Array[String] = (
				HabitatRequests.get_order_clues({
					"animal_type": str(
						report.get("animal_type", "")
					)
				})
			)

			var checks: Array = report.get(
				"care_checks", []
			)

			var text_result: String = ""

			for i in range(mini(
				clues.size(),
				checks.size()
			)):

				var status: String = (
					"OK" if bool(checks[i])
					else "MISSING"
				)

				if (
					i == 0
					and str(report.get("animal_type", ""))
					in ["Ball Python", "Corn Snake"]
				):

					status = "%d/%d hides" % [
						int(report.get("hide_count", 0)),
						int(report.get("hides_required", 2))
					]

				text_result += "%s: %s\n" % [
					clues[i], status
				]

			text_result += "Usable floor space: %d%%" % (
				roundi(
					float(report.get("free_ratio", 0.0))
					* 100.0
				)
			)

			detail_body.text = text_result

		"style":

			detail_title.text = (
				"STYLE - Design Appeal"
			)

			detail_title.add_theme_color_override(
				"font_color", Color("#478F37")
			)

			if preview_mode:
				detail_body.text = (
					"Your style score is a mystery!\n"
					+ "Think about color combinations, "
					+ "balance, and a consistent theme.\n"
					+ "You'll receive design feedback "
					+ "after submitting."
				)
			else:
				detail_body.text = (
					"Your style score remains a secret!\n\n"
					+ str(report.get(
						"style_hint",
						"Try creating a cohesive design."
					))
				)


# ==================================================
# GRADE FEEDBACK
# ==================================================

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


# ==================================================
# CLOSE REPORT
# ==================================================

func _on_continue_pressed() -> void:

	if continue_action.is_valid():
		continue_action.call()
	else:
		queue_free()
