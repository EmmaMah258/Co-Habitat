
extends Node

signal waiting_changed(is_waiting: bool)

var SAVE_PATH: String:
	get:
		return SaveManager.path("store_state.cfg")

const SETTINGS_SAVE_PATH = "user://settings.cfg"

const ARRIVAL_DELAY = 10.0
const CUSTOMER_WALK_SECONDS = 1.8

var customer_waiting: bool = false
var customer_at_counter: bool = false

var arrival_pending: bool = false
var arrival_token: int = 0

var walk_started_msec: int = 0


# ==========================================
# READY
# ==========================================

func _ready() -> void:

	var config := ConfigFile.new()

	if config.load(SAVE_PATH) == OK:

		customer_waiting = bool(
			config.get_value("store", "customer_waiting", false)
		)

		customer_at_counter = customer_waiting and bool(
			config.get_value(
				"store",
				"customer_at_counter",
				config.get_value(
					"store",
					"tutorial_customer_announced",
					false
				)
			)
		)

	GameClock.day_ended.connect(_on_day_ended)
	GameClock.time_changed.connect(_on_time_changed)

	if customer_waiting and not tutorial_customer_is_eligible():
		set_waiting(false)

	# Resume an unfinished walk after restarting the game
	if customer_waiting and not customer_at_counter:

		var saved_progress: float = clampf(
			float(config.get_value(
				"store",
				"tutorial_customer_walk_progress",
				0.0
			)),
			0.0,
			1.0
		)

		walk_started_msec = Time.get_ticks_msec() - roundi(
			saved_progress * CUSTOMER_WALK_SECONDS * 1000.0
		)


# ==========================================
# UPDATE CUSTOMER MOVEMENT
# ==========================================

func _process(_delta: float) -> void:

	# This continues while the player is in other scenes
	if customer_waiting and not customer_at_counter:

		if get_walk_progress() >= 1.0:
			mark_counter_reached()


# ==========================================
# GET CUSTOMER WALKING PROGRESS
# ==========================================

func get_walk_progress() -> float:

	if not customer_waiting:
		return 0.0

	if customer_at_counter:
		return 1.0

	return clampf(
		float(Time.get_ticks_msec() - walk_started_msec)
		/ (CUSTOMER_WALK_SECONDS * 1000.0),
		0.0,
		1.0
	)


# ==========================================
# CUSTOMER REACHES COUNTER
# ==========================================

func mark_counter_reached() -> void:

	if not customer_waiting or customer_at_counter:
		return

	if not tutorial_customer_is_eligible():
		return

	customer_at_counter = true

	# Remember that the customer finished walking
	var config := ConfigFile.new()
	config.load(SAVE_PATH)

	config.set_value(
		"store",
		"customer_at_counter",
		true
	)

	config.set_value(
		"store",
		"tutorial_customer_announced",
		true
	)

	config.set_value(
		"store",
		"tutorial_customer_walk_progress",
		1.0
	)

	if config.save(SAVE_PATH) != OK:
		push_error("Could not save customer arrival!")

	# Notify whichever scene is currently open
	waiting_changed.emit(true)


# ==========================================
# REQUEST CUSTOMER ARRIVAL
# ==========================================

func request_arrival() -> void:

	if customer_waiting or arrival_pending:
		return

	arrival_pending = true
	arrival_token += 1

	var token: int = arrival_token

	await get_tree().create_timer(
		ARRIVAL_DELAY
	).timeout

	if token != arrival_token:
		return

	arrival_pending = false

	# Make sure the store is still eligible
	if not tutorial_customer_is_eligible():
		return

	# Customer starts walking through the doors
	set_waiting(true)


# ==========================================
# CHECK CUSTOMER ELIGIBILITY
# ==========================================

func tutorial_customer_is_eligible() -> bool:

	if GameClock.get_day() != 0:
		return false

	var config := ConfigFile.new()

	if config.load(SAVE_PATH) != OK:
		return false

	return (
		bool(config.get_value("store", "open", false))
		and int(config.get_value("store", "tutorial_step", 0)) == 2
		and not bool(config.get_value(
			"store",
			"tutorial_customer_served",
			false
		))
	)


# ==========================================
# CHECK NOTIFICATION SETTINGS
# ==========================================

func notifications_enabled() -> bool:

	var config := ConfigFile.new()

	if config.load(SETTINGS_SAVE_PATH) != OK:
		return true

	return bool(config.get_value(
		"settings",
		"notifications",
		true
	))


# ==========================================
# UPDATE CUSTOMER WAITING STATE
# ==========================================

func set_waiting(value: bool) -> void:

	if customer_waiting == value:
		return

	customer_waiting = value
	customer_at_counter = false

	# Ring when the tutorial customer first enters.
	if value:
		SoundPlayer.play_customer_bell()


	# Start or reset the walking clock
	walk_started_msec = (
		Time.get_ticks_msec() if value else 0
	)

	var config := ConfigFile.new()
	config.load(SAVE_PATH)

	config.set_value(
		"store",
		"customer_waiting",
		value
	)

	config.set_value(
		"store",
		"customer_at_counter",
		false
	)

	if config.save(SAVE_PATH) != OK:
		push_error("Could not save customer notification!")

	waiting_changed.emit(value)


# ==========================================
# CANCEL CUSTOMER
# ==========================================

func cancel_customer() -> void:

	arrival_token += 1
	arrival_pending = false

	set_waiting(false)


# ==========================================
# DAY / TIME CHANGES
# ==========================================

func _on_day_ended(_day_number: int) -> void:
	cancel_customer()


func _on_time_changed() -> void:

	if GameClock.get_day() != 0:
		cancel_customer()


func reload_slot() -> void:
	# Cancel any arrival still pending from the old slot.
	arrival_token += 1
	arrival_pending = false

	customer_waiting = false
	customer_at_counter = false
	walk_started_msec = 0

	var config := ConfigFile.new()

	if config.load(SAVE_PATH) == OK:

		customer_waiting = bool(
			config.get_value(
				"store",
				"customer_waiting",
				false
			)
		)

		customer_at_counter = (
			customer_waiting
			and bool(config.get_value(
				"store",
				"customer_at_counter",
				false
			))
		)

		if customer_waiting and not customer_at_counter:

			var progress: float = clampf(
				float(config.get_value(
					"store",
					"tutorial_customer_walk_progress",
					0.0
				)),
				0.0,
				1.0
			)

			walk_started_msec = (
				Time.get_ticks_msec()
				- roundi(
					progress * CUSTOMER_WALK_SECONDS * 1000.0
				)
			)

	if customer_waiting and not tutorial_customer_is_eligible():
		customer_waiting = false
		customer_at_counter = false
		walk_started_msec = 0

	waiting_changed.emit(customer_at_counter)
