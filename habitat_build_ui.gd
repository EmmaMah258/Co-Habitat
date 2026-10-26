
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
# PLACED HABITAT ITEMS
# ==================================================

var placed_items: Array[Dictionary] = []

# Reuse cropped item artwork instead of
# processing the PNG every time we redraw.
var placed_sprite_cache: Dictionary = {}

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

	
	load_view_state()
	load_placed_items()

	# If we came here from the item store,
	# automatically open the placement grid.
	var pending: Dictionary = (
		SceneManager.pending_habitat_item
	)

	var request: Dictionary = (
		HabitatRequests.get_active_request()
	)

	if not pending.is_empty():

		if (
			has_substrate
			and not request.is_empty()
			and int(pending.get("day", -1))
				== int(request.get("day", -2))
		):
			is_flipped = true
			current_layer = 0
			selected_cell = Vector3i(-1, -1, -1)
		else:
			SceneManager.pending_habitat_item.clear()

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
		
	queue_redraw()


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

	SceneManager.go_to("res://habitat_items.tscn")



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
# CELL SELECTION AND ITEM PLACEMENT
# ==================================================

func _select_cell(width: int, depth: int) -> void:

	selected_cell = Vector3i(
		width,
		depth,
		current_layer
	)

	_update_grid_ui()

	# If an item is waiting to be placed,
	# this click attempts the placement.
	if not SceneManager.pending_habitat_item.is_empty():
		_try_place_pending_item()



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
	queue_redraw()



# ==================================================
# TRANSPARENT GRID AND OCCUPIED CELLS
# ==================================================

func _update_cell_styles() -> void:

	for index in range(floor_grid.get_child_count()):

		var cell: Button = (
			floor_grid.get_child(index) as Button
		)

		var width: int = index % grid_size.x
		var depth: int = floori(
			float(index) / float(grid_size.x)
		)

		var position := Vector3i(
			width,
			depth,
			current_layer
		)

		var chosen: bool = (
			selected_cell == position
		)

		var occupied: bool = _cell_has_item(
			position
		)

		var style := StyleBoxFlat.new()

		# Selected = green.
		# Occupied = orange.
		# Empty = transparent.
		if chosen:
			style.bg_color = Color(
				0.30, 0.90, 0.65, 0.40
			)

		elif occupied:
			style.bg_color = Color(
				1.0, 0.62, 0.25, 0.45
			)

		else:
			style.bg_color = Color(
				1, 1, 1, 0.025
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
			if not occupied
			else Color(1.0, 0.62, 0.25, 0.60)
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
	
	
# ==================================================
# CHECK WHETHER TWO ITEM BOXES OVERLAP
# ==================================================

func _boxes_overlap(
	a_position: Vector3i,
	a_size: Vector3i,
	b_position: Vector3i,
	b_size: Vector3i
) -> bool:

	return (
		a_position.x < b_position.x + b_size.x
		and a_position.x + a_size.x > b_position.x

		and a_position.y < b_position.y + b_size.y
		and a_position.y + a_size.y > b_position.y

		and a_position.z < b_position.z + b_size.z
		and a_position.z + a_size.z > b_position.z
	)


# ==================================================
# CHECK IF AN ITEM FITS
# ==================================================

func _can_place_item(
	position: Vector3i,
	item_size: Vector3i
) -> bool:

	# Sizes must be positive.
	if (
		item_size.x <= 0
		or item_size.y <= 0
		or item_size.z <= 0
	):
		return false

	# Cannot extend outside the tank.
	if (
		position.x < 0
		or position.y < 0
		or position.z < 0
		or position.x + item_size.x > grid_size.x
		or position.y + item_size.y > grid_size.y
		or position.z + item_size.z > grid_size.z
	):
		return false

	# Cannot overlap another placed item.
	for placed in placed_items:

		var other_position: Vector3i = (
			placed.get("position", Vector3i.ZERO)
		)

		var other_size: Vector3i = (
			placed.get("size", Vector3i.ONE)
		)

		if _boxes_overlap(
			position,
			item_size,
			other_position,
			other_size
		):
			return false

	return true


# ==================================================
# PLACE THE PENDING ITEM
# ==================================================

func _try_place_pending_item() -> void:

	var item: Dictionary = (
		SceneManager.pending_habitat_item
	)

	if item.is_empty():
		return

	var request: Dictionary = (
		HabitatRequests.get_active_request()
	)

	if (
		request.is_empty()
		or int(request.get("day", -1))
			!= int(item.get("day", -2))
	):
		hint_label.text = "This habitat order changed!"
		SceneManager.pending_habitat_item.clear()
		return

	var filename: String = str(
		item.get("filename", "")
	)

	var variant: String = str(
		item.get("variant", "default")
	)

	var item_name: String = str(
		item.get("name", filename)
	)

	var item_size: Vector3i = (
		item.get("size", Vector3i.ONE)
	)

	# Check that the player still owns the item.
	if HabitatInventory.get_quantity(
		filename,
		variant
	) <= 0:
		hint_label.text = "You don't own this item!"
		SceneManager.pending_habitat_item.clear()
		return

	# Make sure the entire item fits.
	if not _can_place_item(
		selected_cell,
		item_size
	):
		hint_label.text = (
			"That item doesn't fit here! "
			+ "Choose another position."
		)

		_update_cell_styles()
		return

	# ==========================================
	# SAVE PLACEMENT
	# ==========================================

	var placement: Dictionary = {
		"filename": filename,
		"variant": variant,
		"name": item_name,
		"size": item_size,
		"position": selected_cell
	}

	placed_items.append(placement)

	if not save_placed_items():
		placed_items.pop_back()
		hint_label.text = "Could not save placement!"
		return

	# Only consume inventory after the placement
	# has been saved successfully.
	if not HabitatInventory.remove_item(
		filename,
		variant
	):
		placed_items.pop_back()
		save_placed_items()

		hint_label.text = "Could not update inventory!"
		return

	# ==========================================
	# FINISH PLACEMENT
	# ==========================================

	SceneManager.pending_habitat_item.clear()

	_update_grid_ui()

	hint_label.text = (
		item_name + " placed successfully!"
	)

	print(
		"Placed ",
		item_name,
		" (",
		variant,
		") at ",
		selected_cell
	)


# ==================================================
# SAVE PLACED HABITAT ITEMS
# ==================================================

func save_placed_items() -> bool:

	var request: Dictionary = (
		HabitatRequests.get_active_request()
	)

	if request.is_empty():
		return false

	var config := ConfigFile.new()
	config.load(SAVE_PATH)

	var save_key: String = (
		"day_%d_placed_items"
		% int(request.get("day", -1))
	)

	config.set_value(
		"habitat",
		save_key,
		placed_items
	)

	var error: Error = config.save(SAVE_PATH)

	if error != OK:
		push_error("Could not save placed habitat items!")
		return false

	return true


# ==================================================
# LOAD PLACED HABITAT ITEMS
# ==================================================

func load_placed_items() -> void:

	placed_items.clear()

	var request: Dictionary = (
		HabitatRequests.get_active_request()
	)

	if request.is_empty():
		return

	var config := ConfigFile.new()

	if config.load(SAVE_PATH) != OK:
		return

	var save_key: String = (
		"day_%d_placed_items"
		% int(request.get("day", -1))
	)

	var saved: Array = config.get_value(
		"habitat",
		save_key,
		[]
	)

	for entry in saved:
		if entry is Dictionary:
			placed_items.append(entry.duplicate(true))


# ==================================================
# CHECK IF A GRID CELL IS OCCUPIED
# ==================================================

func _cell_has_item(position: Vector3i) -> bool:

	for placed in placed_items:

		var origin: Vector3i = (
			placed.get("position", Vector3i.ZERO)
		)

		var item_size: Vector3i = (
			placed.get("size", Vector3i.ONE)
		)

		if (
			position.x >= origin.x
			and position.x < origin.x + item_size.x
			and position.y >= origin.y
			and position.y < origin.y + item_size.y
			and position.z >= origin.z
			and position.z < origin.z + item_size.z
		):
			return true

	return false


# ==================================================
# DRAW PLACED HABITAT ITEMS
# ==================================================

func _draw() -> void:

	if tank_type == "" or not has_substrate:
		return

	# Draw items farther back first.
	var ordered_items: Array[Dictionary] = []

	for placed in placed_items:
		ordered_items.append(placed)

	ordered_items.sort_custom(_sort_placed_items)

	for item in ordered_items:

		var position: Vector3i = item.get(
			"position", Vector3i.ZERO
		)

		var item_size: Vector3i = item.get(
			"size", Vector3i.ONE
		)

		# In Flip view, show items whose occupied
		# volume intersects the selected height layer.
		if is_flipped:
			if (
				current_layer < position.z
				or current_layer >= position.z + item_size.z
			):
				continue

		var texture: Texture2D = _get_placed_sprite(
			str(item.get("filename", "")),
			str(item.get("variant", "default")),
			is_flipped
		)

		if texture == null:
			continue

		var target: Rect2

		if is_flipped:
			target = _get_top_item_rect(
				position, item_size
			)
		else:
			target = _get_front_item_rect(
				position, item_size
			)

		var fitted: Rect2 = _fit_item_sprite(
			texture,
			target,
			not is_flipped
		)

		# Slight transparency behind closed doors.
		var tint := Color.WHITE

		if not is_flipped and not is_open:
			tint.a = 0.75

		draw_texture_rect(
			texture,
			fitted,
			false,
			tint
		)


# ==================================================
# BACK-TO-FRONT DRAW ORDER
# ==================================================

func _sort_placed_items(
	a: Dictionary,
	b: Dictionary
) -> bool:

	var pos_a: Vector3i = a.get(
		"position", Vector3i.ZERO
	)

	var pos_b: Vector3i = b.get(
		"position", Vector3i.ZERO
	)

	if pos_a.y != pos_b.y:
		return pos_a.y < pos_b.y

	return pos_a.z < pos_b.z


# ==================================================
# GET CORRECT ARTWORK VIEW AND COLOR
# ==================================================

func _get_placed_sprite(
	filename: String,
	variant: String,
	top_view: bool
) -> Texture2D:

	if filename.is_empty():
		return null

	var view_name: String = (
		"top" if top_view else "front"
	)

	var cache_key: String = (
		filename + "|" + variant + "|" + view_name
	)

	if placed_sprite_cache.has(cache_key):
		return placed_sprite_cache[cache_key]

	var path: String = (
		"res://assets/habitat/items/" + filename
	)

	var source: Texture2D = load(path) as Texture2D

	if source == null:
		push_warning("Missing item artwork: " + path)
		return null

	var image: Image = source.get_image()

	# Sprite sheet:
	# Left half = front view
	# Right half = top view
	var crop_x: int = 640 if top_view else 0
	var crop_y: int = 0
	var crop_height: int = 720

	# ==========================================
	# FOUR-COLOR BOUND BRANCH
	# ==========================================

	if filename == "stick_bound.png":

		match variant:
			"pink":
				crop_y = 175
				crop_height = 175

			"orange":
				crop_y = 350
				crop_height = 170

			"blue":
				crop_y = 520
				crop_height = 200

			_:
				crop_y = 0
				crop_height = 175

	# ==========================================
	# TWO-COLOR PLANTS
	# ==========================================

	elif filename in [
		"plant_flower.png",
		"plant_stalk.png",
		"plant_heart.png",
		"plant_vines.png"
	]:

		crop_height = 360

		if filename == "plant_flower.png":
			crop_y = 360 if variant == "purple" else 0

		elif filename == "plant_stalk.png":
			crop_y = 360 if variant == "orange" else 0

		else:
			crop_y = 360 if variant == "purple" else 0

	# ==========================================
	# MISTING SYSTEM SPECIAL CASE
	# ==========================================

	var crop_area := Rect2i(
		crop_x,
		crop_y,
		640,
		crop_height
	)

	# The mister has additional drawings on
	# its sheet. Use the main tank/controller views.
	if filename == "bowl_mister.png":

		if top_view:
			crop_area = Rect2i(
				1020, 285, 260, 210
			)
		else:
			crop_area = Rect2i(
				0, 295, 225, 200
			)

	# ==========================================
	# EXTRACT ARTWORK
	# ==========================================

	var cropped: Image = image.get_region(
		crop_area
	)

	# Remove empty transparent space.
	var used_area: Rect2i = cropped.get_used_rect()

	if not used_area.has_area():
		return null

	cropped = cropped.get_region(
		used_area
	)

	var result: Texture2D = (
		ImageTexture.create_from_image(cropped)
	)

	placed_sprite_cache[cache_key] = result

	return result


# ==================================================
# POSITION ITEM IN FLIPPED VIEW
# ==================================================

func _get_top_item_rect(
	position: Vector3i,
	item_size: Vector3i
) -> Rect2:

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

	var cell_width: float = (
		grid_area.size.x / float(grid_size.x)
	)

	var cell_depth: float = (
		grid_area.size.y / float(grid_size.y)
	)

	return Rect2(
		grid_area.position.x
			+ position.x * cell_width,
		grid_area.position.y
			+ position.y * cell_depth,
		item_size.x * cell_width,
		item_size.y * cell_depth
	)


# ==================================================
# POSITION ITEM IN FRONT VIEW
# ==================================================

func _get_front_item_rect(
	position: Vector3i,
	item_size: Vector3i
) -> Rect2:

	var left_x: float
	var tank_width: float
	var floor_y: float
	var depth_step: float
	var height_step: float

	if tank_type == "long":

		left_x = 158.0
		tank_width = 964.0

		floor_y = 405.0
		depth_step = 27.0
		height_step = 60.0

	else:

		left_x = 422.0
		tank_width = 438.0

		floor_y = 516.0
		depth_step = 17.0
		height_step = 43.0

	var cell_width: float = (
		tank_width / float(grid_size.x)
	)

	# Items in the front rows appear slightly
	# lower than those farther back.
	var front_depth: int = (
		position.y + item_size.y - 1
	)

	var bottom_y: float = (
		floor_y
		+ float(front_depth) * depth_step
		- float(position.z) * height_step
	)

	var sprite_height: float = (
		float(item_size.z) * height_step
	)

	return Rect2(
		left_x + position.x * cell_width,
		bottom_y - sprite_height,
		item_size.x * cell_width,
		sprite_height
	)


# ==================================================
# FIT SPRITE INSIDE ITS PLACEMENT AREA
# ==================================================

func _fit_item_sprite(
	texture: Texture2D,
	area: Rect2,
	bottom_align: bool
) -> Rect2:

	var source_size: Vector2 = texture.get_size()

	if source_size.x <= 0 or source_size.y <= 0:
		return area

	# Small margins around the item.
	var available_size: Vector2 = (
		area.size - Vector2(6, 6)
	)

	var scale_factor: float = minf(
		available_size.x / source_size.x,
		available_size.y / source_size.y
	)

	var final_size: Vector2 = (
		source_size * scale_factor
	)

	var draw_x: float = (
		area.position.x
		+ (area.size.x - final_size.x) / 2.0
	)

	var draw_y: float

	if bottom_align:
		draw_y = (
			area.position.y
			+ area.size.y
			- final_size.y
		)
	else:
		draw_y = (
			area.position.y
			+ (area.size.y - final_size.y) / 2.0
		)

	return Rect2(
		Vector2(draw_x, draw_y),
		final_size
	)
