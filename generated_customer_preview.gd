
extends Control

var character_image: TextureRect
var character_details: Label

var view_button: Button
var showing_back: bool = false
var walk_button: Button
var walk_timer: Timer
var is_walking: bool = false
var walk_frame_index: int = 0
var walk_frames: Array[Texture2D] = []

var current_appearance: Dictionary = {}


func _ready() -> void:

	# Simple cream background.
	var background := ColorRect.new()
	background.color = Color("#F8F3E6")
	background.mouse_filter = Control.MOUSE_FILTER_IGNORE

	add_child(background)
	background.set_anchors_and_offsets_preset(
		Control.PRESET_FULL_RECT
	)

	# Full-size character image.
	character_image = TextureRect.new()
	character_image.expand_mode = (
		TextureRect.EXPAND_IGNORE_SIZE
	)
	character_image.stretch_mode = (
		TextureRect.STRETCH_SCALE
	)
	character_image.mouse_filter = (
		Control.MOUSE_FILTER_IGNORE
	)

	add_child(character_image)
	character_image.set_anchors_and_offsets_preset(
		Control.PRESET_FULL_RECT
	)

	# Button to generate another character.
	var generate_button := Button.new()
	generate_button.text = "Generate Another!"
	generate_button.position = Vector2(20, 20)
	generate_button.size = Vector2(260, 50)

	add_child(generate_button)

	generate_button.pressed.connect(
		generate_new_customer
	)

	# ==========================================
	# FRONT / BACK VIEW BUTTON
	# ==========================================

	view_button = Button.new()
	view_button.text = "Show Back"
	view_button.position = Vector2(300, 20)
	view_button.size = Vector2(220, 50)

	add_child(view_button)

	view_button.pressed.connect(
		_on_view_button_pressed
	)
	
		# ==========================================
	# WALK BUTTON
	# ==========================================

	walk_button = Button.new()
	walk_button.text = "Start Walking"
	walk_button.position = Vector2(540, 20)
	walk_button.size = Vector2(220, 50)

	add_child(walk_button)

	walk_button.pressed.connect(
		_on_walk_button_pressed
	)

	# ==========================================
	# WALK TIMER
	# ==========================================

	walk_timer = Timer.new()
	walk_timer.wait_time = 0.22
	walk_timer.one_shot = false
	walk_timer.autostart = false

	add_child(walk_timer)

	walk_timer.timeout.connect(
		_on_walk_timer_timeout
	)

	# Show the character's selected options.
	character_details = Label.new()
	character_details.position = Vector2(20, 90)
	character_details.size = Vector2(360, 250)
	character_details.add_theme_color_override(
		"font_color", Color.BLACK
	)

	add_child(character_details)

	# Generate immediately on startup.
	generate_new_customer()


func generate_new_customer() -> void:

	current_appearance = (
		GeneratedCustomer.make_random_appearance()
	)


	# Every new character starts facing forward.
	showing_back = false

	is_walking = false
	walk_frame_index = 0
	walk_frames.clear()

	update_character_view()

	character_details.text = (
		"Gender: %s\n"
		+ "Skin: %s\n"
		+ "Eyes: %s\n"
		+ "Hair: %s (%s)\n"
		+ "Shirt: %s (%s)\n"
		+ "Pants: %s (%s)\n"
		+ "Shoes: %s (%s)"
	) % [
		current_appearance["gender"],
		current_appearance["skin"],
		current_appearance["eyes"],
		current_appearance["hair_style"],
		current_appearance["hair_color"],
		current_appearance["shirt_style"],
		current_appearance["shirt_color"],
		current_appearance["pants_style"],
		current_appearance["pants_color"],
		current_appearance["shoe_style"],
		current_appearance["shoe_color"]
	]


# ==================================================
# TOGGLE FRONT / BACK
# ==================================================

func _on_view_button_pressed() -> void:

	showing_back = not showing_back

	update_character_view()


# ==================================================
# DISPLAY THE CURRENT CHARACTER
# ==================================================

func update_character_view() -> void:

	if current_appearance.is_empty():
		return

	if is_walking:

		if showing_back:

			walk_frames = (
				GeneratedCustomer.build_back_walk_textures(
					current_appearance
				)
			)

			view_button.text = "Show Front"

		else:

			walk_frames = (
				GeneratedCustomer.build_front_walk_textures(
					current_appearance
				)
			)

			view_button.text = "Show Back"

		if walk_frames.is_empty():
			return

		walk_frame_index = clampi(
			walk_frame_index,
			0,
			walk_frames.size() - 1
		)

		character_image.texture = walk_frames[
			walk_frame_index
		]

		walk_button.text = "Stop Walking"

		if walk_timer.is_stopped():
			walk_timer.start()

	else:

		walk_timer.stop()
		walk_button.text = "Start Walking"

		if showing_back:

			character_image.texture = (
				GeneratedCustomer.build_back_texture(
					current_appearance
				)
			)

			view_button.text = "Show Front"

		else:

			character_image.texture = (
				GeneratedCustomer.build_front_texture(
					current_appearance
				)
			)

			view_button.text = "Show Back"

func _on_walk_button_pressed() -> void:

	is_walking = not is_walking
	walk_frame_index = 0

	update_character_view()

func _on_walk_timer_timeout() -> void:

	if not is_walking:
		return

	if walk_frames.is_empty():
		return

	walk_frame_index += 1

	if walk_frame_index >= walk_frames.size():
		walk_frame_index = 0

	character_image.texture = walk_frames[
		walk_frame_index
	]
