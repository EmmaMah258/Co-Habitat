
extends CanvasLayer

# ==================================================
# CO-HABITAT WIN SCREEN
# ==================================================

const GAME_STATS = preload("res://game_stats.gd")

const CREAM := Color("#FFF2D9")
const INK := Color("#29201C")
const GOLD := Color("#F5CE86")
const GREEN := Color("#65B780")
const SOFT_BROWN := Color("#E9D4B3")

var screen: Control


func _ready() -> void:

	layer = 150

	# Pause the game clock while celebrating.
	add_to_group("clock_pause")

	_build_screen()


# ==================================================
# SHARED STYLING
# ==================================================

func _style(color: Color) -> StyleBoxFlat:

	var style := StyleBoxFlat.new()

	style.bg_color = color
	style.border_color = INK

	style.set_border_width_all(3)
	style.set_corner_radius_all(12)

	return style


func _label(
	message: String,
	font_size: int = 20
) -> Label:

	var label := Label.new()

	label.text = message

	label.autowrap_mode = (
		TextServer.AUTOWRAP_WORD_SMART
	)

	label.add_theme_font_size_override(
		"font_size", font_size
	)

	label.add_theme_color_override(
		"font_color", INK
	)

	return label


func _button(
	message: String,
	color: Color
) -> Button:

	var button := Button.new()

	button.text = message

	button.custom_minimum_size = Vector2(205, 50)
	button.focus_mode = Control.FOCUS_NONE

	button.add_theme_font_size_override(
		"font_size", 18
	)

	for state in [
		"font_color",
		"font_hover_color",
		"font_pressed_color"
	]:
		button.add_theme_color_override(
			state, INK
		)

	button.add_theme_stylebox_override(
		"normal", _style(color)
	)

	button.add_theme_stylebox_override(
		"hover", _style(CREAM)
	)

	button.add_theme_stylebox_override(
		"pressed", _style(SOFT_BROWN)
	)

	# Every Win Screen button uses the same click sound.
	button.pressed.connect(SoundPlayer.play_button)

	return button



func _stat(
	parent: VBoxContainer,
	label_text: String,
	value_text: String
) -> void:

	var row := HBoxContainer.new()

	row.custom_minimum_size = Vector2(0, 42)
	parent.add_child(row)

	var label := _label(label_text, 18)

	label.size_flags_horizontal = (
		Control.SIZE_EXPAND_FILL
	)

	row.add_child(label)

	var value := _label(value_text, 19)

	value.horizontal_alignment = (
		HORIZONTAL_ALIGNMENT_RIGHT
	)

	value.custom_minimum_size.x = 240
	row.add_child(value)

	parent.add_child(HSeparator.new())


# ==================================================
# BUILD WIN SCREEN
# ==================================================

func _build_screen() -> void:

	screen = Control.new()

	screen.size = Vector2(1280, 720)
	screen.mouse_filter = Control.MOUSE_FILTER_STOP

	add_child(screen)

	# Darken the game behind the celebration.
	var shade := ColorRect.new()

	shade.size = Vector2(1280, 720)
	shade.color = Color(0.07, 0.06, 0.05, 0.87)

	shade.mouse_filter = (
		Control.MOUSE_FILTER_STOP
	)

	screen.add_child(shade)

	# ==========================================
	# MAIN CREAM PANEL
	# ==========================================

	var panel := Panel.new()

	panel.position = Vector2(145, 38)
	panel.size = Vector2(990, 644)

	panel.add_theme_stylebox_override(
		"panel", _style(CREAM)
	)

	screen.add_child(panel)

	# ==========================================
	# TITLE AND THANK YOU
	# ==========================================

	var heading := _label(
		"CO-HABITAT COMPLETE!", 37
	)

	heading.position = Vector2(35, 25)
	heading.size = Vector2(920, 55)

	heading.horizontal_alignment = (
		HORIZONTAL_ALIGNMENT_CENTER
	)

	panel.add_child(heading)

	var subtitle := _label(
		"Six habitats, countless happy memories. Thank you for playing!",
		20
	)

	subtitle.position = Vector2(35, 79)
	subtitle.size = Vector2(920, 33)

	subtitle.horizontal_alignment = (
		HORIZONTAL_ALIGNMENT_CENTER
	)

	panel.add_child(subtitle)

	# ==========================================
	# SCROLLABLE STATISTICS
	# ==========================================

	var scroll := ScrollContainer.new()

	scroll.position = Vector2(55, 135)
	scroll.size = Vector2(880, 385)

	panel.add_child(scroll)

	var content := VBoxContainer.new()

	content.custom_minimum_size.x = 830

	content.add_theme_constant_override(
		"separation", 9
	)

	scroll.add_child(content)

	content.add_child(
		_label("YOUR PLAYTHROUGH", 23)
	)

	_stat(
		content,
		"Total money earned",
		MoneyManager.format_money(
			GAME_STATS.get_count("money_earned_cents")
		)
	)

	_stat(
		content,
		"Total money spent",
		MoneyManager.format_money(
			GAME_STATS.get_count("money_spent_cents")
		)
	)

	_stat(
		content,
		"Final balance",
		MoneyManager.format_money(
			MoneyManager.balance_cents
		)
	)

	_stat(
		content,
		"Most-placed item",
		GAME_STATS.most_placed_item()
	)

	_stat(
		content,
		"Shelves restocked",
		str(GAME_STATS.get_count("shelves_restocked"))
	)

	_stat(
		content,
		"Customers helped",
		str(GAME_STATS.customers_helped())
	)

	_stat(
		content,
		"Notebook pages flipped",
		str(GAME_STATS.get_count("pages_flipped"))
	)

	_stat(
		content,
		"Habitats delivered",
		str(HabitatRequests.completed_results.size())
	)

	_stat(
		content,
		"Average habitat grade",
		GAME_STATS.average_grade()
	)

	
	# ==========================================
	# ANIMALS YOU COULD HAVE MET
	# ==========================================

	content.add_child(
		_label("ANIMALS YOU COULD HAVE MET", 23)
	)

	var unseen: Array[String] = (
		GAME_STATS.unseen_animals()
	)

	if unseen.is_empty():

		content.add_child(
			_label("You met every animal!", 18)
		)

	else:

		var description := _label(
			"Some little friends you missed along the way!",
			18
		)

		content.add_child(description)

		# Three animal cards per row.
		var animal_grid := GridContainer.new()

		animal_grid.columns = 3
		animal_grid.custom_minimum_size.x = 815

		animal_grid.add_theme_constant_override(
			"h_separation", 12
		)

		animal_grid.add_theme_constant_override(
			"v_separation", 12
		)

		content.add_child(animal_grid)

		for animal_name in unseen:

			_add_unseen_animal_card(
				animal_grid,
				animal_name
			)

	# ==========================================
	# BOTTOM BUTTONS
	# ==========================================

	var buttons := HBoxContainer.new()

	buttons.position = Vector2(80, 555)
	buttons.size = Vector2(830, 56)

	# Center all three buttons together.
	buttons.alignment = BoxContainer.ALIGNMENT_CENTER

	buttons.add_theme_constant_override(
		"separation", 20
	)

	panel.add_child(buttons)

	var gallery := _button(
		"Past Habitats", GOLD
	)

	buttons.add_child(gallery)

	gallery.pressed.connect(
		_open_gallery
	)

	var keep_playing := _button(
		"Keep Playing", SOFT_BROWN
	)

	buttons.add_child(keep_playing)

	keep_playing.pressed.connect(
		queue_free
	)

	var restart := _button(
		"New Game", GREEN
	)

	buttons.add_child(restart)

	restart.pressed.connect(
		_ask_new_game
	)


# ==================================================
# VIEW PREVIOUS HABITATS
# ==================================================

func _open_gallery() -> void:

	# Tell the gallery it came from the Win Screen.
	SceneManager.open_completed_gallery(true)


# ==================================================
# CONFIRM COMPLETE RESTART
# ==================================================

func _ask_new_game() -> void:

	var shade := ColorRect.new()

	shade.color = Color(0, 0, 0, 0.68)
	shade.size = Vector2(1280, 720)

	shade.mouse_filter = (
		Control.MOUSE_FILTER_STOP
	)

	screen.add_child(shade)

	var panel := Panel.new()

	panel.position = Vector2(350, 232)
	panel.size = Vector2(580, 250)

	panel.add_theme_stylebox_override(
		"panel", _style(CREAM)
	)

	shade.add_child(panel)

	var heading := _label(
		"Start a New Game?", 29
	)

	heading.position = Vector2(30, 24)
	heading.size = Vector2(520, 45)

	panel.add_child(heading)

	var detail := _label(
		"This permanently clears your game progress, "
		+ "including completed habitats and the Notebook. "
		+ "Your Settings will be kept.",
		19
	)

	detail.position = Vector2(30, 85)
	detail.size = Vector2(520, 75)

	panel.add_child(detail)

	var cancel := _button(
		"Cancel", SOFT_BROWN
	)

	cancel.position = Vector2(57, 178)

	panel.add_child(cancel)

	cancel.pressed.connect(
		shade.queue_free
	)

	var confirm := _button(
		"Start Fresh", GREEN
	)

	confirm.position = Vector2(316, 178)

	panel.add_child(confirm)

	confirm.pressed.connect(
		SceneManager.start_fresh_game
	)

# ==================================================
# LOOK UP ANIMAL NAME, SPECIES, AND ARTWORK
# ==================================================

func _get_unseen_animal_info(
	animal_name: String
) -> Dictionary:

	for animal_type in HabitatRequests.ANIMAL_POOLS.keys():

		var animals: Array = (
			HabitatRequests.ANIMAL_POOLS[animal_type]
		)

		if not animals.has(animal_name):
			continue

		var folder: String = str(
			HabitatRequests.ANIMAL_FOLDERS[animal_type]
		)

		var species: String = str(
			HabitatRequests.ANIMAL_SPECIES.get(
				animal_name,
				animal_type
			)
		)

		var texture_path: String = (
			"res://assets/animals/%s/%s.png"
			% [folder, animal_name]
		)

		return {
			"species": species,
			"animal_type": str(animal_type),
			"texture": texture_path
		}

	return {}

# ==================================================
# DRAW AN UNSEEN ANIMAL CARD
# ==================================================

func _add_unseen_animal_card(
	parent: GridContainer,
	animal_name: String
) -> void:

	var info: Dictionary = (
		_get_unseen_animal_info(animal_name)
	)

	if info.is_empty():
		return

	# ==========================================
	# CREAM CARD
	# ==========================================

	var card := PanelContainer.new()

	card.custom_minimum_size = Vector2(255, 195)

	var card_style := _style(
		Color("#F7E5C8")
	)

	card.add_theme_stylebox_override(
		"panel", card_style
	)

	parent.add_child(card)

	# Padding around the artwork and text.
	var margin := MarginContainer.new()

	for side in ["left", "top", "right", "bottom"]:
		margin.add_theme_constant_override(
			"margin_" + side, 8
		)

	card.add_child(margin)

	var column := VBoxContainer.new()

	column.add_theme_constant_override(
		"separation", 4
	)

	margin.add_child(column)

	# ==========================================
	# ANIMAL ILLUSTRATION
	# ==========================================

	var picture := TextureRect.new()

	picture.custom_minimum_size = (
		Vector2(230, 125)
	)

	picture.expand_mode = (
		TextureRect.EXPAND_IGNORE_SIZE
	)

	picture.stretch_mode = (
		TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	)

	picture.mouse_filter = (
		Control.MOUSE_FILTER_IGNORE
	)

	var texture_path: String = str(
		info.get("texture", "")
	)

	if ResourceLoader.exists(texture_path):

		var original: Texture2D = (
			load(texture_path) as Texture2D
		)

		if original != null:

			# Crop empty space from the original
			# 1280x720 animal illustrations.
			var cropped := AtlasTexture.new()

			cropped.atlas = original

			cropped.region = (
				_get_animal_gallery_crop(
					str(info["species"])
				)
			)

			picture.texture = cropped

	column.add_child(picture)

	# ==========================================
	# ANIMAL NAME
	# ==========================================

	var name_label := _label(
		animal_name, 20
	)

	name_label.horizontal_alignment = (
		HORIZONTAL_ALIGNMENT_CENTER
	)

	column.add_child(name_label)

	# ==========================================
	# SPECIES LABEL
	# ==========================================

	var species_label := _label(
		str(info["species"]), 15
	)

	species_label.horizontal_alignment = (
		HORIZONTAL_ALIGNMENT_CENTER
	)

	species_label.add_theme_color_override(
		"font_color",
		Color("#605750")
	)

	column.add_child(species_label)

# ==================================================
# CROP ANIMAL ARTWORK FOR GALLERY THUMBNAILS
# ==================================================

func _get_animal_gallery_crop(
	species: String
) -> Rect2:

	match species:

		"Ball Python":
			return Rect2(325, 160, 610, 480)

		"Corn Snake":
			return Rect2(270, 140, 760, 450)

		"Gecko":
			return Rect2(335, 70, 715, 590)

		"Chameleon":
			return Rect2(180, 0, 940, 720)

		"Pacman Frog":
			return Rect2(225, 100, 885, 610)

		"Tree Frog":
			return Rect2(210, 190, 800, 470)

	return Rect2(0, 0, 1280, 720)
