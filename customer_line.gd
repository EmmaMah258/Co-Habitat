
extends Node

signal line_changed

# ==================================================
# CUSTOMER SETTINGS
# ==================================================

var SAVE_PATH: String:
	get:
		return SaveManager.path("customer_line_state.cfg")

var STORE_SAVE_PATH: String:
	get:
		return SaveManager.path("store_state.cfg")

const MIN_ARRIVAL_SECONDS: float = 10.0
const MAX_ARRIVAL_SECONDS: float = 30.0

const WALK_SECONDS: float = 1.8
const MAX_CUSTOMERS: int = 4

const RECENT_CUSTOMER_LIMIT: int = 3

const MIN_PURCHASE_DOLLARS: int = 8
const MAX_PURCHASE_DOLLARS: int = 40

const CUSTOMER_NAMES = [
	"Emma", "Claire", "Paige", "Zuri", "Sophie",
	"Elliot", "Milo", "Damian", "Beckett", "Grant"
]

# Chance that an ordinary shopper is generated.
const GENERATED_SHOPPER_CHANCE: float = 0.90

const GAMEPLAY_SCENES = [
	"res://store.tscn",
	"res://habitat.tscn",
	"res://habitat_items.tscn",
	"res://notebook.tscn",
	"res://open_notes.tscn",
	"res://customer_screen.tscn"
]

# Each entry stores name, purchase amount, and walking time.
var customers: Array[Dictionary] = []
var recent_customer_names: Array[String] = []

# Customers who have paid and are walking out.
var leaving_customers: Array[Dictionary] = []

const QUEUE_SPEED: float = 4.0 / 1.8
const EXIT_SECONDS: float = 1.8
const COUNTER_WAIT_SECONDS: float = 1

# How long ordinary shoppers will wait at checkout.
const CUSTOMER_PATIENCE_SECONDS: float = 15.0

var shop_open: bool = false
var tutorial_completed: bool = false

var arrival_seconds_left: float = -1.0
var front_step_left: float = 0.0

var saved_day: int = -1

var customers_arrived_today: int = 0
var next_generated_id: int = 0
var habitat_arrival_slot: int = 1

var last_front_ready: bool = false
var save_elapsed: float = 0.0

# Tracks the tutorial customer's departure off-screen.
var tutorial_exit_offscreen_elapsed: float = 0.0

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
	habitat_arrival_slot = randi_range(1, 5)
	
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
	
	# Remove any shoppers who are reserved for habitat orders.
	_remove_duplicate_habitat_shoppers()

	var scene := get_tree().current_scene

	if scene == null or not GAMEPLAY_SCENES.has(scene.scene_file_path):
		return

	if get_tree().paused:
		return


	# Pause customer movement, arrivals, and patience
	# whenever a gameplay popup pauses the clock.
	for popup in get_tree().get_nodes_in_group("clock_pause"):

		if not is_instance_valid(popup):
			continue

		if popup.is_queued_for_deletion():
			continue

		if popup is Window:
			if popup.visible:
				return

		elif popup is CanvasItem:
			if popup.is_visible_in_tree():
				return


	# Continue the Day 0 tutorial departure
	# even while visiting another gameplay screen.
	update_tutorial_exit_offscreen(delta)
	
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

	# Count down while an ordinary shopper is ready.
	_update_customer_patience(delta)

	var ready_now: bool = front_ready()

	if ready_now != last_front_ready:
		last_front_ready = ready_now
		line_changed.emit()
		save_line()



	
	# ==========================================
	# CUSTOMER ARRIVALS: 7 AM TO 7 PM ONLY
	# ==========================================

	if GameClock.is_night():

		# At 7 PM, cancel the next scheduled arrival.
		# Customers already inside can still shop.
		arrival_seconds_left = -1.0

	elif customers.size() < MAX_CUSTOMERS:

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
# RESERVE HABITAT CUSTOMERS
# ==================================================

func _get_reserved_habitat_names() -> Array[String]:
	var reserved: Array[String] = []
	var request: Dictionary = HabitatRequests.get_active_request()

	if request.is_empty():
		request = HabitatRequests.get_pending_request()

	for character in request.get("characters", []):
		var character_name: String = str(character)

		if not reserved.has(character_name):
			reserved.append(character_name)

	return reserved


# Remove any regular shoppers who are also
# assigned to the current habitat order.
func _remove_duplicate_habitat_shoppers() -> void:
	var reserved_names: Array[String] = _get_reserved_habitat_names()

	if reserved_names.is_empty():
		return

	var removed_any: bool = false

	for i in range(customers.size() - 1, -1, -1):
		var entry: Dictionary = customers[i]

		if str(entry.get("kind", "shop")) != "shop":
			continue

		if reserved_names.has(str(entry.get("name", ""))):
			customers.remove_at(i)
			removed_any = true

	if not removed_any:
		return

	for i in range(customers.size()):
		var entry: Dictionary = customers[i]
		entry["target_depth"] = float(i)
		customers[i] = entry

	last_front_ready = front_ready()

	save_line()
	line_changed.emit()
	
# ==================================================
# ARRIVALS
# ==================================================

# ==================================================
# HABITAT CUSTOMER ARRIVAL TIME
# ==================================================

func _habitat_arrival_time_reached(
	request: Dictionary
) -> bool:

	if request.is_empty():
		return false

	var request_day: int = int(request.get("day", -1))
	var today: int = GameClock.get_day()

	if request_day > today:
		return false

	# Toni's Day 0 tutorial is unchanged.
	if request_day == 0:
		return true

	# Each day's order arrives among the first five customers.
	return customers_arrived_today >= habitat_arrival_slot - 1

func schedule_next_customer() -> void:
	arrival_seconds_left = randf_range(
		MIN_ARRIVAL_SECONDS,
		MAX_ARRIVAL_SECONDS
	)

func add_random_customer() -> void:

	# Never admit a new customer after 7 PM
	# or before 7 AM.
	if GameClock.is_night():
		return

	if customers.size() >= MAX_CUSTOMERS:
		return

	# ==========================================
	# BLOCK RECENT AND CURRENT CUSTOMERS
	# ==========================================

	var blocked_names: Array[String] = []

	# Nobody from the last 3 arrivals can return yet.
	for recent_name in recent_customer_names:
		blocked_names.append(recent_name)

	# Nobody already waiting in line can enter again.
	for entry in customers:
		blocked_names.append(str(entry.get("name", "")))

	# Nobody currently walking out can enter again.
	for entry in leaving_customers:
		blocked_names.append(str(entry.get("name", "")))

	# Also check people leaving because we closed.
	for entry in closing_customers:
		blocked_names.append(str(entry.get("name", "")))

	# ==========================================
	# BUILD AVAILABLE CUSTOMER LIST
	# ==========================================

	var available_names: Array[String] = []

	for available_name in CUSTOMER_NAMES:
		var candidate: String = str(available_name)

		if not blocked_names.has(candidate):
			available_names.append(candidate)

	var customer_name: String = ""

	var customer_kind: String = "shop"
	var request_day: int = -1
	
	var generated_appearance: Dictionary = {}
	var generated_id: String = ""


	# ==========================================
	# CHECK FOR A HABITAT CUSTOMER
	# ==========================================

	var pending: Dictionary = (
		HabitatRequests.get_pending_request()
	)

	var habitat_already_waiting: bool = false

	for entry in customers:
		if str(entry.get("kind", "shop")) == "habitat":
			habitat_already_waiting = true
			break

	# Add only ONE habitat customer to the line.
	if (
		not pending.is_empty()
		and not habitat_already_waiting
		and _habitat_arrival_time_reached(pending)
	):
		var people: Array = pending.get("characters", [])

		if not people.is_empty():
			var special_name: String = str(people[0])

			# Habitat customers must follow the same
			# no-duplicates and 3-customer cooldown rules.
			if available_names.has(special_name):
				customer_name = special_name
				customer_kind = "habitat"
				request_day = int(pending["day"])

	# ==========================================
	# ORDINARY SHOPPING CUSTOMERS
	# ==========================================

	if customer_kind == "shop":

		var shop_choices: Array[String] = []
		var reserved_names: Array[String] = (
			_get_reserved_habitat_names()
		)

		for available_name in available_names:
			if not reserved_names.has(available_name):
				shop_choices.append(available_name)

		# Day 0 generated shoppers can arrive only
		# after the tutorial customer has left.
		var generated_allowed: bool = (
			GameClock.get_day() > 0
			or tutorial_completed
		)

		var choose_generated: bool = (
			generated_allowed
			and (
				randf() < GENERATED_SHOPPER_CHANCE
				or shop_choices.is_empty()
			)
		)

		if choose_generated:

			next_generated_id += 1

			generated_id = (
				"generated_%d" % next_generated_id
			)

			customer_name = (
				"Shopper %d" % next_generated_id
			)

			generated_appearance = (
				GeneratedCustomer.make_random_appearance()
			)

		else:

			if shop_choices.is_empty():
				return

			customer_name = shop_choices.pick_random()

	# ==========================================
	# RANDOM SHOPPING PURCHASE
	# ==========================================

	var amount: int = 0

	if customer_kind == "shop":
		amount = randi_range(
			MIN_PURCHASE_DOLLARS,
			MAX_PURCHASE_DOLLARS
		) * 100

	var direct_to_counter: bool = customers.is_empty()

	# ==========================================
	# ADD THE CUSTOMER
	# ==========================================


	var new_customer: Dictionary = {
		"name": customer_name,
		"kind": customer_kind,
		"request_day": request_day,
		"amount_cents": amount,
		"depth": 4.0,
		"target_depth": float(customers.size()),
		"direct_to_counter": direct_to_counter
	}

	# Generated shoppers carry their own appearance.
	if not generated_appearance.is_empty():

		new_customer["generated_id"] = generated_id

		new_customer["generated_appearance"] = (
			generated_appearance
		)

	customers.append(new_customer)


	# Ring the doorbell when a customer enters.
	SoundPlayer.play_customer_bell()

	customers_arrived_today += 1

	
	# ==========================================
	# UPDATE RECENT CUSTOMER HISTORY
	# ==========================================

	recent_customer_names.append(customer_name)

	# Only keep the last 3 arrivals.
	while recent_customer_names.size() > RECENT_CUSTOMER_LIMIT:
		recent_customer_names.pop_front()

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


func front_is_habitat() -> bool:

	if not front_ready():
		return false

	if customers.is_empty():
		return false

	return (
		str(customers[0].get("kind", "shop"))
		== "habitat"
	)



func serve_front() -> Dictionary:

	if not front_ready():
		return {}

	# Record this sale exactly once.
	var served: Dictionary = customers[0].duplicate(true)
	customers.remove_at(0)

	# before approaching the counter.
	front_step_left = COUNTER_WAIT_SECONDS if not customers.is_empty() else 0.0


	var departing: Dictionary = {
		"name": str(served["name"]),
		"kind": str(served.get("kind", "shop")),
		"request_day": int(
			served.get("request_day", -1)
		),
		"progress": 0.0,
		"wait": 0.2
	}

	# Generated customers must leave with the
	# same appearance they had when they entered.
	if served.has("generated_appearance"):

		departing["generated_id"] = str(
			served["generated_id"]
		)

		departing["generated_appearance"] = (
			served["generated_appearance"].duplicate(true)
		)

	leaving_customers.append(departing)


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
# DAY 0 TUTORIAL CUSTOMER - OFFSCREEN EXIT
# ==================================================

func update_tutorial_exit_offscreen(delta: float) -> void:

	var current_scene: Node = get_tree().current_scene

	if current_scene == null:
		return

	# The Store already animates this customer.
	# Never run both departure systems together.
	if current_scene.scene_file_path == "res://store.tscn":
		tutorial_exit_offscreen_elapsed = 0.0
		return

	# Update the saved progress every 0.1 seconds.
	tutorial_exit_offscreen_elapsed += delta

	if tutorial_exit_offscreen_elapsed < 0.1:
		return

	var elapsed: float = tutorial_exit_offscreen_elapsed
	tutorial_exit_offscreen_elapsed = 0.0

	var config := ConfigFile.new()

	if config.load(STORE_SAVE_PATH) != OK:
		return

	var exit_pending: bool = bool(
		config.get_value(
			"store",
			"tutorial_customer_exit_pending",
			false
		)
	)

	if not exit_pending:
		return

	var progress: float = float(
		config.get_value(
			"store",
			"tutorial_customer_exit_progress",
			0.0
		)
	)

	var was_closing: bool = bool(
		config.get_value(
			"store",
			"tutorial_closing_departure",
			false
		)
	)

	var was_served: bool = bool(
		config.get_value(
			"store",
			"tutorial_customer_served",
			false
		)
	)

	# Continue the same 1.8-second departure.
	progress = minf(
		1.0,
		progress + elapsed / EXIT_SECONDS
	)

	if progress < 1.0:

		config.set_value(
			"store",
			"tutorial_customer_exit_progress",
			progress
		)

		if config.save(STORE_SAVE_PATH) != OK:
			push_error("Could not save tutorial exit!")

		return

	# The tutorial customer has reached the door.
	config.set_value(
		"store",
		"tutorial_customer_exit_pending",
		false
	)

	config.set_value(
		"store",
		"tutorial_customer_exit_progress",
		0.0
	)

	config.set_value(
		"store",
		"tutorial_closing_departure",
		false
	)

	# If they left because the shop closed,
	# reset the arrival so they can return later.
	if was_closing:

		config.set_value(
			"store",
			"tutorial_customer_index",
			-1
		)

		config.set_value(
			"store",
			"tutorial_customer_announced",
			false
		)

		config.set_value(
			"store",
			"tutorial_customer_walk_progress",
			0.0
		)

	if config.save(STORE_SAVE_PATH) != OK:
		push_error("Could not finish tutorial exit!")
		return

	# A completed tutorial purchase unlocks
	# the regular customer system.
	if was_served and not was_closing:

		set_tutorial_completed(true)

		# Apply the normal checkout time cost once.
		GameClock.advance_time(15)


# ==================================================
# CLEAR AND SAVE
# ==================================================

func clear_line() -> void:

	# Reset generated IDs when initializing a new game.
	# Don't reset them during normal day changes.
	if saved_day == -1:
		next_generated_id = 0

	customers.clear()

	leaving_customers.clear()
	closing_customers.clear()
	closing_gap_left = 0.0
	arrival_seconds_left = -1.0
	front_step_left = 0.0
	last_front_ready = false
	save_elapsed = 0.0
	customers_arrived_today = 0
	habitat_arrival_slot = randi_range(1, 5)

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
	
	config.set_value(
		"line",
		"next_generated_id",
		next_generated_id
	)

	config.set_value(
		"line", "recent_names", recent_customer_names
	)
	config.set_value("line", "leaving", leaving_customers)
	config.set_value("line", "closing", closing_customers)
	config.set_value("line", "closing_gap", closing_gap_left)
	config.set_value(
		"line", "next_arrival", arrival_seconds_left
	)
	config.set_value(
		"line", "front_step", front_step_left
	)
	config.set_value("line", "arrivals_today", customers_arrived_today)
	config.set_value("line", "habitat_arrival_slot", habitat_arrival_slot)

	if config.save(SAVE_PATH) != OK:
		push_error("Could not save customer line!")


func load_line() -> void:

	var config := ConfigFile.new()

	saved_day = GameClock.get_day()

	if config.load(SAVE_PATH) != OK:
		return

	next_generated_id = int(
		config.get_value(
			"line",
			"next_generated_id",
			0
		)
	)

	# ==========================================
	# RESTORE RECENT CUSTOMER HISTORY
	# ==========================================

	recent_customer_names.clear()

	var saved_recent: Array = config.get_value(
		"line", "recent_names", []
	)

	for saved_name in saved_recent:
		var customer_name: String = str(saved_name)

		if (
			CUSTOMER_NAMES.has(customer_name)
			or customer_name.begins_with("Shopper ")
		):
			recent_customer_names.append(customer_name)

	# Keep at most the last 3 arrivals.
	while recent_customer_names.size() > RECENT_CUSTOMER_LIMIT:
		recent_customer_names.pop_front()
	
	var file_day: int = int(
		config.get_value("line", "day", -1)
	)

	if file_day != GameClock.get_day():
		return

	customers_arrived_today = int(
		config.get_value("line", "arrivals_today", 0)
	)

	habitat_arrival_slot = clampi(
		int(config.get_value("line", "habitat_arrival_slot", 1)),
		1,
		5
	)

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


# ==================================================
# CUSTOMER PATIENCE
# ==================================================

func get_front_patience_seconds() -> float:

	if not front_ready():
		return -1.0

	# Habitat-order customers have unlimited patience.
	if front_is_habitat():
		return -1.0

	return float(
		customers[0].get(
			"patience_seconds_left",
			CUSTOMER_PATIENCE_SECONDS
		)
	)


# ==================================================
# PAUSE CUSTOMER PATIENCE DURING POPUPS
# ==================================================

func _customer_patience_paused() -> bool:

	if get_tree().paused:
		return true

	for popup in get_tree().get_nodes_in_group("clock_pause"):

		if not is_instance_valid(popup):
			continue

		if popup.is_queued_for_deletion():
			continue

		if popup is Window:
			if popup.visible:
				return true

		elif popup is CanvasLayer:
			if popup.visible:
				return true

		elif popup is CanvasItem:
			if popup.is_visible_in_tree():
				return true

	return false


# ==================================================
# COUNT DOWN AT THE CHECKOUT COUNTER
# ==================================================

func _update_customer_patience(delta: float) -> void:

	if not front_ready():
		return

	if front_is_habitat():
		return

	if _customer_patience_paused():
		return

	var entry: Dictionary = customers[0]

	var seconds_left: float = float(
		entry.get(
			"patience_seconds_left",
			CUSTOMER_PATIENCE_SECONDS
		)
	)

	seconds_left = maxf(
		0.0,
		seconds_left - delta
	)

	entry["patience_seconds_left"] = seconds_left
	customers[0] = entry

	if seconds_left <= 0.0:
		_send_impatient_customer_home()


# ==================================================
# SEND AN IMPATIENT SHOPPER OUT WITHOUT A SALE
# ==================================================

func _send_impatient_customer_home() -> void:

	if not front_ready():
		return

	if str(customers[0].get("kind", "shop")) != "shop":
		return

	var customer: Dictionary = customers[0].duplicate(true)
	customers.remove_at(0)

	# Use the normal walk-out animation.
	var departing: Dictionary = {
		"name": str(customer.get("name", "")),
		"kind": "shop",
		"request_day": -1,
		"progress": 0.0,
		"wait": 0.2
	}

	# Preserve generated shoppers' appearances.
	if customer.has("generated_appearance"):

		departing["generated_id"] = str(
			customer.get("generated_id", "")
		)

		departing["generated_appearance"] = (
			customer["generated_appearance"].duplicate(true)
		)

	leaving_customers.append(departing)

	# Allow the remaining line to move forward.
	front_step_left = (
		COUNTER_WAIT_SECONDS
		if not customers.is_empty()
		else 0.0
	)

	for i in range(customers.size()):

		var entry: Dictionary = customers[i]
		entry["target_depth"] = float(i)
		customers[i] = entry

	last_front_ready = false


	save_line()
	line_changed.emit()

	# Explain customer patience the first time
	# an ordinary shopper leaves on Day 0.
	if GameClock.get_day() == 0:
		call_deferred(
			"_show_day_zero_customer_patience_tip"
		)


# ==================================================
# DAY 0 - CUSTOMER PATIENCE TUTORIAL
# ==================================================

func _show_day_zero_customer_patience_tip() -> void:

	# Day 0 only.
	if GameClock.get_day() != 0:
		return

	var current_scene: Node = get_tree().current_scene

	if not current_scene is Control:
		return

	var screen: Control = current_scene as Control

	# Don't overlap another illustrated popup.
	if screen.has_node("TutorialVisualCard"):
		return

	TutorialGuide.show_once(
		screen,
		"day_zero_customer_patience",
		"A Customer Left!",
		"Oops! That customer got tired of waiting.\n\n"
		+ "Regular shoppers wait 15 seconds once "
		+ "they reach the checkout counter.\n\n"
		+ "If the timer reaches 0, they'll leave "
		+ "without making a purchase!\n\n"
		+ "Help customers before their patience "
		+ "runs out.\n\n"
		+ "Don't worry! Habitat-order customers "
		+ "will always wait for you."
	)


func reload_slot() -> void:
	customers.clear()
	recent_customer_names.clear()
	leaving_customers.clear()
	closing_customers.clear()

	shop_open = false
	tutorial_completed = false

	arrival_seconds_left = -1.0
	front_step_left = 0.0
	closing_gap_left = 0.0
	tutorial_exit_offscreen_elapsed = 0.0

	last_front_ready = false
	save_elapsed = 0.0
	saved_day = -1
	customers_arrived_today = 0
	next_generated_id = 0
	habitat_arrival_slot = randi_range(1, 5)

	var store_config := ConfigFile.new()

	if store_config.load(STORE_SAVE_PATH) == OK:

		shop_open = bool(
			store_config.get_value(
				"store", "open", false
			)
		)

		tutorial_completed = (
			bool(store_config.get_value(
				"store",
				"tutorial_customer_served",
				false
			))
			and not bool(store_config.get_value(
				"store",
				"tutorial_customer_exit_pending",
				false
			))
		)

	load_line()
	line_changed.emit()
