extends Node
## Two music voices let an encounter fade out while the next theme fades in.
const TRACKS := {
	&"sunset": preload("res://audio/sunset.ogg"),
	&"trail": preload("res://audio/trail.ogg"),
	&"mirror": preload("res://audio/mirror.ogg"),
}
const FX := {
	&"select": preload("res://audio/select.wav"),
	&"open": preload("res://audio/open.wav"),
	&"step": preload("res://audio/step.wav"),
	&"loot": preload("res://audio/loot.wav"),
	&"guard": preload("res://audio/guard.wav"),
	&"win": preload("res://audio/win.wav"),
	&"fall": preload("res://audio/fall.wav"),
	&"star": preload("res://audio/star.wav"),
	&"hit": preload("res://audio/hit.wav"),
	&"slash": preload("res://audio/slash.wav"),
	&"quake": preload("res://audio/quake.wav"),
}
var music := 0.55
var effects := 0.75
var _channel: AudioStreamPlayer
var _voices: Array[AudioStreamPlayer] = []
var _song: StringName
var _voice := 0
var _fade_in: Tween


func _ready() -> void:
	process_mode = PROCESS_MODE_ALWAYS
	for n in 6:
		var player := AudioStreamPlayer.new()
		add_child(player)
		_voices.append(player)


func play_song(id: StringName) -> void:
	if _song == id:
		return
	_song = id
	if _channel:
		if _fade_in:
			_fade_in.kill()
		var outro := create_tween().set_ignore_time_scale(true)
		outro.tween_property(_channel, "volume_db", -60.0, 0.55)
		outro.tween_callback(_channel.queue_free)
	_channel = AudioStreamPlayer.new()
	add_child(_channel)
	_channel.stream = TRACKS[id]
	_channel.stream.loop = true
	_channel.volume_db = -58
	_channel.play()
	_fade_in = create_tween().set_ignore_time_scale(true)
	_fade_in.tween_property(_channel, "volume_db", linear_to_db(maxf(0.0001,music)) - 8.0, 0.8)


func set_music_level(value: float) -> void:
	music = value
	if _fade_in:
		_fade_in.kill()
	if _channel:
		_channel.volume_db = linear_to_db(maxf(0.0001,music)) - 8.0


func cue(id: StringName, pitch := 1.0) -> void:
	if effects <= 0:
		return
	var player := _voices[_voice]
	_voice = (_voice+1) % _voices.size()
	player.stream = FX[id]
	player.pitch_scale = pitch
	player.volume_db = linear_to_db(effects) - 7.0
	player.play()
