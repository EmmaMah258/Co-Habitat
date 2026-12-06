
extends Control

var clock_label: Label

# ==================================================
# HABITAT ITEM STORE
# ==================================================

const CATEGORY_TEXTURES = [
	preload("res://assets/habitat/items_hides.png"),
	preload("res://assets/habitat/items_sticks.png"),
	preload("res://assets/habitat/items_plants.png"),
	preload("res://assets/habitat/items_bowls.png"),
	preload("res://assets/habitat/items_heating.png"),
	preload("res://assets/habitat/items_decor.png")
]

@onready var background: TextureRect = $Background
@onready var balance_label: Label = $BalanceLabel
@onready var bell_notification: TextureButton = $BellNotification

@onready var owned_label: Label = $OwnedLabel

var current_category: int = 0

# Only redraw the category headers when hovering.
var category_hover_overlay: TextureRect

@onready var item_info_label: Label = $ItemInfoLabel

# ==================================================
# ITEM DISPLAY STATE
# ==================================================

@onready var item_slots: Array[TextureButton] = [
	$ItemSlot1,
	$ItemSlot2,
	$ItemSlot3,
	$ItemSlot4,
	$ItemSlot5
]

@onready var previous_button: Button = $PreviousButton
@onready var next_button: Button = $NextButton


# ==================================================
# COLOR SELECTION STATE
# ==================================================

@onready var variant_buttons: Array[Button] = [
	$VariantButton1,
	$VariantButton2,
	$VariantButton3,
	$VariantButton4
]

# Remember chosen colors while browsing.
# Example: "stick_bound.png": "purple"
var selected_variants: Dictionary = {}


var selected_item_index: int = 0

# First item currently displayed in the carousel.
# This is independent of the selected item.
var carousel_start_index: int = 0

# Mouse and touchscreen swipe tracking.
var carousel_drag_start: Vector2 = Vector2.ZERO
var carousel_dragging: bool = false
var carousel_swipe_consumed: bool = false

# Cache previews so we don't process the same
# artwork repeatedly while switching categories.
var preview_cache: Dictionary = {}
# Cache card backgrounds with movable green selection.
var selection_background_cache: Dictionary = {}
# ==================================================
# MULTIPLE COLOR AND STAR INDICATORS
# ==================================================

# Recommended item stars
var recommended_stars: Array[Label] = []

# Color variation palette icons
var palette_icons: Array[TextureRect] = []


const ITEM_SHOP_HELP_TEXT: String = """HABITAT ITEM SHOP

Sizes use L × W × H.
L = left to right
W = front to back
H = bottom to top

★ = recommended, not required
Palette icon = more color choices

All sizes are measured in grid squares."""

# ==================================================
# DAY 0 - TONI'S FIRST HIDE TUTORIAL
# ==================================================

const TONI_HIDE_STARS_KEY := "toni_hides_stars_v1"
const TONI_HIDE_BUY_KEY := "toni_hides_buy_v1"
const TONI_HIDE_PLACE_KEY := "toni_hides_place_v1"


const TONI_HIDE_STARS_CARDS: Array[Dictionary] = [
	{
		"icon": "res://assets/ui/Notes/clueButtons/hide_clue.png",
		"title": "Look for the stars!",
		"text": "A star means an item is recommended for your pet. Toni's ground hides should have stars, but the Sky Hide won't."
	},
	{
		"icon": "res://assets/ui/Notes/clueButtons/hide_clue_discovered.png",
		"title": "Don't see any stars?",
		"text": "Open Notes and reveal Toni's hide clue. Then return to Habitat and open Items again."
	}
]


const TONI_HIDE_BUY_CARDS: Array[Dictionary] = [
	{
		"icon": "res://assets/ui/buy.png",
		"title": "Choose a hide!",
		"text": "Toni needs two ground hides. Select a hide marked with a star, then tap Buy to purchase it."
	}
]


const TONI_HIDE_PLACE_CARDS: Array[Dictionary] = [
	{
		"icon": "res://assets/ui/buy.png",
		"title": "Place from the shop",
		"text": "Tap Place to return to the building grid with your purchased hide."
	},
	{
		"icon": "res://assets/ui/hint.png",
		"title": "Or use Inventory!",
		"text": "Return to Habitat and open Inventory. Tap Place for one item, or Place All when you own multiple copies."
	}
]

# ==================================================
# AVAILABLE HABITAT ITEMS
# ==================================================

const ITEMS_PER_PAGE: int = 5

# Items that only work in tall habitats.
const TALL_ONLY_ITEMS: Array[String] = [
	"stick_rope.png",
	"stick_tallBrown.png",
	"stick_tallGray.png",
	"stick_vines.png",
	"bowl_mister.png"
]

# Same order as CATEGORY_TEXTURES:
# Hides, Sticks, Plants, Bowls, Heating, Decor.

const ITEM_CATALOG = [
	[
		"hide_box.png",
		"hide_bigRock.png",
		"hide_littleRock.png",
		"hide_husk.png",
		"hide_stump.png",
		"hide_sky.png"
	],
	[
		"stick_bound.png",
		"stick_brown.png",
		"stick_gray.png",
		"stick_rope.png",
		"stick_tallBrown.png",
		"stick_tallGray.png",
		"stick_vines.png"
	],
	[
		"plant_flower.png",
		"plant_stalk.png",
		"plant_heart.png",
		"plant_vines.png",
		"plant_snakeBlue.png",
		"plant_pothos.png",
		"plant_aloe.png",
		"plant_bush.png",
		"plant_grass.png"
	],
	[
		"bowl_big.png",
		"bowl_gecko.png",
		"bowl_mister.png",
		"bowl_small.png"
	],
	[
		"heat_mat.png",
		"heat_light.png",
		"heat_thermostat.png",
		"heat_uvb.png",
	],
	[
		"decor_hangingPlantGreen.png",
		"decor_orchid.png",
		"decor_stickyPlant_OB.png",
		"decor_blackRock1.png",
		"decor_grayRock1.png",
		"decor_leaf1.png",
		"decor_bigCrystal.png",
		"decor_smallCrystal.png",
		"decor_blueBigMushroom.png",
		"decor_blueLittleMushroom.png",
		"decor_mushrooms.png",
		"decor_fossil.png"
	]
]

# ==================================================
# SHARED VARIANT SWATCH COLORS
# ==================================================

const VARIANT_SWATCHS = {
	"plain": "#B88D67",
	"orange": "#F7A36A",
	"blue": "#9DBBF2",
	"purple": "#CFA0E8",
	"green": "#A6D9A5"
}
# ==================================================
# ITEM COLOR VARIATIONS
# ==================================================

const ITEM_VARIANTS = {


	# ==========================================
	# HEAT MAT - TWO COLORS
	# ==========================================

	"heat_mat.png": [
		{
			"id": "sand",
			"name": "Sand",
			"swatch": "#CDA56F",
			"crop": Rect2i(0, 0, 500, 360)
		},
		{
			"id": "slate",
			"name": "Slate",
			"swatch": "#51483C",
			"crop": Rect2i(0, 360, 500, 360)
		}
	],

	# ==========================================
	# LARGE CRYSTAL - FOUR COLORS
	# ==========================================

	"decor_bigCrystal.png": [
		{
			"id": "orange",
			"name": "Orange",
			"swatch": VARIANT_SWATCHS["orange"],
			"crop": Rect2i(0, 0, 500, 720)
		},
		{
			"id": "purple",
			"name": "Purple",
			"swatch": VARIANT_SWATCHS["purple"],
			"source_filename": "decor_bigCrystal_Purple.png",
			"crop": Rect2i(0, 0, 500, 720)
		},
		{
			"id": "blue",
			"name": "Blue",
			"swatch": VARIANT_SWATCHS["blue"],
			"source_filename": "decor_bigCrystal_Blue.png",
			"crop": Rect2i(0, 0, 500, 720)
		},
		{
			"id": "green",
			"name": "Green",
			"swatch": VARIANT_SWATCHS["green"],
			"source_filename": "decor_bigCrystal_Green.png",
			"crop": Rect2i(0, 0, 500, 720)
		}
	],

	# ==========================================
	# SMALL CRYSTAL - FOUR COLORS
	# ==========================================

	"decor_smallCrystal.png": [
		{
			"id": "orange",
			"name": "Orange",
			"swatch": VARIANT_SWATCHS["orange"],
			"crop": Rect2i(0, 0, 500, 720)
		},
		{
			"id": "purple",
			"name": "Purple",
			"swatch": VARIANT_SWATCHS["purple"],
			"source_filename": "decor_smallCrystal_Purple.png",
			"crop": Rect2i(0, 0, 500, 720)
		},
		{
			"id": "blue",
			"name": "Blue",
			"swatch": VARIANT_SWATCHS["blue"],
			"source_filename": "decor_smallCrystal_Blue.png",
			"crop": Rect2i(0, 0, 500, 720)
		},
		{
			"id": "green",
			"name": "Green",
			"swatch": VARIANT_SWATCHS["green"],
			"source_filename": "decor_smallCrystal_Green.png",
			"crop": Rect2i(0, 0, 500, 720)
		}
	],

	# ==========================================
	# BLACK ROCK - STYLES A AND B
	# ==========================================

	"decor_blackRock1.png": [
		{
			"id": "a",
			"name": "A",
			"swatch": "#454545",
			"crop": Rect2i(0, 0, 500, 720),
			"price_cents": 400
		},
		{
			"id": "b",
			"name": "B",
			"swatch": "#696969",
			"source_filename": "decor_blackRock2.png",
			"crop": Rect2i(0, 0, 500, 720),
			"price_cents": 450
		}
	],

	# ==========================================
	# GRAY ROCK - STYLES A AND B
	# ==========================================

	"decor_grayRock1.png": [
		{
			"id": "a",
			"name": "A",
			"swatch": "#A7A7A7",
			"crop": Rect2i(0, 0, 500, 720),
			"price_cents": 350
		},
		{
			"id": "b",
			"name": "B",
			"swatch": "#C2C2C2",
			"source_filename": "decor_grayRock2.png",
			"crop": Rect2i(0, 0, 500, 720),
			"price_cents": 450
		}
	],

	# ==========================================
	# DECORATIVE LEAVES - STYLES A THROUGH E
	# ==========================================

	"decor_leaf1.png": [
		{
			"id": "a",
			"name": "A",
			"swatch": "#AF945E",
			"crop": Rect2i(0, 0, 500, 720),
			"price_cents": 200
		},
		{
			"id": "b",
			"name": "B",
			"swatch": "#A98A59",
			"source_filename": "decor_leaf2.png",
			"crop": Rect2i(0, 0, 500, 720),
			"price_cents": 250
		},
		{
			"id": "c",
			"name": "C",
			"swatch": "#987F4D",
			"source_filename": "decor_leaf3.png",
			"crop": Rect2i(0, 0, 500, 720),
			"price_cents": 250
		},
		{
			"id": "d",
			"name": "D",
			"swatch": "#B49A66",
			"source_filename": "decor_leaf4.png",
			"crop": Rect2i(0, 0, 500, 720),
			"price_cents": 300
		}
	],
	
	"stick_bound.png": [
		{
			"id": "plain",
			"name": "Plain",
			"swatch": VARIANT_SWATCHS["plain"],
			"crop": Rect2i(0, 0, 500, 175)
		},
		{
			"id": "purple",
			"name": "Purple",
			"swatch": VARIANT_SWATCHS["purple"],
			"crop": Rect2i(0, 175, 500, 175)
		},
		{
			"id": "orange",
			"name": "Orange",
			"swatch": VARIANT_SWATCHS["orange"],
			"crop": Rect2i(0, 350, 500, 170)
		},
		{
			"id": "blue",
			"name": "Blue",
			"swatch": VARIANT_SWATCHS["blue"],
			"crop": Rect2i(0, 520, 500, 200)
		}
	],

	"plant_flower.png": [
		{
			"id": "orange",
			"name": "Orange",
			"swatch": VARIANT_SWATCHS["orange"],
			"crop": Rect2i(0, 0, 500, 360)
		},
		{
			"id": "purple",
			"name": "Purple",
			"swatch": VARIANT_SWATCHS["purple"],
			"crop": Rect2i(0, 360, 500, 360)
		}
	],

	"plant_stalk.png": [
		{
			"id": "purple",
			"name": "Purple",
			"swatch": VARIANT_SWATCHS["purple"],
			"crop": Rect2i(0, 0, 500, 360)
		},
		{
			"id": "orange",
			"name": "Orange",
			"swatch": VARIANT_SWATCHS["orange"],
			"crop": Rect2i(0, 360, 500, 360)
		}
	],

	"plant_heart.png": [
		{
			"id": "green",
			"name": "Green",
			"swatch": VARIANT_SWATCHS["green"],
			"crop": Rect2i(0, 0, 500, 360)
		},
		{
			"id": "purple",
			"name": "Purple",
			"swatch": VARIANT_SWATCHS["purple"],
			"crop": Rect2i(0, 360, 500, 360)
		}
	],

	"plant_vines.png": [
		{
			"id": "green",
			"name": "Green",
			"swatch": VARIANT_SWATCHS["green"],
			"crop": Rect2i(0, 0, 500, 360)
		},
		{
			"id": "purple",
			"name": "Purple",
			"swatch": VARIANT_SWATCHS["purple"],
			"crop": Rect2i(0, 360, 500, 360)
		}
	],
	
		# ==========================================
	# SNAKE PLANT - TWO POT COLORS
	# ==========================================

	"plant_snakeBlue.png": [
		{
			"id": "blue",
			"name": "Blue Pot",
			"swatch": VARIANT_SWATCHS["blue"],
			"crop": Rect2i(0, 0, 640, 720)
		},
		{
			"id": "orange",
			"name": "Orange Pot",
			"swatch": VARIANT_SWATCHS["orange"],
			"source_filename": "plant_snakeOrange.png",
			"crop": Rect2i(0, 0, 640, 720)
		}
	],

	# ==========================================
	# HANGING PLANT
	# ==========================================

	"decor_hangingPlantGreen.png": [
		{
			"id": "green",
			"name": "Green",
			"swatch": VARIANT_SWATCHS["green"],
			"crop": Rect2i(0, 0, 500, 720)
		},
		{
			"id": "purple",
			"name": "Purple",
			"swatch": VARIANT_SWATCHS["purple"],
			"source_filename": "decor_hangingPlantPurple.png",
			"crop": Rect2i(0, 0, 500, 720)
		}
	],

	# ==========================================
	# HANGING ORCHID
	# ==========================================

	"decor_orchid.png": [
		{
			"id": "orange",
			"name": "Orange",
			"swatch": VARIANT_SWATCHS["orange"],
			"crop": Rect2i(0, 0, 640, 360)
		},
		{
			"id": "purple",
			"name": "Purple",
			"swatch": VARIANT_SWATCHS["purple"],
			"crop": Rect2i(0, 360, 640, 360)
		}
	],

	# ==========================================
	# STICKY WALL PLANT - FOUR COLORS
	# ==========================================

	"decor_stickyPlant_OB.png": [
		{
			"id": "orange",
			"name": "Orange",
			"swatch": VARIANT_SWATCHS["orange"],
			"crop": Rect2i(0, 0, 640, 360)
		},
		{
			"id": "blue",
			"name": "Blue",
			"swatch": VARIANT_SWATCHS["blue"],
			"crop": Rect2i(0, 360, 640, 360)
		},
		{
			"id": "purple",
			"name": "Purple",
			"swatch": VARIANT_SWATCHS["purple"],
			"source_filename": "decor_stickyPlant_PG.png",
			"crop": Rect2i(0, 0, 640, 360)
		},
		{
			"id": "green",
			"name": "Green",
			"swatch": VARIANT_SWATCHS["green"],
			"source_filename": "decor_stickyPlant_PG.png",
			"crop": Rect2i(0, 360, 640, 360)
		}
	]
}


# ==================================================
# ITEM NAMES, DESCRIPTIONS, PRICES, AND SIZES
# ==================================================

# Prices are in cents.
# Sizes are in grid cells: Width x Depth x Height.

const ITEM_DETAILS = {

	# ==========================================
	# HIDES
	# ==========================================

	"hide_box.png": {
		"name": "Hide Box",
		"description": "A simple, cozy shelter for a shy animal.",
		"price_cents": 700,
		"size": Vector3i(2, 2, 2)
	},

	"hide_bigRock.png": {
		"name": "Large Rock Hide",
		"description": "A roomy, natural-looking rocky shelter.",
		"price_cents": 1200,
		"size": Vector3i(3, 3, 3)
	},

	"hide_littleRock.png": {
		"name": "Small Rock Hide",
		"description": "A snug little hiding place made to look like stone.",
		"price_cents": 900,
		"size": Vector3i(2, 2, 2)
	},

	"hide_husk.png": {
		"name": "Coconut Hide",
		"description": "A rustic hide made from a coconut shell.",
		"price_cents": 650,
		"size": Vector3i(2, 2, 2)
	},

	"hide_stump.png": {
		"name": "Tree Stump Hide",
		"description": "A hollow stump perfect for hiding away.",
		"price_cents": 850,
		"size": Vector3i(2, 2, 2)
	},

	"hide_sky.png": {
		"name": "Sky Hide",
		"description": "A hanging hide for Crested Geckos.",
		"price_cents": 1100,
		"size": Vector3i(1, 1, 2)
	},


	# ==========================================
	# STICKS
	# ==========================================

	"stick_bound.png": {
		"name": "Bound Branch",
		"description": "A natural branch decorated with colorful ties.",
		"price_cents": 700,
		"size": Vector3i(3, 1, 2)
	},

	"stick_brown.png": {
		"name": "Brown Branch",
		"description": "A sturdy branch for climbing and exploring.",
		"price_cents": 400,
		"size": Vector3i(2, 1, 2)
	},

	"stick_gray.png": {
		"name": "Gray Branch",
		"description": "A weathered branch with a natural appearance.",
		"price_cents": 400,
		"size": Vector3i(3, 2, 3)
	},

	"stick_rope.png": {
		"name": "Rope Branch",
		"description": "A taut rope that attaches to the walls. Tall tanks only.",
		"price_cents": 650,
		"size": Vector3i(4, 1, 1)
	},

	"stick_tallBrown.png": {
		"name": "Tall Brown Branch",
		"description": "A climbing branch for vertical habitats. Tall tanks only.",
		"price_cents": 650,
		"size": Vector3i(4, 1, 1)
	},

	"stick_tallGray.png": {
		"name": "Tall Gray Branch",
		"description": "A weathered climbing branch. Tall tanks only.",
		"price_cents": 650,
		"size": Vector3i(4, 1, 1)
	},

	"stick_vines.png": {
		"name": "Vine Branch",
		"description": "A winding branch covered with leafy vines. Tall tanks only.",
		"price_cents": 800,
		"size": Vector3i(4, 1, 1)
	},


	# ==========================================
	# PLANTS
	# ==========================================

	"plant_aloe.png": {
		"name": "Aloe Plant",
		"description": "A spiky green succulent for a natural touch.",
		"price_cents": 500,
		"size": Vector3i(1, 1, 1)
	},

	"plant_bush.png": {
		"name": "Green Bush",
		"description": "A leafy bush that adds greenery and cover.",
		"price_cents": 500,
		"size": Vector3i(2, 2, 2)
	},

	"plant_grass.png": {
		"name": "Grass",
		"description": "A small patch of soft-looking greenery.",
		"price_cents": 350,
		"size": Vector3i(1, 1, 1)
	},

	"plant_flower.png": {
		"name": "Flowering Plant",
		"description": "A colorful plant to brighten the habitat.",
		"price_cents": 600,
		"size": Vector3i(1, 1, 1)
	},

	"plant_stalk.png": {
		"name": "Flowering Stalk",
		"description": "A beautiful flowering bud.",
		"price_cents": 650,
		"size": Vector3i(1, 1, 1)
	},

	"plant_heart.png": {
		"name": "Heartleaf Plant",
		"description": "A lovely plant with heart-shaped leaves.",
		"price_cents": 700,
		"size": Vector3i(1, 1, 2)
	},

	"plant_vines.png": {
		"name": "Vine Plant",
		"description": "Long green vines for a jungle-inspired habitat.",
		"price_cents": 750,
		"size": Vector3i(1, 1, 2)
	},

	"plant_pothos.png": {
		"name": "Pothos",
		"description": "A lush trailing plant with beautiful green leaves.",
		"price_cents": 850,
		"size": Vector3i(2, 2, 3)
	},


	# ==========================================
	# BOWLS
	# ==========================================

	"bowl_big.png": {
		"name": "Large Water Bowl",
		"description": "A spacious dish for fresh drinking water.",
		"price_cents": 900,
		"size": Vector3i(2, 1, 1)
	},

	"bowl_gecko.png": {
		"name": "Gecko Feeding Dish",
		"description": "A small feeding station for an arboreal gecko.",
		"price_cents": 500,
		"size": Vector3i(1, 1, 1)
	},

	"bowl_mister.png": {
		"name": "Misting System",
		"description": "Mists a tall habitat from a fixed mounting spot.",
		"price_cents": 1400,
		"size": Vector3i(1, 1, 2)
	},

	"bowl_small.png": {
		"name": "Small Water Bowl",
		"description": "A compact dish for drinking water.",
		"price_cents": 450,
		"size": Vector3i(1, 1, 1)
	},


	# ==========================================
	# HEATING
	# ==========================================

	"heat_mat.png": {
		"name": "Heat Mat",
		"description": "A warming mat for the habitat floor.",
		"price_cents": 1400,
		"size": Vector3i(2, 2, 1)
	},

	"heat_light.png": {
		"name": "Heat Lamp",
		"description": "A warming lamp for a habitat's heated area.",
		"price_cents": 1800,
		"size": Vector3i(2, 1, 1)
	},

	"heat_thermostat.png": {
		"name": "Thermostat",
		"description": "A way to check the heat and humidity of the tank.",
		"price_cents": 2200,
		"size": Vector3i(1, 1, 1)
	},

	"heat_uvb.png": {
		"name": "UVB Light",
		"description": "Specialized lighting for animals that need UVB.",
		"price_cents": 2400,
		"size": Vector3i(2, 1, 1)
	},


	# ==========================================
	# DECOR
	# ==========================================

	"decor_bigCrystal.png": {
		"name": "Large Crystal",
		"description": "A sparkling crystal cluster for the habitat.",
		"price_cents": 1100,
		"size": Vector3i(2, 2, 2)
	},

	"decor_blueBigMushroom.png": {
		"name": "Large Blue Mushroom",
		"description": "A whimsical blue mushroom for fantasy habitats.",
		"price_cents": 700,
		"size": Vector3i(1, 1, 2)
	},

	"decor_blueLittleMushroom.png": {
		"name": "Small Blue Mushroom",
		"description": "A tiny blue mushroom with a magical look.",
		"price_cents": 500,
		"size": Vector3i(1, 1, 1)
	},

	"decor_mushrooms.png": {
		"name": "Mushroom Cluster",
		"description": "A charming group of woodland mushrooms.",
		"price_cents": 600,
		"size": Vector3i(1, 1, 1)
	},

	"decor_smallCrystal.png": {
		"name": "Small Crystal",
		"description": "A little crystal cluster for a magical touch.",
		"price_cents": 700,
		"size": Vector3i(1, 1, 1)
	},
	
	"plant_snakeBlue.png": {
		"name": "Snake Plant",
		"description": "Tall upright leaves in a colorful flowerpot.",
		"price_cents": 850,
		"size": Vector3i(1, 1, 3)
	},

	"decor_fossil.png": {
		"name": "Fossil",
		"description": "A prehistoric fossil to decorate the floor.",
		"price_cents": 450,
		"size": Vector3i(1, 1, 1)
	},

	"decor_hangingPlantGreen.png": {
		"name": "Hanging Plant",
		"description": "Long leafy vines mounted on the back wall.",
		"price_cents": 1100,
		"size": Vector3i(1, 1, 4)
	},

	"decor_orchid.png": {
		"name": "Hanging Orchid",
		"description": "Colorful flowers mounted against the back wall.",
		"price_cents": 900,
		"size": Vector3i(1, 1, 2)
	},

	"decor_stickyPlant_OB.png": {
		"name": "Sticky Wall Plant",
		"description": "Colorful artificial vines that attach to the back wall.",
		"price_cents": 950,
		"size": Vector3i(1, 1, 4)
	},
	
	"decor_blackRock1.png": {
		"name": "Black Rock",
		"description": "A dark decorative stone with a rugged shape.",
		"price_cents": 400,
		"size": Vector3i(1, 1, 1)
	},
	
	"decor_grayRock1.png": {
		"name": "Gray Rock",
		"description": "A simple gray stone for natural decoration.",
		"price_cents": 350,
		"size": Vector3i(1, 1, 1)
	},

	"decor_leaf1.png": {
		"name": "Decorative Leaf",
		"description": "A fallen leaf for the habitat floor.",
		"price_cents": 100,
		"size": Vector3i(1, 1, 1)
	}
}

# ==================================================
# INVENTORY INFORMATION
# ==================================================
	
var inventory_popup: PopupPanel
var inventory_rows: VBoxContainer

# ==================================================
# INITIALIZATION
# ==================================================

func _ready() -> void:
	_create_category_hover_overlay()
	clock_label = GameClock.create_clock_label(self)
	GameClock.time_changed.connect(_update_clock_label)
	_create_item_badges()
	_restore_item_browser()

	# Keep the Habitat tab highlighted in the item shop.
	$HabitatHover.texture = preload(
		"res://assets/ui/Habitat/here_habitat.png"
	)
	$HabitatHover.show()
	
	TutorialGuide.add_help_button(
		self,
		"Item Shop Guide",
		ITEM_SHOP_HELP_TEXT
	)

	# Guide Toni's first hide purchase step by step.
	# Other orders keep the existing Item Shop welcome.
	if _toni_hide_tutorial_active():
		call_deferred("_start_toni_hide_tutorial")
	else:
		TutorialGuide.show_once_any_day(
			self,
			"habitat_items_legend",
			"Welcome to the Item Shop!",
			ITEM_SHOP_HELP_TEXT
		)

	update_balance_label()

	# Clicking any visible item makes it the
	# selected item instead of requiring arrows.
	for slot_index in range(item_slots.size()):
		item_slots[slot_index].pressed.connect(
			_on_item_slot_selected.bind(slot_index)
		)

	MoneyManager.balance_changed.connect(
		update_balance_label
	)

	CustomerAlerts.waiting_changed.connect(
		_on_customer_waiting_changed
	)

	CustomerLine.line_changed.connect(
		_on_regular_line_changed
	)

	_on_customer_waiting_changed(
		CustomerAlerts.customer_waiting
	)

# ==================================================
# TONI'S GUIDED HIDE TUTORIAL
# ==================================================

func _toni_hide_tutorial_active() -> bool:
	var request: Dictionary = (
		HabitatRequests.get_active_request()
	)

	return (
		not request.is_empty()
		and int(request.get("day", -1)) == 0
		and str(request.get("animal_type", "")) == "Ball Python"
	)


# If another popup is open, retry after it closes.
func _retry_toni_popup(callback: Callable) -> bool:
	var active_popup: Node = get_node_or_null(
		"TutorialVisualCard"
	)

	if active_popup == null:
		return false

	if not active_popup.tree_exited.is_connected(callback):
		active_popup.tree_exited.connect(
			callback,
			CONNECT_ONE_SHOT | CONNECT_DEFERRED
		)

	return true


# STEP 1: Explain recommendation stars.
func _start_toni_hide_tutorial() -> void:
	if not _toni_hide_tutorial_active():
		return

	# Already explained stars? Check the next step.
	if TutorialGuide._has_seen(TONI_HIDE_STARS_KEY):
		_show_toni_hide_buy_tip()
		return

	if _retry_toni_popup(
		Callable(self, "_start_toni_hide_tutorial")
	):
		return

	# Open Hides automatically for the first lesson.
	if current_category != 0:
		_show_category(0)

	TutorialGuide.show_once_any_day_visual(
		self,
		TONI_HIDE_STARS_KEY,
		"Recommended Hides",
		TONI_HIDE_STARS_CARDS,
		"",
		Callable(self, "_show_toni_hide_buy_tip")
	)


# STEP 2: Wait until the hide clue is revealed.
func _show_toni_hide_buy_tip() -> void:
	if not _toni_hide_tutorial_active():
		return

	if not TutorialGuide._has_seen(TONI_HIDE_STARS_KEY):
		return

	# Don't repeat completed steps.
	if TutorialGuide._has_seen(TONI_HIDE_BUY_KEY):
		return

	# The player must actually reveal Toni's
	# first Notebook clue.
	if not NotebookClues.is_revealed("python", 0):
		return

	# Confirm the star recommendation is unlocked.
	if not _is_recommended_item("hide_box.png"):
		return

	if _retry_toni_popup(
		Callable(self, "_show_toni_hide_buy_tip")
	):
		return

	# Bring the player back to Hides.
	if current_category != 0:
		_show_category(0)

	TutorialGuide.show_once_any_day_visual(
		self,
		TONI_HIDE_BUY_KEY,
		"Let's Buy a Hide!",
		TONI_HIDE_BUY_CARDS
	)


# STEP 3: Explain placement after a successful purchase.
func _show_toni_hide_place_tip() -> void:
	if not _toni_hide_tutorial_active():
		return

	if not TutorialGuide._has_seen(TONI_HIDE_BUY_KEY):
		return

	if _retry_toni_popup(
		Callable(self, "_show_toni_hide_place_tip")
	):
		return

	TutorialGuide.show_once_any_day_visual(
		self,
		TONI_HIDE_PLACE_KEY,
		"Hide Purchased!",
		TONI_HIDE_PLACE_CARDS
	)
	
# ==================================================
# CATEGORY SELECTION
# ==================================================

func _show_category(index: int) -> void:

	current_category = index
	selected_item_index = 0
	carousel_start_index = 0

	# Remove the temporary header hover image.
	if is_instance_valid(category_hover_overlay):
		category_hover_overlay.hide()

	background.texture = CATEGORY_TEXTURES[index]

	_refresh_item_slots()

	

# ==================================================
# CATEGORY HOVER
# ==================================================

func _preview_category(index: int) -> void:

	if not is_instance_valid(category_hover_overlay):
		return

	# The background already highlights
	# whichever category is currently selected.
	if index == current_category:
		category_hover_overlay.hide()
		return

	# Crop ONLY the category header row from
	# the hovered category's background artwork.
	var cropped := AtlasTexture.new()

	cropped.atlas = CATEGORY_TEXTURES[index]

	cropped.region = Rect2(
		120, 140,
		1040, 86
	)

	category_hover_overlay.texture = cropped
	category_hover_overlay.show()


# ==================================================
# RESTORE SELECTED CATEGORY
# ==================================================

func _restore_category() -> void:

	# Hide the temporary header artwork.
	# The selected category and green card
	# remain exactly as they were.
	if is_instance_valid(category_hover_overlay):
		category_hover_overlay.hide()


# ==================================================
# CATEGORY BUTTONS - PRESSED
# ==================================================

func _on_hides_button_pressed() -> void:
	SoundPlayer.play_button()
	_show_category(0)

func _on_sticks_button_pressed() -> void:
	SoundPlayer.play_button()
	_show_category(1)

func _on_plants_button_pressed() -> void:
	SoundPlayer.play_button()
	_show_category(2)

func _on_bowls_button_pressed() -> void:
	SoundPlayer.play_button()
	_show_category(3)

func _on_heating_button_pressed() -> void:
	SoundPlayer.play_button()
	_show_category(4)

func _on_decor_button_pressed() -> void:
	SoundPlayer.play_button()
	_show_category(5)


# ==================================================
# CATEGORY BUTTONS - HOVER ENTERED
# ==================================================

func _on_hides_button_mouse_entered() -> void:
	_preview_category(0)

func _on_sticks_button_mouse_entered() -> void:
	_preview_category(1)

func _on_plants_button_mouse_entered() -> void:
	_preview_category(2)

func _on_bowls_button_mouse_entered() -> void:
	_preview_category(3)

func _on_heating_button_mouse_entered() -> void:
	_preview_category(4)

func _on_decor_button_mouse_entered() -> void:
	_preview_category(5)


# ==================================================
# CATEGORY BUTTONS - HOVER EXITED
# ==================================================

func _on_hides_button_mouse_exited() -> void:
	_restore_category()

func _on_sticks_button_mouse_exited() -> void:
	_restore_category()

func _on_plants_button_mouse_exited() -> void:
	_restore_category()

func _on_bowls_button_mouse_exited() -> void:
	_restore_category()

func _on_heating_button_mouse_exited() -> void:
	_restore_category()

func _on_decor_button_mouse_exited() -> void:
	_restore_category()


# ==================================================
# MONEY
# ==================================================

func update_balance_label() -> void:
	balance_label.text = MoneyManager.format_money(
		MoneyManager.balance_cents
	).replace("$", "")


# ==================================================
# CUSTOMER NOTIFICATION
# ==================================================

func _on_customer_waiting_changed(
	is_waiting: bool
) -> void:

	var tutorial_ready: bool = (
		is_waiting
		and CustomerAlerts.customer_at_counter
	)

	var regular_ready: bool = (
		CustomerLine.front_ready()
	)

	bell_notification.visible = (
		(tutorial_ready or regular_ready)
		and CustomerAlerts.notifications_enabled()
	)


func _on_regular_line_changed() -> void:
	_on_customer_waiting_changed(
		CustomerAlerts.customer_waiting
	)


# ==================================================
# NAVIGATION
# ==================================================

func _on_back_button_pressed() -> void:
	SoundPlayer.play_button()
	SceneManager.go_back()


func _on_bell_notification_pressed() -> void:
	SoundPlayer.play_button()
	SceneManager.go_to("res://store.tscn")


func _on_pause_button_pressed() -> void:
	SoundPlayer.play_button()
	SceneManager.go_to("res://pause.tscn")


func _on_settings_button_pressed() -> void:
	SoundPlayer.play_button()
	SceneManager.go_to("res://settings.tscn")


func _on_shop_button_pressed() -> void:
	SoundPlayer.play_button()
	SceneManager.go_to("res://store.tscn")


func _on_habitat_button_pressed() -> void:
	SoundPlayer.play_button()
	SceneManager.go_to("res://habitat.tscn")


func _on_notes_button_pressed() -> void:
	SoundPlayer.play_button()
	SceneManager.open_notebook()


func _on_next_day_button_pressed() -> void:
	SoundPlayer.play_button()
	GameClock.summary_day = GameClock.get_day()
	SceneManager.go_to("res://end_of_day.tscn")



# ==================================================
# ITEM PREVIEW TEXTURES
# ==================================================

func _get_item_preview(
	filename: String,
	variant_id: String = "default"
) -> Texture2D:

	var cache_key: String = (
		filename + ":" + variant_id
	)

	if preview_cache.has(cache_key):
		return preview_cache[cache_key]

	# Some colors use a different PNG file.
	var artwork_filename: String = filename

	var color_options: Array = ITEM_VARIANTS.get(
		filename, []
	)

	for option in color_options:
		if str(option.get("id", "")) == variant_id:
			artwork_filename = str(
				option.get("source_filename", filename)
			)
			break

	var path: String = (
		"res://assets/habitat/items/" + artwork_filename
	)

	var source: Texture2D = load(path) as Texture2D

	if source == null:
		push_error("Missing habitat item: " + path)
		return null

	var image: Image = source.get_image()

	# Standard side-view crop.
	var crop_area := Rect2i(0, 0, 500, 720)

	if filename == "bowl_mister.png":
		crop_area = Rect2i(0, 0, 400, 720)

	# For colorful items, select the correct
	# row from the original sprite sheet.
	if ITEM_VARIANTS.has(filename):

		var options: Array = ITEM_VARIANTS[filename]

		# Default to the first color.
		crop_area = options[0]["crop"]

		for option in options:

			if str(option["id"]) == variant_id:
				crop_area = option["crop"]
				break

	# Extract the selected artwork.
	var cropped: Image = image.get_region(
		crop_area
	)

	# Remove transparent margins.
	var used_area: Rect2i = cropped.get_used_rect()

	if used_area.has_area():
		cropped = cropped.get_region(used_area)

	var preview: Texture2D = (
		ImageTexture.create_from_image(cropped)
	)

	preview_cache[cache_key] = preview

	return preview


# ==================================================
# MOVE GREEN SELECTION WITHOUT MOVING ITEMS
# ==================================================

func _update_selected_card_background() -> void:

	var items: Array = ITEM_CATALOG[current_category]

	if items.is_empty():
		return

	# Find which of the five visible cards is selected.
	var selected_slot: int = posmod(
		selected_item_index - carousel_start_index,
		items.size()
	)

	if selected_slot >= ITEMS_PER_PAGE:
		return

	# Original artwork already has the first card green.
	if selected_slot == 0:
		background.texture = CATEGORY_TEXTURES[current_category]
		return

	var cache_key: String = "%d_%d" % [
		current_category,
		selected_slot
	]

	# Reuse previously generated backgrounds.
	if selection_background_cache.has(cache_key):
		background.texture = selection_background_cache[cache_key]
		return

	var image: Image = (
		CATEGORY_TEXTURES[current_category].get_image()
	)

	# Coordinates of the five existing card frames.
	# These match the 1280 x 720 background artwork.
	var card_areas: Array[Rect2i] = [
		Rect2i(170, 238, 177, 211),
		Rect2i(367, 238, 178, 211),
		Rect2i(555, 238, 178, 211),
		Rect2i(737, 238, 180, 211),
		Rect2i(938, 238, 175, 211)
	]

	# First card becomes cream.
	_recolor_item_card(
		image,
		card_areas[0],
		false
	)

	# Selected card becomes green.
	_recolor_item_card(
		image,
		card_areas[selected_slot],
		true
	)

	var result := ImageTexture.create_from_image(image)

	selection_background_cache[cache_key] = result
	background.texture = result


# ==================================================
# RECOLOR AN EXISTING CARD
# ==================================================

func _recolor_item_card(
	image: Image,
	area: Rect2i,
	make_green: bool
) -> void:

	var cream := Color8(245, 222, 193)
	var cream_edge := Color8(226, 199, 163)

	var green := Color8(35, 138, 77)
	var green_edge := Color8(17, 112, 56)

	var old_fill: Color = (
		cream if make_green else green
	)

	var old_edge: Color = (
		cream_edge if make_green else green_edge
	)

	var new_fill: Color = (
		green if make_green else cream
	)

	var new_edge: Color = (
		green_edge if make_green else cream_edge
	)

	for y in range(area.position.y, area.end.y):
		for x in range(area.position.x, area.end.x):

			var pixel: Color = image.get_pixel(x, y)

			# Match the artwork colors, including
			# tiny differences along pixel edges.
			if (
				absf(pixel.r - old_fill.r) < 0.02
				and absf(pixel.g - old_fill.g) < 0.02
				and absf(pixel.b - old_fill.b) < 0.02
			):
				image.set_pixel(x, y, new_fill)

			elif (
				absf(pixel.r - old_edge.r) < 0.02
				and absf(pixel.g - old_edge.g) < 0.02
				and absf(pixel.b - old_edge.b) < 0.02
			):
				image.set_pixel(x, y, new_edge)

# ==================================================
# INFINITE ITEM CAROUSEL
# ==================================================

func _refresh_item_slots() -> void:

	var items: Array = ITEM_CATALOG[current_category]

	if items.is_empty():
		for slot in item_slots:
			slot.hide()
		previous_button.disabled = true
		next_button.disabled = true
		return

	# Categories with 5 or fewer items don't
	# need to scroll or repeat their products.
	if items.size() <= ITEMS_PER_PAGE:
		carousel_start_index = 0

	for slot_index in range(ITEMS_PER_PAGE):

		var slot: TextureButton = item_slots[slot_index]

		# Leave unused slots empty instead of
		# repeating products in short categories.
		if slot_index >= items.size():
			slot.hide()
			recommended_stars[slot_index].hide()
			palette_icons[slot_index].hide()
			continue

		var item_index: int = (
			carousel_start_index + slot_index
		) % items.size()

		var filename: String = str(items[item_index])

		var preview: Texture2D = _get_item_preview(
			filename,
			_get_variant_id(filename)
		)

		slot.texture_normal = preview
		slot.texture_hover = preview
		slot.texture_pressed = preview
		
		var details: Dictionary = ITEM_DETAILS.get(
			filename, {}
		)

		var is_recommended: bool = _is_recommended_item(
			filename
		)

		var has_colors: bool = (
			ITEM_VARIANTS.get(filename, []).size() > 1
		)

		slot.tooltip_text = str(
			details.get("name", filename)
		)

		if filename in TALL_ONLY_ITEMS:
			slot.tooltip_text += "\nTALL TANK ONLY"

		if is_recommended:
			slot.tooltip_text += "\n★ Recommended for this habitat"

		if has_colors:
			slot.tooltip_text += "\nMultiple color options"

		recommended_stars[slot_index].visible = is_recommended
		palette_icons[slot_index].visible = has_colors

		slot.show()

	# Arrows never stop at the end!
	previous_button.disabled = items.size() <= 1
	next_button.disabled = items.size() <= 1

	_update_selected_card_background()
	_update_selected_item_info()


# ==================================================
# LEFT ARROW
# ==================================================

func _on_previous_button_pressed() -> void:
	SoundPlayer.play_button()
	_move_carousel_selection(-1)


# ==================================================
# RIGHT ARROW
# ==================================================

func _on_next_button_pressed() -> void:
	SoundPlayer.play_button()
	_move_carousel_selection(1)


# ==================================================
# MOVE SELECTED ITEM LEFT OR RIGHT
# ==================================================

func _move_carousel_selection(direction: int) -> void:

	var items: Array = ITEM_CATALOG[current_category]

	if items.is_empty():
		return

	# Move the selection one item in the catalog.
	# This wraps naturally in either direction.
	selected_item_index = posmod(
		selected_item_index + direction,
		items.size()
	)

	# How many different items fit on screen?
	var visible_count: int = mini(
		ITEMS_PER_PAGE,
		items.size()
	)

	# Find where the selected item sits
	# in the currently visible row.
	var selected_slot: int = posmod(
		selected_item_index - carousel_start_index,
		items.size()
	)

	# Only scroll if the newly selected item
	# is not currently visible.
	if selected_slot >= visible_count:

		if direction > 0:
			# Going right:
			# bring the next item into the last slot.
			carousel_start_index = posmod(
				selected_item_index - visible_count + 1,
				items.size()
			)

		else:
			# Going left:
			# bring the previous item into the first slot.
			carousel_start_index = selected_item_index

	# Refresh pictures, green selection,
	# prices, descriptions, and buttons.
	_refresh_item_slots()


# ==================================================
# KEEP SELECTION VISIBLE WHEN SWIPING
# ==================================================

func _keep_carousel_selection_visible() -> void:

	var items: Array = ITEM_CATALOG[current_category]

	if items.is_empty():
		return

	var selected_slot: int = posmod(
		selected_item_index - carousel_start_index,
		items.size()
	)

	# Swiping moves the row, so choose the first
	# visible item only if the old selection
	# has scrolled completely out of sight.
	if selected_slot >= ITEMS_PER_PAGE:
		selected_item_index = carousel_start_index

# ==================================================
# GET CURRENTLY SELECTED ITEM
# ==================================================

func get_selected_item_data() -> Dictionary:

	var items: Array = ITEM_CATALOG[current_category]

	if items.is_empty():
		return {}

	var filename: String = str(
		items[selected_item_index % items.size()]
	)

	var details: Dictionary = ITEM_DETAILS.get(
		filename, {}
	)

	var item_data: Dictionary = details.duplicate()

	item_data["filename"] = filename

	var variant_id: String = _get_variant_id(
		filename
	)

	item_data["variant"] = variant_id

	var options: Array = ITEM_VARIANTS.get(
		filename, []
	)

	for option in options:

		if str(option["id"]) == variant_id:
			item_data["variant_name"] = str(
				option["name"]
			)
			break

	return item_data




# ==================================================
# UPDATE SELECTED ITEM INFORMATION
# ==================================================

func _update_selected_item_info() -> void:

	var item: Dictionary = get_selected_item_data()

	if item.is_empty():
		item_info_label.text = "No items available."
		_refresh_variant_buttons()
		return

	var item_name: String = str(
		item.get("name", "Unknown Item")
	)
	
	# Warn players before they purchase.
	if str(item.get("filename", "")) in TALL_ONLY_ITEMS:
		item_name += "  [TALL ONLY]"

	if _is_recommended_item(str(item.get("filename", ""))):
		item_name += "  ★"
		
	var description: String = str(
		item.get("description", "")
	)

	var price_cents: int = int(
		item.get("price_cents", 0)
	)

	var formatted_price: String = (
		MoneyManager.format_money(price_cents)
	)

	var color_text: String = ""

	if item.has("variant_name"):

		var is_decor_style: bool = (
			str(item.get("filename", "")) in [
				"decor_blackRock1.png",
				"decor_grayRock1.png",
				"decor_leaf1.png"
			]
		)

		color_text = (
			("   Style: " if is_decor_style else "   Color: ")
			+ str(item["variant_name"])
		)

	item_info_label.text = (
		item_name
		+ "\n"
		+ description
		+ "\nPrice: "
		+ formatted_price
		+ color_text
	)


	# ==========================================
	# DISPLAY ITEM SIZE
	# ==========================================

	var item_size: Vector3i = item.get(
		"size",
		Vector3i.ONE
	)

	item_info_label.text += (
		"\nSize %d x %d x %d cells"
		% [
			item_size.x,
			item_size.y,
			item_size.z
		]
	)


	_refresh_variant_buttons()

	_update_owned_label()

# ==================================================
# GET SELECTED COLOR
# ==================================================

func _get_variant_id(filename: String) -> String:

	if not ITEM_VARIANTS.has(filename):
		return "default"

	var options: Array = ITEM_VARIANTS[filename]

	if options.is_empty():
		return "default"

	return str(
		selected_variants.get(
			filename,
			options[0]["id"]
		)
	)

# ==================================================
# UPDATE COLOR BUTTONS
# ==================================================

func _refresh_variant_buttons() -> void:

	var item: Dictionary = get_selected_item_data()

	var filename: String = str(
		item.get("filename", "")
	)

	var options: Array = ITEM_VARIANTS.get(
		filename, []
	)

	var current_id: String = _get_variant_id(
		filename
	)

	for index in range(variant_buttons.size()):

		var button: Button = variant_buttons[index]

		# Hide extra buttons.
		if index >= options.size():
			button.hide()
			continue

		var option: Dictionary = options[index]

		button.text = str(option["name"])

		var is_selected: bool = (
			str(option["id"]) == current_id
		)

		_style_variant_button(
			button,
			str(option["swatch"]),
			is_selected
		)

		button.show()


# ==================================================
# COLOR BUTTON APPEARANCE
# ==================================================

func _style_variant_button(
	button: Button,
	hex_color: String,
	is_selected: bool
) -> void:

	var normal_style := StyleBoxFlat.new()

	normal_style.bg_color = Color(hex_color)

	normal_style.set_corner_radius_all(9)

	if is_selected:
		normal_style.border_color = Color("#FFD94F")
		normal_style.set_border_width_all(4)
	else:
		normal_style.border_color = Color.BLACK
		normal_style.set_border_width_all(2)

	var hover_style: StyleBoxFlat = (
		normal_style.duplicate() as StyleBoxFlat
	)

	hover_style.bg_color = (
		normal_style.bg_color.lightened(0.12)
	)

	var pressed_style: StyleBoxFlat = (
		normal_style.duplicate() as StyleBoxFlat
	)

	button.add_theme_stylebox_override(
		"normal", normal_style
	)

	button.add_theme_stylebox_override(
		"hover", hover_style
	)

	button.add_theme_stylebox_override(
		"pressed", pressed_style
	)

	button.add_theme_color_override(
		"font_color", Color.BLACK
	)

	button.add_theme_color_override(
		"font_hover_color", Color.BLACK
	)

	button.add_theme_color_override(
		"font_pressed_color", Color.BLACK
	)

	button.add_theme_font_size_override(
		"font_size", 16
	)


# ==================================================
# CHOOSE A COLOR
# ==================================================

func _choose_variant(index: int) -> void:

	var item: Dictionary = get_selected_item_data()

	if item.is_empty():
		return

	var filename: String = str(item["filename"])

	var options: Array = ITEM_VARIANTS.get(
		filename, []
	)

	if index < 0 or index >= options.size():
		return

	var option: Dictionary = options[index]

	selected_variants[filename] = str(
		option["id"]
	)

	# Refresh preview and information.
	_refresh_item_slots()


# ==================================================
# COLOR BUTTON SIGNALS
# ==================================================

func _on_variant_button_1_pressed() -> void:
	SoundPlayer.play_button()
	_choose_variant(0)


func _on_variant_button_2_pressed() -> void:
	SoundPlayer.play_button()
	_choose_variant(1)


func _on_variant_button_3_pressed() -> void:
	SoundPlayer.play_button()
	_choose_variant(2)


func _on_variant_button_4_pressed() -> void:
	SoundPlayer.play_button()
	_choose_variant(3)



# ==================================================
# RECOMMENDED ITEMS - ONLY AFTER READING CLUES
# ==================================================

func _is_recommended_item(
	filename: String
) -> bool:

	var request: Dictionary = (
		HabitatRequests.get_active_request()
	)

	if request.is_empty():
		return false

	var animal_type: String = str(
		request.get("animal_type", "")
	)

	var animal_name: String = str(
		request.get("animal_name", "")
	)

	var species: String = str(
		request.get("animal_species", "")
	)

	var ground_hide: bool = (
		filename.begins_with("hide_")
		and filename != "hide_sky.png"
	)

	var water_bowl: bool = filename in [
		"bowl_big.png",
		"bowl_small.png"
	]

	var heat_equipment: bool = filename in [
		"heat_light.png",
		"heat_mat.png",
		"heat_thermostat.png"
	]

	var plant: bool = (
		filename.begins_with("plant_")
		or filename in [
			"decor_hangingPlantGreen.png",
			"decor_orchid.png",
			"decor_stickyPlant_OB.png"
		]
	)

	var leafy_cover: bool = filename in [
		"decor_leaf1.png",
		"decor_hangingPlantGreen.png",
		"plant_pothos.png",
		"plant_bush.png",
		"plant_vines.png"
	]

	var branch: bool = (
		filename.begins_with("stick_")
	)

	var vine: bool = filename in [
		"stick_vines.png",
		"plant_vines.png"
	]

	var requirement_index: int = -1

	match animal_type:

		"Ball Python":
			if ground_hide:
				requirement_index = 0
			elif water_bowl:
				requirement_index = 1
			elif heat_equipment:
				requirement_index = 2

		"Corn Snake":
			if ground_hide:
				requirement_index = 0
			elif branch:
				requirement_index = 1
			elif heat_equipment:
				requirement_index = 2
			elif water_bowl:
				requirement_index = 3

		"Lizard":
			if (
				species == "Chameleon"
				or animal_name in ["Rose", "Tito"]
			):
				if plant:
					requirement_index = 0
				elif filename == "bowl_mister.png":
					requirement_index = 1
				elif branch:
					requirement_index = 2
				elif filename == "heat_uvb.png":
					requirement_index = 3

			else:
				if filename == "hide_sky.png":
					requirement_index = 0
				elif branch:
					requirement_index = 1
				elif filename == "bowl_gecko.png":
					requirement_index = 2

		"Frog":
			if (
				species in [
					"Tree Frog", "Red-Eyed Tree Frog"
				]
				or animal_name == "Jewel"
			):
				if plant or leafy_cover:
					requirement_index = 0
				elif filename == "bowl_mister.png":
					requirement_index = 1
				elif vine:
					requirement_index = 2

			else:
				if ground_hide:
					requirement_index = 0
				elif water_bowl:
					requirement_index = 1
				elif plant:
					requirement_index = 2

	if requirement_index == -1:
		return false

	return HabitatRequests.is_order_requirement_known(
		request,
		requirement_index
	)

# ==================================================
# COLOR PALETTE ICON
# ==================================================


func _create_palette_texture() -> Texture2D:

	var palette_image := Image.create(
		40, 40, false, Image.FORMAT_RGBA8
	)

	palette_image.fill(Color.TRANSPARENT)

	# ==========================================
	# PALETTE COLORS AND POSITIONS
	# ==========================================

	var paint_spots: Array[Dictionary] = [
		{
			"center": Vector2(12, 14),
			"color": Color("#5B9DE7")
		},
		{
			"center": Vector2(21, 10),
			"color": Color("#F19A46")
		},
		{
			"center": Vector2(29, 17),
			"color": Color("#B16DE3")
		},
		{
			"center": Vector2(12, 24),
			"color": Color("#65B780")
		}
	]

	# ==========================================
	# DRAW PALETTE
	# ==========================================

	var palette_center := Vector2(20, 20)

	var outline_color := Color("#29201C")
	var palette_color := Color("#F6DFB0")

	var outline_radius: float = 18.0
	var inner_radius: float = 16.0

	# Black thumb hole position and size.
	var hole_center := Vector2(24, 27)
	var hole_radius: float = 5

	for y in range(40):
		for x in range(40):

			var point := Vector2(
				float(x) + 0.5,
				float(y) + 0.5
			)

			var distance: float = point.distance_to(
				palette_center
			)

			# Outside the palette.
			if distance > outline_radius:
				continue

			# Dark outer outline.
			palette_image.set_pixel(
				x, y, outline_color
			)

			# Only draw details inside the palette.
			if distance > inner_radius:
				continue

			# Cream-colored interior.
			palette_image.set_pixel(
				x, y, palette_color
			)

			# ==================================
			# COLORED PAINT SPOTS
			# ==================================

			for spot in paint_spots:

				var spot_center: Vector2 = spot["center"]
				var spot_color: Color = spot["color"]

				if point.distance_to(spot_center) < 4.0:
					palette_image.set_pixel(
						x, y, spot_color
					)

			# ==================================
			# BLACK THUMB HOLE
			# ==================================

			if point.distance_to(hole_center) < hole_radius:
				palette_image.set_pixel(
					x, y, Color.BLACK
				)

	return ImageTexture.create_from_image(
		palette_image
	)

# ==================================================
# CREATE ITEM BADGES
# ==================================================

func _create_item_badges() -> void:

	var palette_texture: Texture2D = (
		_create_palette_texture()
	)

	for slot in item_slots:

		# ==================================
		# RECOMMENDED STAR
		# ==================================

		var star := Label.new()

		star.name = "RecommendedStar"
		star.text = "★"

		star.anchor_left = 1.0
		star.anchor_right = 1.0

		star.offset_left = -40.0
		star.offset_right = -2.0
		star.offset_top = 2.0
		star.offset_bottom = 40.0

		star.horizontal_alignment = (
			HORIZONTAL_ALIGNMENT_CENTER
		)

		star.vertical_alignment = (
			VERTICAL_ALIGNMENT_CENTER
		)

		star.add_theme_color_override(
			"font_color",
			Color("#FFDC4F")
		)

		star.add_theme_font_size_override(
			"font_size",
			30
		)

		star.add_theme_color_override(
			"font_outline_color",
			Color.BLACK
		)

		star.add_theme_constant_override(
			"outline_size",
			5
		)

		star.mouse_filter = (
			Control.MOUSE_FILTER_IGNORE
		)

		star.visible = false

		slot.add_child(star)
		recommended_stars.append(star)

		# ==================================
		# COLOR PALETTE
		# ==================================

		var palette := TextureRect.new()

		palette.name = "ColorPaletteBadge"
		palette.texture = palette_texture

		# Top-left corner
		palette.position = Vector2(3, 3)
		palette.size = Vector2(36, 36)

		palette.expand_mode = (
			TextureRect.EXPAND_IGNORE_SIZE
		)

		palette.stretch_mode = (
			TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		)

		palette.mouse_filter = (
			Control.MOUSE_FILTER_IGNORE
		)

		palette.visible = false

		slot.add_child(palette)
		palette_icons.append(palette)
		
# ==================================================
# UPDATE OWNED ITEM QUANTITY
# ==================================================

func _update_owned_label() -> void:

	var item: Dictionary = get_selected_item_data()

	if item.is_empty():
		owned_label.text = ""
		return

	var filename: String = str(
		item["filename"]
	)

	var variant: String = str(
		item.get("variant", "default")
	)

	var quantity: int = HabitatInventory.get_quantity(
		filename,
		variant
	)

	owned_label.text = "Owned: " + str(quantity)

# ==================================================
# BUY SELECTED ITEM
# ==================================================

func _on_buy_button_pressed() -> void:

	var item: Dictionary = get_selected_item_data()

	if item.is_empty():
		return

	var filename: String = str(
		item["filename"]
	)

	var variant: String = str(
		item.get("variant", "default")
	)

	var price_cents: int = int(
		item.get("price_cents", 0)
	)

	if price_cents <= 0:
		owned_label.text = "Item unavailable!"
		return

	# ==========================================
	# CHECK MONEY
	# ==========================================

	if MoneyManager.balance_cents < price_cents:
		owned_label.text = "Not enough money!"
		return

	# ==========================================
	# ADD TO INVENTORY
	# ==========================================

	if not HabitatInventory.add_item(
		filename,
		variant
	):
		owned_label.text = "Could not save purchase!"
		return

	# ==========================================
	# DEDUCT MONEY
	# ==========================================

	if not MoneyManager.spend(price_cents):

		# Undo the inventory addition if
		# the payment could not be completed.
		HabitatInventory.remove_item(
			filename,
			variant
		)

		owned_label.text = "Purchase failed!"
		return

	# ==========================================
	# SHOW SUCCESS
	# ==========================================

	var quantity: int = HabitatInventory.get_quantity(
		filename,
		variant
	)

	owned_label.text = (
		"Bought! Owned: " + str(quantity)
	)

	print(
		"Purchased ",
		item.get("name", filename),
		" (",
		variant,
		") for ",
		MoneyManager.format_money(price_cents)
	)
	
	SoundPlayer.play_cash()
	
	# First successful recommended-hide purchase.
	if (
		_toni_hide_tutorial_active()
		and current_category == 0
		and _is_recommended_item(filename)
		and TutorialGuide._has_seen(TONI_HIDE_BUY_KEY)
		and not TutorialGuide._has_seen(TONI_HIDE_PLACE_KEY)
	):
		call_deferred("_show_toni_hide_place_tip")


# ==================================================
# PLACE THE SELECTED STORE ITEM
# ==================================================

func _on_place_button_pressed() -> void:

	var item: Dictionary = get_selected_item_data()

	if item.is_empty():
		return

	SoundPlayer.play_button()

	_begin_habitat_placement(
		str(item.get("filename", "")),
		str(item.get("variant", "default"))
	)


# ==================================================
# BEGIN PLACEMENT FROM STORE OR INVENTORY
# ==================================================

func _begin_habitat_placement(
	filename: String,
	variant: String
) -> void:

	var details: Dictionary = (
		ITEM_DETAILS.get(filename, {})
	)

	if details.is_empty():
		owned_label.text = "Unknown item!"
		return

	if HabitatInventory.get_quantity(
		filename,
		variant
	) <= 0:
		owned_label.text = "You don't own this item!"
		return

	var request: Dictionary = (
		HabitatRequests.get_active_request()
	)

	if request.is_empty():
		owned_label.text = "No active habitat!"
		return

	SceneManager.pending_habitat_item = {
		"filename": filename,
		"variant": variant,
		"name": str(details.get("name", filename)),
		"size": details.get("size", Vector3i.ONE),
		"day": int(request.get("day", -1))
	}

	if is_instance_valid(inventory_popup):
		inventory_popup.hide()

	# The habitat builder handles actual placement
	# and inventory consumption.
	SceneManager.go_to("res://habitat.tscn")
	
# ==================================================
# RESTORE THE LAST ITEMS SCREEN
# ==================================================

func _restore_item_browser() -> void:

	current_category = clampi(
		SceneManager.habitat_items_category,
		0,
		ITEM_CATALOG.size() - 1
	)

	selected_variants = (
		SceneManager.habitat_items_variants.duplicate(true)
	)

	var items: Array = ITEM_CATALOG[current_category]

	selected_item_index = 0

	if not items.is_empty():
		selected_item_index = posmod(
			SceneManager.habitat_items_index,
			items.size()
		)

	background.texture = CATEGORY_TEXTURES[current_category]

	carousel_start_index = posmod(
		SceneManager.habitat_items_scroll_index,
		maxi(1, items.size())
	)

	_refresh_item_slots()


# ==================================================
# REMEMBER THE ITEM WHEN LEAVING
# ==================================================

func _exit_tree() -> void:

	SceneManager.habitat_items_category = current_category
	SceneManager.habitat_items_index = selected_item_index

	SceneManager.habitat_items_variants = (
		selected_variants.duplicate(true)
	)

	SceneManager.habitat_items_scroll_index = (
		carousel_start_index
	)

# ==================================================
# SELECT ONE OF THE FIVE VISIBLE ITEMS
# ==================================================

func _on_item_slot_selected(slot_index: int) -> void:

	# A swipe should scroll, not select an item.
	if carousel_swipe_consumed:
		return

	var items: Array = ITEM_CATALOG[current_category]

	if items.is_empty():
		return

	SoundPlayer.play_button()

	# Select the clicked item without scrolling.
	selected_item_index = (
		carousel_start_index + slot_index
	) % items.size()

	_refresh_item_slots()


# ==========================================
# SWIPE / DRAG ITEM CAROUSEL
# ==========================================

func _input(event: InputEvent) -> void:

	# Desktop mouse dragging.
	if event is InputEventMouseButton:

		if event.button_index != MOUSE_BUTTON_LEFT:
			return

		if event.pressed:
			_begin_carousel_drag(event.position)
		else:
			_end_carousel_drag(event.position)

	# Touchscreen swiping.
	elif event is InputEventScreenTouch:

		if event.pressed:
			_begin_carousel_drag(event.position)
		else:
			_end_carousel_drag(event.position)


func _begin_carousel_drag(point: Vector2) -> void:

	carousel_dragging = false

	# Only start dragging when touching an item.
	for slot in item_slots:

		if (
			slot.visible
			and slot.get_global_rect().has_point(point)
		):
			carousel_drag_start = point
			carousel_dragging = true
			return


func _end_carousel_drag(point: Vector2) -> void:

	if not carousel_dragging:
		return

	carousel_dragging = false

	var distance: float = (
		point.x - carousel_drag_start.x
	)

	# Small movements count as clicks.
	if absf(distance) < 70.0:
		return

	var items: Array = ITEM_CATALOG[current_category]

	# No swiping needed when all products fit.
	if items.size() <= ITEMS_PER_PAGE:
		return

	# Don't select an item when scrolling.
	carousel_swipe_consumed = true

	# Longer drags scroll more items.
	var steps: int = clampi(
		roundi(absf(distance) / 180.0),
		1,
		5
	)

	if distance < 0.0:
		# Swipe left: see later items.
		carousel_start_index = posmod(
			carousel_start_index + steps,
			items.size()
		)
	else:
		# Swipe right: see earlier items.
		carousel_start_index = posmod(
			carousel_start_index - steps,
			items.size()
		)

	_keep_carousel_selection_visible()
	_refresh_item_slots()

	# Reset after the release event finishes.
	call_deferred("_reset_carousel_swipe")


func _reset_carousel_swipe() -> void:
	carousel_swipe_consumed = false


# ==================================================
# CATEGORY HEADER HOVER OVERLAY
# ==================================================

func _create_category_hover_overlay() -> void:

	category_hover_overlay = TextureRect.new()

	category_hover_overlay.name = "CategoryHoverOverlay"

	# Only cover the row of category buttons.
	# Never cover the item cards underneath.
	category_hover_overlay.position = Vector2(120, 140)
	category_hover_overlay.size = Vector2(1040, 86)

	category_hover_overlay.expand_mode = (
		TextureRect.EXPAND_IGNORE_SIZE
	)

	category_hover_overlay.stretch_mode = (
		TextureRect.STRETCH_SCALE
	)

	category_hover_overlay.mouse_filter = (
		Control.MOUSE_FILTER_IGNORE
	)

	category_hover_overlay.visible = false

	background.add_child(category_hover_overlay)


# ==================================================
# NAVIGATION HOVERS
# ==================================================

func _on_pause_button_mouse_entered() -> void:
	$PauseHover.show()

func _on_pause_button_mouse_exited() -> void:
	$PauseHover.hide()


func _on_settings_button_mouse_entered() -> void:
	$SettingsHover.show()

func _on_settings_button_mouse_exited() -> void:
	$SettingsHover.hide()


func _on_shop_button_mouse_entered() -> void:
	$ShopHover.show()

func _on_shop_button_mouse_exited() -> void:
	$ShopHover.hide()


func _on_habitat_button_mouse_entered() -> void:
	$HabitatHover.show()

func _on_habitat_button_mouse_exited() -> void:
	$HabitatHover.show()


func _on_notes_button_mouse_entered() -> void:
	$NotesHover.show()

func _on_notes_button_mouse_exited() -> void:
	$NotesHover.hide()


func _on_back_button_mouse_entered() -> void:
	$BackHover.show()

func _on_back_button_mouse_exited() -> void:
	$BackHover.hide()

func _update_clock_label() -> void:
	if is_instance_valid(clock_label):
		clock_label.text = GameClock.get_time_string()
