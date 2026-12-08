
extends Control

@onready var music_toggle = $MusicToggle
@onready var sound_toggle = $SoundEffectsToggle
@onready var notifications_toggle = $NotificationsToggle


# ==================================================
# INITIALIZATION
# ==================================================

func _ready() -> void:
	load_settings()


func load_settings() -> void:

	music_toggle.set_pressed_no_signal(
		SettingsManager.music_enabled
	)

	sound_toggle.set_pressed_no_signal(
		SettingsManager.sound_effects_enabled
	)

	notifications_toggle.set_pressed_no_signal(
		SettingsManager.notifications_enabled
	)


# ==================================================
# SAVE SETTINGS
# ==================================================

func save_settings() -> void:

	SettingsManager.music_enabled = (
		music_toggle.button_pressed
	)

	SettingsManager.sound_effects_enabled = (
		sound_toggle.button_pressed
	)

	SettingsManager.notifications_enabled = (
		notifications_toggle.button_pressed
	)

	SettingsManager.save_settings()


# ==================================================
# NAVIGATION
# ==================================================

func _on_back_button_pressed() -> void:

	SoundPlayer.play_button()
	SceneManager.go_back()


# ==================================================
# SETTINGS TOGGLES
# ==================================================

func _on_music_toggle_toggled(toggled_on: bool) -> void:

	SoundPlayer.set_music_enabled(toggled_on)
	SoundPlayer.play_button()

	save_settings()


func _on_sound_effects_toggle_toggled(toggled_on: bool) -> void:

	SoundPlayer.set_sfx_enabled(toggled_on)
	SoundPlayer.play_button()

	save_settings()


func _on_notifications_toggle_toggled(
	_toggled_on: bool
) -> void:

	SoundPlayer.play_button()
	save_settings()


# ==================================================
# HOVER EFFECTS
# ==================================================

func _on_back_button_mouse_entered() -> void:
	$BackHover.show()


func _on_back_button_mouse_exited() -> void:
	$BackHover.hide()
