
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
	"Ball Python", "Corn Snake", "Lizard", "Frog"
]

const ANIMAL_POOLS = {
	"Ball Python": ["Leo", "Lola", "Pie"],
	"Corn Snake": ["Ash", "Elmo", "Lilac", "Topaz"],
	"Lizard": ["Chianti", "Rose", "Sampson", "Tito"],
	"Frog": ["Chomp", "Jewel"]
}

const ANIMAL_FOLDERS = {
	"Ball Python": "Snake/BallPython",
	"Corn Snake": "Snake/CornSnake",
	"Lizard": "Lizard",
	"Frog": "Frog"
}

var requests: Array[Dictionary] = []
var completed_days: Array[int] = []

# -1 means there is no accepted habitat order.
var active_request_day: int = -1
var active_request_accepted_day: int = -1

# ==================================================
# INITIALIZATION
# ==================================================

func _ready() -> void:
	load_or_create_requests()



func load_or_create_requests() -> void:
	requests.clear()
	completed_days.clear()
	active_request_day = -1
	active_request_accepted_day = -1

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

		# Restore the accepted habitat request.
		active_request_day = int(config.get_value(
			"requests",
			"active_request_day",
			-1
		))
		
		active_request_accepted_day = int(config.get_value(
			"requests",
			"active_request_accepted_day",
			active_request_day
		))

		if requests.size() == 5:
			# Don't restore a completed request.
			if (
				active_request_day != -1
				and get_request_for_day(
					active_request_day
				).is_empty()
			):
				active_request_day = -1
				save_requests()

			return

		requests.clear()
		completed_days.clear()
		active_request_day = -1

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
		"animal_type": "Ball Python",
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

	if active_request_day == day:
		active_request_day = -1
		active_request_accepted_day = -1

	save_requests()


func complete_current_request() -> void:
	if active_request_day != -1:
		complete_request_for_day(active_request_day)

# ==================================================
# STORE HABITAT ORDERS
# ==================================================

func get_pending_request() -> Dictionary:
	# Finish the current habitat before offering another.
	if active_request_day != -1:
		return {}

	# Requests become available on their scheduled day.
	# Missed requests remain available on later days.
	for request in requests:
		var day: int = int(request.get("day", -1))

		if day > GameClock.get_day():
			continue

		if completed_days.has(day):
			continue

		return request.duplicate(true)

	return {}


func accept_pending_request() -> Dictionary:
	var request: Dictionary = get_pending_request()

	if request.is_empty():
		return {}

	active_request_day = int(request["day"])
	active_request_accepted_day = GameClock.get_day()
	save_requests()

	return request


func get_active_request() -> Dictionary:

	if active_request_day == -1:
		return {}

	var request: Dictionary = (
		get_request_for_day(active_request_day)
	)

	if not request.is_empty():
		request["accepted_day"] = (
			active_request_accepted_day
			if active_request_accepted_day >= 0
			else active_request_day
		)

	return request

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
	
	config.set_value(
		"requests",
		"active_request_day",
		active_request_day
	)
	
	config.set_value(
		"requests",
		"active_request_accepted_day",
		active_request_accepted_day
	)

	if config.save(SAVE_PATH) != OK:
		push_error(
			"Could not save habitat request schedule!"
		)


# ==================================================
# CUSTOMER HABITAT REQUIREMENTS
# ==================================================

func get_order_clues(order: Dictionary) -> Array[String]:

	var animal_type: String = str(
		order.get("animal_type", "")
	)

	match animal_type:

		"Ball Python":
			return [
				"A cozy hiding place",
				"A bowl of fresh water",
				"A safe, warm area"
			]

		"Corn Snake":
			return [
				"A secure hiding place",
				"Branches for exploring",
				"A warm resting area"
			]

		"Lizard":
			return [
				"Comfortable hiding spots",
				"Safe plants or decorations",
				"Fresh water"
			]

		"Frog":
			return [
				"Plants and shelter",
				"Fresh water",
				"Safe habitat decorations"
			]

	return []
