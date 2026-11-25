extends Control

const GAME_STATS = preload("res://game_stats.gd")
const WIN_SCREEN = preload("res://win_screen.gd")


func _on_play_button_pressed() -> void:
	SoundPlayer.play_button()
	SceneManager.go_to("res://save_slots.tscn")



func _on_settings_button_pressed() -> void:
	SoundPlayer.play_button()
	SceneManager.go_to("res://settings.tscn")


func _on_credits_button_pressed() -> void:
	SoundPlayer.play_button()
	SceneManager.go_to("res://credits.tscn")



# ==================================================
# REOPEN WIN SCREEN AFTER FINISHING THE GAME
# ==================================================

func _ready() -> void:

	# Always use Main Menu music.
	BackgroundMusic.transition_to(1)

	if not GAME_STATS.game_is_complete():
		return

	var results_button := Button.new()

	results_button.name = "ViewResultsButton"
	results_button.text = "View Results"

	results_button.position = Vector2(915, 610)
	results_button.size = Vector2(275, 60)

	results_button.add_theme_font_size_override(
		"font_size", 21
	)

	results_button.add_theme_color_override(
		"font_color", Color("#29201C")
	)

	results_button.add_theme_color_override(
		"font_hover_color", Color("#29201C")
	)

	var style := StyleBoxFlat.new()

	style.bg_color = Color("#65B780")
	style.border_color = Color("#29201C")

	style.set_border_width_all(3)
	style.set_corner_radius_all(10)

	results_button.add_theme_stylebox_override(
		"normal", style
	)

	add_child(results_button)

	results_button.pressed.connect(
		_open_saved_results
	)


func _open_saved_results() -> void:
	SoundPlayer.play_button()

	var win_screen := WIN_SCREEN.new()
	add_child(win_screen)



func _on_play_button_mouse_entered() -> void:
	$PlayHover.show()
func _on_play_button_mouse_exited() -> void:
	$PlayHover.hide()
func _on_settings_button_mouse_entered() -> void:
	$SettingsHover.show()
func _on_settings_button_mouse_exited() -> void:
	$SettingsHover.hide()
func _on_credits_button_mouse_entered() -> void:
	$CreditsHover.show()
func _on_credits_button_mouse_exited() -> void:
	$CreditsHover.hide()
