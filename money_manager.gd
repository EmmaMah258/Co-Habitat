
extends Node

const GAME_STATS = preload("res://game_stats.gd")

signal balance_changed

var SAVE_PATH: String:
	get:
		return SaveManager.path("money_state.cfg")

const STARTING_BALANCE = 10000  # $100.00 in cents

# Total store funds
var balance_cents: int = STARTING_BALANCE

# Daily financial tracking
var shopping_sales_cents: int = 0
var habitat_income_cents: int = 0
var expenses_cents: int = 0

# Each habitat order can pay the player only once.
# Key = scheduled order day, value = payment in cents.
var paid_habitat_orders: Dictionary = {}

func _ready() -> void:
	load_data()


# Money earned from regular shopping customers
func add_shopping_sale(amount_cents: int) -> void:
	if amount_cents <= 0:
		return

	balance_cents += amount_cents
	shopping_sales_cents += amount_cents

	save_data()
	GAME_STATS.add("money_earned_cents", amount_cents)
	GAME_STATS.add("shopping_customers")
	balance_changed.emit()


# Money earned from habitat payments and tips
func add_habitat_income(amount_cents: int) -> void:
	if amount_cents <= 0:
		return

	balance_cents += amount_cents
	habitat_income_cents += amount_cents

	save_data()
	GAME_STATS.add("money_earned_cents", amount_cents)
	balance_changed.emit()

# ==================================================
# PAY FOR A HABITAT ONLY ONCE
# ==================================================

func add_habitat_income_once(
	order_day: int,
	amount_cents: int
) -> bool:

	if order_day < 0 or amount_cents < 0:
		return false

	var key: String = str(order_day)

	# Already paid, including after reloading the game.
	if paid_habitat_orders.has(key):
		return true

	var previous_balance: int = balance_cents
	var previous_income: int = habitat_income_cents

	balance_cents += amount_cents
	habitat_income_cents += amount_cents
	paid_habitat_orders[key] = amount_cents

	if not save_data():

		balance_cents = previous_balance
		habitat_income_cents = previous_income
		paid_habitat_orders.erase(key)
		return false

	GAME_STATS.add("money_earned_cents", amount_cents)

	balance_changed.emit()
	return true
	
# Spend store money
func spend(amount_cents: int) -> bool:
	if amount_cents <= 0:
		return false

	if amount_cents > balance_cents:
		return false

	balance_cents -= amount_cents
	expenses_cents += amount_cents

	save_data()
	GAME_STATS.add("money_spent_cents", amount_cents)
	balance_changed.emit()
	return true


# Calculate the day's profit or loss
func get_daily_net_cents() -> int:
	return (
		shopping_sales_cents
		+ habitat_income_cents
		- expenses_cents
	)


# Format cents as dollars
func format_money(cents: int) -> String:
	var prefix = "-" if cents < 0 else ""
	var positive_cents = absi(cents)

	return "%s$%d.%02d" % [
		prefix,
		int(positive_cents / 100.0),
		positive_cents % 100
	]


# Reset daily totals without changing the store balance
func start_new_day() -> void:
	shopping_sales_cents = 0
	habitat_income_cents = 0
	expenses_cents = 0

	save_data()
	balance_changed.emit()


# Save the financial information
func save_data() -> bool:

	var config := ConfigFile.new()

	config.set_value("money", "balance", balance_cents)
	config.set_value("money", "shopping", shopping_sales_cents)
	config.set_value("money", "habitat", habitat_income_cents)
	config.set_value("money", "expenses", expenses_cents)

	config.set_value(
		"money",
		"paid_habitat_orders",
		paid_habitat_orders
	)

	if config.save(SAVE_PATH) != OK:
		push_error("Could not save money data!")
		return false

	return true


# Load saved financial information
func load_data() -> void:
	var config = ConfigFile.new()

	if config.load(SAVE_PATH) != OK:
		return

	balance_cents = int(config.get_value(
		"money", "balance", STARTING_BALANCE
	))

	shopping_sales_cents = int(config.get_value(
		"money", "shopping", 0
	))

	habitat_income_cents = int(config.get_value(
		"money", "habitat", 0
	))

	expenses_cents = int(config.get_value(
		"money", "expenses", 0
	))
	
	var saved_payments: Variant = config.get_value(
		"money",
		"paid_habitat_orders",
		{}
	)

	if saved_payments is Dictionary:
		paid_habitat_orders = saved_payments.duplicate(true)


# Used when starting an entirely new playthrough
func reset_for_new_game() -> void:
	balance_cents = STARTING_BALANCE
	shopping_sales_cents = 0
	habitat_income_cents = 0
	expenses_cents = 0
	
	paid_habitat_orders.clear()
	save_data()
	balance_changed.emit()


# Load the selected save slot without overwriting it.
func reload_slot() -> void:
	balance_cents = STARTING_BALANCE
	shopping_sales_cents = 0
	habitat_income_cents = 0
	expenses_cents = 0
	paid_habitat_orders.clear()

	load_data()
	balance_changed.emit()
