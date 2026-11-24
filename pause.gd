extends Control

func _ready() -> void:
	# Transition to the shop music
	BackgroundMusic.transition_to(0)
	
func _on_settings_button_pressed() -> void:
	SoundPlayer.play_button()

	SceneManager.go_to("res://settings.tscn")


func _on_main_menu_button_pressed() -> void:
	SoundPlayer.play_button()

	# Transition to menu music
	BackgroundMusic.transition_to(1)

	SceneManager.go_to("res://main_menu.tscn")


func _on_resume_button_pressed() -> void:
	SoundPlayer.play_button()

	# Resume the correct daytime or nighttime music.
	BackgroundMusic.transition_to(2)

	SceneManager.go_back()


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
