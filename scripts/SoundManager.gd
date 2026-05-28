extends Node

const SAMPLE_RATE := 22050

var _pool: Array[AudioStreamPlayer] = []
var _peg_hit: AudioStreamWAV
var _enemy_dmg: AudioStreamWAV
var _enemy_atk: AudioStreamWAV
var _snd_victory: AudioStreamWAV
var _snd_gameover: AudioStreamWAV
var _card_pick: AudioStreamWAV
var _relic_obtain: AudioStreamWAV
var _shop_buy: AudioStreamWAV
var _shop_remove: AudioStreamWAV
var _mystery_accept: AudioStreamWAV
var _ui_tap: AudioStreamWAV
var _rest_heal: AudioStreamWAV
var _boss_phase: AudioStreamWAV

func _ready() -> void:
	for i in 12:
		var p := AudioStreamPlayer.new()
		p.volume_db = -6.0
		add_child(p)
		_pool.append(p)
	_peg_hit       = _tone(1350.0, 0.06, 0.42, "square")
	_enemy_dmg     = _tone(820.0,  0.13, 0.52, "sine")
	_enemy_atk     = _tone(200.0,  0.30, 0.60, "square")
	_snd_victory   = _tone(1046.0, 0.45, 0.55, "sine")
	_snd_gameover  = _tone(140.0,  0.55, 0.60, "square")
	_card_pick     = _chord([1318.0, 1568.0, 1976.0], 0.28, 0.40, "sine")
	_relic_obtain  = _sweep(440.0, 1200.0, 0.40, 0.45, "sine")
	_shop_buy      = _chord([880.0, 1108.0], 0.22, 0.38, "sine")
	_shop_remove   = _sweep(600.0, 200.0, 0.30, 0.42, "square")
	_mystery_accept= _sweep(700.0, 1050.0, 0.35, 0.38, "sine")
	_ui_tap        = _tone(1800.0, 0.05, 0.28, "square")
	_rest_heal     = _chord([523.0, 659.0, 784.0], 0.38, 0.42, "sine")
	_boss_phase    = _sweep(80.0, 280.0, 0.55, 0.60, "square")

func peg_hit() -> void:        _play(_peg_hit)
func enemy_dmg() -> void:      _play(_enemy_dmg)
func enemy_atk() -> void:      _play(_enemy_atk)
func victory() -> void:        _play(_snd_victory)
func game_over() -> void:      _play(_snd_gameover)
func card_pick() -> void:      _play(_card_pick)
func relic_obtain() -> void:   _play(_relic_obtain)
func shop_buy() -> void:       _play(_shop_buy)
func shop_remove() -> void:    _play(_shop_remove)
func mystery_accept() -> void: _play(_mystery_accept)
func ui_tap() -> void:         _play(_ui_tap)
func rest_heal() -> void:      _play(_rest_heal)
func boss_phase() -> void:     _play(_boss_phase)

func _play(stream: AudioStreamWAV) -> void:
	for p: AudioStreamPlayer in _pool:
		if not p.playing:
			p.stream = stream
			p.play()
			return

func _tone(freq: float, dur: float, vol: float, shape: String) -> AudioStreamWAV:
	var n := int(SAMPLE_RATE * dur)
	var data := PackedByteArray()
	data.resize(n * 2)
	for i in n:
		var t := float(i) / SAMPLE_RATE
		var env := pow(maxf(0.0, 1.0 - float(i) / float(n)), 0.55)
		var s := 0.0
		if shape == "sine":
			s = sin(TAU * freq * t)
		else:
			s = 1.0 if fmod(t * freq, 1.0) < 0.5 else -1.0
		data.encode_s16(i * 2, clamp(int(s * 32767.0 * vol * env), -32768, 32767))
	var wav := AudioStreamWAV.new()
	wav.data = data
	wav.format = AudioStreamWAV.FORMAT_16_BITS
	wav.mix_rate = SAMPLE_RATE
	wav.stereo = false
	return wav

func _sweep(freq_start: float, freq_end: float, dur: float, vol: float, shape: String) -> AudioStreamWAV:
	var n := int(SAMPLE_RATE * dur)
	var data := PackedByteArray()
	data.resize(n * 2)
	for i in n:
		var t := float(i) / SAMPLE_RATE
		var p := float(i) / float(n)
		var freq := freq_start + (freq_end - freq_start) * p
		var env := pow(maxf(0.0, 1.0 - p), 0.4)
		var s := 0.0
		if shape == "sine":
			s = sin(TAU * freq * t)
		else:
			s = 1.0 if fmod(t * freq, 1.0) < 0.5 else -1.0
		data.encode_s16(i * 2, clamp(int(s * 32767.0 * vol * env), -32768, 32767))
	var wav := AudioStreamWAV.new()
	wav.data = data
	wav.format = AudioStreamWAV.FORMAT_16_BITS
	wav.mix_rate = SAMPLE_RATE
	wav.stereo = false
	return wav

func _chord(freqs: Array, dur: float, vol: float, shape: String) -> AudioStreamWAV:
	var n := int(SAMPLE_RATE * dur)
	var data := PackedByteArray()
	data.resize(n * 2)
	for i in n:
		var t := float(i) / SAMPLE_RATE
		var env := pow(maxf(0.0, 1.0 - float(i) / float(n)), 0.45)
		var s := 0.0
		for freq: float in freqs:
			if shape == "sine":
				s += sin(TAU * freq * t)
			else:
				s += 1.0 if fmod(t * freq, 1.0) < 0.5 else -1.0
		s /= float(freqs.size())
		data.encode_s16(i * 2, clamp(int(s * 32767.0 * vol * env), -32768, 32767))
	var wav := AudioStreamWAV.new()
	wav.data = data
	wav.format = AudioStreamWAV.FORMAT_16_BITS
	wav.mix_rate = SAMPLE_RATE
	wav.stereo = false
	return wav
