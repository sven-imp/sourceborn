extends Node

const SAMPLE_RATE := 22050
var clips: Dictionary = {}

func _ready() -> void:
	clips["fire"] = _synth_clip(0.2, 135.0, 34.0, 0.68, 3.5, 2)
	clips["footstep_a"] = _synth_clip(0.11, 94.0, 43.0, 0.24, 10.0, 2)
	clips["footstep_b"] = _synth_clip(0.1, 115.0, 49.0, 0.3, 11.0, 1)
	clips["footstep_c"] = _synth_clip(0.13, 78.0, 38.0, 0.2, 8.5, 2)
	clips["flame"] = _synth_clip(0.75, 110.0, 38.0, 0.76, 1.7, 2)
	clips["fire_loop"] = _synth_fire_loop(1.8)
	clips["throw"] = _synth_clip(0.19, 420.0, 115.0, 0.22, 8.0, 0)
	clips["blast"] = _synth_clip(1.05, 92.0, 28.0, 0.52, 2.2, 2)
	clips["impact"] = _synth_clip(0.16, 180.0, 65.0, 0.4, 10.0, 2)
	clips["target"] = _synth_clip(0.2, 740.0, 210.0, 0.1, 12.0, 1)
	clips["grab"] = _synth_clip(0.2, 250.0, 590.0, 0.12, 7.0, 1)
	clips["launch"] = _synth_clip(0.28, 570.0, 95.0, 0.28, 5.0, 2)

func _synth_clip(duration: float, start_hz: float, end_hz: float, noise_mix: float, decay: float, waveform: int) -> AudioStreamWAV:
	var count := int(SAMPLE_RATE * duration)
	var bytes := PackedByteArray()
	bytes.resize(count * 2)
	var phase := 0.0
	var rng := RandomNumberGenerator.new()
	rng.randomize()
	for i in count:
		var t := float(i) / SAMPLE_RATE
		var progress := t / duration
		var frequency := lerpf(start_hz, end_hz, progress)
		phase += TAU * frequency / SAMPLE_RATE
		var tone := sin(phase)
		if waveform == 1:
			tone = signf(sin(phase)) * (1.0 - absf(sin(phase)) * 0.28)
		elif waveform == 2:
			tone = sin(phase) * 0.65 + sin(phase * 2.03) * 0.25 + sin(phase * 3.97) * 0.1
		var envelope := pow(maxf(0.0, 1.0 - progress), decay)
		var sample := clampf((tone * (1.0 - noise_mix) + rng.randf_range(-1.0, 1.0) * noise_mix) * envelope, -1.0, 1.0)
		bytes.encode_s16(i * 2, int(sample * 30000.0))
	var stream := AudioStreamWAV.new()
	stream.format = AudioStreamWAV.FORMAT_16_BITS
	stream.mix_rate = SAMPLE_RATE
	stream.stereo = false
	stream.data = bytes
	return stream

func _synth_fire_loop(duration: float) -> AudioStreamWAV:
	var count := int(SAMPLE_RATE * duration)
	var bytes := PackedByteArray()
	bytes.resize(count * 2)
	var rng := RandomNumberGenerator.new()
	rng.randomize()
	var filtered_noise := 0.0
	var phase := 0.0
	for i in count:
		var t := float(i) / SAMPLE_RATE
		filtered_noise = lerpf(filtered_noise, rng.randf_range(-1.0, 1.0), 0.08)
		phase += TAU * lerpf(58.0, 83.0, 0.5 + 0.5 * sin(t * 1.7)) / SAMPLE_RATE
		var crackle := rng.randf_range(0.15, 0.9) if rng.randf() > 0.996 else 0.0
		var fade := clampf(minf(t / 0.08, (duration - t) / 0.08), 0.0, 1.0)
		var sample := (filtered_noise * 0.52 + sin(phase) * 0.12 + crackle) * fade
		bytes.encode_s16(i * 2, int(clampf(sample, -1.0, 1.0) * 19000.0))
	var stream := AudioStreamWAV.new()
	stream.format = AudioStreamWAV.FORMAT_16_BITS
	stream.mix_rate = SAMPLE_RATE
	stream.stereo = false
	stream.loop_mode = AudioStreamWAV.LOOP_FORWARD
	stream.loop_begin = 0
	stream.loop_end = count
	stream.data = bytes
	return stream

func play_2d(effect: String, volume_db := -4.0) -> void:
	_play(effect, null, volume_db)

func play_3d(effect: String, at: Vector3, volume_db := -2.0) -> void:
	_play(effect, at, volume_db)

func play_footstep(at: Vector3, speed: float) -> void:
	var variants := ["footstep_a", "footstep_b", "footstep_c"]
	var volume := lerpf(-11.0, -6.5, clampf(speed / 11.5, 0.0, 1.0))
	play_3d(variants[randi_range(0, variants.size() - 1)], at, volume)

func play_loop_3d(effect: String, at: Vector3, volume_db := -10.0) -> AudioStreamPlayer3D:
	if not clips.has(effect):
		return null
	var player := AudioStreamPlayer3D.new()
	player.position = at
	player.max_distance = 42.0
	player.unit_size = 5.0
	player.stream = clips[effect]
	player.volume_db = volume_db
	add_child(player)
	player.play()
	return player

func _play(effect: String, at: Variant, volume_db: float) -> void:
	if not clips.has(effect):
		return
	var player: Variant
	if at == null:
		player = AudioStreamPlayer.new()
	else:
		var spatial := AudioStreamPlayer3D.new()
		spatial.position = at
		spatial.max_distance = 65.0
		spatial.unit_size = 8.0
		player = spatial
	add_child(player)
	player.stream = clips[effect]
	player.volume_db = volume_db
	player.finished.connect(player.queue_free)
	player.play()
