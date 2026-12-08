
extends Node

const SETTINGS_PATH: String = "user://settings.cfg"


# ==================================================
# LOAD SAVED AUDIO PREFERENCES AT STARTUP
# ==================================================

func _ready() -> void:

	var config := ConfigFile.new()

	var music_enabled: bool = true
	var sfx_enabled: bool = true

	if config.load(SETTINGS_PATH) == OK:

		music_enabled = bool(
			config.get_value(
				"settings", "music", true
			)
		)

		sfx_enabled = bool(
			config.get_value(
				"settings", "sound_effects", true
			)
		)

	set_music_enabled(music_enabled)
	set_sfx_enabled(sfx_enabled)


# ==================================================
# MUSIC ON / OFF
# ==================================================

func set_music_enabled(enabled: bool) -> void:

	var bus_index: int = (
		AudioServer.get_bus_index("Music")
	)

	if bus_index == -1:
		push_error("Music audio bus was not found!")
		return

	AudioServer.set_bus_mute(
		bus_index,
		not enabled
	)


# ==================================================
# SOUND EFFECTS ON / OFF
# ==================================================

func set_sfx_enabled(enabled: bool) -> void:

	var bus_index: int = (
		AudioServer.get_bus_index("SFX")
	)

	if bus_index == -1:
		push_error("SFX audio bus was not found!")
		return

	AudioServer.set_bus_mute(
		bus_index,
		not enabled
	)


# ==================================================
# PLAY SOUND EFFECTS
# ==================================================

func play_button() -> void:
	$ButtonSound.play()


func play_cash() -> void:
	$CashSound.play()


func play_notification() -> void:
	$NotificationSound.play()


func play_customer_bell() -> void:
	$CustomerBell.play()


func play_page_turn() -> void:
	$PageTurn.play()


func play_clue_success() -> void:
	$ClueSuccess.play()


func play_clue_locked() -> void:
	$ClueLocked.play()


func play_substrate_dirt() -> void:
	$SubstrateDirt.play()
 

func play_habitat_click() -> void:
	$HabitatClick.play()


func play_popup_open() -> void:
	$PopupOpen.play()


func play_item_pickup() -> void:
	$ItemPickup.play()


func play_item_place() -> void:
	$ItemPlace.play()


func play_habitat_complete() -> void:
	$HabitatComplete.play()


func play_store_close() -> void:
	$StoreClose.play()


func play_end_day() -> void:
	$EndDay.play()


func play_phone_ring() -> void:
	$PhoneRing.play()
