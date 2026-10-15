extends Control

@onready var day_label: Label = $DayLabel
@onready var shopping_sales_label: Label = $ShoppingSalesLabel
@onready var habitat_earnings_label: Label = $HabitatEarningsLabel
@onready var money_spent_label: Label = $MoneySpentLabel
@onready var net_earnings_label: Label = $NetEarningsLabel
@onready var store_balance_label: Label = $StoreBalanceLabel

func _ready() -> void:
	update_summary_labels()


func update_summary_labels() -> void:
	day_label.text = str(GameClock.summary_day)

	shopping_sales_label.text = MoneyManager.format_money(
		MoneyManager.shopping_sales_cents
	)

	habitat_earnings_label.text = MoneyManager.format_money(
		MoneyManager.habitat_income_cents
	)

	money_spent_label.text = MoneyManager.format_money(
		MoneyManager.expenses_cents
	)

	net_earnings_label.text = MoneyManager.format_money(
		MoneyManager.get_daily_net_cents()
	)

	store_balance_label.text = MoneyManager.format_money(
		MoneyManager.balance_cents
	)


func _on_resume_button_pressed() -> void:
	GameClock.go_to_next_morning()
	MoneyManager.start_new_day()
	SceneManager.go_back()

func _on_settings_button_pressed() -> void:
	SceneManager.go_to("res://settings.tscn")

func _on_main_menu_button_pressed() -> void:
	SceneManager.go_to("res://main_menu.tscn")
	
func _on_resume_button_mouse_entered() -> void:
	$ResumeHover.show()
func _on_resume_button_mouse_exited() -> void:
	$ResumeHover.hide()
func _on_settings_button_mouse_entered() -> void:
	$SettingsHover.show()
func _on_settings_button_mouse_exited() -> void:
	$SettingsHover.hide()
func _on_main_menu_button_mouse_entered() -> void:
	$MainMenuHover.show()
func _on_main_menu_button_mouse_exited() -> void:
	$MainMenuHover.hide()
