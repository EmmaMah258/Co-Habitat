extends Control

@onready var day_label: Label = $DayLabel
@onready var shopping_sales_label: Label = $ShoppingSalesLabel
@onready var habitat_earnings_label: Label = $HabitatEarningsLabel
@onready var money_spent_label: Label = $MoneySpentLabel
@onready var net_earnings_label: Label = $NetEarningsLabel
@onready var store_balance_label: Label = $StoreBalanceLabel

func _ready() -> void:

	var finished_day: int = GameClock.summary_day

	var deadline_day: int = (
		HabitatRequests.get_active_deadline_day()
	)

	var automatic_result: Dictionary = {}

	# ==========================================
	# AUTO-SUBMIT EXPIRED HABITAT ORDERS
	# ==========================================

	if (
		deadline_day >= 0
		and finished_day >= deadline_day
	):
		automatic_result = (
			HabitatRequests.auto_submit_for_finished_day(
				finished_day
			)
		)

	# If midnight already submitted the habitat,
	# retrieve its saved evaluation.
	if automatic_result.is_empty():

		automatic_result = (
			HabitatRequests.get_automatic_result_for_day(
				finished_day
			)
		)

	# Refresh after any habitat payment.
	update_summary_labels()

	# ==========================================
	# SHOW THE FINAL RESULT
	# ==========================================

	if not automatic_result.is_empty():
		_show_automatic_habitat_result(
			automatic_result
		)

	elif (
		deadline_day >= 0
		and finished_day >= deadline_day
	):
		TutorialGuide.show_message(
			self,
			"Habitat Submission Error",
			"The habitat reached its deadline, "
			+ "but the result could not be saved.\n\n"
			+ "Your order has not been discarded. "
			+ "Please try again."
		)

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

const HABITAT_GRADE_DISPLAY = preload(
	"res://habitat_grade_display.gd"
)

# ==================================================
# AUTOMATIC HABITAT GRADE REVEAL
# ==================================================

# ==================================================
# SHOW AUTOMATIC HABITAT GRADE
# ==================================================

func _show_automatic_habitat_result(
	result: Dictionary
) -> void:

	var key: String = (
		"visual_auto_grade_%d"
		% int(result.get("day", -1))
	)

	# Only show each automatic result once.
	if bool(
		TutorialGuide.seen_explanations.get(
			key, false
		)
	):
		return

	var config := ConfigFile.new()
	config.load(TutorialGuide.SAVE_PATH)

	config.set_value(
		"seen",
		key,
		true
	)

	if config.save(TutorialGuide.SAVE_PATH) != OK:
		push_warning(
			"Could not save visual grading notification."
		)

	TutorialGuide.seen_explanations[key] = true

	var display: Control = (
		HABITAT_GRADE_DISPLAY.new()
	)

	add_child(display)

	display.show_report(
		result,
		false,
		Callable()
	)

	var grade: String = str(
		result.get("grade", "F")
	)

	var animal_name: String = str(
		result.get("animal_name", "your animal")
	)

	var feedback: String = ""

	match grade:
		"A":
			feedback = (
				"Outstanding! The customer loves it!"
			)
		"B":
			feedback = (
				"Great work! The customer is very happy."
			)
		"C":
			feedback = (
				"A good start, but there's room to improve."
			)
		"D":
			feedback = (
				"The customer expected more."
			)
		_:
			feedback = (
				"The habitat needs significant improvement."
			)

	var message: String = (
		"The three-day deadline has arrived!\n\n"
		+ "%s's habitat was automatically submitted.\n\n"
		+ "FINAL GRADE: %s\n\n"
		+ "WANT - Customer Happiness: %d/30\n"
		+ "NEED - Animal Happiness: %d/50\n"
		+ "STYLE - Design Appeal: Secret!\n\n"
		+ "%s\n\n"
		+ "Design feedback:\n%s\n\n"
		+ "Customer payment: %s\n\n"
		+ "This order is now complete."
	) % [
		animal_name,
		grade,
		int(result.get("want", 0)),
		int(result.get("need", 0)),
		feedback,
		str(result.get("style_hint", "")),
		MoneyManager.format_money(
			int(result.get("payment_cents", 0))
		)
	]

	# Show once per completed habitat order,
	# including after screen transitions.
	TutorialGuide.show_once_any_day(
		self,
		"automatic_habitat_result_%d" % int(
			result.get("day", -1)
		),
		"Habitat Deadline — Grade " + grade,
		message
	)
	
func _on_resume_button_pressed() -> void:

	var deadline_day: int = (
		HabitatRequests.get_active_deadline_day()
	)

	# Never leave a completed day with an
	# overdue, unsaved habitat submission.
	if (
		deadline_day >= 0
		and GameClock.summary_day >= deadline_day
	):

		var result: Dictionary = (
			HabitatRequests.auto_submit_for_finished_day(
				GameClock.summary_day
			)
		)

		if result.is_empty():
			TutorialGuide.show_message(
				self,
				"Cannot Advance Yet",
				"The habitat result couldn't be saved. "
				+ "Please try again."
			)
			return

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
