
extends Node

# ==========================================
# NOTEBOOK CLUE MANAGER
# ==========================================

signal clues_changed(animal_id: String)

signal notes_acknowledged

# Animal groups shown in the notebook tabs.
const CLUE_GROUPS = {
	"Snakes": ["python", "corn"],
	"Lizards": ["gecko", "chameleon"],
	"Frogs": ["pacman", "treefrog"]
}

# How many earned clues the player has been notified about.
var acknowledged_earned_count: int = 0

const ANIMAL_IDS = [
	"python",
	"corn",
	"gecko",
	"chameleon",
	"pacman",
	"treefrog"
]

const CLUES_PER_ANIMAL = 3

var SAVE_PATH: String:
	get:
		return SaveManager.path("notebook_state.cfg")

var clue_progress: Dictionary = {}
var saving_blocked: bool = false

# ==================================================
# NOTEBOOK PAGE COMPLETION CELEBRATIONS
# ==================================================

const ANIMAL_PAGE_NAMES = {
	"python": "Ball Python",
	"corn": "Corn Snake",
	"gecko": "Gecko",
	"chameleon": "Chameleon",
	"pacman": "Pacman Frog",
	"treefrog": "Tree Frog"
}

# Pages waiting for their congratulations overlay.
var pending_completed_pages: Array[String] = []
# Remember which animal pages already showed
# their completion congratulations.
var celebrated_pages: Array[String] = []
# Toni gets a special tutorial explanation.
var toni_explanation_pending: bool = false

# Prevent two congratulations dialogs at once.
var completion_popup_open: bool = false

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
# NOTEBOOK NOTIFICATIONS AND TAB COUNTERS
# ==========================================

func count_earned_clues() -> int:
	var total: int = 0

	for animal_id in ANIMAL_IDS:
		for clue_index in range(CLUES_PER_ANIMAL):
			if is_earned(animal_id, clue_index):
				total += 1

	return total


# Show the bell only for discoveries made
# since the player last opened Notes.
func has_new_clue_alert() -> bool:
	return count_earned_clues() > acknowledged_earned_count


# Opening Notes acknowledges the bell.
# It does NOT reveal or delete any clues.
func acknowledge_notes_opened() -> void:
	var total: int = count_earned_clues()

	if acknowledged_earned_count == total:
		return

	var previous: int = acknowledged_earned_count
	acknowledged_earned_count = total

	if not save_progress():
		acknowledged_earned_count = previous
		return

	notes_acknowledged.emit()


# Count discovered but unrevealed clues
# for one animal-group tab.
func count_unrevealed_in_group(group_name: String) -> int:
	var total: int = 0
	var animals: Array = CLUE_GROUPS.get(group_name, [])

	for animal_id in animals:
		for clue_index in range(CLUES_PER_ANIMAL):

			if (
				is_earned(str(animal_id), clue_index)
				and not is_revealed(str(animal_id), clue_index)
			):
				total += 1

	return total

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

	
	# Mark the clue as earned.
	earned[clue_index] = true

	# Did this clue complete the entire animal page?
	var page_complete: bool = true

	for earned_value in earned:
		if not bool(earned_value):
			page_complete = false
			break

	if (
		page_complete
		and not pending_completed_pages.has(animal_id)
		and not celebrated_pages.has(animal_id)
	):
		pending_completed_pages.append(animal_id)

	# Save the clue and any new celebration together.
	if not save_progress():
		earned[clue_index] = false

		if page_complete:
			pending_completed_pages.erase(animal_id)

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

	# Remember which discoveries were acknowledged.
	acknowledged_earned_count = maxi(0, int(
		config.get_value(
			"notebook",
			"acknowledged_earned_count",
			0
		)
	))
	
	# Restore celebrations already shown.
	celebrated_pages.clear()

	var saved_celebrations: Array = config.get_value(
		"notebook",
		"celebrated_pages",
		[]
	)

	for entry in saved_celebrations:
		var animal_id: String = str(entry)

		if (
			animal_id in ANIMAL_IDS
			and not pending_completed_pages.has(animal_id)
			and not celebrated_pages.has(animal_id)
		):
			pending_completed_pages.append(animal_id)
			
	# ==========================================
	# RESTORE UNREAD COMPLETION NOTIFICATIONS
	# ==========================================

	pending_completed_pages.clear()

	var saved_notifications: Array = config.get_value(
		"notebook",
		"pending_completed_pages",
		[]
	)

	for saved_id in saved_notifications:
		var animal_id: String = str(saved_id)

		if (
			animal_id in ANIMAL_IDS
			and not pending_completed_pages.has(animal_id)
		):
			pending_completed_pages.append(animal_id)

	toni_explanation_pending = bool(
		config.get_value(
			"notebook",
			"toni_explanation_pending",
			false
		)
	)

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
	
	config.set_value(
		"notebook",
		"celebrated_pages",
		celebrated_pages
	)
	# ==========================================
	# SAVE COMPLETED PAGE NOTIFICATIONS
	# ==========================================

	config.set_value(
		"notebook",
		"pending_completed_pages",
		pending_completed_pages
	)

	config.set_value(
		"notebook",
		"toni_explanation_pending",
		toni_explanation_pending
	)
	
	config.set_value(
		"notebook",
		"acknowledged_earned_count",
		acknowledged_earned_count
	)
	
	# ==========================================
	# WRITE SAVE FILE
	# ==========================================

	var error: Error = config.save(SAVE_PATH)

	if error != OK:

		push_error("Could not save notebook_state.cfg!")
		return false

	return true

# ==================================================
# TONI'S SPECIAL NOTEBOOK EXPLANATION
# ==================================================

func queue_toni_completion_message() -> void:

	# Never repeat Toni's explanation if
	# the Ball Python page was celebrated already.
	if celebrated_pages.has("python"):
		return

	# Queue the message only if it isn't waiting.
	if not pending_completed_pages.has("python"):
		pending_completed_pages.append("python")

	toni_explanation_pending = true

	if not save_progress():
		push_warning(
			"Could not save Toni's notebook message!"
		)

# ==================================================
# SHOW PENDING COMPLETED PAGE CELEBRATIONS
# ==================================================

func show_pending_page_completions(
	screen: Control,
	after: Callable = Callable()
) -> void:

	if completion_popup_open:
		return

	_show_next_completed_page_popup(screen, after)


func _show_next_completed_page_popup(
	screen: Control,
	after: Callable
) -> void:

	if not is_instance_valid(screen):
		return

	if not screen.is_inside_tree():
		return

	# All messages have been shown.
	# Continue whatever the player was doing.
	if pending_completed_pages.is_empty():

		if after.is_valid():
			after.call()

		return

	var animal_id: String = (
		pending_completed_pages[0]
	)

	var animal_name: String = str(
		ANIMAL_PAGE_NAMES.get(
			animal_id,
			animal_id.capitalize()
		)
	)

	var is_toni: bool = (
		animal_id == "python"
		and toni_explanation_pending
	)


	# ==========================================
	# NOTEBOOK PAGE COMPLETION MESSAGE
	# ==========================================

	var message: String = (
		"You've earned all the clues for %s!\n\n"
		+ "Open your Notebook and click the yellow "
		+ "clues to read them.\n\n"
		+ "Unread clues will still appear as ??? "
		+ "in habitat requirements."
	) % animal_name

	# ==========================================
	# TONI'S SPECIAL DAY 0 EXPLANATION
	# ==========================================

	if is_toni:
		message = (
			"You've earned all the Ball Python clues!\n\n"
			+ "Finishing a habitat automatically earns "
			+ "any remaining clues for that animal.\n\n"
			+ "But earning isn't the same as learning!\n\n"
			+ "Open your Notebook and click each yellow "
			+ "clue to reveal the care information."
		)

	# ==========================================
	# SHOW OUR CUSTOM ILLUSTRATED POPUP
	# ==========================================

	completion_popup_open = TutorialGuide.show_visual(
		screen,
		"Notebook Page Complete!",
		[
			{
				"icon": "res://assets/ui/Notes/clueButtons/hide_clue_discovered.png",
				"title": animal_name + " Clues Earned!",
				"text": message
			}
		],
		"Yellow clues must be read to unlock care requirements.",
		_on_completed_page_card_closed.bind(
			screen,
			after,
			is_toni
		)
	)


# ==================================================
# FINISH A COMPLETED NOTEBOOK PAGE POPUP
# ==================================================

func _on_completed_page_card_closed(
	screen: Control,
	after: Callable,
	is_toni: bool
) -> void:

	if not completion_popup_open:
		return

	# Mark the celebration as shown only after
	# the player closes our custom popup.
	if not pending_completed_pages.is_empty():

		var finished_animal: String = (
			pending_completed_pages.pop_front()
		)

		if not celebrated_pages.has(finished_animal):
			celebrated_pages.append(finished_animal)

	# Toni's explanation happens only once.
	if is_toni:
		toni_explanation_pending = false

	if not save_progress():
		push_warning(
			"Could not save Notebook celebration!"
		)

	# Wait until the old card has been removed.
	await get_tree().process_frame

	completion_popup_open = false

	if not is_instance_valid(screen):
		return

	if not screen.is_inside_tree():
		return

	# Show another completed page, if one is queued.
	# Otherwise, run the original continuation.
	_show_next_completed_page_popup(
		screen,
		after
	)


# ==================================================
# RESET NOTEBOOK FOR A NEW PLAYTHROUGH
# ==================================================

func reset_for_new_game() -> void:

	saving_blocked = false

	clue_progress.clear()

	for animal_id in ANIMAL_IDS:

		clue_progress[animal_id] = {
			"earned": [false, false, false],
			"revealed": [false, false, false]
		}

	pending_completed_pages.clear()
	celebrated_pages.clear()

	toni_explanation_pending = false
	completion_popup_open = false

	acknowledged_earned_count = 0
	last_page = -1

	if not save_progress():
		push_error("Could not reset the Notebook!")

	for animal_id in ANIMAL_IDS:
		clues_changed.emit(animal_id)


# Reset memory, then load the selected slot.
func reload_slot() -> void:
	saving_blocked = false

	clue_progress.clear()

	for animal_id in ANIMAL_IDS:
		clue_progress[animal_id] = {
			"earned": [false, false, false],
			"revealed": [false, false, false]
		}

	pending_completed_pages.clear()
	celebrated_pages.clear()

	toni_explanation_pending = false
	completion_popup_open = false

	acknowledged_earned_count = 0
	last_page = -1

	load_progress()

	for animal_id in ANIMAL_IDS:
		clues_changed.emit(animal_id)

	notes_acknowledged.emit()
