
extends RefCounted

# WANT: 30 points
# NEED: 50 points
# STYLE: 20 points (hidden during building)

const ITEMS = preload("res://habitat_items.gd")

static func _save_path() -> String:
	return SaveManager.path("habitat_state.cfg")

const SUBSTRATE_VALUE = 2000

# Customer budgets, in cents.
const BUDGETS = {
	"Ball Python": 10000,
	"Corn Snake": 9500,
	"Lizard": 11000,
	"Frog": 9500
}


# ==========================================
# RANDOM CUSTOMER BUDGET RANGES
# Amounts are in cents.
# ==========================================

const BUDGET_RANGES = {
	"Ball Python": [9000, 13000],
	"Corn Snake": [8500, 12000],
	"Lizard": [10000, 14000],
	"Frog": [8500, 11500]
}


# Generate a budget in $5 increments.
static func roll_budget(animal_type: String) -> int:

	var bounds: Array = BUDGET_RANGES.get(
		animal_type,
		[9000, 12000]
	)

	var minimum: int = int(bounds[0])
	var maximum: int = int(bounds[1])

	var steps: int = int(
		(maximum - minimum) / 500.0
	)

	return minimum + randi_range(0, steps) * 500


# Different orders have different style preferences.
const PREFERENCES = {
	0: "Natural",
	1: "Colorful",
	2: "Rocky",
	3: "Lush",
	4: "Natural"
}


static func get_budget(order: Dictionary) -> int:
	return int(order.get(
		"budget_cents",
		BUDGETS.get(
			str(order.get("animal_type", "")),
			10000
		)
	))


static func get_preference(order: Dictionary) -> String:
	return str(order.get(
		"style_preference",
		PREFERENCES.get(
			int(order.get("day", 0)),
			"Natural"
		)
	))


static func _has_prefix(
	items: Array,
	prefix: String
) -> bool:

	for item in items:
		if str(item.get("filename", "")).begins_with(prefix):
			return true

	return false


static func _has_filename(
	items: Array,
	names: Array[String]
) -> bool:

	for item in items:
		if str(item.get("filename", "")) in names:
			return true

	return false


# ==================================================
# IDENTIFY ITEM COLORS
# ==================================================

static func _color_for(item: Dictionary) -> String:

	var filename: String = str(
		item.get("filename", "")
	).to_lower()

	var variant: String = str(
		item.get("variant", "default")
	).to_lower()

	# Selected color variants take priority.
	if variant in ["orange", "blue", "purple", "green"]:
		return variant

	if variant == "plain":
		return "brown"

	# Otherwise, identify colors from filenames.
	if filename.contains("blue"):
		return "blue"

	if filename.contains("orange"):
		return "orange"

	if (
		filename.contains("purple")
		or filename.contains("crystal")
	):
		return "purple"

	if (
		filename.contains("black")
		or filename.begins_with("heat_")
	):
		return "black"

	if (
		filename.contains("gray")
		or filename.contains("rock")
		or filename.begins_with("bowl_")
	):
		return "gray"

	if (
		filename.begins_with("plant_")
		or filename.contains("plant")
	):
		return "green"

	return "brown"
	
# ==================================================
# CALCULATE THE COMPLETE HABITAT GRADE
# ==================================================

static func evaluate(order: Dictionary) -> Dictionary:

	if order.is_empty():
		return {}

	var order_day: int = int(order.get("day", -1))

	var config := ConfigFile.new()
	config.load(_save_path())

	var entries: Array = config.get_value(
		"habitat",
		"day_%d_placed_items" % order_day,
		[]
	)

	var tank: String = str(config.get_value(
		"habitat",
		"day_%d_selected_tank" % order_day,
		""
	))

	var substrate: bool = bool(config.get_value(
		"habitat",
		"day_%d_substrate" % order_day,
		false
	))

	var spent: int = SUBSTRATE_VALUE if substrate else 0

	var colors: Dictionary = {}
	var themes: Dictionary = {
		"Natural": 0,
		"Rocky": 0,
		"Lush": 0,
		"Colorful": 0,
		"Woodland": 0,
		"Fantasy": 0,
		"Blue": 0,
		"Purple": 0,
		"Orange": 0
	}

	var left: bool = false
	var right: bool = false
	var front: bool = false
	var back: bool = false

	var floor_cells: Dictionary = {}

	var tank_width: int = 8 if tank == "long" else 4
	var tank_depth: int = 4

	var decor_count: int = 0
	var preference: String = get_preference(order)
	var preferred_count: int = 0

	# ==========================================
	# REVIEW EVERY PLACED ITEM
	# ==========================================

	for entry in entries:

		if not entry is Dictionary:
			continue

		var filename: String = str(
			entry.get("filename", "")
		)

		var details: Dictionary = (
			ITEMS.ITEM_DETAILS.get(filename, {})
		)

		spent += int(details.get("price_cents", 0))

		var color: String = _color_for(entry)

		colors[color] = int(colors.get(color, 0)) + 1

		var is_plant: bool = (
			filename.begins_with("plant_")
			or filename.contains("Plant")
			or filename.contains("orchid")
		)

		var is_wood: bool = (
			filename.begins_with("stick_")
			or filename in [
				"hide_husk.png",
				"hide_stump.png"
			]
		)

		var is_rock: bool = (
			filename.contains("Rock")
			or filename.contains("fossil")
		)

		var is_fantasy: bool = (
			filename.contains("Mushroom")
			or filename.contains("mushrooms")
			or filename.contains("Crystal")
		)

		if is_plant or is_wood:
			themes["Natural"] += 1

		if is_rock:
			themes["Rocky"] += 1

		if is_fantasy:
			themes["Fantasy"] += 1

		if is_plant or is_wood or is_rock or is_fantasy:
			decor_count += 1

		# Customer's personal preference.
		match preference:

			"Natural":
				if is_plant or is_wood:
					preferred_count += 1

			"Colorful":
				if color in ["orange", "blue", "purple"]:
					preferred_count += 1

			"Rocky":
				if is_rock:
					preferred_count += 1

			"Lush":
				if is_plant:
					preferred_count += 1
			
			"Woodland":
				if (
					is_wood
					or filename.begins_with("decor_leaf")
					or filename in [
						"plant_bush.png",
						"plant_grass.png"
					]
				):
					preferred_count += 1

			"Fantasy":
				if is_fantasy:
					preferred_count += 1

			"Blue", "Purple", "Orange":
				if color == preference.to_lower():
					preferred_count += 1

		var origin: Vector3i = entry.get(
			"position", Vector3i.ZERO
		)

		var size: Vector3i = entry.get(
			"size", Vector3i.ONE
		)

		# Check whether decorations are spread out.
		if (
			float(origin.x) + float(size.x) / 2.0
			<= float(tank_width) / 2.0
		):
			left = true
		else:
			right = true

		if (
			float(origin.y) + float(size.y) / 2.0
			<= float(tank_depth) / 2.0
		):
			back = true
		else:
			front = true

		# Mounted accessories don't clutter the floor.
		var wall_item: bool = filename in [
			"decor_hangingPlantGreen.png",
			"decor_orchid.png",
			"decor_stickyPlant_OB.png",
			"bowl_gecko.png",
			"heat_thermostat.png",
			"hide_sky.png"
		]

		if origin.z == 0 and not wall_item:

			for x in range(origin.x, origin.x + size.x):
				for y in range(origin.y, origin.y + size.y):
					floor_cells["%d:%d" % [x, y]] = true

	# ==========================================
	# WANT - CUSTOMER HAPPINESS / 30
	# ==========================================

	var budget: int = get_budget(order)
	var over_budget: int = maxi(0, spent - budget)

	var budget_score: int = maxi(
		0,
		15 - ceili(float(over_budget) / 500.0) * 2
	)

	# Single-color themes reward more matching items.
	# Five matching items earn the full 10 points.
	var points_per_match: int = (
		2 if preference in [
			"Blue",
			"Purple",
			"Orange"
		]
		else 5
	)

	var preference_score: int = mini(
		10,
		preferred_count * points_per_match
	)

	var elapsed: int = maxi(
		0,
		GameClock.get_day()
		- int(order.get("accepted_day", order_day))
	)

	var timing_score: int = (
		5 if elapsed <= 1
		else (3 if elapsed == 2 else 0)
	)

	var want: int = (
		budget_score
		+ preference_score
		+ timing_score
	)

	
	# ==========================================
	# NEED - ANIMAL HAPPINESS / 50
	# ==========================================

	var animal: String = str(
		order.get("animal_type", "")
	)

	var species: String = str(
		order.get("animal_species", "")
	)

	var animal_name: String = str(
		order.get("animal_name", "")
	)

	var is_chameleon: bool = (
		species == "Chameleon"
		or animal_name in ["Rose", "Tito"]
	)

	var is_tree_frog: bool = (
		species in ["Tree Frog", "Red-Eyed Tree Frog"]
		or animal_name == "Jewel"
	)

	# Count suitable ground hides.
	var hide_count: int = 0

	for entry in entries:
		if not entry is Dictionary:
			continue

		var filename: String = str(
			entry.get("filename", "")
		)

		if (
			filename.begins_with("hide_")
			and filename != "hide_sky.png"
		):
			hide_count += 1

	var hides_required: int = (
		2 if animal in ["Ball Python", "Corn Snake"]
		else 1
	)

	var ground_hides: bool = (
		hide_count >= hides_required
	)

	var sky_hide: bool = _has_filename(
		entries, ["hide_sky.png"]
	)

	var water: bool = _has_filename(
		entries,
		["bowl_big.png", "bowl_small.png"]
	)

	var gecko_dish: bool = _has_filename(
		entries, ["bowl_gecko.png"]
	)

	var mister: bool = _has_filename(
		entries, ["bowl_mister.png"]
	)

	var heat_source: bool = _has_filename(
		entries,
		["heat_light.png", "heat_mat.png"]
	)

	var thermostat: bool = _has_filename(
		entries, ["heat_thermostat.png"]
	)

	var controlled_heat: bool = (
		heat_source and thermostat
	)

	var uvb: bool = _has_filename(
		entries, ["heat_uvb.png"]
	)

	var branches: bool = _has_prefix(
		entries, "stick_"
	)

	var vines: bool = _has_filename(
		entries,
		["stick_vines.png", "plant_vines.png"]
	)

	var plants: bool = (
		_has_prefix(entries, "plant_")
		or _has_filename(entries, [
			"decor_hangingPlantGreen.png",
			"decor_orchid.png",
			"decor_stickyPlant_OB.png"
		])
	)

	var leafy_cover: bool = _has_filename(
		entries,
		[
			"decor_leaf1.png",
			"decor_hangingPlantGreen.png",
			"plant_pothos.png",
			"plant_bush.png",
			"plant_vines.png"
		]
	)

	# ==========================================
	# SPECIES-SPECIFIC REQUIREMENTS
	# ==========================================

	var checks: Array[bool] = []

	match animal:

		"Ball Python":
			checks = [
				ground_hides,
				water,
				controlled_heat
			]

		"Corn Snake":
			checks = [
				ground_hides,
				branches,
				controlled_heat,
				water
			]

		"Lizard":
			if is_chameleon:
				checks = [
					plants,
					mister,
					branches,
					uvb
				]
			else:
				checks = [
					sky_hide,
					branches,
					gecko_dish
				]

		"Frog":
			if is_tree_frog:
				checks = [
					plants and leafy_cover,
					mister,
					vines
				]
			else:
				checks = [
					ground_hides,
					water,
					plants
				]

		_:
			checks = [
				ground_hides,
				water,
				controlled_heat
			]

	var met: int = 0

	for good in checks:
		if good:
			met += 1

	# Three or four requirements still total 30.
	var care_score: int = roundi(
		30.0 * float(met)
		/ float(checks.size())
	)

	# ==========================================
	# CORRECT ENCLOSURE TYPE
	# ==========================================

	var required_tank: String = "long"

	match animal:

		"Ball Python", "Corn Snake":
			required_tank = "long"

		"Lizard":
			required_tank = (
				"tall" if is_chameleon else "either"
			)

		"Frog":
			required_tank = (
				"tall" if is_tree_frog else "long"
			)

	var tank_correct: bool = false

	if required_tank == "either":
		tank_correct = tank in ["long", "tall"]
	else:
		tank_correct = tank == required_tank

	var tank_score: int = (
		10 if tank_correct else 0
	)

	# ==========================================
	# SUBSTRATE AND USABLE SPACE
	# ==========================================

	var floor_total: int = (
		tank_width * tank_depth
	)

	var free_ratio: float = clampf(
		1.0 - float(floor_cells.size())
		/ float(floor_total),
		0.0,
		1.0
	)

	var space_score: int = (
		5 if free_ratio >= 0.25
		else (2 if free_ratio >= 0.10 else 0)
	)

	var need: int = (
		care_score
		+ tank_score
		+ (5 if substrate else 0)
		+ space_score
	)

	# ==========================================
	# CUSTOMER-SPECIFIC COLOR SCORING / 7
	# ==========================================

	var orange_count: int = int(colors.get("orange", 0))
	var blue_count: int = int(colors.get("blue", 0))
	var purple_count: int = int(colors.get("purple", 0))
	var green_count: int = int(colors.get("green", 0))
	var brown_count: int = int(colors.get("brown", 0))
	var gray_count: int = int(colors.get("gray", 0))
	var black_count: int = int(colors.get("black", 0))

	var accents: int = (
		orange_count + blue_count + purple_count
	)

	var neutrals: int = (
		green_count + brown_count
		+ gray_count + black_count
	)

	# Reward repeated colors.
	var matching: bool = false

	for count in colors.values():
		if int(count) >= 2:
			matching = true
			break

	var color_score: int = 0

	if matching:
		color_score += 1

	# ==========================================
	# COMPLEMENTARY COLORS
	# ==========================================

	var orange_blue: bool = (
		orange_count > 0 and blue_count > 0
	)

	var purple_green: bool = (
		purple_count > 0 and green_count > 0
	)

	var too_many_colors: bool = (
		orange_blue and purple_green
	)

	# One complementary combination is good.
	if orange_blue or purple_green:
		color_score += 2

	# ==========================================
	# PERSONAL STYLE PREFERENCES
	# ==========================================

	match preference:

		"Natural":

			# Natural habitats look best with
			# earthy greens and browns.
			if green_count >= 1 and brown_count >= 1:
				color_score += 2

			if green_count + brown_count >= 3:
				color_score += 2

			# A neutral palette or one bright accent
			# keeps the design natural-looking.
			if accents <= 1 and (
				green_count + brown_count >= 2
			):
				color_score += 2

		"Rocky":

			# Gray and black stone-themed habitats.
			if gray_count >= 2:
				color_score += 2

			if gray_count >= 1 and black_count >= 1:
				color_score += 2

			if accents <= 1 and (
				gray_count + black_count >= 2
			):
				color_score += 2

		"Lush":

			# Lots of coordinated greenery.
			if green_count >= 2:
				color_score += 2

			if green_count >= 3:
				color_score += 2

			# One colorful accent is okay.
			if accents <= 1 and green_count >= 2:
				color_score += 2

		"Colorful":

			var bright_types: int = 0

			for color_name in [
				"orange", "blue", "purple"
			]:
				if colors.has(color_name):
					bright_types += 1

			# A coordinated colorful combination.
			if bright_types >= 2 or purple_green:
				color_score += 2

			# Neutral items give the accents contrast.
			if neutrals >= 2 and accents >= 1:
				color_score += 2

			# Reward variety without requiring
			# every bright color.
			if colors.size() >= 3 and accents >= 1:
				color_score += 2

		"Woodland":
			if green_count >= 1 and brown_count >= 1:
				color_score += 2

			if brown_count >= 2:
				color_score += 2

			if accents <= 1 and green_count + brown_count >= 3:
				color_score += 2

		"Fantasy":
			if blue_count >= 1 and purple_count >= 1:
				color_score += 2

			if int(themes["Fantasy"]) >= 2:
				color_score += 2

			if blue_count + purple_count >= 3:
				color_score += 2

		"Blue", "Purple", "Orange":
			var matching_color_count: int = int(
				colors.get(preference.to_lower(), 0)
			)

			if matching_color_count >= 2:
				color_score += 2

			if matching_color_count >= 3:
				color_score += 2

			if matching_color_count >= 5:
				color_score += 2
				
	# Maximum color score is seven points.
	color_score = mini(7, color_score)

	# ==========================================
	# TOO MANY COLORS PENALTY
	# ==========================================

	# Both complementary pairs are too busy,
	# regardless of customer preference.
	if too_many_colors:
		color_score = mini(3, color_score)

	elif (
		preference in [
			"Natural",
			"Rocky",
			"Lush",
			"Woodland"
		]
		and accents >= 2
	):
		color_score = mini(5, color_score)


	# ==========================================
	# BALANCE - 7 POINTS
	# ==========================================

	var balance_score: int = (
		(4 if left and right else 0)
		+ (3 if front and back else 0)
	)

	# ==========================================
	# CUSTOMER STYLE PREFERENCE - 6 POINTS
	# ==========================================

	# Every preference uses the same matching-item
	# count collected during habitat evaluation.
	var preferred_theme_items: int = preferred_count

	var theme_score: int = 0

	if decor_count >= 2:

		var preferred_ratio: float = clampf(
			float(preferred_theme_items)
			/ float(decor_count),
			0.0,
			1.0
		)

		if (
			preferred_theme_items >= 2
			and preferred_ratio >= 0.70
		):
			theme_score = 6

		elif (
			preferred_theme_items >= 2
			and preferred_ratio >= 0.50
		):
			theme_score = 4

		elif preferred_theme_items >= 1:
			theme_score = 2

	# ==========================================
	# TOTAL STYLE SCORE
	# ==========================================

	var style: int = (
		color_score
		+ balance_score
		+ theme_score
	)


	# ==========================================
	# FINAL GRADE
	# ==========================================

	var total: int = want + need + style
	var uncapped_total: int = total

	var missing_care: int = checks.size() - met


	if missing_care == 1:
		total = mini(total, 79)
	elif missing_care >= 2:
		total = mini(total, 59)


	var grade: String = "F"

	if total >= 90:
		grade = "A"
	elif total >= 80:
		grade = "B"
	elif total >= 70:
		grade = "C"
	elif total >= 60:
		grade = "D"

	# ==========================================
	# SHORT CUSTOMER STYLE HINTS
	# ==========================================

	var style_hint: String = (
		"Keep your decorations balanced and coordinated."
	)

	if color_score < 7:

		match preference:

			"Natural":
				style_hint = (
					"Mix greenery and wooden decorations."
				)

			"Rocky":
				style_hint = (
					"Combine rocks and fossils."
				)

			"Lush":
				style_hint = (
					"Layer plants and hanging vines."
				)

			"Colorful":
				style_hint = (
					"Coordinate colorful accents."
				)

			"Woodland":
				style_hint = (
					"Add branches, stumps, and leaves."
				)

			"Fantasy":
				style_hint = (
					"Pair mushrooms with crystals!"
				)

			"Blue":
				style_hint = (
					"Add more matching blue items!"
				)

			"Purple":
				style_hint = (
					"Repeat purple accents throughout."
				)

			"Orange":
				style_hint = (
					"Try more orange decorations!"
				)

	else:

		style_hint = (
			"Lovely color coordination!"
		)




	return {
		"want": want,
		"need": need,
		"style": style,
		"score": total,
		"uncapped_score": uncapped_total,
		"missing_care_count": missing_care,
		"grade": grade,

		# WANT breakdown: 30 points.
		"budget_points": budget_score,
		"preference_points": preference_score,
		"timing_points": timing_score,

		# NEED breakdown: 50 points.
		"care_points": care_score,
		"tank_points": tank_score,
		"substrate_points": 5 if substrate else 0,
		"space_points": space_score,

		# STYLE breakdown: 20 points.
		"color_points": color_score,
		"balance_points": balance_score,
		"theme_points": theme_score,

		# Existing report information.
		"budget_cents": budget,
		"value_cents": spent,
		"preference": preference,
		"preference_met": preferred_count,
		"care_met": met,
		"care_checks": checks,
		"hide_count": hide_count,
		"hides_required": hides_required,
		"substrate": substrate,
		"tank": tank,
		"required_tank": required_tank,
		"tank_correct": tank_correct,
		"free_ratio": free_ratio,
		"style_hint": style_hint,
		"item_count": entries.size()
	}
