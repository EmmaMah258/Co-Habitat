
extends Node

# ==================================================
# HABITAT REQUESTS
# ==================================================

var SAVE_PATH: String:
	get:
		return SaveManager.path("habitat_requests.cfg")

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

# ==================================================
# HABITAT REQUEST BANKS
# ==================================================

# A-D are the four existing animal groups.
# E can choose any animal EXCEPT Ball Pythons.
const REQUEST_BANKS = [
	"A", "B", "C", "D", "E"
]

const BANK_E_TYPES = [
	"Corn Snake",
	"Lizard",
	"Frog"
]

# More specific species names for the order screens.
# Keep the existing Lizard/Frog groups for grading.
const ANIMAL_SPECIES = {
	"Chianti": "Gecko",
	"Sampson": "Gecko",
	"Rose": "Chameleon",
	"Tito": "Chameleon",
	"Chomp": "Pacman Frog",
	"Jewel": "Tree Frog"
}

# ==================================================
# RANDOM HABITAT STYLE PREFERENCES
# ==================================================

# Day 0 is always Natural.
# Banks A-E each get a DIFFERENT random preference.
const FUTURE_STYLE_POOL: Array[String] = [
	"Rocky",
	"Lush",
	"Colorful",
	"Woodland",
	"Fantasy",
	"Blue",
	"Purple",
	"Orange"
]

# Habitat customers arrive between 8 AM and 6 PM.
const EARLIEST_ARRIVAL_MINUTE: int = 8 * 60
const LATEST_ARRIVAL_MINUTE: int = 18 * 60

var requests: Array[Dictionary] = []
var completed_days: Array[int] = []
var completed_results: Array[Dictionary] = []

# -1 means there is no accepted habitat order.
var active_request_day: int = -1
var active_request_accepted_day: int = -1

# The last game day on which an order was accepted.
# Prevents accepting two habitat orders in one day.
var last_accepted_game_day: int = -1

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
		
		last_accepted_game_day = int(
			config.get_value(
				"requests",
				"last_accepted_game_day",
				active_request_accepted_day
			)
		)
		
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
		# LOAD ONLY COMPLETE SIX-ORDER SCHEDULES
		# ==========================================

		if requests.size() >= 6:
			return
	
	# ==========================================
	# NEW GAME OR INVALID SCHEDULE
	# ==========================================

	requests.clear()
	completed_days.clear()
	completed_results.clear()

	active_request_day = -1
	active_request_accepted_day = -1
	last_accepted_game_day = -1
	
	# Create Toni and the first four habitat orders.
	generate_requests()

	# Add the fifth post-tutorial order.
	if not _append_bank_e_request():
		push_error("Could not create habitat Bank E!")
		return

	# Randomize Banks A-E, keeping Toni first.
	_shuffle_future_requests()

	# Give each future order a unique theme
	# and a random customer arrival time.
	_assign_future_preferences()

	# Update bank letters and species names.
	_ensure_request_details()

	# Save the complete randomized schedule.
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
		"budget_cents": 10000,
		"style_preference": "Natural",
		"arrival_minute": 0,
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
			"budget_cents": HABITAT_GRADING.roll_budget(animal_type),
			"animal_texture":
				"res://assets/animals/%s/%s.png" % [
					ANIMAL_FOLDERS[animal_type],
					animal_name
				]
		})


# ==================================================
# ADD BANK E WITHOUT DUPLICATE ANIMALS OR CUSTOMERS
# ==================================================

func _append_bank_e_request() -> bool:

	var available_animals: Array[Dictionary] = []
	var used_animals: Array[String] = []
	var available_people: Array = HUMAN_POOL.duplicate()

	# Find everyone and every animal already assigned.
	for request in requests:

		used_animals.append(
			str(request.get("animal_name", ""))
		)

		for person in request.get("characters", []):
			available_people.erase(str(person))

	# Bank E excludes every Ball Python.
	for animal_type in BANK_E_TYPES:

		var options: Array = ANIMAL_POOLS[animal_type]

		for animal_name in options:

			if used_animals.has(str(animal_name)):
				continue

			available_animals.append({
				"animal_type": animal_type,
				"animal_name": str(animal_name)
			})

	if (
		available_animals.is_empty()
		or available_people.is_empty()
	):
		return false

	var choice: Dictionary = (
		available_animals.pick_random()
	)

	var animal_type: String = str(
		choice["animal_type"]
	)

	var animal_name: String = str(
		choice["animal_name"]
	)

	var customer_name: String = str(
		available_people.pick_random()
	)

	requests.append({
		"day": 5,
		"bank": "E",
		"characters": [customer_name],
		"animal_type": animal_type,
		"animal_species": str(
			ANIMAL_SPECIES.get(
				animal_name,
				animal_type
			)
		),
			"animal_name": animal_name,
			"budget_cents": HABITAT_GRADING.roll_budget(animal_type),
			"animal_texture":
			"res://assets/animals/%s/%s.png" % [
				ANIMAL_FOLDERS[animal_type],
				animal_name
			]
	})

	return true
	
	
# ==================================================
# RANDOMIZE HABITAT ORDERS A-E
# ==================================================

func _shuffle_future_requests() -> void:

	# Toni stays first, followed by five orders.
	if requests.size() != 6:
		return

	var future_orders: Array[Dictionary] = []

	# Copy only the five post-tutorial orders.
	for i in range(1, requests.size()):
		future_orders.append(
			requests[i].duplicate(true)
		)

	# Randomize their order.
	future_orders.shuffle()

	# Give each order its new day and bank.
	for i in range(future_orders.size()):

		var order: Dictionary = future_orders[i]

		order["day"] = i + 1
		order["bank"] = REQUEST_BANKS[i]

		requests[i + 1] = order

# ==================================================
# ASSIGN RANDOM THEMES AND ARRIVAL TIMES
# ==================================================

func _assign_future_preferences() -> void:

	# We should have Toni plus Banks A-E.
	if requests.size() != 6:
		push_error(
			"Expected six habitat requests!"
		)
		return

	# Randomize the nine available themes.
	var available_themes: Array[String] = (
		FUTURE_STYLE_POOL.duplicate()
	)

	available_themes.shuffle()

	# Skip Toni at index 0.
	# Each future order receives a unique theme.
	for i in range(1, requests.size()):

		var order: Dictionary = requests[i]

		order["style_preference"] = (
			available_themes[i - 1]
		)

		# Give every customer a random
		# arrival time between 8 AM and 6 PM.
		order["arrival_minute"] = randi_range(
			EARLIEST_ARRIVAL_MINUTE,
			LATEST_ARRIVAL_MINUTE
		)

		requests[i] = order

# ==================================================
# ADD BANK AND SPECIES LABELS TO EXISTING ORDERS
# ==================================================

func _ensure_request_details() -> bool:

	var changed: bool = false

	for i in range(requests.size()):

		var request: Dictionary = requests[i]

		var day: int = int(
			request.get("day", -1)
		)

		# Day 0 is Toni's tutorial.
		if day == 0:
			continue

		if day < 1 or day > REQUEST_BANKS.size():
			continue

		var bank_name: String = str(
			REQUEST_BANKS[day - 1]
		)

		if str(request.get("bank", "")) != bank_name:
			request["bank"] = bank_name
			changed = true

		var animal_type: String = str(
			request.get("animal_type", "")
		)

		var animal_name: String = str(
			request.get("animal_name", "")
		)

		var species: String = str(
			ANIMAL_SPECIES.get(
				animal_name,
				animal_type
			)
		)

		if str(request.get("animal_species", "")) != species:
			request["animal_species"] = species
			changed = true

		requests[i] = request

	return changed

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


# ==================================================
# CREATE ADDITIONAL HABITAT ORDERS AS DAYS ADVANCE
# ==================================================

func _ensure_future_requests() -> void:

	var today: int = GameClock.get_day()
	if today <= 5:
		return

	var last_day: int = 5
	for request in requests:
		last_day = maxi(last_day, int(request.get("day", -1)))

	if today <= last_day:
		return

	for new_day in range(last_day + 1, today + 1):

		# Repeat the five animal-bank categories.
		var bank_index: int = (new_day - 1) % REQUEST_BANKS.size()
		var bank_name: String = str(REQUEST_BANKS[bank_index])
		var animal_type: String = ""

		if bank_index == 4:
			animal_type = str(BANK_E_TYPES.pick_random())
		else:
			animal_type = str(FUTURE_ANIMAL_TYPES[bank_index])

		# Avoid recently used animals when possible.
		var recent_animals: Array[String] = []
		for previous in requests:
			if int(previous.get("day", -1)) >= new_day - 5:
				recent_animals.append(str(previous.get("animal_name", "")))

		var animal_choices: Array[String] = []
		for animal in ANIMAL_POOLS[animal_type]:
			if not recent_animals.has(str(animal)):
				animal_choices.append(str(animal))

		if animal_choices.is_empty():
			for animal in ANIMAL_POOLS[animal_type]:
				animal_choices.append(str(animal))

		var animal_name: String = animal_choices.pick_random()

		# Give the least-used named customers the next orders.
		var appearance_counts: Dictionary = {}
		for person in HUMAN_POOL:
			appearance_counts[str(person)] = 0

		for previous in requests:
			for person in previous.get("characters", []):
				var _charcter_name: String = str(person)
				if appearance_counts.has(_charcter_name):
					appearance_counts[_charcter_name] = int(appearance_counts[_charcter_name]) + 1

		var fewest: int = 999999
		for person in HUMAN_POOL:
			fewest = mini(fewest, int(appearance_counts[str(person)]))

		var people_choices: Array[String] = []
		for person in HUMAN_POOL:
			if int(appearance_counts[str(person)]) == fewest:
				people_choices.append(str(person))

		var previous_people: Array = requests.back().get("characters", [])
		if people_choices.size() > 1 and not previous_people.is_empty():
			people_choices.erase(str(previous_people[0]))

		var customer_name: String = people_choices.pick_random()

		# No Desert, and no repeated theme two orders in a row.
		var themes: Array[String] = FUTURE_STYLE_POOL.duplicate()
		themes.erase(str(requests.back().get("style_preference", "")))
		var theme: String = themes.pick_random()

		requests.append({
			"day": new_day,
			"bank": bank_name,
			"characters": [customer_name],
			"animal_type": animal_type,
			"animal_species": str(ANIMAL_SPECIES.get(animal_name, animal_type)),
			"animal_name": animal_name,
			"budget_cents": HABITAT_GRADING.roll_budget(animal_type),
			"style_preference": theme,
			"animal_texture": "res://assets/animals/%s/%s.png" % [
				ANIMAL_FOLDERS[animal_type], animal_name
			]
		})

	save_requests()

# ==================================================
# GET NEXT AVAILABLE HABITAT ORDER
# ==================================================

func get_pending_request() -> Dictionary:
	
	_ensure_future_requests()
	
	# Only one active habitat at a time.
	if active_request_day != -1:
		return {}

	# A customer cannot offer a second habitat
	# on a day when one was already accepted.
	if last_accepted_game_day == GameClock.get_day():
		return {}

	# Missed requests stay available.
	# Offer the oldest unfinished request first.
	for request in requests:

		var day: int = int(
			request.get("day", -1)
		)

		if day > GameClock.get_day():
			continue

		if completed_days.has(day):
			continue

		return request.duplicate(true)

	return {}


# ==================================================
# ACCEPT ONE HABITAT ORDER PER DAY
# ==================================================

func accept_pending_request() -> Dictionary:

	var request: Dictionary = get_pending_request()

	if request.is_empty():
		return {}

	var previous_last_day: int = (
		last_accepted_game_day
	)

	active_request_day = int(request["day"])
	active_request_accepted_day = GameClock.get_day()
	last_accepted_game_day = GameClock.get_day()

	if not save_requests():

		# Undo the acceptance if saving fails.
		active_request_day = -1
		active_request_accepted_day = -1
		last_accepted_game_day = previous_last_day

		return {}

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

	config.set_value(
		"requests",
		"last_accepted_game_day",
		last_accepted_game_day
	)

	if config.save(SAVE_PATH) != OK:
		push_error(
			"Could not save habitat request schedule!"
		)
		return false

	return true

# ==================================================
# NOTEBOOK KNOWLEDGE UNLOCKS HABITAT REQUIREMENTS
# ==================================================
# -1 = The customer tells you this requirement.
#  0 = Read the first Notebook clue.
#  1 = Read the second Notebook clue.
#  2 = Read the third Notebook clue.
#
# Earning a yellow clue is NOT enough.
# The player must click it in Notes.

const REQUIREMENT_CLUE_LINKS = {
	"python": [0, 1, 2],
	"corn": [0, 1, 2, -1],
	"gecko": [0, 1, 2],
	"chameleon": [0, 1, 2, -1],
	"pacman": [0, 1, 2],
	"treefrog": [0, 1, 2]
}

# Is this requirement known to the player?
func is_order_requirement_known(
	order: Dictionary,
	requirement_index: int
) -> bool:

	var animal_id: String = (
		_get_notebook_animal_id(order)
	)

	# Unknown animal types use existing behavior.
	if not REQUIREMENT_CLUE_LINKS.has(animal_id):
		return true

	var links: Array = (
		REQUIREMENT_CLUE_LINKS[animal_id]
	)

	if (
		requirement_index < 0
		or requirement_index >= links.size()
	):
		return true

	var clue_index: int = int(
		links[requirement_index]
	)

	# This requirement is supplied by the customer.
	if clue_index == -1:
		return true

	# ONLY reading the clue unlocks the requirement.
	return NotebookClues.is_revealed(
		animal_id,
		clue_index
	)


# Return requirements the player currently knows.
func get_order_clues(order: Dictionary) -> Array[String]:

	var clues: Array[String] = (
		get_all_order_clues(order)
	)

	for i in range(clues.size()):

		if not is_order_requirement_known(order, i):
			clues[i] = "???"

	return clues

# ==================================================
# CUSTOMER HABITAT REQUIREMENTS
# ==================================================


func get_all_order_clues(
	order: Dictionary
) -> Array[String]:

	var animal_type: String = str(
		order.get("animal_type", "")
	)

	var animal_name: String = str(
		order.get("animal_name", "")
	)

	var species: String = str(
		order.get("animal_species", "")
	)

	match animal_type:

		"Ball Python":
			return [
				"Two ground hiding places",
				"A bowl of fresh water",
				"A heat source with a thermostat"
			]

		"Corn Snake":
			return [
				"Two ground hiding places",
				"Branches for climbing",
				"A heat source with a thermostat",
				"A bowl of fresh water"
			]

		"Lizard":
			if (
				species == "Chameleon"
				or animal_name in ["Rose", "Tito"]
			):
				return [
					"Plants for shelter",
					"A misting system",
					"Branches for climbing",
					"A UVB light"
				]

			return [
				"A high Sky Hide",
				"Branches for climbing",
				"A Gecko Feeding Dish"
			]

		"Frog":
			if (
				species in [
					"Tree Frog", "Red-Eyed Tree Frog"
				]
				or animal_name == "Jewel"
			):
				return [
					"Plants and leafy cover",
					"A misting system",
					"Vines for climbing"
				]

			return [
				"A ground hiding place",
				"A shallow water bowl",
				"Plants for shelter"
			]

	return []


# ==================================================
# FIND THE NOTEBOOK PAGE FOR A COMPLETED HABITAT
# ==================================================

func _get_notebook_animal_id(order: Dictionary) -> String:

	var animal_type: String = str(
		order.get("animal_type", "")
	)

	var animal_name: String = str(
		order.get("animal_name", "")
	)

	var species: String = str(
		order.get("animal_species", animal_type)
	)

	match species:
		"Ball Python":
			return "python"

		"Corn Snake":
			return "corn"

		"Gecko", "Crested Gecko":
			return "gecko"

		"Chameleon":
			return "chameleon"

		"Tree Frog", "Red-Eyed Tree Frog":
			return "treefrog"

		"Pacman Frog", "Pac-Man Frog":
			return "pacman"

	# Older orders may only store Lizard or Frog.
	# Use the animal's name to identify its species.
	match animal_name:
		"Chianti", "Sampson":
			return "gecko"

		"Rose", "Tito":
			return "chameleon"

		"Jewel":
			return "treefrog"

		"Chomp":
			return "pacman"

	return ""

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

	if config.load(SaveManager.path("habitat_state.cfg")) != OK:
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
	automatic: bool = false,
	completion_day: int = -1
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
	result["submitted_day"] = (
		completion_day if completion_day >= 0 else GameClock.get_day()
	)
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


	# ==========================================
	# COMPLETED HABITAT: UNLOCK ANIMAL CLUES
	# ==========================================

	# Only reward clues after the completed habitat
	# result has been saved successfully.
	var notebook_animal_id: String = (
		_get_notebook_animal_id(order)
	)

	if not notebook_animal_id.is_empty():

		var unlocked_count: int = (
			NotebookClues.grant_remaining_clues(
				notebook_animal_id
			)
		)

		# Toni's Day 0 habitat teaches the player
		# how completing habitats unlocks Notes.
		if (
			int(order.get("day", -1)) == 0
			and str(order.get("animal_name", "")) == "Toni"
		):
			NotebookClues.queue_toni_completion_message()

		print(
			"Habitat completed! Unlocked ",
			unlocked_count,
			" clues for ",
			notebook_animal_id
		)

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

	return submit_active_request(true, finished_day)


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
