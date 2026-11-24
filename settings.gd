extends Control

const SAVE_PATH = "user://settings.cfg"

@onready var music_toggle = $MusicToggle
@onready var sound_toggle = $SoundEffectsToggle
@onready var notifications_toggle = $NotificationsToggle

# Called when the node enters the scene tree for the first time.
func _ready() -> void:
	load_settings()

func load_settings() -> void:
	var config = ConfigFile.new()
	var error = config.load(SAVE_PATH)

	if error != OK:
		print("No saved settings found. Using defaults.")
		return

	music_toggle.set_pressed_no_signal(
		config.get_value("settings", "music", true)
	)

	sound_toggle.set_pressed_no_signal(
		config.get_value("settings", "sound_effects", true)
	)

	notifications_toggle.set_pressed_no_signal(
		config.get_value("settings", "notifications", true)
	)

	print("Settings loaded!")


func save_settings() -> void:
	var config = ConfigFile.new()

	config.set_value("settings", "music", music_toggle.button_pressed)
	config.set_value("settings", "sound_effects", sound_toggle.button_pressed)
	config.set_value("settings", "notifications", notifications_toggle.button_pressed)

	var error = config.save(SAVE_PATH)

	if error == OK:
		print("Settings saved!")
	else:
		push_error("Could not save settings!")

func _on_back_button_pressed() -> void:
	SoundPlayer.play_button()

	SceneManager.go_back()



func _on_music_toggle_toggled(toggled_on: bool) -> void:

	SoundPlayer.set_music_enabled(toggled_on)
	SoundPlayer.play_button()

	print("Music enabled: ", toggled_on)
	save_settings()


func _on_sound_effects_toggle_toggled(toggled_on: bool) -> void:

	SoundPlayer.set_sfx_enabled(toggled_on)
	SoundPlayer.play_button()

	print("Sound Effects enabled: ", toggled_on)
	save_settings()



func _on_notifications_toggle_toggled(toggled_on: bool) -> void:
	SoundPlayer.play_button()

	print("Notifications enabled: ", toggled_on)
	save_settings()


func _on_back_button_mouse_entered() -> void:
	$BackHover.show()
func _on_back_button_mouse_exited() -> void:
	$BackHover.hide()
