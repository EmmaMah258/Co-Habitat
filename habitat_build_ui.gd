
extends Control

# ==================================================
# HABITAT BUILDER
# Width x Depth x Height
# ==================================================

const LONG_SIZE := Vector3i(8, 4, 4)
const TALL_SIZE := Vector3i(4, 4, 6)

var SAVE_PATH: String:
	get:
		return SaveManager.path("habitat_state.cfg")

const SUBSTRATE_COST_CENTS: int = 2000

const DAY0_OPEN_TANK_CARDS: Array[Dictionary] = [
	{
		"icon": "res://assets/ui/hint.png",
		"title": "Open the habitat",
		"text": "Tap the glass to open the tank."
	}
]

const DAY0_ADD_SUBSTRATE_CARDS: Array[Dictionary] = [
	{
		"icon": "res://assets/ui/restock.png",
		"title": "Add substrate",
		"text": "Tap the red ! to add substrate."
	}
]

const DAY0_FLIP_CARDS: Array[Dictionary] = [
	{
		"icon": "res://assets/ui/Habitat/Flip_Selected.png",
		"title": "Flip your habitat",
		"text": "Tap Flip at the bottom of the screen to open the building grid."
	}
]

const DAY0_ITEMS_CARDS: Array[Dictionary] = [
	{
		"icon": "res://assets/ui/Habitat/Items_Selected.png",
		"title": "Choose your decorations",
		"text": "Tap Items to shop for habitat supplies. Use Inventory for items you already own."
	}
]

const DAY0_PLACE_HIDE_CARDS: Array[Dictionary] = [
	{
		"icon": "res://assets/ui/Notes/clueButtons/hide_clue_discovered.png",
		"title": "Place your hide",
		"text": "Tap a valid empty spot on the grid to place your hide. You can select it later to move it or return it to Inventory!"
	}
]


const DAY0_FIRST_HIDE_DONE_CARDS: Array[Dictionary] = [
	{
		"icon": "res://assets/ui/Notes/clueButtons/hide_clue_discovered.png",
		"title": "One hide down!",
		"text": "Toni needs two ground hides to feel safe and secure. You've placed your first one!"
	},
	{
		"icon": "res://assets/ui/Notes/clueButtons/hide_clue.png",
		"title": "Add another hide",
		"text": "Try purchasing or placing one more ground hide. You can use the same kind or choose something different!"
	}
]

const DAY0_CHECK_BUILD_CARDS: Array[Dictionary] = [
	{
		"icon": "res://assets/ui/Notes/clueButtons/hide_clue_discovered.png",
		"title": "Two hides placed!",
		"text": "Great job! Toni now has two ground hides to help him feel safe and secure."
	},
	{
		"icon": "res://assets/ui/hint.png",
		"title": "Check your progress",
		"text": "Tap Check Build to see how well your habitat meets Toni's needs and the customer's wants. You can keep decorating and check again!"
	}
]

const FIRST_CHECK_BUILD_CARDS: Array[Dictionary] = [
	{
		"icon": "res://assets/ui/care_icons.png",
		"icon_region": Rect2(211, 230, 243, 244),
		"title": "WANT - Customer Happiness",
		"text": "Review the customer's budget, habitat value, and preferred style."
	},
	{
		"icon": "res://assets/ui/care_icons.png",
		"icon_region": Rect2(515, 230, 243, 244),
		"title": "NEED - Animal Happiness",
		"text": "See which care requirements are met or missing. If you see ???, visit Notes to discover that clue!"
	},
	{
		"icon": "res://assets/ui/care_icons.png",
		"icon_region": Rect2(819, 230, 243, 244),
		"title": "STYLE - Design Appeal",
		"text": "Get decorating tips! Your style score and final grade stay hidden until you submit."
	}
]

const FIRST_HABITAT_DEADLINE_CARDS: Array[Dictionary] = [
	{
		"icon": "res://assets/ui/Notes/clueButtons/hide_clue_discovered.png",
		"title": "No Need to Rush!",
		"text": "You don't have to submit a habitat the day you receive it! Keep helping customers to discover more clues before finishing."
	},
	{
		"icon": "res://assets/ui/next_day.png",
		"title": "You Have 3 Days!",
		"text": "The day you accept an order counts as Day 1. If it's unfinished at the end of the third day, it will be submitted automatically!"
	}
]

const HABITAT_ITEMS_SCRIPT = preload(
	"res://habitat_items.gd"
)
const HABITAT_CHECK_POPUP = preload(
	"res://habitat_check_popup.gd"
)

var check_habitat_button: Button
var submit_order_button: Button
var inventory_button: Button
var inventory_popup: PopupPanel
var inventory_rows: VBoxContainer
var view_side_label: Label
var layer_preview_panel: Panel
var layer_preview_segments: Array[ColorRect] = []

var return_all_button: Button
var return_all_dialog: ConfirmationDialog

# If the player chooses "Place All",
# keep feeding the next copy back into placement.
var batch_place_template: Dictionary = {}
var batch_place_remaining: int = 0

# ==================================================
# SPECIAL PLACEMENT RULES
# ==================================================

const VERTICAL_ONLY_BRANCHES: Array[String] = [
	"stick_rope.png",
	"stick_tallBrown.png",
	"stick_tallGray.png",
	"stick_vines.png"
]

const SUCTION_ITEMS: Array[String] = [
	"bowl_gecko.png",
	"heat_thermostat.png",
	"decor_hangingPlantGreen.png",
	"decor_orchid.png",
	"decor_stickyPlant_OB.png"
]

const ROOF_ITEMS: Array[String] = [
	"heat_light.png",
	"heat_uvb.png"
]

# ==================================================
# HABITAT ARTWORK
# ==================================================

const LONG_OPEN_DOORS: Texture2D = preload(
	"res://assets/habitat/long/open_doors.png"
)

const TALL_OPEN_DOORS: Texture2D = preload(
	"res://assets/habitat/tall/open_doors.png"
)

const LONG_CLOSED_EMPTY = preload(
	"res://assets/habitat/long/long_closed.png"
)
const LONG_OPEN_EMPTY = preload(
	"res://assets/habitat/long/long_open_empty.png"
)
const LONG_OPEN_SUBSTRATE = preload(
	"res://assets/habitat/long/long_open_substrate.png"
)
const LONG_FLIP = preload(
	"res://assets/habitat/long/long_flip.png"
)

const TALL_CLOSED_EMPTY = preload(
	"res://assets/habitat/tall/tall_closed.png"
)
const TALL_OPEN_EMPTY = preload(
	"res://assets/habitat/tall/tall_open_empty.png"
)
const TALL_OPEN_SUBSTRATE = preload(
	"res://assets/habitat/tall/tall_open_substrate.png"
)
const TALL_FLIP = preload(
	"res://assets/habitat/tall/tall_flip.png"
)

const CREAM_BACKGROUND: Texture2D = preload(
	"res://assets/backgrounds/background_cream.png"
)

const TABLE_BACKGROUND: Texture2D = preload(
	"res://assets/backgrounds/background_table.png"
)

const MISTER_ART: Texture2D = preload(
	"res://assets/habitat/items/bowl_mister.png"
)

# ==================================================
# STATE
# ==================================================

var habitat_screen: Control
var habitat_table_layer: TextureRect
var habitat_art_layer: TextureRect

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
# -1 means we haven't selected a placed item.
var selected_placed_item_index: int = -1

# Reuse cropped item artwork instead of
# processing the PNG every time we redraw.
var placed_sprite_cache: Dictionary = {}

# A grade-screen thumbnail must never save over
# the real habitat builder's current view.
var grade_preview_only: bool = false

# ==================================================
# UI
# ==================================================

var tank_click_area: Button
var substrate_button: TextureButton
var flip_button: Button
var items_button: Button
var flip_hover_image: TextureRect
var items_hover_image: TextureRect

var hint_label: Label
var _last_hint_text: String = ""
var layer_label: Label

var layer_up_button: Button
var layer_down_button: Button
var return_item_button: Button
var cancel_placement_button: Button

# ==================================================
# ITEM PLACEMENT PREVIEW
# ==================================================

var preview_button: Button

var preview_enabled: bool = true

var preview_cell := Vector3i(-1, -1, -1)

var drag_start_cell := Vector3i(-1, -1, -1)
var drag_start_item_index: int = -1

var floor_grid: GridContainer

var substrate_dialog: ConfirmationDialog


# ==================================================
# INITIALIZATION
# ==================================================

func start(screen: Control) -> void:
	habitat_screen = screen
	_create_habitat_art_layer()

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
			# Open the grid without resetting the
			# height layer we loaded from the save.
			is_flipped = true
			selected_cell = Vector3i(-1, -1, -1)

		else:
			SceneManager.pending_habitat_item.clear()

	refresh()

	call_deferred("_show_day0_open_tank_popup")
	call_deferred("_show_day0_flip_popup")
	call_deferred("_show_day0_items_popup")
	call_deferred("_show_day0_place_hide_popup")
	call_deferred("_show_day0_check_build_popup")

# ==================================================
# COMPACT HABITAT NOTIFICATIONS
# ==================================================

func _process(_delta: float) -> void:
	if not is_instance_valid(hint_label):
		return

	# Only resize when the message changes.
	if hint_label.text == _last_hint_text:
		return

	_last_hint_text = hint_label.text
	_resize_hint_label()


func _resize_hint_label() -> void:
	if not is_instance_valid(hint_label):
		return

	if hint_label.text.is_empty():
		return

	var font: Font = hint_label.get_theme_font("font")
	var font_size: int = hint_label.get_theme_font_size(
		"font_size"
	)

	var style: StyleBox = hint_label.get_theme_stylebox(
		"normal"
	)

	# Stop Godot from automatically changing the
	# label height when its width changes.
	# We'll handle line wrapping ourselves.
	hint_label.autowrap_mode = TextServer.AUTOWRAP_OFF

	var padding_x: float = (
		style.get_content_margin(SIDE_LEFT)
		+ style.get_content_margin(SIDE_RIGHT)
	)

	var padding_y: float = (
		style.get_content_margin(SIDE_TOP)
		+ style.get_content_margin(SIDE_BOTTOM)
	)

	# Start with the original message.
	var message: String = hint_label.text.replace(
		"\n", " "
	)

	# Manually wrap messages that are too long.
	var max_text_width: float = 600.0

	var lines: PackedStringArray = []
	var current_line: String = ""

	for word in message.split(" ", false):

		var candidate: String = (
			word
			if current_line.is_empty()
			else current_line + " " + word
		)

		var candidate_width: float = font.get_string_size(
			candidate,
			HORIZONTAL_ALIGNMENT_LEFT,
			-1,
			font_size
		).x

		if (
			not current_line.is_empty()
			and candidate_width > max_text_width
		):
			lines.append(current_line)
			current_line = word
		else:
			current_line = candidate

	if not current_line.is_empty():
		lines.append(current_line)

	var wrapped_text: String = "\n".join(lines)

	# Apply our own line breaks instead of autowrap.
	hint_label.text = wrapped_text

	# Remember the final text so _process()
	# doesn't resize it again unnecessarily.
	_last_hint_text = wrapped_text

	# Measure the finished text.
	var text_size: Vector2 = font.get_multiline_string_size(
		wrapped_text,
		HORIZONTAL_ALIGNMENT_LEFT,
		-1,
		font_size
	)

	var box_width: float = clampf(
		text_size.x + padding_x + 16.0,
		200.0,
		680.0
	)

	var box_height: float = maxf(
		34.0,
		text_size.y + padding_y + 6.0
	)

	# Apply a consistent size.
	hint_label.size = Vector2(
		ceilf(box_width),
		ceilf(box_height)
	)

	# Center above the bottom gray bar.
	# Move notifications down 10 pixels.
	hint_label.position = Vector2(
		640.0 - hint_label.size.x / 2.0,
		648.0 - hint_label.size.y
	)

# ==================================================
# SEPARATE HABITAT ARTWORK LAYERS
# ==================================================

func _create_habitat_art_layer() -> void:
	if (
		is_instance_valid(habitat_table_layer)
		and is_instance_valid(habitat_art_layer)
	):
		return

	var background: TextureRect = (
		habitat_screen.get_node("Background") as TextureRect
	)

	background.size = Vector2(1280, 720)
	background.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	background.stretch_mode = TextureRect.STRETCH_SCALE

	habitat_table_layer = TextureRect.new()
	habitat_table_layer.name = "HabitatTableLayer"
	habitat_table_layer.position = Vector2.ZERO
	habitat_table_layer.size = Vector2(1280, 720)
	habitat_table_layer.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	habitat_table_layer.stretch_mode = TextureRect.STRETCH_SCALE
	habitat_table_layer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	background.add_child(habitat_table_layer)

	habitat_art_layer = TextureRect.new()
	habitat_art_layer.name = "HabitatArtworkLayer"
	habitat_art_layer.position = Vector2.ZERO
	habitat_art_layer.size = Vector2(1280, 720)
	habitat_art_layer.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	habitat_art_layer.stretch_mode = TextureRect.STRETCH_SCALE
	habitat_art_layer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	background.add_child(habitat_art_layer)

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

	# Selected artwork for the Flip button.
	flip_hover_image = _make_button_hover(
		preload("res://assets/ui/Habitat/Flip_Selected.png")
	)

	# Selected artwork for the Items button.
	# Small horizontal correction to align with the
	# artwork in habitat_interface.png.
	items_hover_image = _make_button_hover(
		preload("res://assets/ui/Habitat/Items_Selected.png"),
		Vector2(23, 0)
	)

	flip_button.mouse_entered.connect(
		flip_hover_image.show
	)

	flip_button.mouse_exited.connect(
		flip_hover_image.hide
	)

	items_button.mouse_entered.connect(
		items_hover_image.show
	)

	items_button.mouse_exited.connect(
		items_hover_image.hide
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


	# Compact cream notification card.
	hint_label = Label.new()
	hint_label.position = Vector2(440, 612)
	hint_label.size = Vector2(400, 40)

	TutorialGuide.style_objective_label(hint_label)

	# Compact padding for Habitat Builder messages.
	var hint_style: StyleBoxFlat = (
		hint_label.get_theme_stylebox("normal").duplicate()
		as StyleBoxFlat
	)

	hint_style.content_margin_left = 12.0
	hint_style.content_margin_right = 12.0
	hint_style.content_margin_top = 4.0
	hint_style.content_margin_bottom = 4.0

	hint_label.add_theme_stylebox_override(
		"normal", hint_style
	)

	hint_label.add_theme_font_size_override(
		"font_size", 16
	)

	add_child(hint_label)

	# View label at the top of the habitat.
	view_side_label = Label.new()
	view_side_label.position = Vector2(540, 72)
	view_side_label.size = Vector2(200, 36)
	view_side_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	view_side_label.add_theme_font_size_override("font_size", 24)
	view_side_label.add_theme_color_override("font_color", Color("#FFE6B3"))
	view_side_label.add_theme_color_override("font_outline_color", Color("#29201C"))
	view_side_label.add_theme_constant_override("outline_size", 4)
	view_side_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(view_side_label)
	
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
		"font_size", 17
	)

	layer_label.add_theme_color_override(
		"font_color", Color("#FFE6B3")
	)

	layer_label.add_theme_color_override(
		"font_outline_color", Color("#29201C")
	)

	layer_label.add_theme_constant_override(
		"outline_size", 3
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

	layer_preview_panel = Panel.new()
	layer_preview_panel.size = Vector2(82, 124)
	layer_preview_panel.mouse_filter = Control.MOUSE_FILTER_PASS

	var preview_style := StyleBoxFlat.new()
	preview_style.bg_color = Color(0, 0, 0, 0.18)
	preview_style.border_color = Color("#29201C")
	preview_style.set_border_width_all(3)
	preview_style.set_corner_radius_all(8)
	layer_preview_panel.add_theme_stylebox_override("panel", preview_style)

	add_child(layer_preview_panel)
	
	# Return an already-placed item to inventory.
	return_item_button = Button.new()

	return_item_button.text = "Return Item"
	return_item_button.size = Vector2(124, 46)

	return_item_button.tooltip_text = (
		"Remove the selected item and return it to inventory."
	)

	# Give Return Item the golden accent.
	habitat_screen.call(
		"style_habitat_action_button",
		return_item_button,
		true
	)

	return_item_button.visible = false

	add_child(return_item_button)

	return_item_button.pressed.connect(
		_return_selected_item
	)

	# Cancel an item waiting to be placed.
	cancel_placement_button = Button.new()

	cancel_placement_button.text = "Put Away"
	cancel_placement_button.size = Vector2(124, 46)

	cancel_placement_button.tooltip_text = (
		"Cancel placement and keep this item in inventory."
	)

	habitat_screen.call(
		"style_habitat_action_button",
		cancel_placement_button,
		true
	)

	cancel_placement_button.visible = false

	add_child(cancel_placement_button)

	cancel_placement_button.pressed.connect(
		_cancel_pending_placement
	)

	# ==================================================
	# PREVIEW BUTTON
	# ==================================================

	preview_button = Button.new()
	preview_button.text = "Preview: ON"
	preview_button.size = Vector2(124, 46)

	preview_button.tooltip_text = (
		"Show or hide the item before placing it."
	)

	habitat_screen.call(
		"style_habitat_action_button",
		preview_button,
		true
	)

	preview_button.visible = false
	add_child(preview_button)

	preview_button.pressed.connect(
		_toggle_item_preview
	)

	# Open owned-item inventory directly from the builder.
	inventory_button = Button.new()
	inventory_button.text = "Inventory"
	inventory_button.size = Vector2(124, 46)
	inventory_button.tooltip_text = (
		"View owned items and place them directly."
	)

	habitat_screen.call(
		"style_habitat_action_button",
		inventory_button
	)

	inventory_button.visible = false
	add_child(inventory_button)

	inventory_button.pressed.connect(
		_open_inventory_popup
	)

	_create_inventory_popup()

	# The ONLY Check Habitat button. It is visible on the flipped grid.
	check_habitat_button = Button.new()
	check_habitat_button.name = "CheckHabitatButton"
	check_habitat_button.text = "Check Build"
	check_habitat_button.size = Vector2(124, 46)
	check_habitat_button.tooltip_text = (
		"Preview your Want and Need scores without submitting."
	)
	habitat_screen.call(
		"style_habitat_action_button", check_habitat_button, true
	)
	# Keep Check Build above the habitat interface.
	check_habitat_button.z_as_relative = false
	check_habitat_button.z_index = 60

	check_habitat_button.visible = false
	add_child(check_habitat_button)

	check_habitat_button.pressed.connect(
		_on_check_habitat_pressed
	)
	
	# ==================================================
	# SUBMIT ORDER - FLIPPED HABITAT ONLY
	# ==================================================

	submit_order_button = Button.new()
	submit_order_button.name = "SubmitOrderButton"
	submit_order_button.text = "Submit Order"
	submit_order_button.size = Vector2(124, 46)

	submit_order_button.tooltip_text = (
		"Finish this habitat and receive your final grade."
	)

	# False = white/cream instead of yellow.
	habitat_screen.call(
		"style_habitat_action_button",
		submit_order_button,
		false
	)

	submit_order_button.z_as_relative = false
	submit_order_button.z_index = 60
	submit_order_button.visible = false

	add_child(submit_order_button)

	submit_order_button.pressed.connect(
		Callable(habitat_screen, "_ask_to_submit_order")
	)


	# ==================================================
	# RETURN ALL ITEMS BUTTON
	# ==================================================

	return_all_button = Button.new()
	return_all_button.text = "Return All"
	return_all_button.size = Vector2(124, 46)

	return_all_button.tooltip_text = (
		"Return every placed item to inventory."
	)

	habitat_screen.call(
		"style_habitat_action_button",
		return_all_button,
		true
	)

	return_all_button.visible = false
	add_child(return_all_button)

	return_all_button.pressed.connect(
		_confirm_return_all
	)

	# ==================================================
	# RETURN ALL CONFIRMATION
	# ==================================================

	return_all_dialog = ConfirmationDialog.new()

	return_all_dialog.title = "Return All Items?"
	return_all_dialog.ok_button_text = "Return All"

	return_all_dialog.add_to_group("clock_pause")
	add_child(return_all_dialog)

	return_all_dialog.confirmed.connect(
		_return_all_items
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

func _make_button_hover(
	texture: Texture2D,
	offset: Vector2 = Vector2.ZERO
) -> TextureRect:

	var hover := TextureRect.new()

	hover.texture = texture
	hover.position = offset
	hover.size = Vector2(1280, 720)

	hover.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	hover.mouse_filter = Control.MOUSE_FILTER_IGNORE

	hover.hide()

	# Draw over the interface artwork, without blocking clicks.
	habitat_screen.get_node("HabitatInterface").add_child(hover)

	return hover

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
	button.size = Vector2(58, 46)

	habitat_screen.call(
		"style_habitat_action_button",
		button
	)

	button.add_theme_font_size_override(
		"font_size", 24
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
		selected_placed_item_index = -1
		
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

	# Bottom layer.
	background.texture = CREAM_BACKGROUND

	# Middle background layer.
	habitat_table_layer.texture = TABLE_BACKGROUND

	# We do not want the table behind the flipped view.
	habitat_table_layer.visible = not is_flipped

	# Front tank layer.
	if is_flipped:
		habitat_art_layer.texture = (
			LONG_FLIP
			if tank_type == "long"
			else TALL_FLIP
		)

	elif tank_type == "long":
		habitat_art_layer.texture = (
			LONG_OPEN_SUBSTRATE
			if has_substrate
			else LONG_OPEN_EMPTY
		)

	else:
		habitat_art_layer.texture = (
			TALL_OPEN_SUBSTRATE
			if has_substrate
			else TALL_OPEN_EMPTY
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

	view_side_label.visible = true
	view_side_label.text = (
		"Back Wall" if is_flipped else ""
	)

	layer_label.visible = is_flipped
	layer_up_button.visible = is_flipped
	layer_down_button.visible = is_flipped
	return_item_button.visible = (
		is_flipped
		and selected_placed_item_index >= 0
		and selected_placed_item_index < placed_items.size()
	)
	
	cancel_placement_button.visible = (
		is_flipped
		and not SceneManager.pending_habitat_item.is_empty()
	)
	
	preview_button.visible = (
		is_flipped
		and (
			not SceneManager.pending_habitat_item.is_empty()
			or selected_placed_item_index >= 0
		)
	)

	# Only show Check Habitat and Inventory in the flipped builder.
	check_habitat_button.visible = is_flipped
	submit_order_button.visible = is_flipped
	inventory_button.visible = is_flipped
	layer_preview_panel.visible = is_flipped

	return_all_button.visible = (
		is_flipped
		and not placed_items.is_empty()
	)

	# ======================================
	# INSTRUCTIONS
	# ======================================

	if is_flipped:
		_update_grid_ui()
	else:
		hint_label.hide()
		
	queue_redraw()

func _is_day0_habitat_tutorial() -> bool:
	var request: Dictionary = HabitatRequests.get_active_request()

	return (
		not request.is_empty()
		and int(request.get("day", -1)) == 0
	)

func _retry_after_popup_closes(callback: Callable) -> bool:
	if not is_instance_valid(habitat_screen):
		return false

	var active_popup: Node = habitat_screen.get_node_or_null(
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
	
func _show_day0_open_tank_popup() -> void:
	if not _is_day0_habitat_tutorial():
		return

	# Only show after choosing an enclosure.
	if not visible or tank_type not in ["long", "tall"]:
		return

	# Only before opening the tank or adding substrate.
	if is_open or is_flipped or has_substrate:
		return

	if _retry_after_popup_closes(
		Callable(self, "_show_day0_open_tank_popup")
	):
		return
		
	TutorialGuide.show_once_any_day_visual(
		habitat_screen,
		"day0_open_tank_popup_v2",
		"Let's Build Toni's Habitat!",
		DAY0_OPEN_TANK_CARDS
	)
	
func _show_day0_add_substrate_popup() -> void:
	if not _is_day0_habitat_tutorial():
		return

	if not is_open or has_substrate or is_flipped:
		return

	if _retry_after_popup_closes(
		Callable(self, "_show_day0_add_substrate_popup")
	):
		return
		
	TutorialGuide.show_once_any_day_visual(
		habitat_screen,
		"day0_add_substrate_popup_v1",
		"Add Substrate",
		DAY0_ADD_SUBSTRATE_CARDS
	)
	
func _show_day0_flip_popup() -> void:
	if not _is_day0_habitat_tutorial():
		return

	if not has_substrate or is_flipped:
		return

	if _retry_after_popup_closes(
		Callable(self, "_show_day0_flip_popup")
	):
		return
		
	TutorialGuide.show_once_any_day_visual(
		habitat_screen,
		"day0_flip_tutorial_v1",
		"Substrate Added!",
		DAY0_FLIP_CARDS
	)

func _show_day0_items_popup() -> void:
	if not _is_day0_habitat_tutorial():
		return

	if not visible or not has_substrate or not is_flipped:
		return

	if _retry_after_popup_closes(
		Callable(self, "_show_day0_items_popup")
	):
		return
		
	TutorialGuide.show_once_any_day_visual(
		habitat_screen,
		"day0_items_tutorial_v1",
		"Time to Decorate!",
		DAY0_ITEMS_CARDS
	)

# ==================================================
# DAY 0 - FIRST HIDE PLACEMENT TUTORIAL
# ==================================================

func _is_toni_ground_hide(filename: String) -> bool:
	return (
		filename.begins_with("hide_")
		and filename != "hide_sky.png"
	)


func _count_toni_ground_hides() -> int:
	var count: int = 0

	for item in placed_items:
		if _is_toni_ground_hide(
			str(item.get("filename", ""))
		):
			count += 1

	return count


# Wait for an existing tutorial popup to close.
func _retry_hide_tutorial_when_free(
	callback: Callable
) -> bool:
	if not is_instance_valid(habitat_screen):
		return false

	var active_popup: Node = (
		habitat_screen.get_node_or_null(
			"TutorialVisualCard"
		)
	)

	if active_popup == null:
		return false

	if not active_popup.tree_exited.is_connected(callback):
		active_popup.tree_exited.connect(
			callback,
			CONNECT_ONE_SHOT | CONNECT_DEFERRED
		)

	return true


# STEP 1: Explain how to place the first hide.
func _show_day0_place_hide_popup() -> void:
	if not _is_day0_habitat_tutorial():
		return

	if not visible or not is_flipped:
		return

	# Only teach this before the first ground hide.
	if _count_toni_ground_hides() != 0:
		return

	var pending: Dictionary = (
		SceneManager.pending_habitat_item
	)

	if pending.is_empty():
		return

	if not _is_toni_ground_hide(
		str(pending.get("filename", ""))
	):
		return

	if _retry_hide_tutorial_when_free(
		Callable(self, "_show_day0_place_hide_popup")
	):
		return

	TutorialGuide.show_once_any_day_visual(
		habitat_screen,
		"day0_place_first_hide_v1",
		"Place Your First Hide!",
		DAY0_PLACE_HIDE_CARDS
	)


# STEP 2: Celebrate a successful first placement.
func _show_day0_first_hide_done_popup() -> void:
	if not _is_day0_habitat_tutorial():
		return

	if not visible or not is_flipped:
		return

	# This must be the first successfully placed hide.
	if _count_toni_ground_hides() != 1:
		return

	if _retry_hide_tutorial_when_free(
		Callable(self, "_show_day0_first_hide_done_popup")
	):
		return

	TutorialGuide.show_once_any_day_visual(
		habitat_screen,
		"day0_first_hide_placed_v1",
		"Great Job!",
		DAY0_FIRST_HIDE_DONE_CARDS
	)

# ==================================================
# DAY 0 - TWO HIDES PLACED
# ==================================================

func _show_day0_check_build_popup() -> void:
	if not _is_day0_habitat_tutorial():
		return

	if not visible or not is_flipped:
		return

	# Wait until two ground hides are placed.
	if _count_toni_ground_hides() < 2:
		return

	# Wait until any existing popup closes.
	if _retry_hide_tutorial_when_free(
		Callable(self, "_show_day0_check_build_popup")
	):
		return

	TutorialGuide.show_once_any_day_visual(
		habitat_screen,
		"day0_two_hides_check_build_v1",
		"Great Job!",
		DAY0_CHECK_BUILD_CARDS,
		"Check Build is just a preview. It won't submit your habitat!"
	)

# ==================================================
# OPEN / CLOSE ENCLOSURE
# ==================================================


func _on_tank_clicked() -> void:
	if is_flipped:
		return

	# Toggle the enclosure doors.
	is_open = not is_open

	# Play the same click when opening or closing.
	SoundPlayer.play_habitat_click()

	refresh()

	if is_open and not has_substrate:
		call_deferred("_show_day0_add_substrate_popup")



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

	SoundPlayer.play_button()

	TutorialGuide.show_confirmation(
		habitat_screen,
		"Purchase Substrate?",
		"Fill this enclosure with substrate for $20.00?",
		"Buy for $20",
		Callable(self, "_purchase_substrate"),
		"res://assets/ui/buy.png"
	)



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

	# Play only when substrate was successfully purchased and added.
	SoundPlayer.play_substrate_dirt()


	# Keep the balance display up to date.
	habitat_screen.call("update_balance_label")

	refresh()

	# Show the Day 0 Flip tutorial after purchasing substrate.
	call_deferred("_show_day0_flip_popup")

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

	SoundPlayer.play_button()

	is_flipped = not is_flipped
	refresh()

	if is_flipped:
		call_deferred("_show_day0_items_popup")

# ==================================================
# CHECK HABITAT (POPUP ONLY - NO SUBMISSION)
# ==================================================
func _on_check_habitat_pressed() -> void:
	if not is_flipped:
		return

	if not is_instance_valid(habitat_screen):
		return

	var order: Dictionary = (
		HabitatRequests.get_active_request()
	)

	if order.is_empty():
		return

	# Prevent overlapping popups.
	if (
		habitat_screen.has_node("HabitatCheckPopup")
		or habitat_screen.has_node("TutorialVisualCard")
	):
		return

	SoundPlayer.play_button()

	var tutorial_opened: bool = (
		TutorialGuide.show_once_any_day_visual(
			habitat_screen,
			"first_check_build_tutorial_v1",
			"Understanding Check Build",
			FIRST_CHECK_BUILD_CARDS,
			"Check Build is only a preview. You can keep decorating!",
			Callable(),
			"Let's Check!"
		)
	)

	if tutorial_opened:
		# Wait until the tutorial is FULLY removed.
		# Then immediately open Check Build.
		var tutorial_popup: Node = (
			habitat_screen.get_node_or_null(
				"TutorialVisualCard"
			)
		)

		if tutorial_popup != null:
			tutorial_popup.tree_exited.connect(
				Callable(self, "_open_check_build_results"),
				CONNECT_DEFERRED | CONNECT_ONE_SHOT
			)

		return

	# Tutorial already seen: open Check Build directly.
	_open_check_build_results()


# ==================================================
# DAY 0 - HABITAT DEADLINE TUTORIAL
# ==================================================

func _show_day0_deadline_tutorial() -> void:
	if not is_inside_tree():
		return

	if not is_instance_valid(habitat_screen):
		return

	# Only show during Toni's Day 0 order.
	if not _is_day0_habitat_tutorial():
		return

	if not is_flipped:
		return

	# Wait for any other tutorial to close.
	if _retry_after_popup_closes(
		Callable(self, "_show_day0_deadline_tutorial")
	):
		return


	# Calculate Toni's remaining days,
	# including the current day.
	var order: Dictionary = (
		HabitatRequests.get_active_request()
	)

	var order_day: int = int(order.get("day", 0))
	var current_day: int = GameClock.get_day()

	var days_remaining: int = maxi(
		0,
		3 - (current_day - order_day)
	)

	var day_word: String = (
		"day" if days_remaining == 1 else "days"
	)

	var deadline_message: String = (
		"You have %d %s left to finish Toni's habitat!"
		% [days_remaining, day_word]
	)

	TutorialGuide.show_once_any_day_visual(
		habitat_screen,
		"day0_habitat_deadline_tutorial_v1",
		"Habitat Deadlines!",
		FIRST_HABITAT_DEADLINE_CARDS,
		deadline_message,
		Callable(),
		"Got it!"
	)



func _open_check_build_results() -> void:
	if not is_inside_tree() or not is_flipped:
		return

	if not is_instance_valid(habitat_screen):
		return

	# Don't overlap existing popups.
	if (
		habitat_screen.has_node("TutorialVisualCard")
		or habitat_screen.has_node("HabitatCheckPopup")
	):
		return

	var order: Dictionary = (
		HabitatRequests.get_active_request()
	)

	if order.is_empty():
		return

	var popup: CanvasLayer = HABITAT_CHECK_POPUP.new()
	popup.name = "HabitatCheckPopup"

	habitat_screen.add_child(popup)

	# Day 0: Show the deadline tutorial AFTER
	# the player closes the Check Build results.
	if _is_day0_habitat_tutorial():
		popup.tree_exited.connect(
			Callable(self, "_show_day0_deadline_tutorial"),
			CONNECT_DEFERRED | CONNECT_ONE_SHOT
		)

	popup.open_for_order(order)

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

	SoundPlayer.play_button()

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

	# ==================================================
	# RIGHT-SIDE BUILDER CONTROLS
	# ==================================================

	var panel_x: float = (
		1144.0
		if tank_type == "long"
		else 936.0
	)

	# Yellow Check Build button on top.
	check_habitat_button.position = (
		Vector2(10, 445)
		if tank_type == "long"
		else Vector2(245, 445)
	)

	# White Submit Order button directly underneath.
	submit_order_button.position = (
		Vector2(10, 505)
		if tank_type == "long"
		else Vector2(245, 505)
	)

	# Height label.
	layer_label.position = Vector2(
		panel_x, 250.0
	)

	layer_label.size = Vector2(124, 30)

	# Little layer preview above the buttons.
	layer_preview_panel.position = Vector2(
		panel_x + 20.0, 118.0
	)
	_rebuild_layer_preview()

	# Side-by-side layer buttons.
	layer_up_button.position = Vector2(
		panel_x, 290.0
	)

	layer_down_button.position = Vector2(
		panel_x + 66.0, 290.0
	)

	# Return Item underneath.
	return_item_button.position = Vector2(
		panel_x, 365.0
	)

	# Both buttons share the same location, but
	# only one is visible at a time.
	cancel_placement_button.position = (
		return_item_button.position
	)

	inventory_button.position = Vector2(
		panel_x,
		425.0
	)

	# Return All underneath Inventory.
	return_all_button.position = Vector2(
		panel_x,
		485.0
	)
	
	# Preview button below Return All.
	preview_button.position = Vector2(
		panel_x,
		545.0
	)
	
	_update_grid_ui()


func _rebuild_layer_preview() -> void:

	for child in layer_preview_panel.get_children():
		layer_preview_panel.remove_child(child)
		child.queue_free()

	layer_preview_segments.clear()

	var container := VBoxContainer.new()
	container.position = Vector2(12, 10)
	container.size = Vector2(58, 96)

	container.add_theme_constant_override(
		"separation", 3
	)

	container.mouse_filter = Control.MOUSE_FILTER_PASS
	layer_preview_panel.add_child(container)

	# Show layers from top to bottom.
	for layer_index in range(grid_size.z - 1, -1, -1):

		var segment := ColorRect.new()

		segment.custom_minimum_size = Vector2(58, 1)
		segment.size_flags_vertical = (
			Control.SIZE_EXPAND_FILL
		)

		# Allow the player to tap each layer.
		segment.mouse_filter = Control.MOUSE_FILTER_STOP

		segment.mouse_default_cursor_shape = (
			Control.CURSOR_POINTING_HAND
		)

		segment.tooltip_text = (
			"Select Layer %d" % (layer_index + 1)
		)

		segment.gui_input.connect(
			_on_layer_preview_input.bind(layer_index)
		)

		container.add_child(segment)
		layer_preview_segments.append(segment)

	# Substrate strip at the bottom.
	var substrate_strip := ColorRect.new()
	substrate_strip.position = Vector2(12, 108)
	substrate_strip.size = Vector2(58, 6)
	substrate_strip.color = Color("#8D5A34")
	substrate_strip.mouse_filter = (
		Control.MOUSE_FILTER_IGNORE
	)

	layer_preview_panel.add_child(substrate_strip)

	_update_layer_preview()


# ==================================================
# CLICK OR TAP A LAYER
# ==================================================

func _on_layer_preview_input(
	event: InputEvent,
	layer_index: int
) -> void:

	if not is_flipped:
		return

	var was_pressed: bool = false

	# Mouse input on desktop.
	if event is InputEventMouseButton:

		was_pressed = (
			event.button_index == MOUSE_BUTTON_LEFT
			and event.pressed
		)

	# Touchscreen input on iPad.
	elif event is InputEventScreenTouch:
		was_pressed = event.pressed

	if not was_pressed:
		return

	current_layer = clampi(
		layer_index,
		0,
		grid_size.z - 1
	)

	selected_cell = Vector3i(-1, -1, -1)

	_update_grid_ui()

	_update_preview_hover(
		get_viewport().get_mouse_position()
	)


func _update_layer_preview() -> void:

	if not is_instance_valid(layer_preview_panel):
		return

	for index in range(layer_preview_segments.size()):
		var segment: ColorRect = layer_preview_segments[index]
		var layer_number: int = grid_size.z - 1 - index

		segment.color = (
			Color("#F5CE86")
			if layer_number == current_layer
			else Color(1, 1, 1, 0.18)
		)

# ==================================================
# CELL SELECTION AND ITEM PLACEMENT
# ==================================================

func _select_cell(width: int, depth: int) -> void:

	selected_cell = Vector3i(width, depth, current_layer)

	# Placing a purchased item takes priority over moving one.
	if not SceneManager.pending_habitat_item.is_empty():
		selected_placed_item_index = -1
		_update_grid_ui()
		_try_place_pending_item()
		return

	var clicked_item_index: int = _find_placed_item_at_cell(
		selected_cell
	)

	if selected_placed_item_index >= 0:

		var selected_item: Dictionary = placed_items[
			selected_placed_item_index
		]

		var old_origin: Vector3i = selected_item.get(
			"position", Vector3i.ZERO
		)

		# Click a different item to select it instead.
		if (
			clicked_item_index >= 0
			and clicked_item_index != selected_placed_item_index
		):
			selected_placed_item_index = clicked_item_index

			SoundPlayer.play_item_pickup()

			_update_grid_ui()
			return


		# Click the item's original square to deselect it.
		if selected_cell == old_origin:
			selected_placed_item_index = -1
			_update_grid_ui()
			return

		# Move the selected item.
		_try_move_selected_item(selected_cell)
		return

	# No existing selection: select an occupied item.
	if clicked_item_index >= 0:
		selected_placed_item_index = clicked_item_index

		SoundPlayer.play_item_pickup()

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
	
	_update_preview_hover(
		get_viewport().get_mouse_position()
	)

func _update_grid_ui() -> void:

	layer_label.text = (
		"LAYER %d / %d"
		% [current_layer + 1, grid_size.z]
	)

	layer_up_button.disabled = (
		current_layer >= grid_size.z - 1
	)

	layer_down_button.disabled = (
		current_layer <= 0
	)

	var has_selected_item: bool = (
		selected_placed_item_index >= 0
		and selected_placed_item_index < placed_items.size()
	)

	return_item_button.visible = (
		is_flipped and has_selected_item
	)
	
	cancel_placement_button.visible = (
		is_flipped
		and not SceneManager.pending_habitat_item.is_empty()
	)
	
	preview_button.visible = (
		is_flipped
		and (
			not SceneManager.pending_habitat_item.is_empty()
			or selected_placed_item_index >= 0
		)
	)

	check_habitat_button.visible = is_flipped
	submit_order_button.visible = is_flipped
	inventory_button.visible = is_flipped
	layer_preview_panel.visible = is_flipped

	return_all_button.visible = (
		is_flipped
		and not placed_items.is_empty()
	)

	if has_selected_item:
		hint_label.show()

		var item: Dictionary = placed_items[
			selected_placed_item_index
		]

		hint_label.text = (
			"%s selected! Click a square to move, or Return Item."
			% str(item.get("name", "item"))
		)

	elif not SceneManager.pending_habitat_item.is_empty():
		hint_label.show()

		hint_label.text = (
			"Click a grid square to place your new item."
		)

	elif selected_cell.x < 0:
		hint_label.hide()

	else:
		hint_label.show()
		hint_label.text = (
			"Selected: Width %d, Depth %d, Height %d"
			% [
				selected_cell.x + 1,
				selected_cell.y + 1,
				selected_cell.z + 1
			]
		)

	_update_cell_styles()
	_update_layer_preview()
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

		var grid_cell := Vector3i(
			width,
			depth,
			current_layer
		)

		var chosen: bool = (
			selected_cell == grid_cell
		)

		var clicked_item_index: int = (
			_find_placed_item_at_cell(grid_cell)
		)

		var occupied: bool = (
			clicked_item_index >= 0
		)

		var part_of_selected_item: bool = (
			occupied
			and clicked_item_index == selected_placed_item_index
		)

		var style := StyleBoxFlat.new()

		# Blue = selected item.
		# Green = selected empty cell.
		# Orange = other occupied cell.

		if part_of_selected_item:
			style.bg_color = Color(
				0.30, 0.68, 1.0, 0.62
			)

		elif chosen:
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

		if part_of_selected_item:
			hover_style.bg_color = Color(
				0.30, 0.68, 1.0, 0.80
			)

		elif occupied:
			hover_style.bg_color = Color(
				1.0, 0.62, 0.25, 0.60
			)

		else:
			hover_style.bg_color = Color(
				0.30, 0.90, 0.65, 0.50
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
	if not grade_preview_only:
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
# FORMAT GRID COORDINATES
# ==================================================

func _format_grid_span(first: int, last: int) -> String:

	# Convert internal 0-based positions to
	# the 1-based coordinates shown to players.
	if first == last:
		return str(first + 1)

	return "%d-%d" % [
		first + 1,
		last + 1
	]

# ==================================================
# SPECIAL ITEM POSITION ADJUSTMENTS
# ==================================================

func _adjust_special_item_position(
	filename: String,
	cell: Vector3i,
	item_size: Vector3i
) -> Vector3i:

	# ==========================================
	# SKY HIDE: TOP TWO LAYERS
	# BOTH TANKS
	# ==========================================

	if filename == "hide_sky.png":

		var bottom_layer: int = grid_size.z - 2

		if cell.z >= bottom_layer:
			return Vector3i(
				cell.x,
				cell.y,
				bottom_layer
			)

	# ==========================================
	# MISTING SYSTEM: LAYER 5 OR 6
	# TALL TANK ONLY
	# ==========================================

	if (
		tank_type == "tall"
		and filename == "bowl_mister.png"
	):

		if cell.z == 4 or cell.z == 5:
			return Vector3i(
				cell.x,
				cell.y,
				4
			)

	# ==========================================
	# HANGING ITEMS: TOP LAYER PLACEMENT
	# BOTH TANKS
	# ==========================================

	var hanging_decorations: Array[String] = [
		"decor_hangingPlantGreen.png",
		"decor_orchid.png",
		"decor_stickyPlant_OB.png"
	]

	# Keep all existing tall-tank suction behavior.
	# Extend top-layer placement to hanging
	# decorations in the long tank.
	var can_adjust_hanging: bool = (
		filename in SUCTION_ITEMS
		and (
			tank_type == "tall"
			or filename in hanging_decorations
		)
	)

	if can_adjust_hanging:

		# Highest valid starting layer.
		var highest_start: int = (
			grid_size.z - item_size.z
		)

		# Clicking too high automatically lowers
		# the item so it fits beneath the roof.
		if (
			highest_start >= 0
			and cell.z > highest_start
		):
			return Vector3i(
				cell.x,
				cell.y,
				highest_start
			)

	return cell

# ==================================================
# CHECK ALL HABITAT PLACEMENT RULES
# ==================================================


func _get_placement_issue(
	filename: String,
	cell_origin: Vector3i,
	item_size: Vector3i,
	ignore_item_index: int = -1
) -> String:

	# ==========================================
	# SKY HIDE: TOP TWO LAYERS
	# ==========================================

	if filename == "hide_sky.png":

		var bottom_layer: int = grid_size.z - 2

		if cell_origin.z != bottom_layer:
			return (
				"Sky Hide must hang from the top! "
				+ "Use Layer %d or %d."
				% [bottom_layer + 1, bottom_layer + 2]
			)

	# ==========================================
	# MISTING SYSTEM: ONE FIXED POSITION
	# ==========================================

	if filename == "bowl_mister.png":

		if tank_type != "tall":
			return "The Misting System requires a tall enclosure!"

		# W1, D1, Layer 5 (zero-based coordinates).
		var mister_position := Vector3i(0, 0, 4)

		if cell_origin != mister_position:
			return (
				"The Misting System must be mounted "
				+ "at Width 1, Depth 1, Layer 5!"
			)

		# Only one Misting System per habitat.
		for index in range(placed_items.size()):

			if index == ignore_item_index:
				continue

			var placed: Dictionary = placed_items[index]

			if str(placed.get("filename", "")) == "bowl_mister.png":
				return (
					"Only one Misting System "
					+ "is allowed per habitat!"
				)

	# ==========================================
	# VERTICAL ENCLOSURE BRANCHES
	# ==========================================

	if filename in VERTICAL_ONLY_BRANCHES:

		if tank_type != "tall":
			return (
				"This branch can only be placed "
				+ "in a tall enclosure!"
			)

	# ==========================================
	# SUCTION ITEMS: BACK WALL ONLY
	# ==========================================

	if filename in SUCTION_ITEMS:

		if cell_origin.y != 0:
			return (
				"This item needs the back wall! "
				+ "Place it on Depth 1."
			)

	# ==========================================
	# HEAT AND UVB LIGHTS: CEILING ONLY
	# ==========================================

	if filename in ROOF_ITEMS:

		var top_layer: int = (
			grid_size.z - item_size.z
		)

		if cell_origin.z != top_layer:
			return (
				"This light must attach to the ceiling! "
				+ "Use Layer %d."
				% [top_layer + 1]
			)

	# ==========================================
	# ORDINARY ITEMS: FLOOR ONLY
	# ==========================================

	elif cell_origin.z > 0:

		var can_place_above_floor: bool = (
			filename in VERTICAL_ONLY_BRANCHES
			or filename in SUCTION_ITEMS
			or filename == "hide_sky.png"
			or filename == "bowl_mister.png"
		)

		if not can_place_above_floor:
			return (
				"This item must start on Layer 1!"
			)

	# ==========================================
	# EXISTING COLLISION AND BOUNDARY CHECKS
	# ==========================================

	return _get_placement_problem(
		cell_origin,
		item_size,
		ignore_item_index
	)
	
# ==================================================
# EXPLAIN WHY AN ITEM CANNOT BE PLACED
# ==================================================

func _get_placement_problem(
	cell_origin: Vector3i,
	item_size: Vector3i,
	ignore_item_index: int = -1
) -> String:

	if (
		item_size.x <= 0
		or item_size.y <= 0
		or item_size.z <= 0
	):
		return "This item has an invalid size."

	# Check tank boundaries.
	if (
		cell_origin.x < 0
		or cell_origin.x + item_size.x > grid_size.x
	):
		return "Outside tank! Needs Width %s (maximum %d)." % [
			_format_grid_span(
				cell_origin.x,
				cell_origin.x + item_size.x - 1
			),
			grid_size.x
		]

	if (
		cell_origin.y < 0
		or cell_origin.y + item_size.y > grid_size.y
	):
		return "Outside tank! Needs Depth %s (maximum %d)." % [
			_format_grid_span(
				cell_origin.y,
				cell_origin.y + item_size.y - 1
			),
			grid_size.y
		]

	if (
		cell_origin.z < 0
		or cell_origin.z + item_size.z > grid_size.z
	):
		return "Outside tank! Needs Height %s (maximum %d)." % [
			_format_grid_span(
				cell_origin.z,
				cell_origin.z + item_size.z - 1
			),
			grid_size.z
		]

	# Check each already-placed item.
	for index in range(placed_items.size()):

		# Ignore the item we're currently moving.
		if index == ignore_item_index:
			continue

		var placed: Dictionary = placed_items[index]

		var other_origin: Vector3i = placed.get(
			"position",
			Vector3i.ZERO
		)

		var other_size: Vector3i = placed.get(
			"size",
			Vector3i.ONE
		)

		if not _boxes_overlap(
			cell_origin,
			item_size,
			other_origin,
			other_size
		):
			continue

		# Find the exact overlapping cells.
		var overlap_start := Vector3i(
			maxi(cell_origin.x, other_origin.x),
			maxi(cell_origin.y, other_origin.y),
			maxi(cell_origin.z, other_origin.z)
		)

		var overlap_end := Vector3i(
			mini(
				cell_origin.x + item_size.x - 1,
				other_origin.x + other_size.x - 1
			),
			mini(
				cell_origin.y + item_size.y - 1,
				other_origin.y + other_size.y - 1
			),
			mini(
				cell_origin.z + item_size.z - 1,
				other_origin.z + other_size.z - 1
			)
		)

		var blocking_name: String = str(
			placed.get("name", "Another item")
		)

		return "%s blocks W%s, D%s, H%s." % [
			blocking_name,
			_format_grid_span(
				overlap_start.x,
				overlap_end.x
			),
			_format_grid_span(
				overlap_start.y,
				overlap_end.y
			),
			_format_grid_span(
				overlap_start.z,
				overlap_end.z
			)
		]

	# Empty string means the placement is valid.
	return ""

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

	# Automatically adjust special item placement.
	selected_cell = _adjust_special_item_position(
		filename,
		selected_cell,
		item_size
	)


	# Explain exactly why placement fails.
	var placement_problem: String = (
		_get_placement_issue(
			filename,
			selected_cell,
			item_size
		)
	)

	if not placement_problem.is_empty():

		# Play an error sound when placement is invalid.
		SoundPlayer.play_clue_locked()

		_update_cell_styles()

		hint_label.text = placement_problem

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

	# Placement and inventory update succeeded!
	SoundPlayer.play_item_place()

	SceneManager.pending_habitat_item.clear()


	# Clear the selected square after placement.
	selected_placed_item_index = -1
	selected_cell = Vector3i(-1, -1, -1)

	if (
		not batch_place_template.is_empty()
		and batch_place_remaining > 0
		and HabitatInventory.get_quantity(
			filename, variant
		) > 0
	):

		# Queue the next owned copy.
		SceneManager.pending_habitat_item = (
			batch_place_template.duplicate(true)
		)

		batch_place_remaining -= 1

		_update_grid_ui()

		hint_label.text = (
			"%s placed! %d more to place."
			% [
				item_name,
				batch_place_remaining + 1
			]
		)

	else:

		batch_place_template.clear()
		batch_place_remaining = 0

		_update_grid_ui()

		hint_label.text = (
			item_name + " placed successfully!"
		)

	# Day 0: Advance only after the first ground hide
	# has been saved and removed from inventory.
	if (
		_is_day0_habitat_tutorial()
		and _is_toni_ground_hide(filename)
		and _count_toni_ground_hides() == 1
	):
		call_deferred(
			"_show_day0_first_hide_done_popup"
		)
	
	# Day 0: Introduce Check Build after two hides.
	if (
		_is_day0_habitat_tutorial()
		and _is_toni_ground_hide(filename)
		and _count_toni_ground_hides() >= 2
	):
		call_deferred(
			"_show_day0_check_build_popup"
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
# FIND AN EXISTING ITEM AT A GRID CELL
# ==================================================

func _find_placed_item_at_cell(cell: Vector3i) -> int:

	for index in range(placed_items.size() - 1, -1, -1):

		var item: Dictionary = placed_items[index]

		var origin: Vector3i = item.get(
			"position", Vector3i.ZERO
		)

		var item_size: Vector3i = item.get(
			"size", Vector3i.ONE
		)

		if _boxes_overlap(
			cell,
			Vector3i.ONE,
			origin,
			item_size
		):
			return index

	return -1


# ==================================================
# MOVE A PLACED ITEM
# ==================================================

func _try_move_selected_item(destination: Vector3i) -> void:

	var index: int = selected_placed_item_index

	if index < 0 or index >= placed_items.size():
		selected_placed_item_index = -1
		_update_grid_ui()
		return

	var original: Dictionary = (
		placed_items[index].duplicate(true)
	)

	var item_size: Vector3i = original.get(
		"size", Vector3i.ONE
	)

	# Apply special positioning rules when moving items.
	destination = _adjust_special_item_position(
		str(original.get("filename", "")),
		destination,
		item_size
	)


	var placement_problem: String = (
		_get_placement_issue(
			str(original.get("filename", "")),
			destination,
			item_size,
			index
		)
	)

	if not placement_problem.is_empty():

		# Play an error sound when the move is invalid.
		SoundPlayer.play_clue_locked()

		_update_grid_ui()

		hint_label.text = placement_problem

		return


	var moved: Dictionary = original.duplicate(true)

	moved["position"] = destination

	placed_items[index] = moved

	# Save the new position.
	if not save_placed_items():

		placed_items[index] = original

		_update_grid_ui()

		hint_label.text = "Could not save the move!"
		return

	# The move was saved successfully.
	SoundPlayer.play_item_place()

	# Move completed! Deselect the item automatically.
	selected_placed_item_index = -1
	selected_cell = Vector3i(-1, -1, -1)

	_update_grid_ui()

	hint_label.text = (
		"%s moved successfully!"
		% str(moved.get("name", "Item"))
	)

	hint_label.show()


# ==================================================
# RETURN A PLACED ITEM TO INVENTORY
# ==================================================

func _return_selected_item() -> void:

	var index: int = selected_placed_item_index

	if index < 0 or index >= placed_items.size():
		return

	var item: Dictionary = (
		placed_items[index].duplicate(true)
	)

	var filename: String = str(
		item.get("filename", "")
	)

	var variant: String = str(
		item.get("variant", "default")
	)

	# Give back the exact item and color.
	if not HabitatInventory.add_item(
		filename,
		variant
	):
		hint_label.text = (
			"Could not restore item to inventory!"
		)
		return

	# Remove it from the tank.
	placed_items.remove_at(index)

	if not save_placed_items():

		# Undo changes if saving fails.
		placed_items.insert(index, item)

		if not HabitatInventory.remove_item(
			filename,
			variant
		):
			push_error(
				"Could not roll back returned item inventory!"
			)

		_update_grid_ui()

		hint_label.text = (
			"Could not save the returned item!"
		)
		return

	selected_placed_item_index = -1
	selected_cell = Vector3i(-1, -1, -1)

	SoundPlayer.play_item_pickup()

	_update_grid_ui()


	hint_label.text = (
		"%s returned to inventory!"
		% str(item.get("name", "Item"))
	)
	
# ==================================================
# CONFIRM RETURN ALL
# ==================================================


func _confirm_return_all() -> void:

	if placed_items.is_empty():
		return

	var message: String = (
		"Return all %d placed items to inventory?\n\n"
		+ "You will keep every purchased item "
		+ "and color.\n\n"
		+ "Your substrate will stay in the tank."
	) % placed_items.size()

	TutorialGuide.show_confirmation(
		habitat_screen,
		"Return All Items?",
		message,
		"Return All",
		Callable(self, "_return_all_items"),
		"res://assets/ui/Habitat/Items_Selected.png"
	)



# ==================================================
# RETURN ALL ITEMS TO INVENTORY
# ==================================================

func _return_all_items() -> void:

	if placed_items.is_empty():
		return

	# Backups in case saving fails.
	var previous_inventory: Dictionary = (
		HabitatInventory.quantities.duplicate(true)
	)

	var previous_placements: Array[Dictionary] = []

	for placed in placed_items:
		previous_placements.append(
			placed.duplicate(true)
		)

	# ==========================================
	# RESTORE EACH ITEM AND ITS COLOR
	# ==========================================

	for placed in previous_placements:

		var filename: String = str(
			placed.get("filename", "")
		)

		var variant: String = str(
			placed.get("variant", "default")
		)

		if filename.is_empty() or variant.is_empty():
			HabitatInventory.quantities = previous_inventory
			hint_label.text = "Cannot return an invalid item!"
			return

		var key: String = filename + "|" + variant

		var owned: int = int(
			HabitatInventory.quantities.get(key, 0)
		)

		HabitatInventory.quantities[key] = owned + 1

	# Save inventory first.
	if not HabitatInventory.save_data():

		HabitatInventory.quantities = previous_inventory

		hint_label.text = (
			"Could not save inventory! Nothing was returned."
		)

		return

	# ==========================================
	# EMPTY THE HABITAT
	# ==========================================

	placed_items.clear()

	if not save_placed_items():

		# Restore placements if saving failed.
		for placed in previous_placements:
			placed_items.append(placed)

		# Roll back inventory too.
		HabitatInventory.quantities = previous_inventory

		if not HabitatInventory.save_data():
			push_error(
				"Return All rollback failed! "
				+ "Inventory save may be inconsistent."
			)

		_update_grid_ui()

		hint_label.text = (
			"Could not save the empty habitat!"
		)

		return

	# ==========================================
	# SUCCESS!
	# ==========================================

	HabitatInventory.inventory_changed.emit()

	var returned_count: int = (
		previous_placements.size()
	)

	selected_placed_item_index = -1
	selected_cell = Vector3i(-1, -1, -1)

	# Cancel any unfinished Place All operation.
	SceneManager.pending_habitat_item.clear()
	batch_place_template.clear()
	batch_place_remaining = 0

	_update_grid_ui()

	hint_label.text = (
		"Returned %d items to inventory!"
		% returned_count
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
	selected_placed_item_index = -1
	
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
# DRAW PLACED HABITAT ITEMS
# ==================================================

func _draw() -> void:

	if tank_type == "":
		return

	# Even an empty enclosure needs closed doors.
	if not has_substrate:
		_draw_closed_doors()
		_draw_open_doors()
		return

	# Draw items farther back first.
	var ordered_items: Array[Dictionary] = []

	for placed in placed_items:
		ordered_items.append(placed)

	ordered_items.sort_custom(_sort_placed_items)

	for item in ordered_items:

		var item_origin: Vector3i = item.get(
			"position", Vector3i.ZERO
		)

		var item_size: Vector3i = item.get(
			"size", Vector3i.ONE
		)

		var filename: String = str(
			item.get("filename", "")
		)

		# In Flip view, show items whose occupied
		# volume intersects the selected height layer.
		if is_flipped:
			if (
				current_layer < item_origin.z
				or current_layer >= item_origin.z + item_size.z
			):
				continue
		
		
		# ==================================================
		# MISTING SYSTEM: ORIGINAL FRONT-VIEW ARTWORK
		# ==================================================

		if not is_flipped and filename == "bowl_mister.png":

			var mister_art: Texture2D = preload(
				"res://assets/habitat/items/bowl_mister.png"
			)

			# The turquoise mister is already positioned
			# correctly in the original 1280x720 PNG.
			#
			# Source and destination rectangles are
			# identical, so it keeps its exact original
			# position and pixel size.

			var mister_region := Rect2(
				420, 80,
				190, 140
			)

			draw_texture_rect_region(
				mister_art,
				mister_region,
				mister_region,
				Color.WHITE,
				false
			)

			# Don't redraw it using normal grid scaling.
			continue

		var texture: Texture2D = _get_placed_sprite(
			filename,
			str(item.get("variant", "default")),
			is_flipped
		)

		if texture == null:
			continue

		var target: Rect2

		if is_flipped:
			target = _get_top_item_rect(
				item_origin, item_size
			)
		else:
			target = _get_front_item_rect(
				item_origin, item_size
			)

		# Keep ceiling-mounted lights near the roof.
		var roof_item: bool = (
			filename in ROOF_ITEMS
		)

		
		# ==================================================
		# SIZE ITEMS USING THEIR GRID HEIGHT
		# ==================================================

		var fitted: Rect2

		if is_flipped:

			# Normal flipped-view scaling.
			fitted = _fit_item_sprite(
				texture,
				target,
				false
			)

		else:

			# Normal front-view scaling.
			fitted = _fit_front_item_to_height(
				texture,
				target
			)


		
		# ==================================================
		# TALL TANK ONLY: BRANCH THICKNESS + PERSPECTIVE
		# ==================================================

		if (
			tank_type == "tall"
			and filename in VERTICAL_ONLY_BRANCHES
		):

			# The original artwork already has
			# the correct proportions for the tank.
			var branch_size: Vector2 = texture.get_size()

			# Preserve our custom branch thickness.
			var height_scale: float = 1.0

			match filename:

				"stick_tallBrown.png":
					height_scale = 0.8

				"stick_tallGray.png":
					height_scale = 0.9

				"stick_vines.png":
					height_scale = 0.65

				"stick_rope.png":
					height_scale = 1.0

			# Keep the original width and
			# apply each branch's custom thickness.
			var adjusted_size := Vector2(
				branch_size.x,
				branch_size.y * height_scale
			)

			# ==========================================
			# FRONT VIEW: DEPTH PERSPECTIVE
			# ==========================================

			if not is_flipped:

				# Depth 1 = back, Depth 4 = front.
				var depth_ratio: float = clampf(
					float(item_origin.y)
					/ float(grid_size.y - 1),
					0.0,
					1.0
				)

				# Back branches are smaller.
				# Front branches keep full size.
				var perspective_scale: float = lerpf(
					0.75,
					1.0,
					depth_ratio
				)

				# Scale width and height equally.
				# This preserves their proportions
				# and our custom thin appearance.
				adjusted_size *= perspective_scale

			# ==========================================
			# FINAL DRAW POSITION
			# ==========================================

			# Keep the branch centered on its
			# existing placement area.
			var branch_center: Vector2 = (
				target.get_center()
			)

			fitted = Rect2(
				branch_center - adjusted_size * 0.5,
				adjusted_size
			)



		# ==================================================
		# TALL TANK ONLY: DEPTH-BASED ITEM PERSPECTIVE
		# ==================================================

		if (
			tank_type == "tall"
			and not is_flipped
			and filename not in VERTICAL_ONLY_BRANCHES
			and filename not in SUCTION_ITEMS
			and filename not in ROOF_ITEMS
			and filename != "hide_sky.png"
		):

			# Depth 1 is at the back of the tank.
			# Depth 4 is closest to the front.
			var depth_center: float = (
				float(item_origin.y)
				+ float(item_size.y - 1) * 0.5
			)

			var depth_ratio: float = clampf(
				depth_center / float(grid_size.y - 1),
				0.0,
				1.0
			)

			# Back items appear smaller.
			# Front items appear larger.
			var perspective_scale: float = lerpf(
				0.65,
				1.0,
				depth_ratio
			)

			# Scale both dimensions equally to
			# preserve the original PNG proportions.
			var adjusted_size: Vector2 = (
				fitted.size * perspective_scale
			)

			# Limit the item's width based on its
			# actual grid footprint.
			# Front items may spread slightly wider.
			var width_allowance: float = lerpf(
				1.0,
				1.18,
				depth_ratio
			)

			var max_visual_width: float = (
				target.size.x * width_allowance
			)

			# Prevent wide sprites (like Hide Boxes)
			# from overwhelming the enclosure.
			if adjusted_size.x > max_visual_width:

				var shrink_factor: float = (
					max_visual_width / adjusted_size.x
				)

				adjusted_size *= shrink_factor

			# Keep the item's horizontal center
			# and bottom resting position.
			var bottom_center: Vector2 = Vector2(
				fitted.position.x + fitted.size.x * 0.5,
				fitted.position.y + fitted.size.y
			)

			fitted = Rect2(
				Vector2(
					bottom_center.x - adjusted_size.x * 0.5,
					bottom_center.y - adjusted_size.y
				),
				adjusted_size
			)


		# ==================================================
		# CUSTOM SIZES FOR SMALL DECORATIONS
		# ==================================================

		if not is_flipped:

			var visual_scale: float = 1.0

			# Small decorative stones.
			if filename in [
				"decor_blackRock1.png",
				"decor_blackRock2.png",
				"decor_grayRock1.png",
				"decor_grayRock2.png"
			]:
				visual_scale = 0.50

			# Fallen leaves should be very small.
			elif filename in [
				"decor_leaf1.png",
				"decor_leaf2.png",
				"decor_leaf3.png",
				"decor_leaf4.png",
				"decor_leaf5.png"
			]:
				visual_scale = 0.25

			# Different mushroom sizes.
			elif filename == "decor_blueBigMushroom.png":
				visual_scale = 0.65

			elif filename == "decor_fossil.png":
				visual_scale = 0.65

			elif filename == "plant_flower.png":
				visual_scale = 0.65

			# Heat Mats: smaller and more realistic.
			elif filename == "heat_mat.png":
				visual_scale = 0.40

			# Apply smaller visual size.
			if visual_scale != 1.0:

				var bottom_center := Vector2(
					fitted.position.x + fitted.size.x / 2.0,
					fitted.position.y + fitted.size.y
				)

				fitted.size *= visual_scale

				# Keep decorations resting on the floor.
				fitted.position = Vector2(
					bottom_center.x - fitted.size.x / 2.0,
					bottom_center.y - fitted.size.y
				)

			# ==========================================
			# CEILING LIGHTS
			# ==========================================

			if roof_item:

				# Attach lights close to the top frame.
				fitted.position.y = (
					165.0
					if tank_type == "long"
					else 90.0
				)


		# ==================================================
		# TALL TANK ONLY: HANGING PLANT SIZE
		# ==================================================

		if (
			tank_type == "tall"
			and not is_flipped
			and filename == "decor_hangingPlantGreen.png"
		):

			# Both Green and Purple hanging plants
			# are slightly smaller.
			var hanging_scale: float = 0.95

			# Remember the original top center.
			var top_center := Vector2(
				fitted.position.x + fitted.size.x * 0.5,
				fitted.position.y
			)

			# Shrink width and height equally.
			fitted.size *= hanging_scale

			# Keep the top attached to the same spot.
			# The sides move inward as the plant shrinks.
			fitted.position = Vector2(
				top_center.x - fitted.size.x * 0.5,
				top_center.y
			)

		# ==================================================
		# CUSTOM ITEM ARTWORK POSITION ADJUSTMENTS
		# ==================================================

		# Adjust only the front-view artwork.
		# Flipped-view grid positions stay unchanged.
		if not is_flipped:

			# ==========================================
			# TALL TANK ONLY
			# ==========================================

			if tank_type == "tall":

				match filename:

					# Hanging Plant: adjust by color.
					"decor_hangingPlantGreen.png":

						var plant_color: String = str(
							item.get("variant", "green")
						)

						match plant_color:

							"green":
								# Move left.
								fitted.position.x -= 70.0

							"purple":
								# Move right.
								fitted.position.x += 70.0

					# Hanging Orchid: move down.
					"decor_orchid.png":
						fitted.position.y += 40.0

					# Sticky Wall Plant: move down and shift by color.
					"decor_stickyPlant_OB.png":

						var sticky_color: String = str(
							item.get("variant", "orange")
						)

						# Move down.
						fitted.position.y += 40.0

						# Color-specific horizontal offsets.
						match sticky_color:

							"green", "blue":
								fitted.position.x += 20.0

							"orange", "purple":
								fitted.position.x -= 20.0

			# ==========================================
			# LONG TANK ONLY
			# ==========================================

			elif tank_type == "long":

				# Sky Hide: move toward ceiling.
				if filename == "hide_sky.png":
					fitted.position.y -= 20.0


		# Slight visual cheat so the Bound Branch
		# doesn't look like it's floating.
		var front_rotation: float = 0.0

		if not is_flipped and filename == "stick_bound.png":
			front_rotation = deg_to_rad(5.0)
			fitted.position.y += 25.0

		# The closed-door artwork already contains
		# translucent glass, so keep items fully visible.
		var tint := Color.WHITE

		if is_flipped:

			# Keep the top view aligned to the grid.
			draw_texture_rect(
				texture,
				fitted,
				false,
				tint
			)

		else:

			# Give Bound Branch a slight tilt in front view.
			if absf(front_rotation) > 0.001:
				_draw_rotated_front_sprite(
					texture,
					fitted,
					tint,
					front_rotation
				)
			else:
				# Keep the front artwork inside the tank.
				_draw_front_sprite_inside_tank(
					texture,
					fitted,
					tint,
					(
						roof_item
						or (
							tank_type == "long"
							and filename == "hide_sky.png"
						)
					)
				)


	# Draw the transparent placement ghost.
	_draw_item_preview()

	_draw_closed_doors()
	_draw_open_doors()
	
# ==================================================
# DRAW CLOSED TANK OVER THE OPEN TANK
# ==================================================

func _draw_closed_doors() -> void:

	# No doors over the flipped grid.
	if is_flipped:
		return

	# Open doors don't need an overlay.
	if is_open:
		return

	var closed_texture: Texture2D = (
		LONG_CLOSED_EMPTY
		if tank_type == "long"
		else TALL_CLOSED_EMPTY
	)

	if closed_texture == null:
		return

	# Your artwork is 1280 x 720.
	# Draw over the entire open tank background.
	draw_texture_rect(
		closed_texture,
		Rect2(0, 0, 1280, 720),
		false
	)

# ==================================================
# DRAW OPEN DOORS AS AN OVERLAY
# ==================================================

func _draw_open_doors() -> void:

	# The grading miniature should not use
	# the open-door overlay.
	if grade_preview_only:
		return

	if is_flipped or not is_open:
		return

	var door_texture: Texture2D = (
		LONG_OPEN_DOORS
		if tank_type == "long"
		else TALL_OPEN_DOORS
	)

	if door_texture == null:
		return

	draw_texture_rect(
		door_texture,
		Rect2(0, 0, 1280, 720),
		false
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

	var size_a: Vector3i = a.get(
		"size", Vector3i.ONE
	)

	var size_b: Vector3i = b.get(
		"size", Vector3i.ONE
	)

	# ==========================================
	# SORT BY THE FRONTMOST OCCUPIED DEPTH
	# ==========================================

	var front_a: int = (
		pos_a.y + size_a.y - 1
	)

	var front_b: int = (
		pos_b.y + size_b.y - 1
	)

	# Objects farther back are drawn first.
	# Objects closer to the front are drawn last.
	if front_a != front_b:
		return front_a < front_b

	# If both reach the same depth, draw the
	# item that begins farther back first.
	if pos_a.y != pos_b.y:
		return pos_a.y < pos_b.y

	# If depth is equal, draw lower items first.
	if pos_a.z != pos_b.z:
		return pos_a.z < pos_b.z

	# Consistent ordering for remaining ties.
	if pos_a.x != pos_b.x:
		return pos_a.x < pos_b.x

	return str(a.get("filename", "")) < str(
		b.get("filename", "")
	)
	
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

	# ==========================================
	# GET COLOR AND ARTWORK SOURCE
	# ==========================================

	var color_options: Array = (
		HABITAT_ITEMS_SCRIPT.ITEM_VARIANTS.get(
			filename, []
		)
	)

	var chosen_option: Dictionary = {}

	if not color_options.is_empty():

		chosen_option = color_options[0]

		for option in color_options:
			if str(option.get("id", "")) == variant:
				chosen_option = option
				break

	var artwork_filename: String = str(
		chosen_option.get("source_filename", filename)
	)

	var path: String = (
		"res://assets/habitat/items/"
		+ artwork_filename
	)

	var source: Texture2D = load(path) as Texture2D

	if source == null:
		push_warning("Missing item artwork: " + path)
		return null

	var image: Image = source.get_image()

	# ==========================================
	# FRONT / TOP SPRITE SHEET
	# ==========================================

	var crop_x: int = (
		640 if top_view else 0
	)

	var crop_y: int = 0
	var crop_height: int = 720

	# Bound Branch has uneven rows, so use a
	# manual crop instead of the generic one.
	if filename == "stick_bound.png":

		match variant:
			"purple":
				crop_y = 175
				crop_height = 175

			"orange":
				crop_y = 350
				crop_height = 170

			"blue":
				crop_y = 520
				crop_height = 200

			_:
				# gray / default
				crop_y = 0
				crop_height = 175

	# Everything else can keep using the normal
	# variant crop data from habitat_items.gd.
	elif not chosen_option.is_empty():

		var variant_crop: Rect2i = (
			chosen_option.get(
				"crop",
				Rect2i(0, 0, 640, 720)
			)
		)

		crop_y = variant_crop.position.y
		crop_height = variant_crop.size.y

	var crop_area := Rect2i(
		crop_x,
		crop_y,
		640,
		crop_height
	)

	# ==========================================
	# MISTING SYSTEM SPECIAL CASE
	# ==========================================

	if filename == "bowl_mister.png":

		if top_view:
			# FLIPPED VIEW:
			# Use the gray controller in the grid.
			crop_area = Rect2i(
				1090, 290, 150, 160
			)
		else:
			# FRONT VIEW:
			# Use the turquoise mister/nozzle piece
			# (the one you called the purple X).
			crop_area = Rect2i(
				420, 80, 180, 150
			)


	# ==========================================
	# EXTRACT ARTWORK
	# ==========================================

	var cropped: Image = image.get_region(
		crop_area
	)

	var used_area: Rect2i = (
		cropped.get_used_rect()
	)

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
	item_origin: Vector3i,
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
			+ item_origin.x * cell_width,
		grid_area.position.y
			+ item_origin.y * cell_depth,
		item_size.x * cell_width,
		item_size.y * cell_depth
	)
	
# ==================================================
# FRONT VIEW WITH STRONGER PERSPECTIVE
# ==================================================

# ==================================================
# FRONT VIEW WITH GRID-ACCURATE HEIGHT
# ==================================================

func _get_front_item_rect(
	item_origin: Vector3i,
	item_size: Vector3i
) -> Rect2:

	var inside_left: float
	var inside_width: float
	var ceiling_y: float
	var floor_back_y: float
	var depth_step: float

	if tank_type == "long":

		inside_left = 168.0
		inside_width = 946.0

		ceiling_y = 176.0
		floor_back_y = 423.0
		depth_step = 22.0

	else:

		inside_left = 430.0
		inside_width = 422.0

		ceiling_y = 106.0
		floor_back_y = 522.0
		depth_step = 25.0

	# ==========================================
	# DEPTH VALUES
	# ==========================================

	var depth_center: float = (
		float(item_origin.y)
		+ float(item_size.y) * 0.5
	)

	var depth_ratio: float = clampf(
		(depth_center - 0.5)
		/ maxf(1.0, float(grid_size.y - 1)),
		0.0,
		1.0
	)

	# Keep the perspective for horizontal sizing.
	var depth_scale: float = lerpf(
		0.80,
		0.90,
		depth_ratio
	)

	var spread_scale: float = lerpf(
		0.72,
		0.92,
		depth_ratio
	)

	var tank_center_x: float = (
		inside_left + inside_width * 0.5
	)

	var cell_width: float = (
		inside_width / float(grid_size.x)
	)

	var item_center_x: float = (
		float(item_origin.x)
		+ float(item_size.x) * 0.5
	)

	var center_offset: float = (
		item_center_x
		- float(grid_size.x) * 0.5
	)

	var image_width: float = (
		float(item_size.x)
		* cell_width
		* depth_scale
	)

	var image_x: float = (
		tank_center_x
		+ center_offset * cell_width * spread_scale
		- image_width * 0.5
	)

	# ==========================================
	# VERTICAL GRID SCALING
	# ==========================================

	var front_depth: int = (
		item_origin.y + item_size.y - 1
	)

	var front_lift: float = lerpf(
		4.0,
		16.0,
		depth_ratio
	)

	var floor_at_depth: float = (
		floor_back_y
		+ float(front_depth) * depth_step
		- front_lift
	)

	# Divide enclosure height into grid layers.
	var cell_height: float = (
		(floor_at_depth - ceiling_y)
		/ float(grid_size.z)
	)

	# Item height matches its occupied layers.
	var image_height: float = (
		float(item_size.z) * cell_height
	)

	var base_y: float = (
		floor_at_depth
		- float(item_origin.z) * cell_height
	)

	return Rect2(
		image_x,
		base_y - image_height,
		image_width,
		image_height
	)
	
# ==================================================
# SCALE FRONT SPRITES TO THEIR ACTUAL GRID HEIGHT
# ==================================================

func _fit_front_item_to_height(
	texture: Texture2D,
	area: Rect2
) -> Rect2:

	var source_size: Vector2 = texture.get_size()

	if source_size.x <= 0.0 or source_size.y <= 0.0:
		return area

	# Use the FULL height of the item's grid layers.
	var desired_height: float = area.size.y

	# Preserve the sprite's original proportions.
	var aspect_ratio: float = (
		source_size.x / source_size.y
	)

	var desired_width: float = (
		desired_height * aspect_ratio
	)

	# Center horizontally in the item's footprint.
	var center_x: float = (
		area.position.x + area.size.x / 2.0
	)

	return Rect2(
		Vector2(
			center_x - desired_width / 2.0,
			area.position.y
		),
		Vector2(
			desired_width,
			desired_height
		)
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

# ==================================================
# CANCEL AN UNPLACED ITEM OR PLACE ALL
# ==================================================

func _cancel_pending_placement() -> void:

	if (
		SceneManager.pending_habitat_item.is_empty()
		and batch_place_template.is_empty()
	):
		return

	SceneManager.pending_habitat_item.clear()

	batch_place_template.clear()
	batch_place_remaining = 0

	selected_cell = Vector3i(-1, -1, -1)

	# Keep the current height layer.
	_update_grid_ui()

	hint_label.text = (
		"Placement canceled! Remaining items are still in inventory."
	)

# ==================================================
# DRAW A SLIGHTLY ROTATED FRONT SPRITE
# ==================================================

func _draw_rotated_front_sprite(
	texture: Texture2D,
	image_rect: Rect2,
	tint: Color,
	rotation_radians: float
) -> void:

	if texture == null:
		return

	var center: Vector2 = (
		image_rect.position + image_rect.size * 0.5
	)

	draw_set_transform(
		center,
		rotation_radians,
		Vector2.ONE
	)

	draw_texture_rect(
		texture,
		Rect2(
			-image_rect.size * 0.5,
			image_rect.size
		),
		false,
		tint
	)

	# Reset transform so other items draw normally.
	draw_set_transform(
		Vector2.ZERO,
		0.0,
		Vector2.ONE
	)

# ==================================================
# DRAW FRONT SPRITES INSIDE TANK BOUNDARIES
# ==================================================

func _draw_front_sprite_inside_tank(
	texture: Texture2D,
	image_rect: Rect2,
	tint: Color,
	roof_item: bool = false
) -> void:

	var tank_inside: Rect2

	if tank_type == "long":

		tank_inside = Rect2(
			172, 170,
			936, 340
		)

		# Let ceiling lights extend higher.
		if roof_item:
			tank_inside.position.y = 135.0
			tank_inside.size.y = 375.0

	else:

		tank_inside = Rect2(
			422, 100,
			436, 515
		)

		# Let ceiling lights extend higher.
		if roof_item:
			tank_inside.position.y = 65.0
			tank_inside.size.y = 550.0

	# Only draw the portion inside the tank.
	var visible_rect: Rect2 = (
		image_rect.intersection(tank_inside)
	)

	if not visible_rect.has_area():
		return

	if (
		image_rect.size.x <= 0.0
		or image_rect.size.y <= 0.0
	):
		return

	var texture_size: Vector2 = texture.get_size()

	# Match the source texture to the visible
	# portion so nothing gets stretched.
	var source_rect := Rect2(
		(
			visible_rect.position.x
			- image_rect.position.x
		) / image_rect.size.x * texture_size.x,
		(
			visible_rect.position.y
			- image_rect.position.y
		) / image_rect.size.y * texture_size.y,
		visible_rect.size.x
			/ image_rect.size.x * texture_size.x,
		visible_rect.size.y
			/ image_rect.size.y * texture_size.y
	)

	draw_texture_rect_region(
		texture,
		visible_rect,
		source_rect,
		tint
	)

# ==================================================
# CREATE BUILDER INVENTORY WINDOW
# ==================================================

func _create_inventory_popup() -> void:

	inventory_popup = PopupPanel.new()
	inventory_popup.name = "BuilderInventoryPopup"
	inventory_popup.add_to_group("clock_pause")

	var panel_style := StyleBoxFlat.new()
	panel_style.bg_color = Color("#F1E6D1")
	panel_style.border_color = Color("#29201C")
	panel_style.set_border_width_all(4)
	panel_style.set_corner_radius_all(12)

	inventory_popup.add_theme_stylebox_override(
		"panel", panel_style
	)

	add_child(inventory_popup)

	var margin := MarginContainer.new()

	margin.add_theme_constant_override(
		"margin_left", 18
	)
	margin.add_theme_constant_override(
		"margin_right", 18
	)
	margin.add_theme_constant_override(
		"margin_top", 16
	)
	margin.add_theme_constant_override(
		"margin_bottom", 16
	)

	inventory_popup.add_child(margin)

	margin.set_anchors_and_offsets_preset(
		Control.PRESET_FULL_RECT
	)

	var layout := VBoxContainer.new()
	layout.add_theme_constant_override(
		"separation", 12
	)
	margin.add_child(layout)

	var header := HBoxContainer.new()
	layout.add_child(header)

	var title := Label.new()
	title.text = "MY INVENTORY"
	title.add_theme_font_size_override(
		"font_size", 24
	)
	title.add_theme_color_override(
		"font_color", Color("#29201C")
	)
	title.size_flags_horizontal = (
		Control.SIZE_EXPAND_FILL
	)

	header.add_child(title)

	var close_button := Button.new()
	close_button.text = "Close"
	header.add_child(close_button)

	close_button.pressed.connect(
		func() -> void:
			inventory_popup.hide()
	)

	var scroll := ScrollContainer.new()
	scroll.custom_minimum_size = Vector2(790, 360)
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL

	# Allow vertical scrolling across the inventory.
	scroll.vertical_scroll_mode = (
		ScrollContainer.SCROLL_MODE_AUTO
	)

	scroll.horizontal_scroll_mode = (
		ScrollContainer.SCROLL_MODE_DISABLED
	)

	# Support touch dragging on iPad.
	scroll.scroll_deadzone = 8
	scroll.mouse_filter = Control.MOUSE_FILTER_STOP

	layout.add_child(scroll)

	inventory_rows = VBoxContainer.new()
	inventory_rows.custom_minimum_size.x = 760

	inventory_rows.mouse_filter = Control.MOUSE_FILTER_PASS
 

	inventory_rows.add_theme_constant_override(
		"separation", 8
	)

	scroll.add_child(inventory_rows)


# ==================================================
# OPEN BUILDER INVENTORY
# ==================================================

func _open_inventory_popup() -> void:

	_refresh_inventory_rows()

	inventory_popup.popup_centered(
		Vector2i(860, 500)
	)

	# Play when the inventory popup opens.
	SoundPlayer.play_popup_open()


# ==================================================
# SHOW OWNED HABITAT ITEMS
# ==================================================

func _refresh_inventory_rows() -> void:

	for child in inventory_rows.get_children():
		inventory_rows.remove_child(child)
		child.queue_free()

	var item_keys: Array = (
		HabitatInventory.quantities.keys()
	)

	item_keys.sort()

	var found_any: bool = false

	for item_key in item_keys:

		var parts: PackedStringArray = (
			str(item_key).split("|")
		)

		if parts.size() != 2:
			continue

		var filename: String = parts[0]
		var variant: String = parts[1]

		var quantity: int = (
			HabitatInventory.get_quantity(
				filename,
				variant
			)
		)

		if quantity <= 0:
			continue

		var details: Dictionary = (
			HABITAT_ITEMS_SCRIPT.ITEM_DETAILS.get(
				filename,
				{}
			)
		)

		if details.is_empty():
			continue

		found_any = true

		var card := PanelContainer.new()

		card.mouse_filter = Control.MOUSE_FILTER_PASS
		
		var card_style := StyleBoxFlat.new()
		card_style.bg_color = Color("#FFF9EC")
		card_style.set_corner_radius_all(7)

		card_style.content_margin_left = 8.0
		card_style.content_margin_right = 8.0
		card_style.content_margin_top = 6.0
		card_style.content_margin_bottom = 6.0

		card.add_theme_stylebox_override(
			"panel", card_style
		)

		inventory_rows.add_child(card)

		var row := HBoxContainer.new()
		row.mouse_filter = Control.MOUSE_FILTER_PASS
		
		row.add_theme_constant_override(
			"separation", 10
		)
		card.add_child(row)

		# Item artwork.
		var preview := TextureRect.new()
		preview.mouse_filter = Control.MOUSE_FILTER_IGNORE
		preview.custom_minimum_size = Vector2(78, 64)

		preview.expand_mode = (
			TextureRect.EXPAND_IGNORE_SIZE
		)

		preview.stretch_mode = (
			TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		)

		preview.texture = _get_placed_sprite(
			filename,
			variant,
			false
		)

		row.add_child(preview)

		# Item name, color and quantity.
		var variant_text: String = ""

		if variant != "default":
			variant_text = (
				" (" + variant.capitalize() + ")"
			)

		var info := Label.new()
		info.mouse_filter = Control.MOUSE_FILTER_IGNORE
		
		info.text = "%s%s\nOwned: %d" % [
			str(details.get("name", filename)),
			variant_text,
			quantity
		]

		info.add_theme_color_override(
			"font_color", Color("#29201C")
		)

		info.add_theme_font_size_override(
			"font_size", 17
		)

		info.size_flags_horizontal = (
			Control.SIZE_EXPAND_FILL
		)

		row.add_child(info)

		# Place one item.
		var place_one_button := Button.new()
		place_one_button.mouse_filter = Control.MOUSE_FILTER_PASS
		place_one_button.mouse_force_pass_scroll_events = true
		
		place_one_button.text = "Place"

		place_one_button.custom_minimum_size = (
			Vector2(88, 40)
		)

		row.add_child(place_one_button)

		place_one_button.pressed.connect(
			_start_inventory_placement.bind(
				filename,
				variant,
				false
			)
		)

		# Place All appears when you own duplicates.
		if quantity >= 2:

			var place_all_button := Button.new()
			place_all_button.mouse_filter = Control.MOUSE_FILTER_PASS
			place_all_button.mouse_force_pass_scroll_events = true
			
			place_all_button.text = "Place All"

			place_all_button.custom_minimum_size = (
				Vector2(98, 40)
			)

			row.add_child(place_all_button)

			place_all_button.pressed.connect(
				_start_inventory_placement.bind(
					filename,
					variant,
					true
				)
			)

	if not found_any:

		var empty_label := Label.new()

		empty_label.text = (
			"You don't own any habitat items yet!"
		)

		empty_label.add_theme_color_override(
			"font_color", Color("#29201C")
		)

		inventory_rows.add_child(empty_label)
		
# ==================================================
# BEGIN PLACEMENT FROM INVENTORY
# ==================================================

func _start_inventory_placement(
	filename: String,
	variant: String,
	place_all: bool = false
) -> void:

	var details: Dictionary = (
		HABITAT_ITEMS_SCRIPT.ITEM_DETAILS.get(
			filename,
			{}
		)
	)

	if details.is_empty():
		return

	var request: Dictionary = (
		HabitatRequests.get_active_request()
	)

	if request.is_empty():
		return

	var quantity: int = (
		HabitatInventory.get_quantity(
			filename,
			variant
		)
	)

	if quantity <= 0:
		return

	SceneManager.pending_habitat_item = {
		"filename": filename,
		"variant": variant,
		"name": str(details.get("name", filename)),
		"size": details.get("size", Vector3i.ONE),
		"day": int(request.get("day", -1))
	}

	selected_placed_item_index = -1
	selected_cell = Vector3i(-1, -1, -1)

	batch_place_template.clear()
	batch_place_remaining = 0

	if place_all and quantity >= 2:

		batch_place_template = (
			SceneManager.pending_habitat_item.duplicate(true)
		)

		batch_place_remaining = quantity - 1

	inventory_popup.hide()

	_update_grid_ui()

	call_deferred("_show_day0_place_hide_popup")

	if place_all and quantity >= 2:

		hint_label.text = (
			"Place %s! %d copies total."
			% [
				str(details.get("name", filename)),
				quantity
			]
		)

	else:

		hint_label.text = (
			"Place %s."
			% str(details.get("name", filename))
		)
		

# ==================================================
# TOGGLE ITEM PREVIEW
# ==================================================

func _toggle_item_preview() -> void:

	preview_enabled = not preview_enabled

	preview_button.text = (
		"Preview: ON"
		if preview_enabled
		else "Preview: OFF"
	)

	if preview_enabled:
		_update_preview_hover(
			get_viewport().get_mouse_position()
		)
	else:
		preview_cell = Vector3i(-1, -1, -1)
		_update_grid_ui()

	queue_redraw()


# ==================================================
# GET ITEM CURRENTLY BEING PREVIEWED
# ==================================================

func _get_preview_item() -> Dictionary:

	# A new item takes priority.
	if not SceneManager.pending_habitat_item.is_empty():
		return SceneManager.pending_habitat_item

	# Drag an existing item directly.
	if (
		drag_start_item_index >= 0
		and drag_start_item_index < placed_items.size()
	):
		return placed_items[drag_start_item_index]

	# Or preview movement of an already-selected item.
	if (
		selected_placed_item_index >= 0
		and selected_placed_item_index < placed_items.size()
	):
		return placed_items[selected_placed_item_index]

	return {}


func _get_preview_ignore_index() -> int:

	if not SceneManager.pending_habitat_item.is_empty():
		return -1

	if drag_start_item_index >= 0:
		return drag_start_item_index

	return selected_placed_item_index


# ==================================================
# CONVERT MOUSE POSITION TO GRID CELL
# ==================================================

func _preview_cell_from_position(
	viewport_position: Vector2
) -> Vector3i:

	if not is_flipped or not floor_grid.visible:
		return Vector3i(-1, -1, -1)

	var local_position: Vector2 = (
		floor_grid.get_global_transform_with_canvas()
		.affine_inverse() * viewport_position
	)

	var area := Rect2(
		Vector2.ZERO,
		floor_grid.size
	)

	if not area.has_point(local_position):
		return Vector3i(-1, -1, -1)

	var cell_width: float = (
		floor_grid.size.x / float(grid_size.x)
	)

	var cell_depth: float = (
		floor_grid.size.y / float(grid_size.y)
	)

	return Vector3i(
		clampi(
			floori(local_position.x / cell_width),
			0,
			grid_size.x - 1
		),
		clampi(
			floori(local_position.y / cell_depth),
			0,
			grid_size.y - 1
		),
		current_layer
	)


# ==================================================
# CAN WE INTERACT WITH THE GRID?
# ==================================================

func _preview_grid_available() -> bool:

	if (
		grade_preview_only
		or not visible
		or not is_flipped
	):
		return false

	if (
		is_instance_valid(inventory_popup)
		and inventory_popup.visible
	):
		return false

	if (
		is_instance_valid(return_all_dialog)
		and return_all_dialog.visible
	):
		return false

	if habitat_screen.has_node("HabitatCheckPopup"):
		return false

	return true


# ==================================================
# UPDATE GHOST POSITION AND PLACEMENT FEEDBACK
# ==================================================

func _update_preview_hover(
	viewport_position: Vector2
) -> void:

	if not _preview_grid_available():
		preview_cell = Vector3i(-1, -1, -1)
		queue_redraw()
		return

	var new_cell: Vector3i = (
		_preview_cell_from_position(viewport_position)
	)

	if new_cell == preview_cell:
		return

	preview_cell = new_cell

	var item: Dictionary = _get_preview_item()

	if (
		not preview_enabled
		or item.is_empty()
		or preview_cell.x < 0
	):
		_update_grid_ui()
		return

	var filename: String = str(
		item.get("filename", "")
	)

	var item_size: Vector3i = item.get(
		"size",
		Vector3i.ONE
	)

	var origin: Vector3i = (
		_adjust_special_item_position(
			filename,
			preview_cell,
			item_size
		)
	)

	var issue: String = _get_placement_issue(
		filename,
		origin,
		item_size,
		_get_preview_ignore_index()
	)

	if issue.is_empty():
		hint_label.text = (
			"Ready! Click or release to place."
		)
	else:
		hint_label.text = issue

	queue_redraw()


# ==================================================
# DRAW TRANSPARENT ITEM PREVIEW
# ==================================================

func _draw_item_preview() -> void:

	if (
		not preview_enabled
		or not is_flipped
		or preview_cell.x < 0
	):
		return

	var item: Dictionary = _get_preview_item()

	if item.is_empty():
		return

	var filename: String = str(
		item.get("filename", "")
	)

	var variant: String = str(
		item.get("variant", "default")
	)

	var item_size: Vector3i = item.get(
		"size",
		Vector3i.ONE
	)

	var origin: Vector3i = (
		_adjust_special_item_position(
			filename,
			preview_cell,
			item_size
		)
	)

	var issue: String = _get_placement_issue(
		filename,
		origin,
		item_size,
		_get_preview_ignore_index()
	)

	var valid: bool = issue.is_empty()

	# Green = valid. Red = blocked.
	var preview_color := Color(
		0.35, 0.95, 0.55, 0.58
	) if valid else Color(
		1.0, 0.30, 0.30, 0.58
	)

	var footprint: Rect2 = _get_top_item_rect(
		origin,
		item_size
	)

	# Show the full occupied grid footprint.
	var background_color: Color = preview_color
	background_color.a = 0.13

	draw_rect(
		footprint,
		background_color,
		true
	)

	var outline_color: Color = preview_color
	outline_color.a = 0.95

	draw_rect(
		footprint,
		outline_color,
		false,
		3.0
	)

	# Reuse the same image as actual placement.
	var texture: Texture2D = _get_placed_sprite(
		filename,
		variant,
		true
	)

	if texture == null:
		return

	var fitted: Rect2 = _fit_item_sprite(
		texture,
		footprint,
		false
	)

	draw_texture_rect(
		texture,
		fitted,
		false,
		preview_color
	)

# ==================================================
# MOUSE PREVIEW AND DRAG-TO-PLACE
# ==================================================

func _input(event: InputEvent) -> void:

	if not _preview_grid_available():
		drag_start_cell = Vector3i(-1, -1, -1)
		drag_start_item_index = -1
		return

	# Follow the mouse continuously.
	if event is InputEventMouseMotion:
		_update_preview_hover(event.position)
		return

	if not event is InputEventMouseButton:
		return

	if event.button_index != MOUSE_BUTTON_LEFT:
		return

	var event_cell: Vector3i = (
		_preview_cell_from_position(event.position)
	)

	# Remember where the drag started.
	if event.pressed:

		drag_start_cell = event_cell
		drag_start_item_index = -1

		if (
			event_cell.x >= 0
			and SceneManager.pending_habitat_item.is_empty()
		):
			drag_start_item_index = (
				_find_placed_item_at_cell(event_cell)
			)

		_update_preview_hover(event.position)
		return

	# Mouse released.
	var started: Vector3i = drag_start_cell
	var dragged_index: int = drag_start_item_index

	drag_start_cell = Vector3i(-1, -1, -1)
	drag_start_item_index = -1

	# Same cell: the existing Button.pressed
	# connection handles normal click-to-place.
	if (
		started.x < 0
		or event_cell.x < 0
		or started == event_cell
	):
		_update_preview_hover(event.position)
		return

	# Moved to another cell: handle the drag.
	if not SceneManager.pending_habitat_item.is_empty():

		_select_cell(
			event_cell.x,
			event_cell.y
		)

	elif (
		dragged_index >= 0
		and dragged_index < placed_items.size()
	):

		selected_placed_item_index = dragged_index

		SoundPlayer.play_item_pickup()

		_try_move_selected_item(event_cell)


	elif selected_placed_item_index >= 0:

		_select_cell(
			event_cell.x,
			event_cell.y
		)

	_update_preview_hover(event.position)
