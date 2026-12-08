
extends Node

# ==========================================
# CO-HABITAT VISUAL TUTORIAL SYSTEM
# ==========================================

var SAVE_PATH: String:
	get:
		return SaveManager.path("tutorial_guide_state.cfg")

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
	# When tutorials are disabled, treat tutorial
	# explanations as completed without showing them.
	# This also lets tutorial-dependent flows continue.
	if not SaveManager.tutorials_enabled:
		return true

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

	show_visual(
		screen,
		heading,
		[
			{
				"icon": "res://assets/ui/hint.png",
				"title": "Quick Note",
				"text": message
			}
		]
	)

# ==========================================
# NEW VISUAL TUTORIAL FUNCTIONS
# ==========================================

func show_once_visual(
	screen: Control,
	explanation_key: String,
	heading: String,
	steps: Array[Dictionary],
	footer: String = "",
	on_closed: Callable = Callable(),
	button_text: String = ""
) -> bool:

	if GameClock.get_day() != 0:
		return false

	return show_once_any_day_visual(
		screen, explanation_key, heading,
		steps, footer, on_closed, button_text
	)


func show_once_any_day_visual(
	screen: Control,
	explanation_key: String,
	heading: String,
	steps: Array[Dictionary],
	footer: String = "",
	on_closed: Callable = Callable(),
	button_text: String = ""
) -> bool:

	if not is_instance_valid(screen):
		return false

	if not screen.is_inside_tree():
		return false

	if _has_seen(explanation_key):
		return false

	var opened: bool = show_visual(
		screen, heading, steps, footer,
		on_closed, button_text
	)

	if opened:
		_remember_seen(explanation_key)

	return opened

# ==========================================
# CREATE VISUAL TUTORIAL POPUP
# ==========================================

func show_visual(
	screen: Control,
	heading: String,
	steps: Array[Dictionary],
	footer: String = "",
	on_closed: Callable = Callable(),
	confirm_label: String = "",
	on_confirm: Callable = Callable()
) -> bool:


	if not is_instance_valid(screen):
		return false

	if not screen.is_inside_tree():
		return false

	# Prevent duplicate tutorial cards.
	if screen.has_node("TutorialVisualCard"):
		return false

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

	close_button.pressed.connect(SoundPlayer.play_button)

	close_button.pressed.connect(
		_close_visual_card.bind(popup_layer, on_closed)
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

		var icon_path: String = str(
			step.get("icon", "")
		)

		# Support individual icons from a sprite sheet.
		if (
			step.has("icon_region")
			and ResourceLoader.exists(icon_path)
		):
			var sprite_sheet: Texture2D = (
				load(icon_path) as Texture2D
			)

			if sprite_sheet != null:
				var cropped_icon := AtlasTexture.new()
				cropped_icon.atlas = sprite_sheet
				cropped_icon.region = step["icon_region"]
				picture.texture = cropped_icon

		else:
			picture.texture = _cropped_art(icon_path)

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
	# POPUP ACTION BUTTONS
	# ======================================

	var actions := HBoxContainer.new()
	actions.alignment = BoxContainer.ALIGNMENT_CENTER
	actions.add_theme_constant_override(
		"separation", 16
	)
	column.add_child(actions)

	# Confirmation popups get a Cancel button.
	if on_confirm.is_valid():

		var cancel := Button.new()
		cancel.text = "Cancel"
		cancel.custom_minimum_size = Vector2(150, 46)
		cancel.focus_mode = Control.FOCUS_NONE

		cancel.add_theme_font_size_override(
			"font_size", 19
		)

		_style_button(cancel, SOFT_BROWN)
		actions.add_child(cancel)

		cancel.pressed.connect(
			_close_visual_card.bind(
				popup_layer, on_closed
			)
		)

	# Main action button.
	var done := Button.new()

	done.text = (
		confirm_label
		if confirm_label != ""
		else "Got it!"
	)

	done.custom_minimum_size = Vector2(170, 46)
	done.focus_mode = Control.FOCUS_NONE

	done.add_theme_font_size_override(
		"font_size", 19
	)

	_style_button(done, GREEN)
	actions.add_child(done)

	var action: Callable = on_closed

	if on_confirm.is_valid():
		action = on_confirm

	# Play a click when confirming or dismissing a popup.
	done.pressed.connect(SoundPlayer.play_button)

	done.pressed.connect(
		_close_visual_card.bind(
			popup_layer, action
		)
	)

	# Play when a new illustrated popup appears.
	SoundPlayer.play_popup_open()

	return true



func _close_visual_card(
	popup_layer: CanvasLayer,
	on_closed: Callable
) -> void:

	if not is_instance_valid(popup_layer):
		return

	popup_layer.queue_free()

	# Wait until the popup is actually removed
	# before running the next action.
	if on_closed.is_valid():
		_run_visual_callback_after_close(on_closed)


func _run_visual_callback_after_close(
	callback: Callable
) -> void:

	await get_tree().process_frame

	if callback.is_valid():
		callback.call()


# ==================================================
# CO-HABITAT CONFIRMATION POPUP
# ==================================================

func show_confirmation(
	screen: Control,
	heading: String,
	message: String,
	confirm_text: String,
	on_confirm: Callable,
	icon_path: String = "res://assets/ui/bell_solo.png"
) -> bool:

	var steps: Array[Dictionary] = [
		{
			"icon": icon_path,
			"title": "Please Confirm",
			"text": message
		}
	]

	return show_visual(
		screen,
		heading,
		steps,
		"",
		Callable(),
		confirm_text,
		on_confirm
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
# SMALL CREAM OBJECTIVE CARDS
# ==========================================

func style_objective_label(label: Label) -> void:
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE

	label.add_theme_font_size_override("font_size", 18)
	label.add_theme_color_override("font_color", INK)

	# IMPORTANT: clear the old yellow tutorial styling
	label.remove_theme_color_override("font_outline_color")
	label.remove_theme_color_override("font_shadow_color")
	label.remove_theme_constant_override("outline_size")
	label.remove_theme_constant_override("shadow_offset_x")
	label.remove_theme_constant_override("shadow_offset_y")

	var style := _make_style(CREAM, INK, 12, 2, 3)
	style.content_margin_left = 14.0
	style.content_margin_right = 14.0
	style.content_margin_top = 7.0
	style.content_margin_bottom = 7.0
	label.add_theme_stylebox_override("normal", style)
	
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
			SoundPlayer.play_button()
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
			SoundPlayer.play_button()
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


# ==================================================
# CO-HABITAT TOAST NOTIFICATIONS
# ==================================================
# Toasts do NOT pause the in-game clock.
# They stay above gameplay and never block clicks.

var toast_layer: CanvasLayer
var toast_root: Control

var money_toast: Panel
var clue_toast: Panel

var last_money_balance: int = 0
var last_earned_counts: Dictionary = {}


func _enter_tree() -> void:
	call_deferred("_setup_toast_notifications")


func _setup_toast_notifications() -> void:

	if is_instance_valid(toast_layer):
		return

	toast_layer = CanvasLayer.new()
	toast_layer.layer = 95
	add_child(toast_layer)

	toast_root = Control.new()
	toast_root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	toast_layer.add_child(toast_root)
	toast_root.set_anchors_and_offsets_preset(
		Control.PRESET_FULL_RECT
	)

	# Start with the actual balance so loading a save
	# doesn't generate a fake money notification.
	last_money_balance = MoneyManager.balance_cents

	MoneyManager.balance_changed.connect(
		_on_toast_money_changed
	)

	# Count existing clues so saved discoveries
	# won't generate new-clue notifications.
	for animal_id in NotebookClues.ANIMAL_IDS:
		last_earned_counts[animal_id] = (
			_count_earned_clues(animal_id)
		)

	NotebookClues.clues_changed.connect(
		_on_toast_clues_changed
	)


# ==================================================
# ONLY SHOW DURING GAMEPLAY
# ==================================================

func _toast_gameplay_active() -> bool:

	var scene: Node = get_tree().current_scene

	return (
		scene != null
		and SceneManager.is_gameplay_scene(
			scene.scene_file_path
		)
	)

# ==================================================
# CREATE A COZY TOAST CARD
# ==================================================

func _make_toast_card(
	message: String,
	location: Vector2,
	card_size: Vector2,
	accent: Color,
	icon_texture: Texture2D = null
) -> Panel:

	var card := Panel.new()
	card.position = location
	card.size = card_size
	card.mouse_filter = Control.MOUSE_FILTER_IGNORE

	var style := StyleBoxFlat.new()
	style.bg_color = Color("#FFF2D9")
	style.border_color = accent
	style.set_border_width_all(3)
	style.set_corner_radius_all(12)
	style.shadow_color = Color(0, 0, 0, 0.25)
	style.shadow_size = 5
	style.shadow_offset = Vector2(0, 3)

	card.add_theme_stylebox_override("panel", style)

	toast_root.add_child(card)

	var text_left: float = 15.0

	if icon_texture != null:

		var picture := TextureRect.new()
		picture.texture = icon_texture
		picture.position = Vector2(11, 10)
		picture.size = Vector2(54, 54)
		picture.expand_mode = (
			TextureRect.EXPAND_IGNORE_SIZE
		)
		picture.stretch_mode = (
			TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		)
		picture.mouse_filter = Control.MOUSE_FILTER_IGNORE

		card.add_child(picture)
		text_left = 73.0

	var label := Label.new()
	label.text = message
	label.position = Vector2(text_left, 5)
	label.size = Vector2(
		card_size.x - text_left - 10.0,
		card_size.y - 10.0
	)

	label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE

	label.add_theme_font_size_override("font_size", 18)

	label.add_theme_color_override(
		"font_color",
		accent if icon_texture == null else Color("#34261F")
	)

	card.add_child(label)

	return card


# ==================================================
# MONEY CHANGE NOTIFICATIONS
# ==================================================

func _on_toast_money_changed() -> void:

	var new_balance: int = MoneyManager.balance_cents
	var difference: int = new_balance - last_money_balance

	last_money_balance = new_balance

	if difference == 0 or not _toast_gameplay_active():
		return

	if is_instance_valid(money_toast):
		money_toast.queue_free()

	var positive: bool = difference > 0

	var sign_text: String = "+" if positive else "-"

	var amount_text: String = (
		sign_text
		+ MoneyManager.format_money(absi(difference))
	)

	var accent: Color = (
		Color("#248A51")
		if positive
		else Color("#C85B49")
	)

	money_toast = _make_toast_card(
		amount_text,
		Vector2(1040, 115),
		Vector2(200, 51),
		accent
	)

	var animation := money_toast.create_tween()
	animation.tween_interval(2.2)

	animation.tween_property(
		money_toast,
		"modulate:a",
		0.0,
		0.4
	)

	animation.parallel().tween_property(
		money_toast,
		"position:y",
		100.0,
		0.4
	)

	animation.tween_callback(money_toast.queue_free)


# ==================================================
# NEW CLUE NOTIFICATIONS
# ==================================================

func _count_earned_clues(animal_id: String) -> int:

	var total: int = 0

	for i in range(NotebookClues.CLUES_PER_ANIMAL):
		if NotebookClues.is_earned(animal_id, i):
			total += 1

	return total


func _on_toast_clues_changed(animal_id: String) -> void:

	if not NotebookClues.ANIMAL_IDS.has(animal_id):
		return

	var previous: int = int(
		last_earned_counts.get(animal_id, 0)
	)

	var current: int = _count_earned_clues(animal_id)

	last_earned_counts[animal_id] = current

	# Revealing an existing clue should NOT show
	# another "New clue" notification.
	if current <= previous:
		return

	if not _toast_gameplay_active():
		return

	var animal_name: String = str(
		NotebookClues.ANIMAL_PAGE_NAMES.get(
			animal_id,
			"Animal"
		)
	)

	show_notice_toast(
		"New clue discovered!",
		animal_name + " - Check Notes",
	)


# ==================================================
# REUSABLE NONBLOCKING NOTICE
# ==================================================

func show_notice_toast(
	title: String,
	detail: String,
	icon_path: String = ""
) -> void:

	if not is_instance_valid(toast_root):
		return

	if is_instance_valid(clue_toast):
		clue_toast.queue_free()

	var art: Texture2D = null

	if icon_path != "" and ResourceLoader.exists(icon_path):
		art = load(icon_path) as Texture2D

	# Text-only toast, positioned below the Notes bell.
	clue_toast = _make_toast_card(
		title + "\n" + detail,
		Vector2(835, 200),
		Vector2(380, 72),
		Color("#65B780"),
		art
	)

	# Shrink the message toward the Notes tab.
	clue_toast.pivot_offset = clue_toast.size / 2.0

	var animation := clue_toast.create_tween()
	# Locked clue warnings disappear faster.
	# New clue notifications stay longer.
	var display_time: float = (
		1.5 if title == "Note not discovered" else 4.0
	)

	animation.tween_interval(display_time)

	animation.tween_property(
		clue_toast,
		"position",
		Vector2(680, 12),
		0.5
	)

	animation.parallel().tween_property(
		clue_toast,
		"scale",
		Vector2(0.08, 0.08),
		0.5
	)

	animation.parallel().tween_property(
		clue_toast,
		"modulate:a",
		0.0,
		0.5
	)

	animation.tween_callback(clue_toast.queue_free)


func reload_slot() -> void:
	seen_explanations.clear()

	var config := ConfigFile.new()

	if config.load(SAVE_PATH) != OK:
		return

	if not config.has_section("seen"):
		return

	for key in config.get_section_keys("seen"):
		seen_explanations[key] = bool(
			config.get_value("seen", key, false)
		)

# ==================================================
# WAIT FOR AN ACTIVE TUTORIAL TO CLOSE
# ==================================================

func retry_after_popup_closes(
	parent: Node,
	callback: Callable
) -> bool:

	if not is_instance_valid(parent):
		return false

	var active_popup: Node = parent.get_node_or_null(
		"TutorialVisualCard"
	)

	if active_popup == null:
		return false

	if not active_popup.tree_exited.is_connected(callback):

		active_popup.tree_exited.connect(
			callback,
			CONNECT_ONE_SHOT | CONNECT_DEFERRED
		)

	return true
