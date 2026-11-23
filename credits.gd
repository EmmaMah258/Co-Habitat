extends Control

func _on_back_button_pressed() -> void:
	SoundPlayer.play_button()
	get_tree().change_scene_to_file("res://main_menu.tscn")

func _on_back_button_mouse_entered() -> void:
	$BackHover.show()
func _on_back_button_mouse_exited() -> void:
	$BackHover.hide()
