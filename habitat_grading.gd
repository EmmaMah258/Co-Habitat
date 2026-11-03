
extends RefCounted

# WANT: 30 points
# NEED: 50 points
# STYLE: 20 points (hidden during building)

const ITEMS = preload("res://habitat_items.gd")
const SAVE_PATH = "user://habitat_state.cfg"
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


# Give every item a design color.
static func _color_for(item: Dictionary) -> String:

	var name: String = str(item.get("filename", ""))
	var variant: String = str(item.get("variant", "default"))

	if variant in ["orange", "blue", "purple", "green"]:
		return variant

	if name.contains("black") or name.begins_with("heat_"):
		return "black"

	if (
		name.contains("gray")
		or name.contains("Rock")
		or name.begins_with("bowl_")
	):
		return "gray"

	if name.contains("blue"):
		return "blue"

	if name.contains("Crystal"):
		return "purple"

	if (
		name.begins_with("plant_")
		or name.contains("hangingPlant")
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
	config.load(SAVE_PATH)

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
		"Fantasy": 0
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

	var preference_score: int = mini(
		10,
		preferred_count * 5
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

	var heating: bool = _has_filename(
		entries,
		["heat_light.png"]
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

	var tank_score: int = 0

	if tank in ["long", "tall"]:

		# Until specific lizard/frog species are assigned,
		# both tank types are accepted for those groups.
		if animal in ["Lizard", "Frog"] or tank == "long":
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
	# STYLE - SECRET DESIGN SCORE / 20
	# ==========================================

	var color_score: int = 0
	var matching: bool = false

	for count in colors.values():
		if int(count) >= 2:
			matching = true

	if matching:
		color_score += 1

	# Orange + blue is complementary.
	if colors.has("orange") and colors.has("blue"):
		color_score += 2

	var accents: int = (
		int(colors.get("orange", 0))
		+ int(colors.get("blue", 0))
		+ int(colors.get("purple", 0))
	)

	var neutrals: int = entries.size() - accents

	# One colorful accent among neutral decorations.
	if accents == 1 and neutrals >= 2:
		color_score += 2

	# A varied but coordinated accent palette.
	if colors.has("purple") and (
		colors.has("orange") or colors.has("blue")
	):
		color_score += 2

	# Reward a deliberately varied accent palette.
	if colors.size() >= 3 and accents >= 2:
		color_score += 2

	color_score = mini(7, color_score)

	var balance_score: int = (
		(4 if left and right else 0)
		+ (3 if front and back else 0)
	)

	var major_theme_count: int = 0

	for count in themes.values():
		major_theme_count = maxi(
			major_theme_count,
			int(count)
		)

	var theme_ratio: float = (
		float(major_theme_count)
		/ float(maxi(1, decor_count))
	)

	var theme_score: int = 0

	if decor_count >= 2:
		theme_score = (
			6 if theme_ratio >= 0.70
			else (4 if theme_ratio >= 0.50 else 2)
		)

	var style: int = (
		color_score + balance_score + theme_score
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

	var style_hint: String = (
		"Try balancing decorations and using a consistent theme."
	)

	if colors.has("orange") and colors.has("blue"):
		style_hint = (
			"Your orange and blue accents complement "
			+ "each other beautifully!"
		)

	elif accents == 1 and neutrals >= 2:
		style_hint = (
			"That pop of color brings the neutral palette to life!"
		)

	elif matching:
		style_hint = (
			"Repeated colors help tie the habitat together."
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
