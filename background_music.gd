extends AudioStreamPlayer

# Songs
const MENU_MUSIC = preload("res://assets/music/spring-morning.ogg")
const DAY_MUSIC = preload("res://assets/music/morning-brew.ogg")
const NIGHT_MUSIC = preload("res://assets/music/late-night-study.ogg")

# Fade Parameters
const FADE_DURATION = 0.75
const NORMAL_VOLUME = -30.0 
const MUTED_VOLUME = -80.0 

func _ready() -> void:
	# Connect to the time_changed signal to handle day/night transitions
	GameClock.time_changed.connect(night_transition)


func transition_to(song_num: int) -> void:

	var new_song: AudioStream

	# ==========================================
	# STOP MUSIC
	# ==========================================

	if song_num == 0:

		var pause_tween: Tween = create_tween()

		pause_tween.tween_property(
			self,
			"volume_db",
			MUTED_VOLUME,
			FADE_DURATION
		)

		pause_tween.tween_callback(
			func(): stream_paused = true
		)

		return

	# ==========================================
	# CHOOSE MUSIC
	# ==========================================

	elif song_num == 1:
		new_song = MENU_MUSIC

	else:
		if GameClock.is_night():
			new_song = NIGHT_MUSIC
		else:
			new_song = DAY_MUSIC

	# ==========================================
	# RESUME SAME SONG
	# ==========================================

	if stream == new_song:

		if stream_paused or volume_db < NORMAL_VOLUME:

			stream_paused = false

			var resume_tween: Tween = create_tween()

			resume_tween.tween_property(
				self,
				"volume_db",
				NORMAL_VOLUME,
				FADE_DURATION
			)

		return

	# ==========================================
	# TRANSITION TO NEW SONG
	# ==========================================

	var transition_tween: Tween = create_tween()

	# Fade out.
	transition_tween.tween_property(
		self,
		"volume_db",
		MUTED_VOLUME,
		FADE_DURATION
	)

	# Change the song.
	transition_tween.tween_callback(
		func():
			stream = new_song
			stream_paused = false
			play()
	)

	# Fade in.
	transition_tween.tween_property(
		self,
		"volume_db",
		NORMAL_VOLUME,
		FADE_DURATION
	)

func night_transition() -> void:
	transition_to(2)
