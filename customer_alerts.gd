
extends Node

signal waiting_changed(is_waiting: bool)

const SAVE_PATH = "user://store_state.cfg"
const SETTINGS_SAVE_PATH = "user://settings.cfg"
const ARRIVAL_DELAY = 2.0

var customer_waiting: bool = false
var arrival_pending: bool = false
var arrival_token: int = 0


func _ready() -> void:
	var config = ConfigFile.new()

	if config.load(SAVE_PATH) == OK:
		customer_waiting = bool(
			config.get_value("store", "customer_waiting", false)
		)

	GameClock.day_ended.connect(_on_day_ended)
	GameClock.time_changed.connect(_on_time_changed)

	# Discard a stale notification from an earlier session.
	if customer_waiting and not tutorial_customer_is_eligible():
		set_waiting(false)


func request_arrival() -> void:
	if customer_waiting or arrival_pending:
		return

	arrival_pending = true
	arrival_token += 1
	var token = arrival_token

	await get_tree().create_timer(ARRIVAL_DELAY).timeout

	if token != arrival_token:
		return

	arrival_pending = false

	# Check eligibility again after the timer, even if a scene changed.
	if not tutorial_customer_is_eligible():
		return

	set_waiting(true)


func tutorial_customer_is_eligible() -> bool:
	if GameClock.get_day() != 0:
		return false

	var config = ConfigFile.new()
	if config.load(SAVE_PATH) != OK:
		return false

	return (
		bool(config.get_value("store", "open", false))
		and int(config.get_value("store", "tutorial_step", 0)) == 2
		and not bool(config.get_value("store", "tutorial_customer_served", false))
	)


func notifications_enabled() -> bool:
	var config = ConfigFile.new()
	if config.load(SETTINGS_SAVE_PATH) != OK:
		return true
	return bool(config.get_value("settings", "notifications", true))


func set_waiting(value: bool) -> void:
	if customer_waiting == value:
		return

	customer_waiting = value

	var config = ConfigFile.new()
	config.load(SAVE_PATH)
	config.set_value("store", "customer_waiting", value)

	if config.save(SAVE_PATH) != OK:
		push_error("Could not save customer notification!")

	waiting_changed.emit(customer_waiting)


func cancel_customer() -> void:
	arrival_token += 1
	arrival_pending = false
	set_waiting(false)


func _on_day_ended(_day_number: int) -> void:
	cancel_customer()


func _on_time_changed() -> void:
	# go_to_next_morning() changes the day without emitting day_ended.
	if GameClock.get_day() != 0:
		cancel_customer()
