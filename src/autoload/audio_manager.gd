extends Node
## Music, ambience and SFX playback with procedural sound generation.
##
## Autoloaded as `AudioManager`. Every sound first checks
## `res://assets/audio/<name>.{ogg,mp3,wav}` for a real recorded drop-in
## replacement; if none is present it falls back to `ProceduralAudio`'s
## runtime synthesis. Drop a file in with the matching name (e.g. "wind.ogg",
## "bell.ogg") and it's used automatically — no call sites change.

const BUS_NAMES := ["Music", "SFX", "Voice"]
const ASSET_DIR := "res://assets/audio/"
const ASSET_EXTENSIONS := ["ogg", "mp3", "wav"]

## Tracks that should loop seamlessly when they come from a real audio file
## (the procedural fallback already loops itself where relevant).
const LOOPING_SOUNDS := ["wind", "wind_desert", "wind_monastery", "drone", "drone_monastery",
	"drone_desert", "chant", "church_hymn", "heartbeat", "rumble", "metal"]

var _music_players: Array[AudioStreamPlayer] = []
var _current_music := -1
var _sfx_pool: Array[AudioStreamPlayer] = []
var _sfx_pool_3d: Array[AudioStreamPlayer3D] = []
var _cache := {}
var _reverb_effect_idx := -1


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
	for i in 8:
		var p3 := AudioStreamPlayer3D.new()
		p3.bus = "SFX"
		# Tuned for this game's corridor/room scale (~8m wide corridors,
		# interiors on the order of tens of meters): audible well past a
		# room's far wall, inaudible from clearly offstage.
		p3.unit_size = 4.0
		p3.max_distance = 60.0
		add_child(p3)
		_sfx_pool_3d.append(p3)


func _setup_buses() -> void:
	for bus_name in BUS_NAMES:
		if AudioServer.get_bus_index(bus_name) == -1:
			var idx := AudioServer.bus_count
			AudioServer.add_bus(idx)
			AudioServer.set_bus_name(idx, bus_name)
			AudioServer.set_bus_send(idx, "Master")
	# Reverb lives as an effect on the SFX bus (rather than a separate bus)
	# so every existing 2D/3D SFX call site gets it for free once enabled --
	# no call site needs to route to a different bus name.
	var sfx_idx := AudioServer.get_bus_index("SFX")
	if sfx_idx >= 0:
		_reverb_effect_idx = -1
		for i in AudioServer.get_bus_effect_count(sfx_idx):
			if AudioServer.get_bus_effect(sfx_idx, i) is AudioEffectReverb:
				_reverb_effect_idx = i
				break
		if _reverb_effect_idx == -1:
			var reverb := AudioEffectReverb.new()
			# Long predelay/room-size suited to stone interiors (church nave,
			# monastery hall). Wet starts at 0 -- outdoor default -- and is
			# toggled via set_interior_reverb().
			reverb.predelay_msec = 60.0
			reverb.room_size = 0.9
			reverb.damping = 0.35
			reverb.spread = 1.0
			reverb.dry = 1.0
			reverb.wet = 0.0
			_reverb_effect_idx = AudioServer.get_bus_effect_count(sfx_idx)
			AudioServer.add_bus_effect(sfx_idx, reverb, _reverb_effect_idx)


## Enables/disables the long stone-interior reverb tail on the SFX bus (e.g.
## when the player enters/leaves the church nave or monastery hall). Wet is
## near-zero by default so outdoor scenes are unaffected until a chapter
## script opts in.
func set_interior_reverb(enabled: bool) -> void:
	var sfx_idx := AudioServer.get_bus_index("SFX")
	if sfx_idx < 0 or _reverb_effect_idx < 0:
		return
	var fx := AudioServer.get_bus_effect(sfx_idx, _reverb_effect_idx)
	if fx is AudioEffectReverb:
		(fx as AudioEffectReverb).wet = 0.35 if enabled else 0.0


## Returns (generating on first request) a procedural stream by name.
func get_stream(sound: String) -> AudioStream:
	if not _cache.has(sound):
		_cache[sound] = _load_external_stream(sound)
	return _cache[sound]


## Loads a drag-and-drop asset when present, otherwise returns the procedural
## fallback.
func _load_external_stream(sound: String) -> AudioStream:
	for ext in ASSET_EXTENSIONS:
		var path := "%s%s.%s" % [ASSET_DIR, sound, ext]
		if ResourceLoader.exists(path):
			var stream: AudioStream = load(path)
			if stream != null:
				return _configure_loop(stream) if LOOPING_SOUNDS.has(sound) else stream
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


## Plays a one-shot sound positioned in 3D space via a pooled
## AudioStreamPlayer3D (falls back to silently dropping the sound if the pool
## is fully busy, same as play_sfx()). Use for sounds that should attenuate
## and pan with world position instead of playing dead-center.
func play_sfx_3d(sound: String, at_position: Vector3, volume_db := 0.0, pitch := 1.0) -> void:
	for p in _sfx_pool_3d:
		if not p.playing:
			p.stream = get_stream(sound)
			p.global_position = at_position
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
