## Sound effects and music. Autoload "Sfx". Sound and music can be switched off in the settings.
extends Node

var sound_on := true
var music_on := true
var _players: Array = []
var _streams := {}
var _music: AudioStreamPlayer
var _music_name := ""

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	for i in 10:
		var p := AudioStreamPlayer.new()
		add_child(p)
		_players.append(p)
	_music = AudioStreamPlayer.new()
	_music.volume_db = -9.0
	add_child(_music)
	var cf := ConfigFile.new()
	if cf.load("user://settings.cfg") == OK:
		sound_on = cf.get_value("audio", "sound", true)
		music_on = cf.get_value("audio", "music", true)

func save_settings() -> void:
	var cf := ConfigFile.new()
	cf.load("user://settings.cfg")
	cf.set_value("audio", "sound", sound_on)
	cf.set_value("audio", "music", music_on)
	cf.save("user://settings.cfg")

func play(nm: String, vol_db := 0.0, pitch_var := 0.08) -> void:
	if not sound_on:
		return
	if not _streams.has(nm):
		var path := "res://assets/sfx/%s.wav" % nm
		_streams[nm] = load(path) if ResourceLoader.exists(path) else null
	if _streams[nm] == null:
		return
	for p in _players:
		if not p.playing:
			p.stream = _streams[nm]
			p.volume_db = vol_db
			p.pitch_scale = 1.0 + randf_range(-pitch_var, pitch_var)
			p.play()
			return

func music(nm: String) -> void:
	if nm == _music_name and _music.playing:
		return
	_music_name = nm
	if not music_on or nm == "":
		_music.stop()
		return
	var s: AudioStreamOggVorbis = load("res://assets/sfx/music_%s.ogg" % nm)
	s.loop = true
	_music.stream = s
	_music.play()

func set_music_on(on: bool) -> void:
	music_on = on
	save_settings()
	if on:
		var n := _music_name
		_music_name = ""
		music(n)
	else:
		_music.stop()

func set_sound_on(on: bool) -> void:
	sound_on = on
	save_settings()
