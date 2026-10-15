
extends Node

signal balance_changed

const SAVE_PATH = "user://money_state.cfg"
const STARTING_BALANCE = 10000  # $100.00 in cents

# Total store funds
var balance_cents: int = STARTING_BALANCE

# Daily financial tracking
var shopping_sales_cents: int = 0
var habitat_income_cents: int = 0
var expenses_cents: int = 0


func _ready() -> void:
	load_data()


# Money earned from regular shopping customers
func add_shopping_sale(amount_cents: int) -> void:
	if amount_cents <= 0:
		return

	balance_cents += amount_cents
	shopping_sales_cents += amount_cents

	save_data()
	balance_changed.emit()


# Money earned from habitat payments and tips
func add_habitat_income(amount_cents: int) -> void:
	if amount_cents <= 0:
		return

	balance_cents += amount_cents
	habitat_income_cents += amount_cents

	save_data()
	balance_changed.emit()


# Spend store money
func spend(amount_cents: int) -> bool:
	if amount_cents <= 0:
		return false

	if amount_cents > balance_cents:
		print("Not enough money!")
		return false

	balance_cents -= amount_cents
	expenses_cents += amount_cents

	save_data()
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
func save_data() -> void:
	var config = ConfigFile.new()

	config.set_value("money", "balance", balance_cents)
	config.set_value("money", "shopping", shopping_sales_cents)
	config.set_value("money", "habitat", habitat_income_cents)
	config.set_value("money", "expenses", expenses_cents)

	var error = config.save(SAVE_PATH)

	if error != OK:
		push_error("Could not save money data!")


# Load saved financial information
func load_data() -> void:
	var config = ConfigFile.new()

	if config.load(SAVE_PATH) != OK:
		print("Starting new economy with $100.")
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


# Used when starting an entirely new playthrough
func reset_for_new_game() -> void:
	balance_cents = STARTING_BALANCE
	shopping_sales_cents = 0
	habitat_income_cents = 0
	expenses_cents = 0

	save_data()
	balance_changed.emit()
