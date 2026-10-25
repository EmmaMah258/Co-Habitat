extends Control

func _on_play_button_pressed() -> void:
	SceneManager.go_to("res://store.tscn")


func _on_settings_button_pressed() -> void:
	SceneManager.go_to("res://settings.tscn")


func _on_credits_button_pressed() -> void:
	SceneManager.go_to("res://credits.tscn")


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
