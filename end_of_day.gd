extends Control

@onready var day_label: Label = $DayLabel
@onready var shopping_sales_label: Label = $ShoppingSalesLabel
@onready var habitat_earnings_label: Label = $HabitatEarningsLabel
@onready var money_spent_label: Label = $MoneySpentLabel
@onready var net_earnings_label: Label = $NetEarningsLabel
@onready var store_balance_label: Label = $StoreBalanceLabel
var end_day_sound_pending: bool = false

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

	# If an automatic habitat grade needs to appear,
	# save the end-of-day chime until that screen closes.
	var grade_key: String = (
		"visual_auto_grade_%d"
		% int(automatic_result.get("day", -1))
	)

	var show_grade_first: bool = (
		not automatic_result.is_empty()
		and not bool(
			TutorialGuide.seen_explanations.get(
				grade_key,
				false
			)
		)
	)

	if show_grade_first:
		end_day_sound_pending = true
	else:
		SoundPlayer.play_end_day()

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

	# Show any completed Notes page celebration
	# that was saved but hasn't appeared yet.
	if not NotebookClues.pending_completed_pages.is_empty():
		call_deferred("_show_saved_notes_celebration")


func _show_saved_notes_celebration() -> void:

	NotebookClues.show_pending_page_completions(self)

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
# SHOW AUTOMATIC HABITAT GRADE
# ==================================================

func _show_automatic_habitat_result(
	result: Dictionary
) -> void:

	var key: String = (
		"visual_auto_grade_%d"
		% int(result.get("day", -1))
	)

	# Only show this automatic grade once.
	if bool(
		TutorialGuide.seen_explanations.get(
			key,
			false
		)
	):
		return

	var display := (
		HABITAT_GRADE_DISPLAY.new() as Control
	)

	add_child(display)

	display.show_report(
		result,
		false,
		Callable(
			self,
			"_on_automatic_grade_closed"
		).bind(display)
	)

	# Play once when the automatic grade is presented.
	SoundPlayer.play_habitat_complete()


	# Remember that this report has been shown.
	TutorialGuide.seen_explanations[key] = true

	var config := ConfigFile.new()
	config.load(TutorialGuide.SAVE_PATH)

	config.set_value(
		"seen",
		key,
		true
	)

	if config.save(TutorialGuide.SAVE_PATH) != OK:
		push_warning(
			"Could not save the grading notification."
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

	SoundPlayer.play_button()
	GameClock.go_to_next_morning()
	MoneyManager.start_new_day()
	SceneManager.go_back()

# ==================================================
# AUTOMATIC HABITAT NOTEBOOK CELEBRATION
# ==================================================

func _on_automatic_grade_closed(
	display: Control
) -> void:

	if is_instance_valid(display):
		display.hide()
		display.queue_free()

	# Play the end-of-day chime after grading closes.
	if end_day_sound_pending:
		end_day_sound_pending = false
		SoundPlayer.play_end_day()


	# Awarding the clues happened during submission.
	# Show the completed-page notification afterward.
	NotebookClues.show_pending_page_completions(self)

func _on_settings_button_pressed() -> void:
	SoundPlayer.play_button()
	SceneManager.go_to("res://settings.tscn")

func _on_main_menu_button_pressed() -> void:
	SoundPlayer.play_button()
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
