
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

	# Count every individual hide placed in the habitat.
	# Identical hides count separately.
	var hide_count: int = 0

	for entry in entries:
		if not entry is Dictionary:
			continue

		var filename: String = str(
			entry.get("filename", "")
		)

		if filename.begins_with("hide_"):
			hide_count += 1

	var animal_type: String = str(
		order.get("animal_type", "")
	)

	# Ball Pythons and Corn Snakes need two hides.
	# Everything else only needs one.
	var hides_required: int = 1

	if animal_type == "Ball Python" or animal_type == "Corn Snake":
		hides_required = 2

	var hide: bool = (
		hide_count >= hides_required
	)

	var water: bool = _has_filename(
		entries,
		["bowl_big.png", "bowl_small.png"]
	)
	
	# Chameleons need a mister, not a water bowl.
	var misting: bool = _has_filename(
		entries,
		["bowl_mister.png"]
	)

	var is_chameleon: bool = (
		str(order.get("animal_species", "")) == "Chameleon"
		or str(order.get("animal_name", "")) in ["Rose", "Tito"]
	)

	# ==========================================
	# CRESTED GECKO SPECIAL CARE
	# ==========================================

	if animal_type == "Lizard" and not is_chameleon:

		# Only the Sky Hide satisfies the hide need.
		hide = _has_filename(
			entries,
			["hide_sky.png"]
		)

		# Gecko dishes can provide fresh water.
		water = _has_filename(
			entries,
			[
				"bowl_big.png",
				"bowl_small.png",
				"bowl_gecko.png"
			]
		)

	var heating: bool = _has_filename(
		entries,
		["heat_light.png", "heat_mat.png"]
	)

	var sticks: bool = _has_prefix(entries, "stick_")

	var plants: bool = (
		_has_prefix(entries, "plant_")
		or _has_filename(entries, [
			"decor_hangingPlantGreen.png",
			"decor_orchid.png",
			"decor_stickyPlant_OB.png"
		])
	)

	var decorations: bool = _has_prefix(
		entries, "decor_"
	)

	var checks: Array[bool] = []

	match animal:

		"Ball Python":
			checks = [hide, water, heating]

		"Corn Snake":
			checks = [hide, sticks, heating]

		"Lizard":

			if is_chameleon:
				checks = [plants, misting, sticks]
			else:
				checks = [hide, plants or decorations, water]

		"Frog":
			checks = [plants and hide, water, decorations]

		_:
			checks = [hide, water, heating]

	var met: int = 0

	for good in checks:
		if good:
			met += 1

	var care_score: int = met * 10

	# ==========================================
	# CORRECT ENCLOSURE TYPE
	# ==========================================

	var tank_score: int = 0
	var required_tank: String = "long"

	match animal:

		"Ball Python", "Corn Snake":
			required_tank = "long"

		"Lizard":
			# Crested Geckos and Chameleons
			# both need vertical climbing space.
			required_tank = "tall"

		"Frog":
			var species: String = str(
				order.get("animal_species", "")
			)

			var animal_name: String = str(
				order.get("animal_name", "")
			)

			if species == "Tree Frog" or animal_name == "Jewel":
				required_tank = "tall"
			else:
				required_tank = "long"

	# Award tank points only for the correct type.
	if tank == required_tank:
		tank_score = 10


	var floor_total: int = tank_width * tank_depth

	var free_ratio: float = clampf(
		1.0 - float(floor_cells.size()) / float(floor_total),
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

	# Missing care requirements limit the grade.
	if met == 2:
		total = mini(total, 79)
	elif met <= 1:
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
		"grade": grade,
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
		"free_ratio": free_ratio,
		"style_hint": style_hint,
		"item_count": entries.size()
	}
