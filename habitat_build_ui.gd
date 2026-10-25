
extends Control

# ==================================================
# HABITAT BUILDER
# Width x Depth x Height
# ==================================================

const LONG_SIZE := Vector3i(8, 4, 4)
const TALL_SIZE := Vector3i(4, 4, 8)

const SAVE_PATH := "user://habitat_state.cfg"
const SUBSTRATE_COST_CENTS: int = 2000

# ==================================================
# HABITAT ARTWORK
# ==================================================

const LONG_CLOSED_EMPTY = preload(
	"res://assets/habitat/long/long_closed_empty.png"
)
const LONG_OPEN_EMPTY = preload(
	"res://assets/habitat/long/long_open_empty.png"
)
const LONG_CLOSED_SUBSTRATE = preload(
	"res://assets/habitat/long/long_closed_substrate.png"
)
const LONG_OPEN_SUBSTRATE = preload(
	"res://assets/habitat/long/long_open_substrate.png"
)
const LONG_FLIP = preload(
	"res://assets/habitat/long/long_flip.png"
)

const TALL_CLOSED_EMPTY = preload(
	"res://assets/habitat/tall/tall_closed_empty.png"
)
const TALL_OPEN_EMPTY = preload(
	"res://assets/habitat/tall/tall_open_empty.png"
)
const TALL_CLOSED_SUBSTRATE = preload(
	"res://assets/habitat/tall/tall_closed_substrate.png"
)
const TALL_OPEN_SUBSTRATE = preload(
	"res://assets/habitat/tall/tall_open_substrate.png"
)
const TALL_FLIP = preload(
	"res://assets/habitat/tall/tall_flip.png"
)

# ==================================================
# STATE
# ==================================================

var habitat_screen: Control

var tank_type: String = ""
var grid_size: Vector3i = LONG_SIZE

var is_open: bool = false
var is_flipped: bool = false
var has_substrate: bool = false

var current_layer: int = 0
var selected_cell := Vector3i(-1, -1, -1)

# ==================================================
# UI
# ==================================================

var tank_click_area: Button
var substrate_button: TextureButton
var flip_button: Button
var items_button: Button

var hint_label: Label
var layer_label: Label

var layer_up_button: Button
var layer_down_button: Button

var floor_grid: GridContainer

var substrate_dialog: ConfirmationDialog


# ==================================================
# INITIALIZATION
# ==================================================

func start(screen: Control) -> void:
	habitat_screen = screen

	set_anchors_and_offsets_preset(
		Control.PRESET_FULL_RECT
	)

	mouse_filter = Control.MOUSE_FILTER_IGNORE
	z_as_relative = false
	z_index = 25

	_create_ui()
	load_substrate()

	# First establish which tank and grid we're using.
	refresh()

	# Restore the last view after the grid is initialized.
	load_view_state()
	refresh()


# ==================================================
# CREATE UI
# ==================================================

func _create_ui() -> void:

	# Invisible click area over the tank itself.
	tank_click_area = _make_click_area(
		Rect2(128, 85, 1024, 550)
	)

	tank_click_area.pressed.connect(
		_on_tank_clicked
	)

	# Invisible buttons over the Flip and Items
	# artwork already present in the background.
	flip_button = _make_click_area(
		Rect2(312, 665, 195, 50)
	)

	flip_button.tooltip_text = (
		"Flip the enclosure"
	)

	flip_button.pressed.connect(
		_on_flip_pressed
	)

	items_button = _make_click_area(
		Rect2(772, 665, 196, 50)
	)

	items_button.tooltip_text = (
		"Habitat items"
	)

	items_button.pressed.connect(
		_on_items_pressed
	)

	
	# ==================================================
	# SUBSTRATE RESTOCK BUTTON
	# ==================================================

	# Use the exact same restock icon as the Shop.
	substrate_button = TextureButton.new()

	var restock_texture: Texture2D = preload(
		"res://assets/ui/restock.png"
	)

	substrate_button.texture_normal = restock_texture
	substrate_button.texture_hover = restock_texture
	substrate_button.texture_pressed = restock_texture

	substrate_button.ignore_texture_size = true
	substrate_button.size = Vector2(120, 120)

	# Center of the enclosure (1280 x 720 screen).
	substrate_button.position = Vector2(580, 300)

	substrate_button.focus_mode = Control.FOCUS_NONE

	substrate_button.mouse_default_cursor_shape = (
		Control.CURSOR_POINTING_HAND
	)

	substrate_button.tooltip_text = (
		"Fill enclosure with substrate for $20.00"
	)

	add_child(substrate_button)

	substrate_button.pressed.connect(
		_on_substrate_pressed
	)


	# Small instruction along the bottom.
	hint_label = Label.new()
	hint_label.position = Vector2(225, 606)
	hint_label.size = Vector2(830, 42)

	hint_label.horizontal_alignment = (
		HORIZONTAL_ALIGNMENT_CENTER
	)

	hint_label.add_theme_font_size_override(
		"font_size", 21
	)

	hint_label.add_theme_color_override(
		"font_color", Color("#ffe891")
	)

	hint_label.add_theme_color_override(
		"font_outline_color", Color.BLACK
	)

	hint_label.add_theme_constant_override(
		"outline_size", 5
	)

	hint_label.mouse_filter = (
		Control.MOUSE_FILTER_IGNORE
	)

	add_child(hint_label)

	# Grid: only visible while flipped.
	floor_grid = GridContainer.new()

	floor_grid.name = "HabitatFloorGrid"
	floor_grid.mouse_filter = Control.MOUSE_FILTER_PASS

	floor_grid.add_theme_constant_override(
		"h_separation", 0
	)

	floor_grid.add_theme_constant_override(
		"v_separation", 0
	)

	add_child(floor_grid)

	# Height layer controls.
	layer_label = Label.new()
	layer_label.size = Vector2(135, 32)
	layer_label.horizontal_alignment = (
		HORIZONTAL_ALIGNMENT_CENTER
	)

	layer_label.add_theme_font_size_override(
		"font_size", 19
	)

	layer_label.add_theme_color_override(
		"font_color", Color.WHITE
	)

	add_child(layer_label)

	layer_up_button = _make_layer_button("+")
	layer_up_button.pressed.connect(
		_change_layer.bind(1)
	)

	layer_down_button = _make_layer_button("-")
	layer_down_button.pressed.connect(
		_change_layer.bind(-1)
	)

	# Substrate confirmation.
	substrate_dialog = ConfirmationDialog.new()

	substrate_dialog.title = "Purchase Substrate"

	substrate_dialog.dialog_text = (
		"Fill this enclosure with substrate "
		+ "for $20.00?"
	)

	substrate_dialog.ok_button_text = "Buy for $20"

	substrate_dialog.add_to_group("clock_pause")
	add_child(substrate_dialog)

	substrate_dialog.confirmed.connect(
		_purchase_substrate
	)


func _make_click_area(area: Rect2) -> Button:
	var button := Button.new()

	button.position = area.position
	button.size = area.size
	button.flat = true
	button.focus_mode = Control.FOCUS_NONE

	button.mouse_default_cursor_shape = (
		Control.CURSOR_POINTING_HAND
	)

	add_child(button)
	return button


func _make_layer_button(message: String) -> Button:
	var button := Button.new()

	button.text = message
	button.size = Vector2(52, 42)
	button.focus_mode = Control.FOCUS_NONE

	button.add_theme_font_size_override(
		"font_size", 23
	)

	button.mouse_default_cursor_shape = (
		Control.CURSOR_POINTING_HAND
	)

	add_child(button)
	return button


# ==================================================
# REFRESH HABITAT
# ==================================================

func refresh() -> void:

	var request: Dictionary = (
		HabitatRequests.get_active_request()
	)

	var new_tank_type: String = str(
		habitat_screen.get("selected_tank")
	)

	var has_tank: bool = (
		not request.is_empty()
		and new_tank_type in ["long", "tall"]
	)

	visible = has_tank

	if not has_tank:
		return

	# New tank selected.
	if tank_type != new_tank_type:
		tank_type = new_tank_type

		grid_size = (
			LONG_SIZE
			if tank_type == "long"
			else TALL_SIZE
		)

		current_layer = 0
		selected_cell = Vector3i(-1, -1, -1)

		_setup_grid()

	# Hide the original selection buttons.
	habitat_screen.get_node("LongTankButton").hide()
	habitat_screen.get_node("TallTankButton").hide()

	var background: TextureRect = (
		habitat_screen.get_node("Background")
		as TextureRect
	)

	# ======================================
	# CHOOSE CORRECT ARTWORK
	# ======================================

	if is_flipped:
		background.texture = (
			LONG_FLIP
			if tank_type == "long"
			else TALL_FLIP
		)

	elif tank_type == "long":

		if has_substrate:
			background.texture = (
				LONG_OPEN_SUBSTRATE
				if is_open
				else LONG_CLOSED_SUBSTRATE
			)
		else:
			background.texture = (
				LONG_OPEN_EMPTY
				if is_open
				else LONG_CLOSED_EMPTY
			)

	else:

		if has_substrate:
			background.texture = (
				TALL_OPEN_SUBSTRATE
				if is_open
				else TALL_CLOSED_SUBSTRATE
			)
		else:
			background.texture = (
				TALL_OPEN_EMPTY
				if is_open
				else TALL_CLOSED_EMPTY
			)

	# ======================================
	# INTERACTIVE AREAS
	# ======================================

	if tank_type == "long":
		tank_click_area.position = Vector2(128, 85)
		tank_click_area.size = Vector2(1024, 550)
	else:
		tank_click_area.position = Vector2(394, 68)
		tank_click_area.size = Vector2(490, 580)

	# Center the restock icon inside either tank.
	substrate_button.position = (
		tank_click_area.position
		+ tank_click_area.size / 2.0
		- substrate_button.size / 2.0
	)

	tank_click_area.visible = not is_flipped

	substrate_button.visible = (
		is_open
		and not is_flipped
		and not has_substrate
	)

	flip_button.show()
	items_button.show()

	floor_grid.visible = is_flipped

	layer_label.visible = is_flipped
	layer_up_button.visible = is_flipped
	layer_down_button.visible = is_flipped

	# ======================================
	# INSTRUCTIONS
	# ======================================

	if is_flipped:
		_update_grid_ui()

	elif not is_open:
		hint_label.text = (
			"Click the tank to open its doors!"
			if not has_substrate
			else "Click the tank to open, or Flip to build!"
		)

	elif not has_substrate:
		hint_label.text = (
			"Click the yellow ! to add substrate."
		)

	else:
		hint_label.text = (
			"Ready to build! Click Flip to use the grid."
		)


# ==================================================
# OPEN / CLOSE ENCLOSURE
# ==================================================

func _on_tank_clicked() -> void:
	if is_flipped:
		return

	is_open = not is_open
	refresh()


# ==================================================
# SUBSTRATE
# ==================================================

func _on_substrate_pressed() -> void:
	if has_substrate or not is_open:
		return

	if MoneyManager.balance_cents < SUBSTRATE_COST_CENTS:
		TutorialGuide.show_message(
			habitat_screen,
			"Not Enough Money",
			"You need $20.00 to purchase substrate."
		)
		return

	substrate_dialog.popup_centered()


func _purchase_substrate() -> void:

	# Never charge twice.
	if has_substrate:
		return

	if not MoneyManager.spend(SUBSTRATE_COST_CENTS):
		TutorialGuide.show_message(
			habitat_screen,
			"Not Enough Money",
			"You don't have enough money for substrate."
		)
		return

	has_substrate = true
	save_substrate()

	# Keep the balance display up to date.
	habitat_screen.call("update_balance_label")

	refresh()

	TutorialGuide.show_message(
		habitat_screen,
		"Substrate Added!",
		"Your enclosure is ready for building!\n\n"
		+ "Click Flip at the bottom of the screen "
		+ "to view the placement grid."
	)


# ==================================================
# FLIP VIEW
# ==================================================

func _on_flip_pressed() -> void:

	if not has_substrate:
		TutorialGuide.show_message(
			habitat_screen,
			"Add Substrate First",
			"Open your enclosure and add substrate "
			+ "before building."
		)
		return

	is_flipped = not is_flipped
	refresh()


# ==================================================
# ITEMS
# ==================================================

func _on_items_pressed() -> void:

	if not has_substrate:
		TutorialGuide.show_message(
			habitat_screen,
			"Not Ready Yet",
			"Purchase substrate before adding items."
		)
		return

	TutorialGuide.show_message(
		habitat_screen,
		"Habitat Items",
		"Your enclosure is ready!\n\n"
		+ "Item selection and placement will be "
		+ "connected to the Flip grid next."
	)


# ==================================================
# CREATE GRID ON FLIPPED ARTWORK
# ==================================================

func _setup_grid() -> void:

	for child in floor_grid.get_children():
		floor_grid.remove_child(child)
		child.queue_free()

	var grid_area: Rect2

	if tank_type == "long":
		grid_area = Rect2(
			166, 140,
			948, 440
		)
	else:
		grid_area = Rect2(
			421, 140,
			440, 440
		)

	floor_grid.position = grid_area.position
	floor_grid.size = grid_area.size
	floor_grid.columns = grid_size.x

	var cell_size := Vector2(
		grid_area.size.x / float(grid_size.x),
		grid_area.size.y / float(grid_size.y)
	)

	for depth in range(grid_size.y):
		for width in range(grid_size.x):

			var cell := Button.new()

			cell.custom_minimum_size = cell_size
			cell.focus_mode = Control.FOCUS_NONE
			cell.mouse_default_cursor_shape = (
				Control.CURSOR_POINTING_HAND
			)

			cell.tooltip_text = (
				"Width %d, Depth %d"
				% [width + 1, depth + 1]
			)

			cell.pressed.connect(
				_select_cell.bind(width, depth)
			)

			floor_grid.add_child(cell)

	# Position the height controls beside the tank.
	var controls_x: float = (
		1150.0
		if tank_type == "long"
		else 920.0
	)

	layer_label.position = Vector2(
		controls_x - 40, 258
	)

	layer_up_button.position = Vector2(
		controls_x, 303
	)

	layer_down_button.position = Vector2(
		controls_x, 354
	)

	_update_grid_ui()


# ==================================================
# CELL SELECTION
# ==================================================

func _select_cell(width: int, depth: int) -> void:

	selected_cell = Vector3i(
		width,
		depth,
		current_layer
	)

	_update_grid_ui()


# ==================================================
# HEIGHT LAYERS
# ==================================================

func _change_layer(amount: int) -> void:

	current_layer = clampi(
		current_layer + amount,
		0,
		grid_size.z - 1
	)

	selected_cell = Vector3i(-1, -1, -1)

	_update_grid_ui()


func _update_grid_ui() -> void:

	layer_label.text = (
		"Layer %d/%d"
		% [current_layer + 1, grid_size.z]
	)

	layer_up_button.disabled = (
		current_layer >= grid_size.z - 1
	)

	layer_down_button.disabled = (
		current_layer <= 0
	)

	if selected_cell.x < 0:
		hint_label.text = (
			"Select a grid square to choose a position."
		)
	else:
		hint_label.text = (
			"Selected: Width %d, Depth %d, Height %d"
			% [
				selected_cell.x + 1,
				selected_cell.y + 1,
				selected_cell.z + 1
			]
		)

	_update_cell_styles()


# ==================================================
# TRANSPARENT GRID
# ==================================================

func _update_cell_styles() -> void:

	for index in range(floor_grid.get_child_count()):

		var cell: Button = (
			floor_grid.get_child(index) as Button
		)

		var width: int = index % grid_size.x
		var depth: int = int(index / grid_size.x)

		var chosen: bool = (
			selected_cell == Vector3i(
				width,
				depth,
				current_layer
			)
		)

		var style := StyleBoxFlat.new()

		# Mostly transparent so the handmade
		# tank artwork stays visible.
		style.bg_color = (
			Color(0.30, 0.90, 0.65, 0.40)
			if chosen
			else Color(1, 1, 1, 0.025)
		)

		style.border_color = Color(
			1, 1, 1, 0.28
		)

		style.set_border_width_all(1)

		cell.add_theme_stylebox_override(
			"normal", style
		)

		var hover_style: StyleBoxFlat = (
			style.duplicate() as StyleBoxFlat
		)

		hover_style.bg_color = (
			Color(0.30, 0.90, 0.65, 0.50)
			if chosen
			else Color(1, 1, 1, 0.17)
		)

		cell.add_theme_stylebox_override(
			"hover", hover_style
		)

		cell.add_theme_stylebox_override(
			"pressed", hover_style
		)


# ==================================================
# SAVE SUBSTRATE
# ==================================================

func _get_save_key() -> String:

	var request: Dictionary = (
		HabitatRequests.get_active_request()
	)

	return (
		"day_%d_substrate"
		% int(request.get("day", -1))
	)


func load_substrate() -> void:

	has_substrate = false

	var request: Dictionary = (
		HabitatRequests.get_active_request()
	)

	if request.is_empty():
		return

	var config := ConfigFile.new()

	if config.load(SAVE_PATH) == OK:
		has_substrate = bool(
			config.get_value(
				"habitat",
				_get_save_key(),
				false
			)
		)


func save_substrate() -> void:

	var config := ConfigFile.new()
	config.load(SAVE_PATH)

	config.set_value(
		"habitat",
		_get_save_key(),
		has_substrate
	)

	if config.save(SAVE_PATH) != OK:
		push_error(
			"Could not save habitat substrate!"
		)


# ==================================================
# REMEMBER LAST HABITAT VIEW
# ==================================================

func _get_view_save_key(setting: String) -> String:
	var request: Dictionary = (
		HabitatRequests.get_active_request()
	)

	var day: int = int(request.get("day", -1))

	return "day_%d_%s" % [day, setting]


# ==================================================
# SAVE CURRENT VIEW
# ==================================================

func save_view_state() -> void:

	if HabitatRequests.get_active_request().is_empty():
		return

	if tank_type == "":
		return

	var config := ConfigFile.new()
	config.load(SAVE_PATH)

	config.set_value(
		"habitat",
		_get_view_save_key("is_open"),
		is_open
	)

	config.set_value(
		"habitat",
		_get_view_save_key("is_flipped"),
		is_flipped
	)

	config.set_value(
		"habitat",
		_get_view_save_key("current_layer"),
		current_layer
	)

	config.set_value(
		"habitat",
		_get_view_save_key("selected_cell"),
		selected_cell
	)

	if config.save(SAVE_PATH) != OK:
		push_error("Could not save habitat view!")


# ==================================================
# LOAD LAST VIEW
# ==================================================

func load_view_state() -> void:

	is_open = false
	is_flipped = false
	current_layer = 0
	selected_cell = Vector3i(-1, -1, -1)

	if HabitatRequests.get_active_request().is_empty():
		return

	if tank_type == "":
		return

	var config := ConfigFile.new()

	if config.load(SAVE_PATH) != OK:
		return

	is_open = bool(
		config.get_value(
			"habitat",
			_get_view_save_key("is_open"),
			false
		)
	)

	is_flipped = bool(
		config.get_value(
			"habitat",
			_get_view_save_key("is_flipped"),
			false
		)
	)

	current_layer = int(
		config.get_value(
			"habitat",
			_get_view_save_key("current_layer"),
			0
		)
	)

	var saved_cell: Variant = config.get_value(
		"habitat",
		_get_view_save_key("selected_cell"),
		Vector3i(-1, -1, -1)
	)

	if saved_cell is Vector3i:
		selected_cell = saved_cell

	# Ensure the saved height exists in this tank.
	current_layer = clampi(
		current_layer,
		0,
		grid_size.z - 1
	)

	# Can't enter Flip mode without substrate.
	if not has_substrate:
		is_flipped = false

	# Ignore invalid saved grid coordinates.
	if (
		selected_cell.x < 0
		or selected_cell.x >= grid_size.x
		or selected_cell.y < 0
		or selected_cell.y >= grid_size.y
		or selected_cell.z != current_layer
	):
		selected_cell = Vector3i(-1, -1, -1)


# ==================================================
# AUTOMATICALLY SAVE WHEN LEAVING HABITAT
# ==================================================

func _exit_tree() -> void:
	save_view_state()
