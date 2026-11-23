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

func transition_to(song_num: int):

	var new_song: AudioStream
	
	# Determine the song
	if song_num == 0:
		# Fade down, then pause once the fade finishes
		var tween = create_tween()
		tween.tween_property(self, "volume_db", MUTED_VOLUME, FADE_DURATION)
		tween.tween_callback(func(): stream_paused = true)
		return
	elif song_num == 1:
		new_song = MENU_MUSIC
	else:
		if GameClock.is_night():
			new_song = NIGHT_MUSIC
		else:
			new_song = DAY_MUSIC
	
	
	if stream == new_song:
		# Fade back in if song is paused
		if (stream_paused or volume_db < NORMAL_VOLUME):
			stream_paused = false
			var tween = create_tween()
			tween.tween_property(self, "volume_db", NORMAL_VOLUME, FADE_DURATION)
		return
	
	# Fade Down
	var tween = create_tween()
	tween.tween_property(self, "volume_db", MUTED_VOLUME, FADE_DURATION)
	
	# Swap the Song and unpause
	tween.tween_callback(func():
		stream = new_song
		stream_paused = false
		play()
	)
	
	# Fade Up
	tween.tween_property(self, "volume_db", NORMAL_VOLUME, FADE_DURATION)

func night_transition() -> void:
	transition_to(2)
