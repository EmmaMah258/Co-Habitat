
extends Node

signal time_changed
signal day_ended(day_number: int)

# ==================================================
# CLOCK SETTINGS
# ==================================================

var SAVE_PATH: String:
	get:
		return SaveManager.path("clock_state.cfg")

const MINUTES_PER_DAY = 1440
const START_TIME = 420       # 7:00 AM
const MORNING_START = 420    # 7:00 AM
const AFTERNOON_TUTORIAL_TIME = 840  # 2:00 PM
const EVENING_START = 1140  # 7:00 PM

# Change this to adjust the clock's speed.
const SECONDS_PER_GAME_MINUTE = 0.75

# Time runs only on gameplay screens.
const GAMEPLAY_SCENES = [
	"res://store.tscn",
	"res://habitat.tscn",
	"res://habitat_items.tscn",
	"res://notebook.tscn",
	"res://open_notes.tscn",
    "res://customer_screen.tscn"
]

var total_minutes: int = START_TIME
var summary_day: int = 0

# Day 0 starts counting after opening the shop.
var clock_started: bool = false

# Stores leftover real-world seconds.
var seconds_accumulator: float = 0.0


# ==================================================
# INITIALIZATION
# ==================================================

func _ready() -> void:
	load_clock()


# ==================================================
# AUTOMATIC TIME
# ==================================================

func _process(delta: float) -> void:

	# Don't rush the beginning of the Day 0 tutorial.
	if get_day() == 0 and not clock_started:
		return

	# No time progression in menus.
	var current_scene: Node = get_tree().current_scene

	if current_scene == null:
		return

	if not GAMEPLAY_SCENES.has(
		current_scene.scene_file_path
	):
		return


	# Pause during the actual Pause screen.
	if get_tree().paused:
		return

	# Show the Day 0 afternoon tutorial when eligible.
	show_day_zero_afternoon_tutorial()

	# Pause the in-game clock while any popup is open.
	for popup in get_tree().get_nodes_in_group("clock_pause"):

		if not is_instance_valid(popup):
			continue

		if popup.is_queued_for_deletion():
			continue

		# Regular Godot popup windows.
		if popup is Window:
			if popup.visible:
				return

		# Custom illustrated popup layers.
		elif popup is CanvasLayer:
			if popup.visible:
				return

		# Custom popup controls and overlays.
		elif popup is CanvasItem:
			if popup.is_visible_in_tree():
				return

	# No popup is open. Keep time moving!
	seconds_accumulator += delta


	if seconds_accumulator < SECONDS_PER_GAME_MINUTE:
		return

	var minutes_to_add: int = int(
		seconds_accumulator / SECONDS_PER_GAME_MINUTE
	)

	seconds_accumulator = fmod(
		seconds_accumulator,
		SECONDS_PER_GAME_MINUTE
	)

	advance_time(minutes_to_add)


# ==================================================
# START THE CLOCK
# ==================================================

func start_clock() -> void:

	if clock_started:
		return

	clock_started = true
	save_clock()


# ==================================================
# ADVANCE TIME THROUGH ACTIONS
# ==================================================


func advance_time(minutes: int) -> void:
	if minutes <= 0:
		return

	# Remember which day we're currently on.
	var previous_day: int = get_day()

	# Remember which screen we're currently viewing.
	var current_scene: Node = get_tree().current_scene
	var current_scene_path: String = ""

	if current_scene != null:
		current_scene_path = current_scene.scene_file_path

	# ==================================================
	# CHECK HABITAT DEADLINE BEFORE MIDNIGHT
	# ==================================================

	var upcoming_day: int = floori(
		float(total_minutes + minutes) / float(MINUTES_PER_DAY)
	)

	if upcoming_day > previous_day:

		var deadline_day: int = (
			HabitatRequests.get_active_deadline_day()
		)

		if (
			deadline_day >= 0
			and previous_day >= deadline_day
		):

			var result: Dictionary = (
				HabitatRequests.auto_submit_for_finished_day(
					previous_day
				)
			)

			# Don't advance past the deadline if the
			# submission could not be saved.
			if result.is_empty():
				push_error(
					"Habitat auto-submission failed. "
					+ "The day was not advanced."
				)
				return

	# Continue normal clock progression.
	total_minutes += minutes

	# Crossing midnight automatically closes the shop,
	# even if the player is on another screen.
	if get_day() > previous_day:
		close_shop_for_new_day()

	save_clock()
	time_changed.emit()

	# Explain how to end the day early in the afternoon.
	show_day_zero_afternoon_tutorial()

	# Explain nighttime once during Day 0.
	show_day_zero_night_tutorial()


	# Did we cross midnight?
	if get_day() > previous_day:

		# Save the completed day for the summary.
		summary_day = previous_day

		# Notify existing systems that the day ended.
		day_ended.emit(previous_day)

		# The Store already handles this signal.
		# Handle the transition from other gameplay screens too.
		if (
			current_scene_path in GAMEPLAY_SCENES
			and current_scene_path != "res://store.tscn"
		):
			SceneManager.go_to("res://end_of_day.tscn")



# ==================================================
# TIME INFORMATION
# ==================================================

func get_day() -> int:
	return int(total_minutes / float(MINUTES_PER_DAY))


func get_minutes_today() -> int:
	return total_minutes % MINUTES_PER_DAY


func get_hour() -> int:
	return int(get_minutes_today() / 60.0)


func get_minute() -> int:
	return get_minutes_today() % 60


func is_night() -> bool:
	return get_hour() >= 19 or get_hour() < 7


func get_time_string() -> String:

	var hour: int = get_hour()
	var minute: int = get_minute()

	var period: String = "AM"

	if hour >= 12:
		period = "PM"

	var display_hour: int = hour % 12

	if display_hour == 0:
		display_hour = 12

	return "Day %d - %d:%02d %s" % [
		get_day(),
		display_hour,
		minute,
		period
	]


# ==================================================
# SHARED CLOCK DISPLAY
# ==================================================
# Gives gameplay screens the same clock as Store.

func create_clock_label(screen: Control) -> Label:

	var label := Label.new()

	label.name = "ClockLabel"
	label.position = Vector2(982, 72)
	label.size = Vector2(270, 36)

	label.horizontal_alignment = (
		HORIZONTAL_ALIGNMENT_RIGHT
	)

	label.mouse_filter = (
		Control.MOUSE_FILTER_IGNORE
	)

	# Keep the clock above artwork without
	# covering the navigation buttons.
	label.z_as_relative = false
	label.z_index = 60

	label.add_theme_font_size_override(
		"font_size", 24
	)

	label.add_theme_color_override(
		"font_color", Color.WHITE
	)

	label.add_theme_color_override(
		"font_outline_color", Color.BLACK
	)

	label.add_theme_constant_override(
		"outline_size", 4
	)

	screen.add_child(label)

	# Show the correct time immediately.
	label.text = get_time_string()

	return label

# ==================================================
# SAVE CLOCK
# ==================================================

func save_clock() -> void:

	var config := ConfigFile.new()

	config.set_value(
		"clock",
		"total_minutes",
		total_minutes
	)

	config.set_value(
		"clock",
		"clock_started",
		clock_started
	)

	if config.save(SAVE_PATH) != OK:
		push_error("Could not save game clock!")


# ==================================================
# LOAD CLOCK
# ==================================================

func load_clock() -> void:

	var config := ConfigFile.new()

	if config.load(SAVE_PATH) != OK:
		return

	total_minutes = int(
		config.get_value(
			"clock", "total_minutes", START_TIME
		)
	)

	clock_started = bool(
		config.get_value(
			"clock", "clock_started", false
		)
	)


# ==================================================
# RESET FOR NEW GAME
# ==================================================

func reset_clock() -> void:

	total_minutes = START_TIME
	summary_day = 0
	clock_started = false
	seconds_accumulator = 0.0

	save_clock()
	time_changed.emit()


# ==================================================
# NEXT MORNING
# ==================================================

func go_to_next_morning() -> void:

	var current_day_index: int = get_day()

	if get_minutes_today() < MORNING_START:
		total_minutes = (
			current_day_index * MINUTES_PER_DAY
			+ MORNING_START
		)
	else:
		total_minutes = (
			(current_day_index + 1) * MINUTES_PER_DAY
			+ MORNING_START
		)

	seconds_accumulator = 0.0
	clock_started = true

	# The next morning always begins with the Shop closed.
	close_shop_for_new_day()

	save_clock()
	time_changed.emit()
	
# ==================================================
# CLOSE SHOP FOR A NEW DAY
# ==================================================

func close_shop_for_new_day() -> void:

	# Preserve shelves, tutorial progress, and other
	# saved store information.
	var config := ConfigFile.new()
	config.load(SaveManager.path("store_state.cfg"))

	config.set_value(
		"store",
		"open",
		false
	)

	if config.save(SaveManager.path("store_state.cfg")) != OK:
		push_error("Could not save closed shop state!")

	# Stop customer arrivals as well.
	CustomerLine.set_shop_open(false)

# ==================================================
# DAY 0 NIGHTTIME TUTORIAL
# ==================================================

func show_day_zero_night_tutorial() -> void:

	# Only during Day 0, starting at 7 PM.
	if get_day() != 0:
		return

	if get_minutes_today() < EVENING_START:
		return

	# Show the explanation on whichever
	# gameplay screen the player is using.
	var current_scene: Node = (
		get_tree().current_scene
	)

	if current_scene == null:
		return

	if not GAMEPLAY_SCENES.has(
		current_scene.scene_file_path
	):
		return

	var screen: Control = current_scene as Control

	if screen == null:
		return

	TutorialGuide.show_once(
		screen,
		"day_zero_night",
		"Nighttime!",
		"It's nighttime! The shop is getting dark.\n\n"
		+ "When you're ready, return to the Shop "
		+ "and click the door sign to CLOSE your store.\n\n"
		+ "Once the store is closed, click the sun down button on the top left "
		+ "to view your daily summary and start tomorrow.\n\n"
		+ "You can still work on habitats and read "
		+ "your notebook while the store is closed!\n\n"
		+ "Remember: Each new morning starts with "
		+ "your store CLOSED. You'll need to open "
		+ "it again when you're ready!"
	)


# ==================================================
# DAY 0 AFTERNOON TUTORIAL
# ==================================================

func show_day_zero_afternoon_tutorial() -> void:
	
	if get_day() != 0:
		return

	if (
		get_minutes_today() < AFTERNOON_TUTORIAL_TIME
		or get_minutes_today() >= EVENING_START
	):
		return

	# Already shown in this playthrough.
	if bool(
		TutorialGuide.seen_explanations.get(
			"day_zero_afternoon_end_early",
			false
		)
	):
		return

	var current_scene: Node = get_tree().current_scene

	if current_scene == null:
		return

	if not GAMEPLAY_SCENES.has(
		current_scene.scene_file_path
	):
		return

	var screen: Control = current_scene as Control

	if screen == null:
		return

	# Don't overlap another tutorial.
	if screen.has_node("TutorialVisualCard"):
		return

	# Wait until other popups have closed.
	for popup in get_tree().get_nodes_in_group("clock_pause"):

		if not is_instance_valid(popup):
			continue

		if popup.is_queued_for_deletion():
			continue

		if popup is Window:
			if popup.visible:
				return

		elif popup is CanvasLayer:
			if popup.visible:
				return

		elif popup is CanvasItem:
			if popup.is_visible_in_tree():
				return

	var steps: Array[Dictionary] = [
		{
			"icon": "res://assets/store/open_sign.png",
			"title": "Close Your Store",
			"text": (
				"When you're finished helping customers, "
				+ "return to Shop and tap the door sign "
				+ "to CLOSE the store."
			)
		},
		{
			"icon": "res://assets/ui/next_day.png",
			"title": "End the Day",
			"text": (
				"Tap the sun button at the top to view "
				+ "your summary and start tomorrow. "
				+ "You don't have to wait until nighttime!"
			)
		}
	]

	TutorialGuide.show_once_any_day_visual(
		screen,
		"day_zero_afternoon_end_early",
		"Ready to Skip Ahead?",
		steps,
		"Remember to accept today's habitat order first!"
	)
