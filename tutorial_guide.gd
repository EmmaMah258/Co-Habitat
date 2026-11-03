
extends Node

# ==================================================
# FIRST-TIME PLAYER TUTORIAL HELP
# ==================================================
# Keeps track of explanations already shown, separately
# from gameplay progress in store_state.cfg.

const SAVE_PATH = "user://tutorial_guide_state.cfg"

var seen_explanations: Dictionary = {}


func _ready() -> void:
	var config := ConfigFile.new()

	if config.load(SAVE_PATH) != OK:
		return

	if not config.has_section("seen"):
		return

	for explanation_key in config.get_section_keys("seen"):
		seen_explanations[explanation_key] = bool(
			config.get_value("seen", explanation_key, false)
		)


# Tutorial explanations that only appear on Day 0.
func show_once(
	screen: Control,
	explanation_key: String,
	heading: String,
	message: String
) -> void:

	if GameClock.get_day() != 0:
		return

	show_once_any_day(
		screen,
		explanation_key,
		heading,
		message
	)


# Explanations shown on the first visit, regardless of day.
func show_once_any_day(
	screen: Control,
	explanation_key: String,
	heading: String,
	message: String
) -> void:

	if bool(seen_explanations.get(explanation_key, false)):
		return

	seen_explanations[explanation_key] = true

	var config := ConfigFile.new()
	config.load(SAVE_PATH)
	config.set_value("seen", explanation_key, true)

	if config.save(SAVE_PATH) != OK:
		push_error("Could not save tutorial explanation progress!")

	show_message(screen, heading, message)


# Reusable information dialog.
# Does not change gameplay state.
func show_message(
	screen: Control,
	heading: String,
	message: String
) -> void:
	if not is_instance_valid(screen) or not screen.is_inside_tree():
		return

	var dialog := AcceptDialog.new()
	dialog.add_to_group("clock_pause")
	dialog.title = heading
	dialog.dialog_text = message
	dialog.ok_button_text = "Got it!"

	screen.add_child(dialog)
	dialog.confirmed.connect(dialog.queue_free)
	dialog.call_deferred(
		"popup_centered",
		Vector2i(600, 260)
	)


# Add a reusable help button to a gameplay screen.
func add_help_button(
	screen: Control,
	heading: String,
	message: String
) -> void:
	var help_button := Button.new()
	help_button.name = "TutorialHelpButton"
	help_button.text = "?"
	help_button.tooltip_text = "How to use this screen"
	help_button.position = Vector2(981, 8)
	help_button.size = Vector2(44, 42)
	help_button.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	help_button.add_theme_font_size_override("font_size", 24)

	help_button.pressed.connect(
		func() -> void:
			show_message(screen, heading, message)
	)

	screen.add_child(help_button)
