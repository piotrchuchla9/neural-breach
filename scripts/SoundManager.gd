extends Node

const SAMPLE_RATE := 22050

var _pool: Array[AudioStreamPlayer] = []
var _peg_hit: AudioStreamWAV
var _enemy_dmg: AudioStreamWAV
var _enemy_atk: AudioStreamWAV
var _snd_victory: AudioStreamWAV
var _snd_gameover: AudioStreamWAV

func _ready() -> void:
	for i in 8:
		var p := AudioStreamPlayer.new()
		p.volume_db = -6.0
		add_child(p)
		_pool.append(p)
	_peg_hit     = _tone(1350.0, 0.06, 0.42, "square")
	_enemy_dmg   = _tone(820.0,  0.13, 0.52, "sine")
	_enemy_atk   = _tone(200.0,  0.30, 0.60, "square")
	_snd_victory = _tone(1046.0, 0.45, 0.55, "sine")
	_snd_gameover= _tone(140.0,  0.55, 0.60, "square")

func peg_hit() -> void:    _play(_peg_hit)
func enemy_dmg() -> void:  _play(_enemy_dmg)
func enemy_atk() -> void:  _play(_enemy_atk)
func victory() -> void:    _play(_snd_victory)
func game_over() -> void:  _play(_snd_gameover)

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
