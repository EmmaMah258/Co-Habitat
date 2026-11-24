
extends TextureButton

# ==========================================
# NOTEBOOK DISCOVERY BELL
# ==========================================

const BELL_TEXTURE = preload("res://assets/ui/bell.png")


func _ready() -> void:

	# Use our existing bell artwork
	texture_normal = BELL_TEXTURE
	texture_hover = BELL_TEXTURE
	texture_pressed = BELL_TEXTURE

	# Allow the bell to be resized
	ignore_texture_size = true
	stretch_mode = TextureButton.STRETCH_SCALE

	# Make it clickable
	mouse_filter = Control.MOUSE_FILTER_STOP
	mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND

	# Only visible bell pixels are clickable
	var click_mask := BitMap.new()

	click_mask.create_from_image_alpha(
		BELL_TEXTURE.get_image(),
		0.2
	)

	texture_click_mask = click_mask

	# Connect the click
	pressed.connect(_on_bell_pressed)

	# Listen for new discoveries
	NotebookClues.clues_changed.connect(_on_clues_changed)
	
	NotebookClues.notes_acknowledged.connect(
		update_notification
	)
	
	# Check saved discoveries
	update_notification_silent()


# ==========================================
# CLICK THE BELL
# ==========================================

func _on_bell_pressed() -> void:
	SoundPlayer.play_button()

	# Open the notebook at the last visited page
	SceneManager.open_notebook()


# ==========================================
# DISCOVERY CHANGES
# ==========================================

func _on_clues_changed(_animal_id: String) -> void:
	update_notification()



# ==========================================
# UPDATE BELL VISIBILITY
# ==========================================

func update_notification_silent() -> void:
	# Never show the discovery bell while
	# the player is already viewing Notes.
	if get_parent().name in ["Notebook", "OpenNotes"]:
		hide()
		return

	# Notifications OFF hides the bell icon.
	# The player still earns and keeps clues!
	visible = (
		CustomerAlerts.notifications_enabled()
		and NotebookClues.has_new_clue_alert()
	)

func update_notification() -> void:
	# Never show the discovery bell while
	# the player is already viewing Notes.
	if get_parent().name in ["Notebook", "OpenNotes"]:
		hide()
		return

	# Only notify when there are new clues.
	if NotebookClues.has_new_clue_alert():
		SoundPlayer.play_notification()


	# Notifications OFF hides the bell icon.
	# The player still earns and keeps clues!
	visible = (
		CustomerAlerts.notifications_enabled()
		and NotebookClues.has_new_clue_alert()
	)
