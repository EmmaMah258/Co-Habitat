
extends Control

const CREAM := Color("#FFF2D9")
const INK := Color("#34261F")
const GREEN := Color("#65B780")
const BROWN := Color("#E9D4B3")

var slot_buttons: Array[Button] = []
var tutorials_for_new_saves: bool = true

func _ready() -> void:
	BackgroundMusic.transition_to(1)
	_build_screen()
	_refresh_slots()


func _build_screen() -> void:
	# Background image.
	var background := TextureRect.new()
	add_child(background)

	background.set_anchors_and_offsets_preset(
		Control.PRESET_FULL_RECT
	)

	background.texture = load(
		"res://assets/backgrounds/intro_background.png"
	)

	background.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	background.stretch_mode = TextureRect.STRETCH_SCALE
	background.mouse_filter = Control.MOUSE_FILTER_IGNORE

	# Stronger dark overlay so the menu behind
	# the save card is less distracting.
	var shade := ColorRect.new()
	add_child(shade)

	shade.set_anchors_and_offsets_preset(
		Control.PRESET_FULL_RECT
	)

	shade.color = Color(0.10, 0.08, 0.06, 0.58)
	shade.mouse_filter = Control.MOUSE_FILTER_STOP

	# Center the save card.
	var center := CenterContainer.new()
	add_child(center)

	center.set_anchors_and_offsets_preset(
		Control.PRESET_FULL_RECT
	)

	var card := PanelContainer.new()
	card.custom_minimum_size = Vector2(900, 640)
	center.add_child(card)

	var card_style := StyleBoxFlat.new()
	card_style.bg_color = Color("#F7EED7")
	card_style.border_color = Color("#3B2D24")
	card_style.set_border_width_all(4)
	card_style.set_corner_radius_all(18)
	card_style.shadow_color = Color(0, 0, 0, 0.25)
	card_style.shadow_size = 12
	card_style.shadow_offset = Vector2(0, 4)

	card.add_theme_stylebox_override(
		"panel", card_style
	)

	var margin := MarginContainer.new()
	card.add_child(margin)

	for side in ["left", "right", "top", "bottom"]:
		margin.add_theme_constant_override(
				"margin_" + side, 28
		)

	var column := VBoxContainer.new()
	column.add_theme_constant_override(
		"separation", 18
	)
	margin.add_child(column)

	var title := Label.new()
	title.text = "Choose Your Save"
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.add_theme_font_size_override("font_size", 34)
	title.add_theme_color_override("font_color", Color("#3B2D24"))
	column.add_child(title)

	var subtitle := Label.new()
	subtitle.text = "Which pet store would you like to play?"
	subtitle.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	subtitle.add_theme_font_size_override("font_size", 20)
	subtitle.add_theme_color_override("font_color", Color("#4A3B31"))
	column.add_child(subtitle)



	# Tutorial preference for NEW save files only.
	var tutorial_toggle := Button.new()

	tutorial_toggle.text = (
		"Tutorials: ON  (new saves only)"
		if tutorials_for_new_saves
		else "Tutorials: OFF  (new saves only)"
	)

	tutorial_toggle.custom_minimum_size = Vector2(380, 46)
	tutorial_toggle.size_flags_horizontal = (
		Control.SIZE_SHRINK_CENTER
	)

	tutorial_toggle.focus_mode = Control.FOCUS_NONE
	tutorial_toggle.mouse_default_cursor_shape = (
		Control.CURSOR_POINTING_HAND
	)

	tutorial_toggle.add_theme_font_size_override(
		"font_size", 18
	)

	# Match Co-Habitat's cream button style.
	for state in ["normal", "hover", "pressed"]:
		var style := StyleBoxFlat.new()

		match state:
			"normal":
				style.bg_color = Color("#F1E6D1")
			"hover":
				style.bg_color = Color("#FFF0B8")
			"pressed":
				style.bg_color = Color("#D5B978")

		style.border_color = INK
		style.set_border_width_all(2)
		style.set_corner_radius_all(8)

		tutorial_toggle.add_theme_stylebox_override(
			state, style
		)

	for font_state in [
		"font_color",
		"font_hover_color",
		"font_pressed_color",
		"font_hover_pressed_color",
		"font_focus_color"
	]:
		tutorial_toggle.add_theme_color_override(
			font_state, INK
		)

	tutorial_toggle.pressed.connect(
		func() -> void:
			tutorials_for_new_saves = (
				not tutorials_for_new_saves
			)

			tutorial_toggle.text = (
				"Tutorials: ON  (new saves only)"
				if tutorials_for_new_saves
				else "Tutorials: OFF  (new saves only)"
			)
	)

	column.add_child(tutorial_toggle)

	var spacer := Control.new()
	spacer.custom_minimum_size = Vector2(0, 4)
	column.add_child(spacer)

	slot_buttons.clear()

	for slot_id in range(1, SaveManager.SLOT_COUNT + 1):

		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 12)
		column.add_child(row)

		var slot_button := Button.new()
		slot_button.custom_minimum_size = Vector2(600, 90)
		slot_button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		slot_button.add_theme_font_size_override("font_size", 20)
		slot_button.add_theme_color_override("font_color", Color.WHITE)
		slot_button.add_theme_stylebox_override(
			"normal",
			_make_button_style("#6E8F65", "#2F4830")
		)
		slot_button.add_theme_stylebox_override(
			"hover",
			_make_button_style("#7EA272", "#2F4830")
		)
		slot_button.add_theme_stylebox_override(
			"pressed",
			_make_button_style("#5D7F55", "#2F4830")
		)
		slot_button.pressed.connect(
			_on_slot_pressed.bind(slot_id)
		)
		row.add_child(slot_button)

		slot_buttons.append(slot_button)

		var delete_button := Button.new()
		delete_button.text = "Delete"
		delete_button.custom_minimum_size = Vector2(120, 90)
		delete_button.add_theme_font_size_override("font_size", 18)
		delete_button.add_theme_color_override("font_color", Color.WHITE)
		delete_button.add_theme_color_override(
			"font_disabled_color",
			Color("#64584D")
		)
		delete_button.add_theme_stylebox_override(
			"normal",
			_make_button_style("#B76B62", "#5A2E2A")
		)
		delete_button.add_theme_stylebox_override(
			"hover",
			_make_button_style("#C97A70", "#5A2E2A")
		)
		delete_button.add_theme_stylebox_override(
			"pressed",
			_make_button_style("#9F5B53", "#5A2E2A")
		)
		delete_button.add_theme_stylebox_override(
			"disabled",
			_make_button_style("#C8BCAD", "#9C8E7E")
		)
		delete_button.pressed.connect(
			_on_delete_pressed.bind(slot_id)
		)
		row.add_child(delete_button)

		delete_button.disabled = not SaveManager.slot_exists(slot_id)

	var bottom_spacer := Control.new()
	bottom_spacer.custom_minimum_size = Vector2(0, 8)
	column.add_child(bottom_spacer)

	var back_button := Button.new()
	back_button.text = "Back to Main Menu"
	back_button.custom_minimum_size = Vector2(235, 64)
	back_button.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	back_button.add_theme_font_size_override("font_size", 18)
	back_button.add_theme_color_override("font_color", Color.WHITE)
	back_button.add_theme_stylebox_override(
		"normal",
		_make_button_style("#7A6C5D", "#3F342C")
	)
	back_button.add_theme_stylebox_override(
		"hover",
		_make_button_style("#8A7A69", "#3F342C")
	)
	back_button.add_theme_stylebox_override(
		"pressed",
		_make_button_style("#695C4E", "#3F342C")
	)
	back_button.pressed.connect(_on_back_pressed)
	column.add_child(back_button)

func _refresh_slots() -> void:
	for slot_id in range(1, SaveManager.SLOT_COUNT + 1):
		var button: Button = slot_buttons[slot_id - 1]
		var summary: Dictionary = SaveManager.slot_summary(slot_id)

		if not bool(summary.get("exists", false)):
			button.text = "Save File %d  •  Start New Save" % slot_id
			continue

		button.text = (
			"Save File %d  •  Day %d  •  %s  •  %d Habitats"
			% [
				slot_id,
				int(summary.get("day", 0)),
				MoneyManager.format_money(
					int(summary.get("balance", 10000))
				),
				int(summary.get("habitats", 0))
			]
		)
		
func _on_slot_pressed(slot_id: int) -> void:
	SoundPlayer.play_button()

	if not SaveManager.open_slot(
		slot_id,
		tutorials_for_new_saves
	):
		push_error(
			"Could not open Save File %d!" % slot_id
		)


func _on_delete_pressed(slot_id: int) -> void:
	SoundPlayer.play_button()

	TutorialGuide.show_confirmation(
		self,
		"Delete Save File %d?" % slot_id,
		"This will permanently delete this pet store's progress. The other saves will be safe.",
		"Delete Save",
		_confirm_delete.bind(slot_id)
	)


func _confirm_delete(slot_id: int) -> void:
	if SaveManager.delete_slot(slot_id):
		# Rebuild to refresh the Delete buttons too.
		for child in get_children():
			child.queue_free()

		slot_buttons.clear()

		# Let old nodes leave before rebuilding.
		await get_tree().process_frame

		if not is_inside_tree():
			return

		_build_screen()
		_refresh_slots()



func _on_back_pressed() -> void:

	SoundPlayer.play_button()

	SceneManager.clear_history()

	get_tree().change_scene_to_file(
		"res://main_menu.tscn"
	)

func _make_button_style(
	bg_color: String,
	border_color: String
) -> StyleBoxFlat:

	var style := StyleBoxFlat.new()
	style.bg_color = Color(bg_color)
	style.border_color = Color(border_color)
	style.set_border_width_all(3)
	style.set_corner_radius_all(10)
	style.shadow_color = Color(0, 0, 0, 0.18)
	style.shadow_size = 4
	style.shadow_offset = Vector2(0, 2)

	return style
