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
var grid: BeatGrid
var cut_start: float = 0
var cut_end: float = 0
var level: float = 1
var pitch_fix: bool = false
var pitch_bus: int
var shifter: AudioEffectPitchShift = AudioEffectPitchShift.new()
var mixer_delay: float = 0
var beat_tick: bool = false
var next_tick: int = 0
var tick_sound: AudioStream
var web_preview: bool = false
var preview: AudioStreamPlayer = AudioStreamPlayer.new()
var preview_start: float
var preview_volume: float
var preview_age: float = -1
var cancel_at: float = INF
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
	tick_sound = load("res://assets/audio/sfx/tick.wav")
	if OS.has_feature("web") and OS.has_feature("xbox_web"):
		JavaScriptBridge.eval(FileAccess.get_file_as_string("res://scripts/core/web_audio.js"),true)
		web_audio = JavaScriptBridge.get_interface("ParadeAudio")
	player.playback_type = AudioServer.PLAYBACK_TYPE_SAMPLE if web_audio else AudioServer.PLAYBACK_TYPE_STREAM
	AudioServer.add_bus()
	pitch_bus = AudioServer.bus_count-1
	AudioServer.set_bus_name(pitch_bus,"Music")
	shifter.fft_size = AudioEffectPitchShift.FFT_SIZE_1024
	AudioServer.add_bus_effect(pitch_bus,shifter)
	AudioServer.set_bus_effect_enabled(pitch_bus,0,false)
	player.bus = "Music"
	add_child(preview)
	add_child(player)
	player.finished.connect(_finish)
	for i: int in 16:
		var voice: AudioStreamPlayer = AudioStreamPlayer.new()
		voice.playback_type = player.playback_type
		add_child(voice)
		_sounds.append(voice)

func seconds_to_beats(seconds: float) -> float:
	return grid.beats(seconds) if grid and not grid.anchors.is_empty() else seconds * bpm / 60.0

func beats_to_seconds(beats: float) -> float:
	return grid.seconds(beats) if grid and not grid.anchors.is_empty() else beats * 60.0 / bpm

func start(stream: AudioStream, tempo: float, beats_per_bar: int, loop: bool,
		events: Array[Dictionary] = [], offset: float = 0.0, speed: float = 1.0,
		begin: float = 0.0, end: float = 0.0, anchors: Array = []) -> void:
	stop()
	cut_start = begin
	cut_end = end
	grid = BeatGrid.new(tempo,anchors)
	_set_speed(speed)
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
	_last_position = begin
	_half = maxi(-1,ceili(seconds_to_beats(begin+offset)*2)-1)
	next_tick = maxi(0,ceili(seconds_to_beats(begin+offset)-.00001))
	_latency = AudioServer.get_output_latency()
	if web_audio and not pitch_fix and (stream is AudioStreamMP3 or (stream is AudioStreamWAV and stream.format==AudioStreamWAV.FORMAT_16_BITS)):
		var key: String = stream.resource_path
		var encoded: String = ""
		if not web_audio.has(key):
			encoded = Marshalls.raw_to_base64(stream.data)
		web_audio.play(key,encoded,stream.mix_rate if stream is AudioStreamWAV else 0,
				2 if stream is AudioStreamWAV and stream.stereo else 1,loop,level,rate,begin)
		web_track = true
		_latency = web_audio.latency()
	_set_time(begin-(_latency+mixer_delay)*rate + global_offset_sec + stage_offset_sec)
	is_playing = true
	if not web_track:
		player.play(begin)

func tune(offset: float,speed: float) -> void:
	# Called with the music paused. Keep the playback cursor and re-arm
	# only cues that have not reached the listener yet.
	var raw: float = song_time_sec-stage_offset_sec+(_latency+mixer_delay)*rate
	stage_offset_sec = offset
	_set_speed(speed)
	if web_track:
		web_audio.speed(rate)
	_set_time(raw+offset-(_latency+mixer_delay)*rate)
	next_tick = maxi(0,floori(song_beat)+1)
	for voice: AudioStreamPlayer in _sounds:
		voice.stop()
	_scheduled = _due

func _set_speed(speed: float) -> void:
	rate = speed
	player.pitch_scale = speed
	var enabled: bool = pitch_fix and not is_equal_approx(speed,1.0)
	AudioServer.set_bus_effect_enabled(pitch_bus,0,enabled)
	shifter.pitch_scale = 1.0/speed
	mixer_delay = 768.0/AudioServer.get_mix_rate() if enabled else 0.0
	player.playback_type = AudioServer.PLAYBACK_TYPE_STREAM if not web_audio or pitch_fix else AudioServer.PLAYBACK_TYPE_SAMPLE

func refresh_volume() -> void:
	level = db_to_linear(player.volume_db)
	_apply_gain(1)

func _apply_gain(factor: float) -> void:
	var gain: float = maxf(.00001,level*factor)
	player.volume_db = linear_to_db(gain)
	if web_audio:
		web_audio.volume(gain)

func audition(stream: AudioStream,position: float,volume: float) -> void:
	preview.stop()
	preview.stream = stream
	preview.volume_db = -80
	preview.playback_type = AudioServer.PLAYBACK_TYPE_STREAM
	preview_start = clampf(position,0,maxf(0,stream.get_length()-8))
	preview_volume = volume
	preview_age = 0
	cancel_at = INF
	web_preview = web_track and (stream is AudioStreamMP3 or (stream is AudioStreamWAV and stream.format==AudioStreamWAV.FORMAT_16_BITS))
	if web_preview:
		var key: String = stream.resource_path
		var data: String = "" if web_audio.has(key) else Marshalls.raw_to_base64(stream.data)
		web_audio.audition(key,data,stream.mix_rate if stream is AudioStreamWAV else 0,
			2 if stream is AudioStreamWAV and stream.stereo else 1,preview_start)
	else:
		preview.play(preview_start)

func fade_preview() -> void:
	if preview_age>=0:
		cancel_at = minf(cancel_at,preview_age+.2)

func _preview(delta: float) -> void:
	if preview_age<0:
		return
	if web_preview and not web_audio.demoReady() and not is_finite(cancel_at):
		return
	preview_age += delta
	var gain: float = minf(smoothstep(0,.32,preview_age),1-smoothstep(6.15,7.1,preview_age))
	if is_finite(cancel_at):
		gain = minf(gain,clampf((cancel_at-preview_age)/.2,0,1))
	if web_preview:
		web_audio.demoLevel(preview_volume*gain)
	else:
		preview.volume_db = linear_to_db(maxf(.00001,preview_volume*gain))
	_apply_gain(1-.98*gain)
	if preview_age>=minf(cancel_at,7.1):
		if web_preview:
			web_audio.cancelDemo()
		preview.stop()
		preview.stream = null
		preview_age = -1
		_apply_gain(1)


func stop() -> void:
	web_preview = false
	preview.stop()
	preview.stream = null
	preview_age = -1
	_apply_gain(1)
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
			next_tick = maxi(0,floori(song_beat)+1)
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
	var mix_age: float = 0.0 if web_audio and not pitch_fix else AudioServer.get_time_since_last_mix()
	var audible: float = pos + (mix_age - _latency - mixer_delay)*rate
	_set_time(maxf(song_time_sec, audible + _loops * _length + global_offset_sec + stage_offset_sec))
	return song_time_sec

func _process(delta: float) -> void:
	_preview(delta)
	if not is_playing:
		return
	if web_track:
		if web_audio.failed:
			web_track = false
			player.play(cut_start)
		elif web_audio.ended():
			_finish()
			return
		elif not web_audio.ready():
			return
	sample()
	if cut_end>0:
		var left: float = (cut_end-song_time_sec+global_offset_sec+stage_offset_sec)/rate
		if left<=0:
			_finish()
			return
		if left<2:
			_apply_gain(smoothstep(0,2,left))
	while _half < floori(song_beat * 2.0):
		_half += 1
		subbeat_hit.emit(_half * 0.5)
		if _half % 2 == 0:
			var index: int = _half >> 1
			beat_hit.emit(index)
			if index % meter == 0:
				bar_hit.emit(floori(float(index) / meter))
	var ahead: float = maxf(lookahead_sec, _latency + (.14 if web_track else .04))
	var horizon: float = seconds_to_beats(song_time_sec+ahead*rate)
	if not _repeat and beat_tick:
		while next_tick<=horizon:
			if next_tick>=song_beat-.1:
				sound(tick_sound,1,beats_to_seconds(next_tick),-11 if next_tick%meter==0 else -17)
			next_tick += 1
	else:
		next_tick = maxi(0,ceili(song_beat))
	_dispatch(horizon, song_beat)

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
	_set_time((cut_end if cut_end>0 else _length) + global_offset_sec + stage_offset_sec)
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
	AudioServer.remove_bus(pitch_bus)
	for voice: AudioStreamPlayer in _sounds:
		voice.stream = null
	# Let the audio thread release queued WAV playbacks before engine shutdown.
	OS.delay_msec(140)
