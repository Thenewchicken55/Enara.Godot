extends Node
## Music, ambience and SFX playback with procedural sound generation.
##
## Autoloaded as `AudioManager`. All audio is synthesized at runtime by
## `ProceduralAudio` and cached; real recorded assets can later be dropped in
## without changing any call sites (see docs/ASSETS.md).

const BUS_NAMES := ["Music", "SFX", "Voice"]
const CHURCH_HYMN_OGG := "res://assets/audio/church_hymn.ogg"
const CHURCH_HYMN_WAV := "res://assets/audio/church_hymn.wav"

var _music_players: Array[AudioStreamPlayer] = []
var _current_music := -1
var _sfx_pool: Array[AudioStreamPlayer] = []
var _cache := {}


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	_setup_buses()
	for i in 2:
		var p := AudioStreamPlayer.new()
		p.bus = "Music"
		add_child(p)
		_music_players.append(p)
	for i in 8:
		var p := AudioStreamPlayer.new()
		p.bus = "SFX"
		add_child(p)
		_sfx_pool.append(p)


func _setup_buses() -> void:
	for bus_name in BUS_NAMES:
		if AudioServer.get_bus_index(bus_name) == -1:
			var idx := AudioServer.bus_count
			AudioServer.add_bus(idx)
			AudioServer.set_bus_name(idx, bus_name)
			AudioServer.set_bus_send(idx, "Master")


## Returns (generating on first request) a procedural stream by name.
func get_stream(sound: String) -> AudioStream:
	if not _cache.has(sound):
		_cache[sound] = _load_external_stream(sound)
	return _cache[sound]


## Loads a drag-and-drop asset when present, otherwise returns the procedural
## fallback. The hymn intentionally has a stable name for easy replacement.
func _load_external_stream(sound: String) -> AudioStream:
	if sound == "church_hymn":
		if ResourceLoader.exists(CHURCH_HYMN_OGG):
			var ogg: AudioStream = load(CHURCH_HYMN_OGG)
			if ogg != null:
				return _configure_loop(ogg)
		if ResourceLoader.exists(CHURCH_HYMN_WAV):
			var wav: AudioStream = load(CHURCH_HYMN_WAV)
			if wav != null:
				return _configure_loop(wav)
	return ProceduralAudio.generate(sound)


func _configure_loop(stream: AudioStream) -> AudioStream:
	if stream is AudioStreamOggVorbis:
		(stream as AudioStreamOggVorbis).loop = true
	elif stream is AudioStreamWAV:
		(stream as AudioStreamWAV).loop_mode = AudioStreamWAV.LOOP_FORWARD
	return stream


## Crossfades to a looping music/ambience track. Volume in dB.
func play_music(sound: String, volume_db := 0.0, fade := 1.5) -> void:
	if _current_music < 0 or _music_players[_current_music].stream != get_stream(sound):
		var next := (_current_music + 1) % 2
		var p := _music_players[next]
		p.stream = get_stream(sound)
		p.volume_db = -50.0
		p.play()
		var tw := create_tween()
		tw.tween_property(p, "volume_db", volume_db, fade)
		if _current_music >= 0:
			var old := _music_players[_current_music]
			var tw2 := create_tween()
			tw2.tween_property(old, "volume_db", -50.0, fade)
			tw2.tween_callback(old.stop)
		_current_music = next
	else:
		# Same track already playing; just retarget its volume.
		set_music_volume(volume_db)


## Fades out whatever music is playing.
func stop_music(fade := 1.0) -> void:
	if _current_music < 0:
		return
	var old := _music_players[_current_music]
	_current_music = -1
	var tw := create_tween()
	tw.tween_property(old, "volume_db", -50.0, fade)
	tw.tween_callback(old.stop)


## Adjusts the volume of the currently playing music without restarting it.
func set_music_volume(volume_db: float) -> void:
	if _current_music >= 0:
		_music_players[_current_music].volume_db = volume_db


## Starts the replaceable church hymn. `volume_db` is controlled by Path 1's
## distance mix; a real recording or procedural fallback uses the same API.
func play_church_hymn(volume_db := -18.0, fade := 1.0) -> void:
	play_music("church_hymn", volume_db, fade)


## Plays a one-shot sound on the SFX bus with optional pitch variation.
func play_sfx(sound: String, volume_db := 0.0, pitch := 1.0) -> void:
	for p in _sfx_pool:
		if not p.playing:
			p.stream = get_stream(sound)
			p.volume_db = volume_db
			p.pitch_scale = pitch
			p.play()
			return


## Sets a bus volume from a linear 0..1 slider value.
func set_volume(bus_name: String, linear: float) -> void:
	var idx := AudioServer.get_bus_index(bus_name)
	if idx >= 0:
		AudioServer.set_bus_volume_db(idx, linear_to_db(clampf(linear, 0.0001, 1.0)))
		AudioServer.set_bus_mute(idx, linear <= 0.001)
