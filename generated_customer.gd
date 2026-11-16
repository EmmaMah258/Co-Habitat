
extends RefCounted
class_name GeneratedCustomer

# ==================================================
# GENERATED CUSTOMER SETTINGS
# ==================================================

const ASSET_FOLDER: String = "res://assets/characters/generated/"
const IMAGE_SIZE: Vector2i = Vector2i(1280, 720)

const EYE_COLORS = [
	"oliveGreen", "green", "gray", "lightBrown",
	"darkBrown", "blue", "lightBlue", "darkBlue"
]

const SKIN_COLORS = [
	"light", "peach", "tan", "dark"
]

const HAIR_STYLES = [
	"pulledBack", "medium", "shortBuzz",
	"shag", "mullet"
]

const HAIR_COLORS = [
	"black",
	"mediumBrown",
	"copper",
	"goldenBlonde",
	"platinumBlonde",
	"strawberry",
	"blueBlack"
]

const SHIRT_COLORS = {
	"tshirt": [
		"blue", "orange", "purple",
		"green", "brown", "gray"
	],
	"tank": [
		"blue", "orange", "purple",
		"green", "brown", "black"
	],
	"sweater": [
		"blue", "orange", "purple",
		"green", "cream", "white"
	],
	"hoodie": [
		"blue", "orange", "purple",
		"green", "brown", "gray"
	]
}

const FEMALE_PANTS = {
	"skirt": [
		"darkBrown", "brown", "cream",
		"black", "gray", "white"
	],
	"jeans": [
		"blue", "lightBlue", "darkBlue"
	],
	"shorts": [
		"blue", "lightBlue", "darkBlue",
		"black", "white"
	]
}

const MALE_PANTS = {
	"cargo": [
		"cream", "brown", "darkBrown", "black"
	],
	"sweat": [
		"cream", "brown", "gray", "black"
	],
	"jeans": [
		"brown", "lightBlue", "blue",
		"darkBlue", "black"
	]
}

const SHOE_COLORS = {
	"chucks": ["black", "white", "brown"],
	"boots": ["brown", "black"]
}


# ==================================================
# CHOOSE A RANDOM CHARACTER
# ==================================================

static func _pick(options: Array) -> String:
	return str(options.pick_random())


static func make_random_appearance() -> Dictionary:

	var gender: String = _pick(["female", "male"])

	var hair_style: String = _pick(HAIR_STYLES)
	var hair_color: String = _pick(HAIR_COLORS)

	# Pulled-back hair MUST have a bun or ponytail.
	var hair_accessory: String = ""

	if hair_style == "pulledBack":
		hair_accessory = _pick(["bun", "ponytail"])

	var shirt_style: String = _pick(
		SHIRT_COLORS.keys()
	)

	var shirt_color: String = _pick(
		SHIRT_COLORS[shirt_style]
	)

	# Pants and shoes must match the body type.
	var pants_options: Dictionary = (
		FEMALE_PANTS if gender == "female"
		else MALE_PANTS
	)

	var pants_style: String = _pick(
		pants_options.keys()
	)

	var pants_color: String = _pick(
		pants_options[pants_style]
	)

	var shoe_style: String = _pick(
		SHOE_COLORS.keys()
	)

	var shoe_color: String = _pick(
		SHOE_COLORS[shoe_style]
	)

	# Save the choices together so the same
	# person can later receive matching back
	# and walking animations.
	return {
		"gender": gender,
		"skin": _pick(SKIN_COLORS),
		"eyes": _pick(EYE_COLORS),

		"hair_style": hair_style,
		"hair_color": hair_color,
		"hair_accessory": hair_accessory,

		"shirt_style": shirt_style,
		"shirt_color": shirt_color,

		"pants_style": pants_style,
		"pants_color": pants_color,

		"shoe_style": shoe_style,
		"shoe_color": shoe_color
	}

# ==================================================
# HELPERS
# ==================================================

static func _first_existing(
	candidates: Array[String]
) -> String:

	for filename in candidates:
		var path: String = ASSET_FOLDER + filename

		if ResourceLoader.exists(path):
			return filename

	return ""

static func _append_if_exists(
	layers: Array[String],
	filename: String
) -> void:

	if filename == "":
		return

	var path: String = ASSET_FOLDER + filename

	if ResourceLoader.exists(path):
		layers.append(filename)
		
# ==================================================
# BUILD FRONT-FACING LAYERS
# ==================================================

static func get_front_layers(
	appearance: Dictionary
) -> Array[String]:

	var layers: Array[String] = []

	var gender: String = str(appearance["gender"])
	var skin: String = str(appearance["skin"])
	var eyes: String = str(appearance["eyes"])

	var hair_style: String = str(
		appearance["hair_style"]
	)

	var hair_color: String = str(
		appearance["hair_color"]
	)

	var accessory: String = str(
		appearance["hair_accessory"]
	)

	# ==========================================
	# 1. BACK / UNDER HAIR
	# ==========================================

	if hair_style == "medium" or hair_style == "mullet":

		layers.append(
			"hair_%s_%s_front_bottom.png" % [
				hair_style, hair_color
			]
		)

	elif hair_style == "pulledBack" and accessory == "ponytail":

		# Ponytail must go behind the eyes or it covers them.
		layers.append(
			"hair_%s_%s_back.png" % [
				accessory, hair_color
			]
		)

	# ==========================================
	# 2. EYES
	# ==========================================

	layers.append("eyes_%s.png" % eyes)

	# ==========================================
	# 3. OTHER BACK HAIR PIECES
	# ==========================================

	if hair_style == "pulledBack" and accessory == "bun":

		layers.append(
			"hair_%s_%s_back.png" % [
				accessory, hair_color
			]
		)

	# ==========================================
	# 4. BODY
	# ==========================================

	layers.append(
		"%s_body_%s_front.png" % [
			gender, skin
		]
	)

	# ==========================================
	# 5. FRONT HAIR
	# ==========================================

	if hair_style == "medium" or hair_style == "mullet":

		layers.append(
			"hair_%s_%s_front_top.png" % [
				hair_style, hair_color
			]
		)

	else:

		layers.append(
			"hair_%s_%s_front.png" % [
				hair_style, hair_color
			]
		)

	# ==========================================
	# 6. SHOES
	# ==========================================

	layers.append(
		"%s_shoes_%s_%s_front.png" % [
			gender,
			appearance["shoe_style"],
			appearance["shoe_color"]
		]
	)

	# ==========================================
	# 7. PANTS / SHORTS / SKIRT
	# ==========================================

	var pants_style: String = str(
		appearance["pants_style"]
	)

	if pants_style == "skirt":

		layers.append(
			"female_pants_skirt_%s.png" % [
				appearance["pants_color"]
			]
		)

	else:

		layers.append(
			"%s_pants_%s_%s_front.png" % [
				gender,
				pants_style,
				appearance["pants_color"]
			]
		)

	# ==========================================
	# 8. SHIRT
	# ==========================================

	var shirt_style: String = str(
		appearance["shirt_style"]
	)

	var shirt_color: String = str(
		appearance["shirt_color"]
	)

	if shirt_style == "hoodie":

		layers.append(
			"shirt_hoodie_%s_front.png" % shirt_color
		)

	else:

		layers.append(
			"shirt_%s_%s.png" % [
				shirt_style, shirt_color
			]
		)

	return layers


# ==================================================
# BUILD BACK-FACING LAYERS
# ==================================================

static func get_back_layers(
	appearance: Dictionary
) -> Array[String]:

	var layers: Array[String] = []

	var gender: String = str(
		appearance["gender"]
	)

	var skin: String = str(
		appearance["skin"]
	)

	var hair_style: String = str(
		appearance["hair_style"]
	)

	var hair_color: String = str(
		appearance["hair_color"]
	)

	var accessory: String = str(
		appearance["hair_accessory"]
	)

	# ==========================================
	# 1. BACK-FACING BODY
	# ==========================================

	# No eyes! The back of the head is blank.
	layers.append(
		"%s_body_%s_back.png" % [
			gender, skin
		]
	)

	# ==========================================
	# 2. SHOES
	# ==========================================

	layers.append(
		"%s_shoes_%s_%s_back.png" % [
			gender,
			appearance["shoe_style"],
			appearance["shoe_color"]
		]
	)

	# ==========================================
	# 3. PANTS / SHORTS / SKIRT
	# ==========================================

	var pants_style: String = str(
		appearance["pants_style"]
	)

	if pants_style == "skirt":

		# Skirts use the same image on
		# both sides.
		layers.append(
			"female_pants_skirt_%s.png" % [
				appearance["pants_color"]
			]
		)

	else:

		layers.append(
			"%s_pants_%s_%s_back.png" % [
				gender,
				pants_style,
				appearance["pants_color"]
			]
		)

	# ==========================================
	# 4. SHIRT
	# ==========================================

	var shirt_style: String = str(
		appearance["shirt_style"]
	)

	var shirt_color: String = str(
		appearance["shirt_color"]
	)

	if shirt_style == "hoodie":

		# Hoodies have separate back textures.
		layers.append(
			"shirt_hoodie_%s_back.png" % shirt_color
		)

	
	else:

		# T-shirts, tanks, and sweaters
		# reuse their existing artwork.
		layers.append(
			"shirt_%s_%s.png" % [
				shirt_style, shirt_color
			]
		)

	# ==========================================
	# 5. BACK HAIR
	# ==========================================

	# Hair goes over all clothing, including
	# hoodies, collars, and shoulders.
	layers.append(
		"hair_%s_%s_back.png" % [
			hair_style, hair_color
		]
	)

	# ==========================================
	# 6. BUN OR PONYTAIL
	# ==========================================

	# Draw the accessory on top of the hair.
	if hair_style == "pulledBack":

		if accessory == "bun" or accessory == "ponytail":

			layers.append(
				"hair_%s_%s_back.png" % [
					accessory, hair_color
				]
			)

	return layers



# ==================================================
# BUILD FRONT WALKING LAYERS
# ==================================================

static func get_front_walk_layers(
	appearance: Dictionary
) -> Array[String]:

	return _get_walk_layers(appearance, "front")


# ==================================================
# BUILD BACK WALKING LAYERS
# ==================================================

static func get_back_walk_layers(
	appearance: Dictionary
) -> Array[String]:

	return _get_walk_layers(appearance, "back")


# ==================================================
# REPLACE A STANDING PIECE WITH ITS WALKING PIECE
# ==================================================

static func _replace_walk_layer(
	layers: Array[String],
	standing_file: String,
	walking_file: String
) -> void:

	var index: int = layers.find(standing_file)

	if index == -1:
		return

	if not ResourceLoader.exists(
		ASSET_FOLDER + walking_file
	):
		return

	layers[index] = walking_file


# ==================================================
# BUILD WALKING LAYERS FROM STANDING LAYERS
# ==================================================

static func _get_walk_layers(
	appearance: Dictionary,
	facing: String
) -> Array[String]:

	var layers: Array[String] = []

	# Start with our existing, correctly layered
	# front or back character.
	if facing == "front":
		layers = get_front_layers(appearance)
	else:
		layers = get_back_layers(appearance)

	var gender: String = str(
		appearance["gender"]
	)

	var skin: String = str(
		appearance["skin"]
	)

	var shoe_style: String = str(
		appearance["shoe_style"]
	)

	var shoe_color: String = str(
		appearance["shoe_color"]
	)

	var pants_style: String = str(
		appearance["pants_style"]
	)

	var pants_color: String = str(
		appearance["pants_color"]
	)

	var shirt_style: String = str(
		appearance["shirt_style"]
	)

	var shirt_color: String = str(
		appearance["shirt_color"]
	)

	# ==========================================
	# 1. REPLACE THE BODY
	# ==========================================

	_replace_walk_layer(
		layers,
		"%s_body_%s_%s.png" % [
			gender, skin, facing
		],
		"%s_body_%s_%s_walk.png" % [
			gender, skin, facing
		]
	)

	# ==========================================
	# 2. REPLACE THE PANTS
	# ==========================================

	# Skirts and shorts have no separate
	# walking artwork, so keep their original.

	if pants_style != "skirt":

		_replace_walk_layer(
			layers,
			"%s_pants_%s_%s_%s.png" % [
				gender,
				pants_style,
				pants_color,
				facing
			],
			"%s_pants_%s_%s_%s_walk.png" % [
				gender,
				pants_style,
				pants_color,
				facing
			]
		)

	# ==========================================
	# 3. ADD / REORDER SHOES
	# ==========================================

	var standing_shoes: String = (
		"%s_shoes_%s_%s_%s.png" % [
			gender, shoe_style, shoe_color, facing
		]
	)

	var raised_shoe: String = ""

	if facing == "front":

		# Front walk shows the upper part
		# of the lifted shoe.
		raised_shoe = (
			"%s_shoes_%s_%s_walk_detail.png" % [
				gender, shoe_style, shoe_color
			]
		)

	elif shoe_style == "chucks":

		# Chucks share a walking sole.
		raised_shoe = (
			"%s_shoes_chucks_walk_sole.png" % gender
		)

	else:

		# Boots have color-specific soles.
		raised_shoe = (
			"%s_shoes_boots_%s_walk_sole.png" % [
				gender, shoe_color
			]
		)

	# ------------------------------------------
	# BACK WALKING:
	# Move the standing shoes AFTER the pants.
	# ------------------------------------------

	if facing == "back":

		var shoe_index: int = layers.find(
			standing_shoes
		)

		var pants_index: int = -1

		if pants_style == "skirt":

			pants_index = layers.find(
				"female_pants_skirt_%s.png" % pants_color
			)

		else:

			var walk_pants: String = (
				"%s_pants_%s_%s_%s_walk.png" % [
					gender,
					pants_style,
					pants_color,
					facing
				]
			)

			var standing_pants: String = (
				"%s_pants_%s_%s_%s.png" % [
					gender,
					pants_style,
					pants_color,
					facing
				]
			)

			pants_index = layers.find(walk_pants)

			if pants_index == -1:
				pants_index = layers.find(
					standing_pants
				)

		# Move the full standing shoe layer
		# behind nothing and in front of pants.
		if shoe_index != -1 and pants_index != -1:

			layers.remove_at(shoe_index)

			# If the shoe was before the pants,
			# the pants index shifts left by 1.
			if shoe_index < pants_index:
				pants_index -= 1

			layers.insert(
				pants_index + 1,
				standing_shoes
			)

		# Put the lifted-shoe piece directly
		# after the standing shoes.
		var new_shoe_index: int = layers.find(
			standing_shoes
		)

		if new_shoe_index != -1:

			if ResourceLoader.exists(
				ASSET_FOLDER + raised_shoe
			):

				layers.insert(
					new_shoe_index + 1,
					raised_shoe
				)

	else:

		# --------------------------------------
		# FRONT WALKING:
		# Keep the existing order.
		# --------------------------------------

		var front_shoe_index: int = layers.find(
			standing_shoes
		)

		if front_shoe_index != -1:

			if ResourceLoader.exists(
				ASSET_FOLDER + raised_shoe
			):

				layers.insert(
					front_shoe_index + 1,
					raised_shoe
				)

	# ==========================================
	# 4. REPLACE THE SHIRT
	# ==========================================

	match shirt_style:

		"sweater":

			# Use ONE complete walking sweater,
			# rather than stacking all three.
			_replace_walk_layer(
				layers,
				"shirt_sweater_%s.png" % shirt_color,
				"shirt_sweater_%s_walk_armBent.png"
				% shirt_color
			)

		"hoodie":

			# Replace the standing hoodie with
			# the matching walking version.
			_replace_walk_layer(
				layers,
				"shirt_hoodie_%s_%s.png" % [
					shirt_color, facing
				],
				"shirt_hoodie_%s_%s_walk_sleeve.png"
				% [
					shirt_color, facing
				]
			)

		_:

			# T-shirts and tanks reuse
			# their existing artwork.
			pass

	# Hair layering comes directly from the
	# standing character, so front and back
	# remain in their correct order.

	return layers

# ==================================================
# BUILD FRONT-FACING TEXTURE
# ==================================================

static func build_front_texture(
	appearance: Dictionary
) -> Texture2D:

	return _render_layers(
		get_front_layers(appearance)
	)


# ==================================================
# BUILD BACK-FACING TEXTURE
# ==================================================

static func build_back_texture(
	appearance: Dictionary
) -> Texture2D:

	return _render_layers(
		get_back_layers(appearance)
	)



# ==================================================
# BUILD FRONT WALKING ANIMATION
# ==================================================

static func build_front_walk_textures(
	appearance: Dictionary
) -> Array[Texture2D]:

	var frames: Array[Texture2D] = []

	var walking_layers: Array[String] = (
		get_front_walk_layers(appearance)
	)

	# Frame 0: Standing normally.
	frames.append(
		build_front_texture(appearance)
	)

	# Frame 1: First walking step.
	frames.append(
		_render_layers(
			walking_layers,
			false,
			true,
			true
		)
	)

	# Return to standing between steps.
	frames.append(
		build_front_texture(appearance)
	)

	# Frame 3: Mirrored walking step.
	# Eyes and buns do not flip!
	frames.append(
		_render_layers(
			walking_layers,
			true,
			true,
			true
		)
	)

	return frames


# ==================================================
# BUILD BACK WALKING ANIMATION
# ==================================================

static func build_back_walk_textures(
	appearance: Dictionary
) -> Array[Texture2D]:

	var frames: Array[Texture2D] = []

	var walking_layers: Array[String] = (
		get_back_walk_layers(appearance)
	)

	# Frame 0: Standing normally.
	frames.append(
		build_back_texture(appearance)
	)

	# Frame 1: First walking step.
	frames.append(
		_render_layers(
			walking_layers,
			false,
			false,
			true
		)
	)

	# Return to standing between steps.
	frames.append(
		build_back_texture(appearance)
	)

	# Frame 3: Mirrored walking step.
	# Buns do not flip!
	frames.append(
		_render_layers(
			walking_layers,
			true,
			false,
			true
		)
	)

	return frames



# ==================================================
# COMBINE CHARACTER PNGS INTO ONE TEXTURE
# ==================================================

static func _render_layers(
	layers: Array[String],
	flip_h: bool = false,
	preserve_eyes: bool = false,
	walk_pose: bool = false
) -> Texture2D:

	var result: Image = Image.create(
		IMAGE_SIZE.x,
		IMAGE_SIZE.y,
		false,
		Image.FORMAT_RGBA8
	)

	result.fill(Color.TRANSPARENT)

	# ==========================================
	# DRAW EACH CHARACTER PIECE
	# ==========================================

	for filename in layers:

		var path: String = ASSET_FOLDER + filename

		if not ResourceLoader.exists(path):
			push_error(
				"Missing character piece: " + path
			)
			continue

		var piece: Texture2D = load(path) as Texture2D

		if piece == null:
			push_error(
				"Could not load character piece: " + path
			)
			continue

		var piece_image: Image = piece.get_image()

		if piece_image.is_compressed():

			if piece_image.decompress() != OK:
				push_error(
					"Could not decompress: " + path
				)
				continue

		if piece_image.get_format() != Image.FORMAT_RGBA8:

			piece_image.convert(
				Image.FORMAT_RGBA8
			)

		if piece_image.get_size() != IMAGE_SIZE:

			push_error(
				"Wrong character image size: " + path
			)
			continue

		# ==========================================
		# FIX THE STANDING SHOES DURING WALKING
		# ==========================================

		# The standing shoe image contains
		# BOTH feet.
		#
		# During walking, only one foot
		# should remain on the ground.
		#
		# Remove the right standing shoe.
		# The raised shoe is drawn separately.

		var is_standing_shoe: bool = (
			filename.contains("_shoes_")
			and (
				filename.ends_with("_front.png")
				or filename.ends_with("_back.png")
			)
		)

		if walk_pose and is_standing_shoe:

			var halfway: int = int(
				IMAGE_SIZE.x / 2.0
			)

			piece_image.fill_rect(
				Rect2i(
					halfway,
					0,
					IMAGE_SIZE.x - halfway,
					IMAGE_SIZE.y
				),
				Color.TRANSPARENT
			)

		# ==========================================
		# MIRROR THE SECOND WALKING FRAME
		# ==========================================

		if flip_h:

			var should_flip: bool = true

			# Eyes must NEVER flip.
			if preserve_eyes:

				if filename.begins_with("eyes_"):
					should_flip = false

			# Buns also stay in their
			# original horizontal position.
			if filename.begins_with("hair_bun_"):
				should_flip = false

			if should_flip:
				piece_image.flip_x()

		# ==========================================
		# DRAW THIS PIECE
		# ==========================================

		result.blend_rect(
			piece_image,
			Rect2i(
				Vector2i.ZERO,
				IMAGE_SIZE
			),
			Vector2i.ZERO
		)

	# ==========================================
	# RAISE WALKING POSES BY 10 PIXELS
	# ==========================================

	# Standing characters remain unchanged.
	# Both walking poses move upward together.

	if walk_pose:

		var walk_offset: int = 5

		var raised_image: Image = Image.create(
			IMAGE_SIZE.x,
			IMAGE_SIZE.y,
			false,
			Image.FORMAT_RGBA8
		)

		raised_image.fill(
			Color.TRANSPARENT
		)

		raised_image.blit_rect(
			result,
			Rect2i(
				0,
				walk_offset,
				IMAGE_SIZE.x,
				IMAGE_SIZE.y - walk_offset
			),
			Vector2i.ZERO
		)

		result = raised_image

	# ==========================================
	# RETURN FINISHED CHARACTER
	# ==========================================

	return ImageTexture.create_from_image(result)
