
extends RefCounted

# ==================================================
# LIFETIME GAME STATISTICS
# ==================================================

static func _stats_path() -> String:
	return SaveManager.path("game_stats.cfg")


static func _habitat_path() -> String:
	return SaveManager.path("habitat_state.cfg")


# Add to a permanent statistic.
static func add(key: String, amount: int = 1) -> void:

	var config := ConfigFile.new()
	config.load(_stats_path())

	config.set_value(
		"stats",
		key,
		int(config.get_value("stats", key, 0)) + amount
	)

	if config.save(_stats_path()) != OK:
		push_warning("Could not save statistic: " + key)


# Read a saved statistic.
static func get_count(key: String) -> int:

	var config := ConfigFile.new()

	if config.load(_stats_path()) != OK:
		return 0

	return int(config.get_value("stats", key, 0))


# Only show the automatic celebration once.
static func win_was_shown() -> bool:

	var config := ConfigFile.new()

	if config.load(_stats_path()) != OK:
		return false

	return bool(
		config.get_value("stats", "win_shown", false)
	)


static func mark_win_shown() -> void:

	var config := ConfigFile.new()
	config.load(_stats_path())

	config.set_value("stats", "win_shown", true)

	if config.save(_stats_path()) != OK:
		push_warning("Could not save Win Screen state!")


# The original six habitats unlock the celebration.
# Later orders can continue after the milestone.
static func game_is_complete() -> bool:

	for day in range(6):
		if not HabitatRequests.completed_days.has(day):
			return false

	return true

# Average the numeric habitat scores,
# then convert the result into a letter grade.
static func average_grade() -> String:

	if HabitatRequests.completed_results.is_empty():
		return "N/A"

	var total: int = 0

	for result in HabitatRequests.completed_results:
		total += int(result.get("score", 0))

	var average: float = (
		float(total)
		/ float(HabitatRequests.completed_results.size())
	)

	if average >= 90.0:
		return "A"
	if average >= 80.0:
		return "B"
	if average >= 70.0:
		return "C"
	if average >= 60.0:
		return "D"

	return "F"


# Count successful shopping purchases plus
# the actual people in completed habitat orders.
static func customers_helped() -> int:

	var total: int = get_count("shopping_customers")

	for result in HabitatRequests.completed_results:

		var result_day: int = int(
			result.get("day", -1)
		)

		for order in HabitatRequests.requests:

			if int(order.get("day", -2)) == result_day:

				var people: Array = order.get(
					"characters", []
				)

				total += people.size()
				break

	return total


# Read the final saved versions of all completed
# habitats to find the most frequently placed item.
static func most_placed_item() -> String:

	var config := ConfigFile.new()

	if config.load(_habitat_path()) != OK:
		return "None"

	var counts: Dictionary = {}
	var names: Dictionary = {}

	for result in HabitatRequests.completed_results:

		var day: int = int(result.get("day", -1))

		var entries: Array = config.get_value(
			"habitat",
			"day_%d_placed_items" % day,
			[]
		)

		for entry in entries:

			if not entry is Dictionary:
				continue

			var filename: String = str(
				entry.get("filename", "")
			)

			if filename.is_empty():
				continue

			counts[filename] = (
				int(counts.get(filename, 0)) + 1
			)

			names[filename] = str(
				entry.get(
					"name",
					filename.get_basename().replace("_", " ")
				)
			)

	var best_key: String = ""
	var best_count: int = 0

	for key in counts.keys():

		if int(counts[key]) > best_count:
			best_key = str(key)
			best_count = int(counts[key])

	if best_key.is_empty():
		return "None"

	return "%s (%d)" % [
		str(names[best_key]),
		best_count
	]


# Compare all available animal names with
# those encountered in completed orders.
static func unseen_animals() -> Array[String]:

	var seen: Array[String] = []

	for result in HabitatRequests.completed_results:
		seen.append(
			str(result.get("animal_name", ""))
		)

	var all_names: Array[String] = ["Toni"]

	for group in HabitatRequests.ANIMAL_POOLS.values():

		for animal in group:

			var name: String = str(animal)

			if not all_names.has(name):
				all_names.append(name)

	var unseen: Array[String] = []

	for name in all_names:

		if not seen.has(name):
			unseen.append(name)

	unseen.sort()
	return unseen
