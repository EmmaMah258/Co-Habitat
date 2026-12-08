
extends Node

const SAVE_PATH: String = "user://settings.cfg"

var music_enabled: bool = true
var sound_effects_enabled: bool = true
var notifications_enabled: bool = true


# ==================================================
# INITIALIZATION
# ==================================================

func _ready() -> void:
	load_settings()


# ==================================================
# LOAD SETTINGS
# ==================================================

func load_settings() -> void:

	var config := ConfigFile.new()

	if config.load(SAVE_PATH) != OK:
		return

	music_enabled = bool(
		config.get_value("settings", "music", true)
	)

	sound_effects_enabled = bool(
		config.get_value("settings", "sound_effects", true)
	)

	notifications_enabled = bool(
		config.get_value("settings", "notifications", true)
	)


# ==================================================
# SAVE SETTINGS
# ==================================================

func save_settings() -> void:

	var config := ConfigFile.new()

	config.set_value(
		"settings", "music", music_enabled
	)

	config.set_value(
		"settings", "sound_effects", sound_effects_enabled
	)

	config.set_value(
		"settings", "notifications", notifications_enabled
	)

	var error: Error = config.save(SAVE_PATH)

	if error != OK:
		push_error("Could not save settings!")
