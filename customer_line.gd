
extends Node

signal line_changed

# ==================================================
# CUSTOMER SETTINGS
# ==================================================

const SAVE_PATH = "user://customer_line_state.cfg"
const STORE_SAVE_PATH = "user://store_state.cfg"

const MIN_ARRIVAL_SECONDS: float = 15.0
const MAX_ARRIVAL_SECONDS: float = 60.0

const WALK_SECONDS: float = 1.8
const MAX_CUSTOMERS: int = 4

const MIN_PURCHASE_DOLLARS: int = 8
const MAX_PURCHASE_DOLLARS: int = 40

const CUSTOMER_NAMES = [
	"Emma", "Claire", "Paige", "Zuri", "Sophie",
	"Elliot", "Milo", "Damian", "Beckett", "Grant"
]

const GAMEPLAY_SCENES = [
	"res://store.tscn",
	"res://habitat.tscn",
	"res://notebook.tscn",
	"res://open_notes.tscn"
]

# Each entry stores name, purchase amount, and walking time.
var customers: Array[Dictionary] = []

# Customers who have paid and are walking out.
var leaving_customers: Array[Dictionary] = []

const QUEUE_SPEED: float = 4.0 / 1.8
const EXIT_SECONDS: float = 1.8
const COUNTER_WAIT_SECONDS: float = 2.2

var shop_open: bool = false
var tutorial_completed: bool = false

var arrival_seconds_left: float = -1.0
var front_step_left: float = 0.0

var saved_day: int = -1
var last_front_ready: bool = false
var save_elapsed: float = 0.0

# Customers leaving because the store closed.
var closing_customers: Array[Dictionary] = []

const CLOSING_EXIT_SECONDS: float = 1.8
const CLOSING_TURN_SECONDS: float = 0.25
const CLOSING_EXIT_GAP_SECONDS: float = 0.35

var closing_gap_left: float = 0.0
# ==================================================
# STARTUP
# ==================================================

func _ready() -> void:
	randomize()

	var store_config := ConfigFile.new()

	if store_config.load(STORE_SAVE_PATH) == OK:
		shop_open = bool(
			store_config.get_value("store", "open", false)
		)

		tutorial_completed = (
			bool(
				store_config.get_value(
					"store", "tutorial_customer_served", false
				)
			)
			and not bool(
				store_config.get_value(
					"store", "tutorial_customer_exit_pending", false
				)
			)
		)


	load_line()
	GameClock.day_ended.connect(_on_day_ended)


# ==================================================
# RUN THE CUSTOMER SYSTEM
# ==================================================

func _process(delta: float) -> void:

	if saved_day != GameClock.get_day():
		clear_line()
		saved_day = GameClock.get_day()
		save_line()

	var scene := get_tree().current_scene

	if scene == null or not GAMEPLAY_SCENES.has(scene.scene_file_path):
		return

	if get_tree().paused:
		return

	for popup in get_tree().get_nodes_in_group("clock_pause"):
		if popup is Window and popup.visible:
			return

	# Customers who already bought something
	# finish leaving, even when the shop is closed.
	for i in range(leaving_customers.size() - 1, -1, -1):

		var leaving: Dictionary = leaving_customers[i]
		var wait_left: float = float(leaving.get("wait", 0.0))

		if wait_left > 0.0:
			leaving["wait"] = maxf(0.0, wait_left - delta)
		else:
			leaving["progress"] = minf(
				1.0,
				float(leaving.get("progress", 0.0))
				+ delta / EXIT_SECONDS
			)

		if float(leaving.get("progress", 0.0)) >= 1.0:
			print(leaving["name"], " left the store!")
			leaving_customers.remove_at(i)
		else:
			leaving_customers[i] = leaving

	# ==========================================
	# CUSTOMERS LEAVING AFTER CLOSING
	# ==========================================

	# Finish anyone already leaving after a sale first.
	if not closing_customers.is_empty() and leaving_customers.is_empty():

		if closing_gap_left > 0.0:
			closing_gap_left = maxf(
				0.0, closing_gap_left - delta
			)

		else:
			# Only the first customer moves.
			var departing: Dictionary = closing_customers[0]

			var turn_left: float = float(
				departing.get("turn_left", 0.0)
			)

			if turn_left > 0.0:
				departing["turn_left"] = maxf(
					0.0, turn_left - delta
				)

			else:
				departing["exit_progress"] = minf(
					1.0,
					float(departing.get("exit_progress", 0.0))
					+ delta / CLOSING_EXIT_SECONDS
				)

			if float(departing.get("exit_progress", 0.0)) >= 1.0:

				print(departing["name"], " left after closing!")

				closing_customers.remove_at(0)

				# Small separation between departing customers.
				closing_gap_left = CLOSING_EXIT_GAP_SECONDS

				line_changed.emit()

			else:
				closing_customers[0] = departing

	# No regular arrivals or checkout movement while
	# the store is closed or still emptying.
	if not can_receive_customers() or not closing_customers.is_empty():

		save_elapsed += delta

		if save_elapsed >= 1.0:
			save_elapsed = 0.0
			save_line()

		return

	# ==========================================
	# NORMAL INCOMING QUEUE
	# ==========================================

	for i in range(customers.size()):

		var entry: Dictionary = customers[i]

		var depth: float = float(
			entry.get("depth", 4.0)
		)

		var target: float = float(i)

		if front_step_left > 0.0:
			target = minf(float(i + 1), 4.0)

		entry["target_depth"] = target

		entry["depth"] = move_toward(
			depth,
			target,
			QUEUE_SPEED * delta
		)

		customers[i] = entry

	if front_step_left > 0.0:
		front_step_left = maxf(
			0.0, front_step_left - delta
		)

	var ready_now: bool = front_ready()

	if ready_now != last_front_ready:
		last_front_ready = ready_now
		line_changed.emit()
		save_line()

	# Schedule regular arrivals.
	if customers.size() < MAX_CUSTOMERS:

		if arrival_seconds_left < 0.0:
			schedule_next_customer()

		arrival_seconds_left -= delta

		if arrival_seconds_left <= 0.0:
			add_random_customer()
			schedule_next_customer()

	save_elapsed += delta

	if save_elapsed >= 1.0:
		save_elapsed = 0.0
		save_line()

# ==================================================
# STORE ACCESS
# ==================================================

func can_receive_customers() -> bool:
	return (
		shop_open
		and (
			GameClock.get_day() > 0
			or tutorial_completed
		)
	)



func set_shop_open(value: bool) -> void:

	if shop_open == value:
		return

	shop_open = value

	if not value:

		# Stop new arrivals.
		arrival_seconds_left = -1.0
		front_step_left = 0.0
		last_front_ready = false

		# Keep everybody's current position.
		for customer in customers:

			var closing: Dictionary = customer.duplicate(true)

			closing["exit_progress"] = 0.0
			closing["turn_left"] = CLOSING_TURN_SECONDS

			closing_customers.append(closing)

		customers.clear()

		# Depth 4 is closest to the entrance.
		# Depth 0 is the checkout counter.
		# Therefore, the person nearer the door
		# should leave first.
		closing_customers.sort_custom(
			func(a: Dictionary, b: Dictionary) -> bool:
				return float(a.get("depth", 4.0)) > float(b.get("depth", 4.0))
		)

		closing_gap_left = 0.0

	elif arrival_seconds_left < 0.0:
		schedule_next_customer()

	save_line()
	line_changed.emit()



func set_tutorial_completed(value: bool) -> void:
	tutorial_completed = value

	if not value and GameClock.get_day() == 0:
		clear_line()


# ==================================================
# ARRIVALS
# ==================================================

func schedule_next_customer() -> void:
	arrival_seconds_left = randf_range(
		MIN_ARRIVAL_SECONDS,
		MAX_ARRIVAL_SECONDS
	)


func add_random_customer() -> void:

	if customers.size() >= MAX_CUSTOMERS:
		return

	# Avoid duplicate characters in the same line.
	var available_names: Array = CUSTOMER_NAMES.duplicate()

	for entry in customers:
		available_names.erase(entry["name"])

	if available_names.is_empty():
		available_names = CUSTOMER_NAMES.duplicate()

	var customer_name: String = str(
		available_names.pick_random()
	)

	var amount: int = (
		randi_range(
			MIN_PURCHASE_DOLLARS,
			MAX_PURCHASE_DOLLARS
		) * 100
	)

	# If nobody is waiting, walk directly to checkout.
	var direct_to_counter: bool = customers.is_empty()

	customers.append({
		"name": customer_name,
		"amount_cents": amount,
		"depth": 4.0,
		"target_depth": float(customers.size()),
		"direct_to_counter": direct_to_counter
	})


	print(customer_name, " entered the store!")

	save_line()
	line_changed.emit()


# ==================================================
# CUSTOMER QUEUE
# ==================================================


func front_ready() -> bool:

	if not shop_open or not closing_customers.is_empty():
		return false

	if customers.is_empty():
		return false

	return (
		float(customers[0].get("depth", 4.0)) <= 0.01
		and front_step_left <= 0.0
	)


func get_walk_fraction(index: int) -> float:

	if index < 0 or index >= customers.size():
		return 0.0

	return clampf(
		float(customers[index].get("walk", 0.0))
		/ WALK_SECONDS,
		0.0,
		1.0
	)


func get_front_step_fraction() -> float:
	return clampf(
		1.0 - front_step_left / WALK_SECONDS,
		0.0,
		1.0
	)




func serve_front() -> Dictionary:

	if not front_ready():
		return {}

	# Record this sale exactly once.
	var served: Dictionary = customers[0].duplicate(true)
	customers.remove_at(0)

	# before approaching the counter.
	front_step_left = COUNTER_WAIT_SECONDS if not customers.is_empty() else 0.0

	# Move the completed customer into the exit lane.
	leaving_customers.append({
		"name": str(served["name"]),
		"progress": 0.0,
		"wait": 0.2
	})

	# Everyone remaining in line moves one place forward.
	for i in range(customers.size()):
		var entry: Dictionary = customers[i]
		entry["target_depth"] = float(i)
		customers[i] = entry

	last_front_ready = false

	save_line()
	line_changed.emit()

	return served




# ==================================================
# CLEAR AND SAVE
# ==================================================

func clear_line() -> void:
	customers.clear()
	leaving_customers.clear()
	closing_customers.clear()
	closing_gap_left = 0.0
	arrival_seconds_left = -1.0
	front_step_left = 0.0
	last_front_ready = false
	save_elapsed = 0.0

	save_line()
	line_changed.emit()


func _on_day_ended(_day_number: int) -> void:
	clear_line()
	saved_day = GameClock.get_day()
	save_line()


func save_line() -> void:

	var config := ConfigFile.new()

	config.set_value("line", "day", saved_day)
	config.set_value("line", "customers", customers)
	config.set_value("line", "leaving", leaving_customers)
	config.set_value("line", "closing", closing_customers)
	config.set_value("line", "closing_gap", closing_gap_left)
	config.set_value(
		"line", "next_arrival", arrival_seconds_left
	)
	config.set_value(
		"line", "front_step", front_step_left
	)

	if config.save(SAVE_PATH) != OK:
		push_error("Could not save customer line!")


func load_line() -> void:

	var config := ConfigFile.new()

	saved_day = GameClock.get_day()

	if config.load(SAVE_PATH) != OK:
		return

	var file_day: int = int(
		config.get_value("line", "day", -1)
	)

	if file_day != GameClock.get_day():
		return

	var saved_customers: Array = config.get_value(
		"line", "customers", []
	)

	for entry in saved_customers:

		if entry is Dictionary:

			var restored: Dictionary = entry.duplicate(true)

			# Convert customers from the old walking system,
			# if the save was created before these changes.
			if not restored.has("depth"):
				var old_progress: float = clampf(
					float(restored.get("walk", 0.0)) / WALK_SECONDS,
					0.0,
					1.0
				)

				var target_depth: float = float(customers.size())

				restored["depth"] = lerpf(
					4.0,
					target_depth,
					old_progress
				)

			restored["target_depth"] = float(customers.size())
			customers.append(restored)


	var saved_leaving: Array = config.get_value(
		"line", "leaving", []
	)

	for entry in saved_leaving:
		if entry is Dictionary:
			leaving_customers.append(entry.duplicate(true))

	var saved_closing: Array = config.get_value(
		"line", "closing", []
	)

	for entry in saved_closing:
		if entry is Dictionary:
			closing_customers.append(entry.duplicate(true))

	closing_gap_left = float(
		config.get_value("line", "closing_gap", 0.0)
	)

	arrival_seconds_left = float(
		config.get_value("line", "next_arrival", -1.0)
	)

	front_step_left = float(
		config.get_value("line", "front_step", 0.0)
	)

	last_front_ready = front_ready()
