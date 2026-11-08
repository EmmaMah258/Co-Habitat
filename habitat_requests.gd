
extends Node

# ==================================================
# HABITAT REQUESTS
# ==================================================

const SAVE_PATH: String = "user://habitat_requests.cfg"
const HABITAT_DEADLINE_DAYS: int = 3

const HABITAT_GRADING = preload(
	"res://habitat_grading.gd"
)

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
var completed_results: Array[Dictionary] = []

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
	completed_results.clear()

	active_request_day = -1
	active_request_accepted_day = -1

	var config := ConfigFile.new()

	if config.load(SAVE_PATH) == OK:

		# ==========================================
		# RESTORE CUSTOMER SCHEDULE
		# ==========================================

		var saved_requests: Array = config.get_value(
			"requests",
			"schedule",
			[]
		)

		for entry in saved_requests:
			if entry is Dictionary:
				requests.append(entry.duplicate(true))

		# ==========================================
		# RESTORE COMPLETED ORDERS
		# ==========================================

		var saved_completed: Array = config.get_value(
			"requests",
			"completed_days",
			[]
		)

		for day in saved_completed:
			completed_days.append(int(day))

		# ==========================================
		# RESTORE GRADING RESULTS
		# ==========================================

		var saved_results: Array = config.get_value(
			"requests",
			"completed_results",
			[]
		)

		for entry in saved_results:
			if entry is Dictionary:
				completed_results.append(
					entry.duplicate(true)
				)

		# ==========================================
		# RESTORE ACCEPTED ORDER
		# ==========================================

		# IMPORTANT: This must be OUTSIDE the
		# completed-results loop!
		active_request_day = int(config.get_value(
			"requests",
			"active_request_day",
			-1
		))

		active_request_accepted_day = int(
			config.get_value(
				"requests",
				"active_request_accepted_day",
				active_request_day
			)
		)

		# ==========================================
		# CHECK SAVED SCHEDULE
		# ==========================================

		if requests.size() == 5:

			if (
				active_request_day != -1
				and get_request_for_day(
					active_request_day
				).is_empty()
			):

				active_request_day = -1
				active_request_accepted_day = -1

				save_requests()

			return

	# ==========================================
	# NEW GAME OR INVALID SCHEDULE
	# ==========================================

	requests.clear()
	completed_days.clear()
	completed_results.clear()

	active_request_day = -1
	active_request_accepted_day = -1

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

func save_requests() -> bool:

	var config := ConfigFile.new()

	config.set_value(
		"requests", "schedule", requests
	)

	config.set_value(
		"requests", "completed_days", completed_days
	)

	config.set_value(
		"requests", "completed_results", completed_results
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
		return false

	return true
	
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
				"Two cozy hiding places",
				"A bowl of fresh water",
				"A safe, warm area"
			]

		"Corn Snake":
			return [
				"Two cozy hiding places",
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

# ==================================================
# FIND A PREVIOUS HABITAT RESULT
# ==================================================

func get_completed_result(day: int) -> Dictionary:

	for result in completed_results:
		if int(result.get("day", -1)) == day:
			return result.duplicate(true)

	return {}


# ==================================================
# CHECK WHETHER A HABITAT CAN BE SUBMITTED
# ==================================================

func get_submission_blocker() -> String:

	var order: Dictionary = get_active_request()

	if order.is_empty():
		return "There is no active habitat order."

	var day: int = int(order.get("day", -1))

	var config := ConfigFile.new()

	if config.load("user://habitat_state.cfg") != OK:
		return (
			"You need to purchase an enclosure "
			+ "and fill it with substrate first!"
		)

	# Check whether an enclosure was selected.
	var selected_tank: String = str(
		config.get_value(
			"habitat",
			"day_%d_selected_tank" % day,
			""
		)
	)

	if selected_tank not in ["long", "tall"]:
		return (
			"You need to purchase an enclosure "
			+ "before submitting this habitat!"
		)

	# Check whether substrate was purchased.
	var has_substrate: bool = bool(
		config.get_value(
			"habitat",
			"day_%d_substrate" % day,
			false
		)
	)

	if not has_substrate:
		return (
			"Your enclosure needs substrate "
			+ "before it can be submitted!"
		)

	# Everything required is ready!
	return ""

# ==================================================
# SUBMIT AND GRADE THE ACTIVE HABITAT
# ==================================================

func submit_active_request(
	automatic: bool = false
) -> Dictionary:

	var order: Dictionary = get_active_request()

	if order.is_empty():
		return {}

	var day: int = int(order.get("day", -1))

	# Protect against submitting an order twice.
	if completed_days.has(day):
		return {}

	# Manual submissions require a purchased tank
	# with substrate. Deadline grading is exempt.
	if not automatic:
		if get_submission_blocker() != "":
			return {}

	var result: Dictionary = (
		HABITAT_GRADING.evaluate(order)
	)

	if result.is_empty():
		return {}

	var grade: String = str(result["grade"])

	var habitat_value: int = int(
		result["value_cents"]
	)

	var budget: int = int(
		result["budget_cents"]
	)

	# Customers reimburse supplies up to their budget.
	var covered_value: int = mini(
		habitat_value,
		budget
	)

	var payment: int = covered_value

	# Grade-based payment adjustments.
	match grade:
		"A":
			payment += 2000
		"B":
			payment += 1200
		"C":
			payment += 500
		"D":
			payment = roundi(
				float(covered_value) * 0.75
			)
		_:
			payment = roundi(
				float(covered_value) * 0.40
			)

	# MoneyManager prevents duplicate payouts.
	if not MoneyManager.add_habitat_income_once(
		day,
		payment
	):
		push_error("Could not save habitat payment!")
		return {}

	var actual_payment: int = int(
		MoneyManager.paid_habitat_orders.get(
			str(day),
			payment
		)
	)

	result["day"] = day
	result["animal_name"] = str(
		order.get("animal_name", "")
	)
	result["animal_type"] = str(
		order.get("animal_type", "")
	)
	result["payment_cents"] = actual_payment
	result["submitted_day"] = GameClock.get_day()
	result["automatic"] = automatic

	# Preserve the original state if saving fails.
	var previous_accepted_day: int = (
		active_request_accepted_day
	)

	completed_results.append(
		result.duplicate(true)
	)

	completed_days.append(day)
	active_request_day = -1
	active_request_accepted_day = -1

	if not save_requests():

		completed_results.pop_back()
		completed_days.erase(day)

		active_request_day = day
		active_request_accepted_day = (
			previous_accepted_day
		)

		return {}

	# No leftover item should carry into another order.
	SceneManager.pending_habitat_item.clear()

	return result


# ==================================================
# HABITAT DEADLINE
# ==================================================

func get_active_deadline_day() -> int:

	if active_request_day < 0:
		return -1

	var accepted_day: int = (
		active_request_accepted_day
		if active_request_accepted_day >= 0
		else active_request_day
	)

	# The day the order is accepted counts as Day 1.
	return accepted_day + HABITAT_DEADLINE_DAYS - 1


# ==================================================
# DAYS LEFT TO BUILD
# ==================================================

func get_active_days_remaining() -> int:

	var deadline_day: int = get_active_deadline_day()

	if deadline_day < 0:
		return 0

	return maxi(
		0,
		deadline_day - GameClock.get_day() + 1
	)


# ==================================================
# AUTOMATIC SUBMISSION WHEN DEADLINE EXPIRES
# ==================================================

func auto_submit_for_finished_day(
	finished_day: int
) -> Dictionary:

	var deadline_day: int = get_active_deadline_day()

	if deadline_day < 0:
		return {}

	# Keep the order until the end of its final day.
	if finished_day < deadline_day:
		return {}

	# Reuse manual grading and payment logic.
	return submit_active_request(true)


# ==================================================
# FIND AN AUTOMATIC SUBMISSION FOR A GIVEN DAY
# ==================================================

func get_automatic_result_for_day(
	finished_day: int
) -> Dictionary:

	for result in completed_results:

		if not bool(result.get("automatic", false)):
			continue

		if int(result.get("submitted_day", -1)) != finished_day:
			continue

		return result.duplicate(true)

	return {}
