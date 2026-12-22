extends Node
var theme := AudioStreamPlayer.new()
var cues: Dictionary = {}
var voices := []
var cursor := 0
var prefs := {}
var available := false


func _ready():
	add_child(theme)
	available = DisplayServer.get_name() != "headless" and AudioServer.get_driver_name() != "Dummy"
	if not available:
		return
	for name_key in ["check", "draw", "lift", "place", "start", "switch", "take", "victory"]:
		cues[name_key] = load("res://assets/audio/" + name_key + ".wav")
	for i in 6:
		var player = AudioStreamPlayer.new()
		add_child(player)
		voices.append(player)
	theme.stream = preload("res://assets/audio/nocturne.ogg")
	theme.volume_db = -18.


func configure(data: Dictionary):
	prefs = data
	if not available:
		return
	theme.volume_db = -14. + linear_to_db(maxf(.001, prefs.musicvol * .01))
	if not prefs.music or prefs.muted or prefs.musicvol <= 0:
		theme.stream_paused = true
	else:
		theme.stream_paused = false
		if not theme.playing:
			theme.play()


func hit(key: String, loudness := -7.):
	if not available or prefs.muted or not prefs.sfx:
		return
	var player: AudioStreamPlayer = voices[cursor]
	cursor = (cursor + 1) % voices.size()
	player.stream = cues[key]
	player.volume_db = loudness + linear_to_db(maxf(.001, prefs.effects * .01))
	player.pitch_scale = randf_range(.94, 1.052) if key in ["lift", "place", "take", "switch"] else 1.
	player.play()


func stop_all():
	theme.stop()
	for voice in voices:
		voice.stop()
