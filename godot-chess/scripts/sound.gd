extends Node
const SPELLS = ["", "blade", "vault", "heal", "siege", "meteor", "guard"]
var theme := AudioStreamPlayer.new()
var march := AudioStreamPlayer.new()
var crossfade: Tween
var blend := 1.
var tactical := true
var cues: Dictionary = {}
var voices := []
var cursor := 0
var prefs := {}
var available := false


func _ready():
	add_child(theme)
	add_child(march)
	available = DisplayServer.get_name() != "headless" and AudioServer.get_driver_name() != "Dummy"
	if available:
		prepare()


func prepare():
	if voices:
		return
	for name_key in (
		["check", "draw", "lift", "place", "start", "switch", "take", "victory", "occupy"] + SPELLS.slice(1)
	):
		cues[name_key] = load("res://assets/audio/" + name_key + ".wav")
	for i in 6:
		var player = AudioStreamPlayer.new()
		add_child(player)
		voices.append(player)
	theme.stream = preload("res://assets/audio/nocturne.ogg")
	march.stream = preload("res://assets/audio/march.ogg")
	theme.stream.loop = true
	march.stream.loop = true
	_mix(1.)


func _mix(ratio: float):
	blend = ratio
	var volume: float = maxf(.001, prefs.get("musicvol", 65) * .01)
	theme.volume_db = -14. + linear_to_db(maxf(.0001, volume * sqrt(1. - ratio)))
	march.volume_db = -16. + linear_to_db(maxf(.0001, volume * sqrt(ratio)))


func arrangement(war: bool):
	if war == tactical:
		return
	tactical = war
	if not available:
		return
	if crossfade:
		crossfade.kill()
	if prefs.muted or not prefs.music:
		_mix(float(war))
		return
	crossfade = create_tween()
	crossfade.tween_method(_mix, blend, float(war), .78)


func configure(data: Dictionary):
	prefs = data
	if not available:
		return
	_mix(blend)
	for layer in [theme, march]:
		layer.stream_paused = not prefs.music or prefs.muted or prefs.musicvol <= 0
		if not layer.stream_paused and not layer.playing:
			layer.play()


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
	if crossfade:
		crossfade.kill()
	theme.stop()
	march.stop()
	for voice in voices:
		voice.stop()
