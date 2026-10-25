extends Control

func _on_settings_button_pressed() -> void:
	SceneManager.go_to("res://settings.tscn")


func _on_main_menu_button_pressed() -> void:
	SceneManager.go_to("res://main_menu.tscn")


func _on_resume_button_pressed() -> void:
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
