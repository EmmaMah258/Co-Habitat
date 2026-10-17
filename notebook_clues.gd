
extends Node

# ==========================================
# NOTEBOOK CLUE MANAGER
# ==========================================

signal clues_changed(animal_id: String)

const ANIMAL_IDS = [
	"python",
	"corn",
	"gecko",
	"chameleon",
	"pacman",
	"treefrog"
]

const CLUES_PER_ANIMAL = 3

# One save file for all notebook progress
const SAVE_PATH = "user://notebook_state.cfg"

var clue_progress: Dictionary = {}
var saving_blocked: bool = false


# ==========================================
# REMEMBER LAST NOTEBOOK PAGE
# ==========================================

# -1 = closed notebook cover
# 0-9 = open notebook pages
var last_page: int = -1


func set_last_page(page: int) -> void:

	if saving_blocked:
		return

	# Keep the page within valid limits
	var new_page: int = clampi(page, -1, 9)

	# Don't save if the page hasn't changed
	if last_page == new_page:
		return

	var previous_page: int = last_page

	# Remember the new page
	last_page = new_page

	# Save alongside the animal clues
	if not save_progress():
		last_page = previous_page


# ==========================================
# READY
# ==========================================

func _ready() -> void:

	# Prepare all six animals
	for animal_id in ANIMAL_IDS:

		clue_progress[animal_id] = {
			"earned": [false, false, false],
			"revealed": [false, false, false]
		}

	# Load existing notebook progress
	load_progress()


# ==========================================
# CHECK CLUE PROGRESS
# ==========================================

func valid_clue(animal_id: String, clue_index: int) -> bool:

	return (
		clue_progress.has(animal_id)
		and clue_index >= 0
		and clue_index < CLUES_PER_ANIMAL
	)


func is_earned(animal_id: String, clue_index: int) -> bool:

	if not valid_clue(animal_id, clue_index):
		return false

	var progress: Dictionary = clue_progress[animal_id]

	return progress["earned"][clue_index]


func is_revealed(animal_id: String, clue_index: int) -> bool:

	if not valid_clue(animal_id, clue_index):
		return false

	var progress: Dictionary = clue_progress[animal_id]

	return progress["revealed"][clue_index]


# ==========================================
# CHECK FOR NEW NOTEBOOK DISCOVERIES
# ==========================================

func has_unread_clues() -> bool:

	for animal_id in ANIMAL_IDS:

		for i in range(CLUES_PER_ANIMAL):

			# Earned but not yet added to notebook
			if is_earned(animal_id, i) and not is_revealed(animal_id, i):
				return true

	# No unread discoveries remaining
	return false
	
# ==========================================
# AWARD A SPECIFIC CLUE
# ==========================================

func grant_clue(animal_id: String, clue_index: int) -> bool:

	if saving_blocked:
		return false

	if not valid_clue(animal_id, clue_index):
		return false

	# Prevent duplicate rewards
	if is_earned(animal_id, clue_index):
		return false

	var progress: Dictionary = clue_progress[animal_id]
	var earned: Array = progress["earned"]

	# Mark the clue as earned
	earned[clue_index] = true

	# Save progress
	if not save_progress():
		earned[clue_index] = false
		return false

	# Notify the notebook
	clues_changed.emit(animal_id)

	return true


# ==========================================
# REVEAL AN EARNED CLUE
# ==========================================

func reveal_clue(animal_id: String, clue_index: int) -> bool:

	if saving_blocked:
		return false

	# Only earned clues can be revealed
	if not is_earned(animal_id, clue_index):
		return false

	# Don't reveal the same clue twice
	if is_revealed(animal_id, clue_index):
		return false

	var progress: Dictionary = clue_progress[animal_id]
	var revealed: Array = progress["revealed"]

	# Add the handwritten clue to the notebook
	revealed[clue_index] = true

	# Save progress
	if not save_progress():
		revealed[clue_index] = false
		return false

	# Notify the notebook
	clues_changed.emit(animal_id)

	return true


# ==========================================
# RANDOM CUSTOMER REWARD
# ==========================================

func grant_random_clue() -> Dictionary:

	var available: Array[Dictionary] = []

	# Find every clue that hasn't been earned
	for animal_id in ANIMAL_IDS:

		for i in range(CLUES_PER_ANIMAL):

			if not is_earned(animal_id, i):

				available.append({
					"animal": animal_id,
					"index": i
				})

	# No clues remaining
	if available.is_empty():
		return {}

	# Choose one random undiscovered clue
	var choice: Dictionary = available.pick_random()

	var success: bool = grant_clue(
		str(choice["animal"]),
		int(choice["index"])
	)

	if not success:
		return {}

	return choice


# ==========================================
# HABITAT COMPLETION REWARD
# ==========================================

func grant_remaining_clues(animal_id: String) -> int:

	if saving_blocked:
		return 0

	if not clue_progress.has(animal_id):
		return 0

	var count: int = 0

	# Unlock every remaining clue for this animal
	for i in range(CLUES_PER_ANIMAL):

		if grant_clue(animal_id, i):
			count += 1

	return count


# ==========================================
# RESTORE SAVED ANIMAL PROGRESS
# ==========================================

func apply_saved_clues(
	animal_id: String,
	saved_data: Variant
) -> void:

	if not clue_progress.has(animal_id):
		return

	if not (saved_data is Dictionary):
		return

	var earned_raw: Variant = saved_data.get("earned", [])
	var revealed_raw: Variant = saved_data.get("revealed", [])

	var earned: Array = []
	var revealed: Array = []

	for i in range(CLUES_PER_ANIMAL):

		var was_earned: bool = false
		var was_revealed: bool = false

		# Restore earned clues
		if earned_raw is Array and i < earned_raw.size():
			was_earned = earned_raw[i] == true

		# Restore revealed clues
		if revealed_raw is Array and i < revealed_raw.size():
			was_revealed = revealed_raw[i] == true

		# Revealed clues always count as earned
		earned.append(was_earned or was_revealed)
		revealed.append(was_revealed)

	clue_progress[animal_id] = {
		"earned": earned,
		"revealed": revealed
	}


# ==========================================
# LOAD NOTEBOOK PROGRESS
# ==========================================

func load_progress() -> void:

	# If no save exists, create a fresh one
	if not FileAccess.file_exists(SAVE_PATH):

		last_page = -1

		if not save_progress():
			push_error("Could not create notebook save!")

		return

	# Load the existing save file
	var config := ConfigFile.new()

	var error: Error = config.load(SAVE_PATH)

	if error != OK:

		push_error("Could not load notebook_state.cfg!")

		# Protect existing progress from being overwritten
		saving_blocked = true
		return

	# ==========================================
	# LOAD ANIMAL CLUES
	# ==========================================

	for animal_id in ANIMAL_IDS:

		apply_saved_clues(
			animal_id,
			{
				"earned": config.get_value(
					animal_id,
					"earned",
					[]
				),

				"revealed": config.get_value(
					animal_id,
					"revealed",
					[]
				)
			}
		)

	# ==========================================
	# LOAD LAST NOTEBOOK PAGE
	# ==========================================

	var saved_page: Variant = config.get_value(
		"notebook",
		"last_page",
		-1
	)

	if saved_page is int:

		last_page = clampi(saved_page, -1, 9)

	else:

		last_page = -1


# ==========================================
# SAVE NOTEBOOK PROGRESS
# ==========================================

func save_progress() -> bool:

	if saving_blocked:
		return false

	var config := ConfigFile.new()

	# ==========================================
	# SAVE ALL SIX ANIMALS
	# ==========================================

	for animal_id in ANIMAL_IDS:

		var progress: Dictionary = clue_progress[animal_id]

		config.set_value(
			animal_id,
			"earned",
			progress["earned"]
		)

		config.set_value(
			animal_id,
			"revealed",
			progress["revealed"]
		)

	# ==========================================
	# SAVE LAST NOTEBOOK PAGE
	# ==========================================

	config.set_value(
		"notebook",
		"last_page",
		last_page
	)

	# ==========================================
	# WRITE SAVE FILE
	# ==========================================

	var error: Error = config.save(SAVE_PATH)

	if error != OK:

		push_error("Could not save notebook_state.cfg!")
		return false

	return true
