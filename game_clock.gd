
extends Node

signal time_changed
signal day_ended(day_number: int)

const SAVE_PATH = "user://clock_state.cfg"
const MINUTES_PER_DAY = 1440
const START_TIME = 420 # Day 0, 7:00 AM
const MORNING_START = 420 # 7:00 AM

var total_minutes: int = START_TIME

var summary_day: int = 0


func _ready() -> void:
	load_clock()



func advance_time(minutes: int) -> void:
	if minutes <= 0:
		return

	var previous_day = get_day()

	total_minutes += minutes

	save_clock()
	time_changed.emit()

	# Did we cross midnight?
	if get_day() > previous_day:
		summary_day = previous_day
		day_ended.emit(previous_day)



func get_day() -> int:
	return int(total_minutes / float(MINUTES_PER_DAY))


func get_hour() -> int:
	return int((total_minutes % MINUTES_PER_DAY) / 60.0)


func get_minute() -> int:
	return total_minutes % 60


func is_night() -> bool:
	return get_hour() >= 19 or get_hour() < 7


func get_time_string() -> String:
	var hour = get_hour()
	var minute = get_minute()

	var period = "AM"
	if hour >= 12:
		period = "PM"

	var display_hour = hour % 12
	if display_hour == 0:
		display_hour = 12

	return "Day %d - %d:%02d %s" % [
		get_day(),
		display_hour,
		minute,
		period
	]


func save_clock() -> void:
	var config = ConfigFile.new()

	config.set_value("clock", "total_minutes", total_minutes)
	var error = config.save(SAVE_PATH)

	if error != OK:
		push_error("Could not save game clock!")


func load_clock() -> void:
	var config = ConfigFile.new()

	if config.load(SAVE_PATH) == OK:
		total_minutes = int(
			config.get_value("clock", "total_minutes", START_TIME)
		)


func reset_clock() -> void:
	total_minutes = START_TIME
	save_clock()
	time_changed.emit()

func go_to_next_morning() -> void:
	var current_day_index = get_day()
	var minutes_today = total_minutes % MINUTES_PER_DAY

	if minutes_today < MORNING_START:
		total_minutes = current_day_index * MINUTES_PER_DAY + MORNING_START
	else:
		total_minutes = (current_day_index + 1) * MINUTES_PER_DAY + MORNING_START

	save_clock()
	time_changed.emit()
