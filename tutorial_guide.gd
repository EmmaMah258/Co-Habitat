
extends Node

# ==========================================
# CO-HABITAT VISUAL TUTORIAL SYSTEM
# ==========================================

const SAVE_PATH = "user://tutorial_guide_state.cfg"

const CREAM = Color("#FFF2D9")
const INK = Color("#34261F")
const GREEN = Color("#65B780")
const GOLD = Color("#F5CE86")
const SOFT_BROWN = Color("#E9D4B3")

var seen_explanations: Dictionary = {}


func _ready() -> void:
	var config := ConfigFile.new()

	if config.load(SAVE_PATH) != OK:
		return

	if not config.has_section("seen"):
		return

	for key in config.get_section_keys("seen"):
		seen_explanations[key] = bool(
			config.get_value("seen", key, false)
		)


# ==========================================
# SAVE TUTORIAL PROGRESS
# ==========================================

func _has_seen(key: String) -> bool:
	return bool(seen_explanations.get(key, false))


func _remember_seen(key: String) -> void:
	seen_explanations[key] = true

	var config := ConfigFile.new()
	config.load(SAVE_PATH)
	config.set_value("seen", key, true)

	if config.save(SAVE_PATH) != OK:
		push_error("Could not save tutorial progress!")


# ==========================================
# ORIGINAL TUTORIAL FUNCTIONS
# ==========================================

func show_once(
	screen: Control,
	explanation_key: String,
	heading: String,
	message: String
) -> void:

	if GameClock.get_day() != 0:
		return

	show_once_any_day(
		screen, explanation_key, heading, message
	)


func show_once_any_day(
	screen: Control,
	explanation_key: String,
	heading: String,
	message: String
) -> void:

	if not is_instance_valid(screen):
		return

	if not screen.is_inside_tree():
		return

	if _has_seen(explanation_key):
		return

	_remember_seen(explanation_key)
	show_message(screen, heading, message)


func show_message(
	screen: Control,
	heading: String,
	message: String
) -> void:

	if not is_instance_valid(screen):
		return

	if not screen.is_inside_tree():
		return

	var dialog := AcceptDialog.new()
	dialog.add_to_group("clock_pause")
	dialog.title = heading
	dialog.dialog_text = message
	dialog.ok_button_text = "Got it!"

	screen.add_child(dialog)

	dialog.confirmed.connect(dialog.queue_free)
	dialog.canceled.connect(dialog.queue_free)

	dialog.call_deferred(
		"popup_centered",
		Vector2i(600, 260)
	)


# ==========================================
# NEW VISUAL TUTORIAL FUNCTIONS
# ==========================================

func show_once_visual(
	screen: Control,
	explanation_key: String,
	heading: String,
	steps: Array[Dictionary],
	footer: String = ""
) -> void:

	if GameClock.get_day() != 0:
		return

	show_once_any_day_visual(
		screen, explanation_key, heading,
		steps, footer
	)


func show_once_any_day_visual(
	screen: Control,
	explanation_key: String,
	heading: String,
	steps: Array[Dictionary],
	footer: String = ""
) -> void:

	if not is_instance_valid(screen):
		return

	if not screen.is_inside_tree():
		return

	if _has_seen(explanation_key):
		return

	_remember_seen(explanation_key)

	show_visual(
		screen, heading, steps, footer
	)


# ==========================================
# CREATE VISUAL TUTORIAL POPUP
# ==========================================

func show_visual(
	screen: Control,
	heading: String,
	steps: Array[Dictionary],
	footer: String = ""
) -> void:

	if not is_instance_valid(screen):
		return

	if not screen.is_inside_tree():
		return

	# Prevent duplicate tutorial cards.
	if screen.has_node("TutorialVisualCard"):
		return

	# Canvas layer keeps popup above everything.
	var popup_layer := CanvasLayer.new()
	popup_layer.name = "TutorialVisualCard"
	popup_layer.layer = 120

	popup_layer.add_to_group("clock_pause")
	
	screen.add_child(popup_layer)

	# Full-screen overlay.
	var overlay := Control.new()
	overlay.mouse_filter = Control.MOUSE_FILTER_STOP
	popup_layer.add_child(overlay)

	overlay.set_anchors_and_offsets_preset(
		Control.PRESET_FULL_RECT
	)

	# Dim the background.
	var shade := ColorRect.new()
	shade.color = Color(0.10, 0.07, 0.05, 0.60)
	shade.mouse_filter = Control.MOUSE_FILTER_STOP

	overlay.add_child(shade)

	shade.set_anchors_and_offsets_preset(
		Control.PRESET_FULL_RECT
	)

	# Center the tutorial.
	var center := CenterContainer.new()
	center.mouse_filter = Control.MOUSE_FILTER_IGNORE

	overlay.add_child(center)

	center.set_anchors_and_offsets_preset(
		Control.PRESET_FULL_RECT
	)

	# Cream tutorial card.
	var card := PanelContainer.new()
	card.custom_minimum_size = Vector2(590, 0)
	card.mouse_filter = Control.MOUSE_FILTER_STOP

	card.add_theme_stylebox_override(
		"panel",
		_make_style(CREAM, INK, 16, 4, 7)
	)

	center.add_child(card)

	# Inner margins.
	var margin := MarginContainer.new()
	margin.add_theme_constant_override("margin_left", 23)
	margin.add_theme_constant_override("margin_right", 23)
	margin.add_theme_constant_override("margin_top", 18)
	margin.add_theme_constant_override("margin_bottom", 18)

	card.add_child(margin)

	var column := VBoxContainer.new()
	column.add_theme_constant_override(
		"separation", 14
	)

	margin.add_child(column)

	# ======================================
	# HEADER
	# ======================================

	var header := HBoxContainer.new()
	column.add_child(header)

	var title := Label.new()
	title.text = heading
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL

	title.add_theme_font_size_override(
		"font_size", 28
	)

	title.add_theme_color_override(
		"font_color", INK
	)

	header.add_child(title)

	# Close button.
	var close_button := Button.new()
	close_button.text = "×"
	close_button.custom_minimum_size = Vector2(38, 36)
	close_button.focus_mode = Control.FOCUS_NONE

	close_button.add_theme_font_size_override(
		"font_size", 24
	)

	_style_button(close_button, SOFT_BROWN)
	header.add_child(close_button)

	close_button.pressed.connect(
		popup_layer.queue_free
	)

	# ======================================
	# PICTURE ROWS
	# ======================================

	for index in range(steps.size()):

		var step: Dictionary = steps[index]

		var row := PanelContainer.new()
		row.custom_minimum_size = Vector2(0, 92)

		var row_color: Color = (
			Color("#F5E2C3")
			if index % 2 == 0
			else Color("#F9EACA")
		)

		row.add_theme_stylebox_override(
			"panel",
			_make_style(
				row_color, SOFT_BROWN, 12, 2
			)
		)

		column.add_child(row)

		var row_margin := MarginContainer.new()

		for side in ["left", "right", "top", "bottom"]:
			row_margin.add_theme_constant_override(
				"margin_" + side, 10
			)

		row.add_child(row_margin)

		var content := HBoxContainer.new()
		content.add_theme_constant_override(
			"separation", 14
		)

		row_margin.add_child(content)

		# Picture frame.
		var icon_frame := PanelContainer.new()
		icon_frame.custom_minimum_size = Vector2(75, 72)

		icon_frame.add_theme_stylebox_override(
			"panel",
			_make_style(
				Color("#FFF7E9"), INK, 10, 2
			)
		)

		content.add_child(icon_frame)

		var icon_center := CenterContainer.new()
		icon_frame.add_child(icon_center)

		# Picture from the game assets.
		var picture := TextureRect.new()

		picture.texture = _cropped_art(
			str(step.get("icon", ""))
		)

		picture.custom_minimum_size = Vector2(64, 64)

		picture.expand_mode = (
			TextureRect.EXPAND_IGNORE_SIZE
		)

		picture.stretch_mode = (
			TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		)

		picture.mouse_filter = (
			Control.MOUSE_FILTER_IGNORE
		)

		icon_center.add_child(picture)

		# Text beside picture.
		var copy := VBoxContainer.new()

		copy.size_flags_horizontal = (
			Control.SIZE_EXPAND_FILL
		)

		copy.alignment = (
			BoxContainer.ALIGNMENT_CENTER
		)

		copy.add_theme_constant_override(
			"separation", 4
		)

		content.add_child(copy)

		var step_title := Label.new()
		step_title.text = str(
			step.get("title", "")
		)

		step_title.add_theme_font_size_override(
			"font_size", 20
		)

		step_title.add_theme_color_override(
			"font_color", INK
		)

		copy.add_child(step_title)

		var step_text := Label.new()
		step_text.text = str(
			step.get("text", "")
		)

		step_text.autowrap_mode = (
			TextServer.AUTOWRAP_WORD_SMART
		)

		step_text.add_theme_font_size_override(
			"font_size", 16
		)

		step_text.add_theme_color_override(
			"font_color",
			Color("#5D5046")
		)

		copy.add_child(step_text)

	# ======================================
	# OPTIONAL FOOTER
	# ======================================

	if footer != "":

		var foot_label := Label.new()
		foot_label.text = footer

		foot_label.horizontal_alignment = (
			HORIZONTAL_ALIGNMENT_CENTER
		)

		foot_label.autowrap_mode = (
			TextServer.AUTOWRAP_WORD_SMART
		)

		foot_label.add_theme_font_size_override(
			"font_size", 16
		)

		foot_label.add_theme_color_override(
			"font_color", INK
		)

		column.add_child(foot_label)

	# ======================================
	# GOT IT BUTTON
	# ======================================

	var done := Button.new()
	done.text = "Got it!"

	done.custom_minimum_size = Vector2(170, 46)

	done.size_flags_horizontal = (
		Control.SIZE_SHRINK_CENTER
	)

	done.focus_mode = Control.FOCUS_NONE

	done.add_theme_font_size_override(
		"font_size", 19
	)

	_style_button(done, GREEN)

	column.add_child(done)

	done.pressed.connect(
		popup_layer.queue_free
	)


# ==========================================
# CROP ARTWORK
# ==========================================

# Crops transparent space from existing PNGs.
# Useful for full-screen notebook tab artwork.

func _cropped_art(path: String) -> Texture2D:

	if path == "":
		return null

	if not ResourceLoader.exists(path):
		return null

	var source: Texture2D = (
		load(path) as Texture2D
	)

	if source == null:
		return null

	var used: Rect2i = (
		source.get_image().get_used_rect()
	)

	if used.size.x == 0 or used.size.y == 0:
		return source

	var cropped := AtlasTexture.new()
	cropped.atlas = source

	cropped.region = Rect2(
		Vector2(used.position),
		Vector2(used.size)
	)

	return cropped


# ==========================================
# STYLE HELPERS
# ==========================================

func _make_style(
	bg: Color,
	border: Color,
	radius: int,
	border_width: int,
	shadow_size: int = 0
) -> StyleBoxFlat:

	var style := StyleBoxFlat.new()

	style.bg_color = bg
	style.border_color = border

	style.set_border_width_all(
		border_width
	)

	style.set_corner_radius_all(
		radius
	)

	style.shadow_color = Color(0, 0, 0, 0.25)
	style.shadow_size = shadow_size
	style.shadow_offset = Vector2(0, 5)

	return style


func _style_button(
	button: Button,
	background: Color
) -> void:

	button.mouse_default_cursor_shape = (
		Control.CURSOR_POINTING_HAND
	)

	button.add_theme_stylebox_override(
		"normal",
		_make_style(background, INK, 10, 3)
	)

	button.add_theme_stylebox_override(
		"hover",
		_make_style(GOLD, INK, 10, 3)
	)

	button.add_theme_stylebox_override(
		"pressed",
		_make_style(SOFT_BROWN, INK, 10, 3)
	)

	button.add_theme_color_override(
		"font_color", INK
	)

	button.add_theme_color_override(
		"font_hover_color", INK
	)

	button.add_theme_color_override(
		"font_pressed_color", INK
	)


# ==========================================
# HELP BUTTONS
# ==========================================

# Original text help button.
func add_help_button(
	screen: Control,
	heading: String,
	message: String
) -> void:

	var help_button := _make_help_button(screen)

	help_button.pressed.connect(
		func() -> void:
			show_message(screen, heading, message)
	)


# New illustrated help button.
func add_visual_help_button(
	screen: Control,
	heading: String,
	steps: Array[Dictionary],
	footer: String = ""
) -> void:

	var help_button := _make_help_button(screen)

	help_button.pressed.connect(
		func() -> void:
			show_visual(
				screen, heading, steps, footer
			)
	)


func _make_help_button(
	screen: Control
) -> Button:

	var help_button := Button.new()

	help_button.name = "TutorialHelpButton"
	help_button.text = "?"

	help_button.tooltip_text = "Help"
	help_button.position = Vector2(981, 8)
	help_button.size = Vector2(44, 42)

	help_button.focus_mode = (
		Control.FOCUS_NONE
	)

	help_button.add_theme_font_size_override(
		"font_size", 24
	)

	help_button.mouse_default_cursor_shape = (
		Control.CURSOR_POINTING_HAND
	)

	screen.add_child(help_button)

	return help_button


# ==========================================
# COMPATIBILITY WITH OLD IMAGE POPUPS
# ==========================================

func show_message_with_image(
	screen: Control,
	heading: String,
	message: String,
	image_path: String
) -> void:

	show_visual(
		screen,
		heading,
		[
			{
				"icon": image_path,
				"title": "Quick Tip",
				"text": message
			}
		]
	)


func show_once_any_day_with_image(
	screen: Control,
	explanation_key: String,
	heading: String,
	message: String,
	image_path: String
) -> void:

	show_once_any_day_visual(
		screen,
		explanation_key,
		heading,
		[
			{
				"icon": image_path,
				"title": "Quick Tip",
				"text": message
			}
		]
	)
