extends Node

signal beat_hit(beat_index: int)
signal subbeat_hit(subbeat_index: float)
signal bar_hit(bar_index: int)
signal event_triggered(event: Dictionary)
signal event_due(event: Dictionary)
signal song_finished

var song_time_sec: float = 0.0
var song_beat: float = 0.0
var beat_phase: float = 0.0
var current_bar: int = 0
var is_playing: bool = false
var global_offset_sec: float = 0.0
var stage_offset_sec: float = 0.0
var rate: float = 1.0
var bpm: float = 120.0
var meter: int = 4
var lookahead_sec: float = 0.085
var player: AudioStreamPlayer = AudioStreamPlayer.new()
var _events: Array[Dictionary] = []
var _scheduled: int
var _due: int
var _schedule_cycle: int
var _due_cycle: int
var _half: int
var _loops: int
var _repeat: bool
var _length: float
var _last_position: float
var _latency: float
var _sounds: Array[AudioStreamPlayer] = []
var effects_gain: float = 0.0
var _slot: int = 0
var web_audio: JavaScriptObject
var web_track: bool = false
var web_effects: Dictionary[int,int] = {}

func _ready() -> void:
	process_priority = -100
	if OS.has_feature("web") and OS.has_feature("xbox_web"):
		JavaScriptBridge.eval(FileAccess.get_file_as_string("res://scripts/core/web_audio.js"),true)
		web_audio = JavaScriptBridge.get_interface("ParadeAudio")
	player.playback_type = AudioServer.PLAYBACK_TYPE_SAMPLE if web_audio else AudioServer.PLAYBACK_TYPE_STREAM
	add_child(player)
	player.finished.connect(_finish)
	for i: int in 16:
		var voice: AudioStreamPlayer = AudioStreamPlayer.new()
		voice.playback_type = player.playback_type
		add_child(voice)
		_sounds.append(voice)

func seconds_to_beats(seconds: float) -> float:
	return seconds * bpm / 60.0

func beats_to_seconds(beats: float) -> float:
	return beats * 60.0 / bpm

func start(stream: AudioStream, tempo: float, beats_per_bar: int, loop: bool,
		events: Array[Dictionary] = [], offset: float = 0.0, speed: float = 1.0) -> void:
	stop()
	rate = speed
	player.pitch_scale = rate
	bpm = tempo
	meter = beats_per_bar
	stage_offset_sec = offset
	_events = events
	_repeat = loop
	_length = stream.get_length()
	var source: AudioStream = stream.duplicate() as AudioStream if loop else stream
	if source is AudioStreamWAV:
		source.loop_mode = AudioStreamWAV.LOOP_FORWARD if loop else AudioStreamWAV.LOOP_DISABLED
		source.loop_begin = 0
		source.loop_end = roundi(_length * source.mix_rate)
	elif source is AudioStreamMP3:
		source.loop = loop
		source.loop_offset = 0
	elif source is AudioStreamOggVorbis:
		source.loop = loop
		source.loop_offset = 0
	player.stream = source
	_scheduled = 0
	_due = 0
	_schedule_cycle = 0
	_due_cycle = 0
	_loops = 0
	_last_position = 0.0
	_half = -1
	_latency = AudioServer.get_output_latency()
	if web_audio and (stream is AudioStreamMP3 or (stream is AudioStreamWAV and stream.format==AudioStreamWAV.FORMAT_16_BITS)):
		var key: String = stream.resource_path
		var encoded: String = ""
		if not web_audio.has(key):
			encoded = Marshalls.raw_to_base64(stream.data)
		web_audio.play(key,encoded,stream.mix_rate if stream is AudioStreamWAV else 0,
				2 if stream is AudioStreamWAV and stream.stereo else 1,loop,db_to_linear(player.volume_db),rate)
		web_track = true
		_latency = web_audio.latency()
	_set_time(-_latency*rate + global_offset_sec + stage_offset_sec)
	is_playing = true
	if not web_track:
		player.play()

func tune(offset: float,speed: float) -> void:
	# Called with the music paused. Keep the playback cursor and re-arm
	# only cues that have not reached the listener yet.
	var raw: float = song_time_sec-stage_offset_sec+_latency*rate
	stage_offset_sec = offset
	rate = speed
	player.pitch_scale = rate
	if web_track:
		web_audio.speed(rate)
	_set_time(raw+offset-_latency*rate)
	for voice: AudioStreamPlayer in _sounds:
		voice.stop()
	_scheduled = _due

func refresh_volume() -> void:
	if web_audio:
		web_audio.volume(db_to_linear(player.volume_db))

func stop() -> void:
	if web_audio:
		web_audio.stop()
	web_track = false
	is_playing = false
	player.stream_paused = false
	player.stop()
	for voice: AudioStreamPlayer in _sounds:
		voice.stream_paused = false
		voice.stop()

func pause(value: bool) -> void:
	if value:
		sample()
	if web_track:
		web_audio.pause(value)
		if value:
			_scheduled = _due
	player.stream_paused = value
	for voice: AudioStreamPlayer in _sounds:
		voice.stream_paused = value
	is_playing = not value and (web_track or player.playing)

func _set_time(seconds: float) -> void:
	song_time_sec = seconds
	song_beat = seconds_to_beats(seconds)
	beat_phase = song_beat - floorf(song_beat)
	current_bar = floori(song_beat / meter)

# Called at input arrival as well as frame start. Clamp small regressions between mixes.
func sample() -> float:
	if not is_playing:
		return song_time_sec
	if web_track:
		# A single Web Audio time origin survives loops, frame stalls and pauses.
		_set_time(maxf(song_time_sec,web_audio.position()-_latency*rate+global_offset_sec+stage_offset_sec))
		return song_time_sec
	var pos: float = player.get_playback_position()
	if _repeat and pos < _last_position - _length * 0.5:
		_loops += 1
	_last_position = pos
	var mix_age: float = 0.0 if web_audio else AudioServer.get_time_since_last_mix()
	var audible: float = pos + (mix_age - _latency)*rate
	_set_time(maxf(song_time_sec, audible + _loops * _length + global_offset_sec + stage_offset_sec))
	return song_time_sec

func _process(_delta: float) -> void:
	if not is_playing:
		return
	if web_track:
		if web_audio.failed:
			web_track = false
			player.play()
		elif web_audio.ended():
			_finish()
			return
		elif not web_audio.ready():
			return
	sample()
	while _half < floori(song_beat * 2.0):
		_half += 1
		subbeat_hit.emit(_half * 0.5)
		if _half % 2 == 0:
			var index: int = _half >> 1
			beat_hit.emit(index)
			if index % meter == 0:
				bar_hit.emit(floori(float(index) / meter))
	var ahead: float = maxf(lookahead_sec, _latency + (.14 if web_track else .04))
	_dispatch(seconds_to_beats(song_time_sec + ahead*rate), song_beat)

func _dispatch(horizon: float, audible_beat: float) -> void:
	# A lookahead may cross a loop boundary before the playhead does.
	if _events.is_empty():
		return
	var period: float = seconds_to_beats(_length)
	while _scheduled < _events.size():
		var upcoming: Dictionary = _event_at(_scheduled, _schedule_cycle * period)
		if upcoming.beat > horizon:
			break
		_scheduled += 1
		if _repeat and _scheduled == _events.size() and period > 0:
			_scheduled = 0
			_schedule_cycle += 1
		event_triggered.emit(upcoming)
	while _due < _events.size():
		var current: Dictionary = _event_at(_due, _due_cycle * period)
		if current.beat > audible_beat:
			break
		_due += 1
		if _repeat and _due == _events.size() and period > 0:
			_due = 0
			_due_cycle += 1
		event_due.emit(current)

func _event_at(index: int, shift: float) -> Dictionary:
	var event: Dictionary = _events[index]
	if shift == 0:
		return event
	var copy: Dictionary = event.duplicate()
	copy.beat = event.beat + shift
	return copy

func _finish() -> void:
	if not is_playing:
		return
	if _repeat:
		_loops += 1
		_last_position = 0
		player.play()
		return
	is_playing = false
	_set_time(_length + global_offset_sec + stage_offset_sec)
	song_finished.emit()

func sound(stream: AudioStream, pitch: float = 1.0, target_sec: float = -INF, trim_db: float = 0.0) -> void:
	if not stream:
		return
	if web_track and stream is AudioStreamWAV and stream.format==AudioStreamWAV.FORMAT_16_BITS:
		var key: int = stream.get_instance_id()
		if not web_effects.has(key):
			web_effects[key] = web_effects.size()
			web_audio.register(web_effects[key],Marshalls.raw_to_base64(stream.data),stream.mix_rate,2 if stream.stereo else 1)
		var target: float = target_sec-global_offset_sec-stage_offset_sec if is_finite(target_sec) else -1.0
		web_audio.effect(web_effects[key],pitch,db_to_linear(effects_gain+trim_db),target)
		return
	var voice: AudioStreamPlayer = _sounds[_slot]
	_slot = (_slot + 1) % _sounds.size()
	# Audio starts at the next mix. Prefix PCM silence so the transient lands
	# between rendered frames. Account for the whole stream being repitched.
	var lead: float = (target_sec - song_time_sec)/rate - _latency - AudioServer.get_time_to_next_mix()
	if lead > 0 and stream is AudioStreamWAV and stream.format == AudioStreamWAV.FORMAT_16_BITS:
		var padded: AudioStreamWAV = AudioStreamWAV.new()
		padded.format = stream.format
		padded.mix_rate = stream.mix_rate
		padded.stereo = stream.stereo
		var data: PackedByteArray = PackedByteArray()
		data.resize(roundi(lead * pitch * stream.mix_rate) * (4 if stream.stereo else 2))
		data.append_array(stream.data)
		padded.data = data
		voice.stream = padded
	else:
		voice.stream = stream
	voice.pitch_scale = pitch
	voice.volume_db = effects_gain+trim_db
	voice.play()

func _exit_tree() -> void:
	stop()
	player.stream = null
	for voice: AudioStreamPlayer in _sounds:
		voice.stream = null
	# Let the audio thread release queued WAV playbacks before engine shutdown.
	OS.delay_msec(140)
