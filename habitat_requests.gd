
extends Node

# ==================================================
# HABITAT REQUESTS
# ==================================================

const SAVE_PATH: String = "user://habitat_requests.cfg"

# Emma and Grant are reserved for Toni's tutorial.
# Every later habitat customer is unique.
const HUMAN_POOL = [
	"Claire", "Paige", "Zuri", "Sophie",
	"Elliot", "Milo", "Damian", "Beckett"
]

# One new habitat request per day.
const FUTURE_ANIMAL_TYPES = [
	"python", "corn", "lizard", "frog"
]

const ANIMAL_POOLS = {
	"python": ["Leo", "Lola", "Pie"],
	"corn": ["Ash", "Elmo", "Lilac", "Topaz"],
	"lizard": ["Chianti", "Rose", "Sampson", "Tito"],
	"frog": ["Chomp", "Jewel"]
}

const ANIMAL_FOLDERS = {
	"python": "Snake/BallPython",
	"corn": "Snake/CornSnake",
	"lizard": "Lizard",
	"frog": "Frog"
}

var requests: Array[Dictionary] = []
var completed_days: Array[int] = []


# ==================================================
# INITIALIZATION
# ==================================================

func _ready() -> void:
	load_or_create_requests()


func load_or_create_requests() -> void:
	var config := ConfigFile.new()

	if config.load(SAVE_PATH) == OK:
		var saved_requests: Array = config.get_value(
			"requests", "schedule", []
		)

		for entry in saved_requests:
			if entry is Dictionary:
				requests.append(entry.duplicate(true))

		var saved_completed: Array = config.get_value(
			"requests", "completed_days", []
		)

		for day in saved_completed:
			completed_days.append(int(day))

		if requests.size() == 5:
			return

		requests.clear()
		completed_days.clear()

	generate_requests()
	save_requests()


# ==================================================
# GENERATE UNIQUE CUSTOMERS
# ==================================================

func generate_requests() -> void:

	# Day 0 is NEVER random.
	requests.append({
		"day": 0,
		"characters": ["Emma", "Grant"],
		"animal_type": "python",
		"animal_name": "Toni",
		"animal_texture":
			"res://assets/animals/Snake/BallPython/Toni.png"
	})

	# Shuffle the human characters only once.
	var people: Array = HUMAN_POOL.duplicate()
	people.shuffle()

	for i in range(FUTURE_ANIMAL_TYPES.size()):
		var animal_type: String = FUTURE_ANIMAL_TYPES[i]
		var options: Array = ANIMAL_POOLS[animal_type]

		var animal_name: String = str(
			options.pick_random()
		)

		var character_name: String = str(people[i])

		requests.append({
			"day": i + 1,
			"characters": [character_name],
			"animal_type": animal_type,
			"animal_name": animal_name,
			"animal_texture":
				"res://assets/animals/%s/%s.png" % [
					ANIMAL_FOLDERS[animal_type],
					animal_name
				]
		})


# ==================================================
# GET A DAY'S HABITAT REQUEST
# ==================================================

func get_request_for_day(day: int) -> Dictionary:

	# Completed customers cannot return.
	if completed_days.has(day):
		return {}

	for request in requests:
		if int(request.get("day", -1)) == day:
			return request.duplicate(true)

	return {}


func get_current_request() -> Dictionary:
	return get_request_for_day(GameClock.get_day())


# ==================================================
# COMPLETE A HABITAT REQUEST
# ==================================================

func complete_request_for_day(day: int) -> void:

	if get_request_for_day(day).is_empty():
		return

	completed_days.append(day)
	save_requests()


func complete_current_request() -> void:
	complete_request_for_day(GameClock.get_day())


# ==================================================
# SAVE REQUESTS
# ==================================================

func save_requests() -> void:
	var config := ConfigFile.new()

	config.set_value(
		"requests", "schedule", requests
	)

	config.set_value(
		"requests", "completed_days", completed_days
	)

	if config.save(SAVE_PATH) != OK:
		push_error(
			"Could not save habitat request schedule!"
		)
