extends Node
## Autoload "AudioManager" — звуковые эффекты и музыка.
##
## Если в assets/audio/ нет файлов, менеджер не падает: короткие эффекты
## генерируются процедурно (простые синус-тоны), а фоновая музыка молча
## пропускается, если .ogg/.wav файл не найден.

enum Sfx { SELECT, POUR, ERROR, SUCCESS, UNDO, WIN, STAR, LEVEL_UNLOCK, RECIPE_UNLOCK }

const MUSIC_FILES := {
	"menu": "res://assets/audio/music_menu.ogg",
	"game": "res://assets/audio/music_game.ogg",
}

var _sfx_streams: Dictionary = {}
var _sfx_players: Array = []
var _music_player: AudioStreamPlayer
var _pool_size := 6
var _pool_index := 0

func _ready() -> void:
	_music_player = AudioStreamPlayer.new()
	_music_player.bus = "Master"
	add_child(_music_player)
	for _i in range(_pool_size):
		var p := AudioStreamPlayer.new()
		p.bus = "Master"
		add_child(p)
		_sfx_players.append(p)
	_generate_procedural_sfx()

func _generate_procedural_sfx() -> void:
	_sfx_streams[Sfx.SELECT] = _make_tone(660.0, 0.06, 0.25)
	_sfx_streams[Sfx.POUR] = _make_tone(420.0, 0.16, 0.3, true)
	_sfx_streams[Sfx.ERROR] = _make_tone(160.0, 0.14, 0.35)
	_sfx_streams[Sfx.SUCCESS] = _make_tone(760.0, 0.1, 0.3)
	_sfx_streams[Sfx.UNDO] = _make_tone(500.0, 0.08, 0.22)
	_sfx_streams[Sfx.WIN] = _make_tone(880.0, 0.35, 0.4, true)
	_sfx_streams[Sfx.STAR] = _make_tone(1040.0, 0.12, 0.3)
	_sfx_streams[Sfx.LEVEL_UNLOCK] = _make_tone(700.0, 0.2, 0.3)
	_sfx_streams[Sfx.RECIPE_UNLOCK] = _make_tone(980.0, 0.25, 0.35, true)

## Генерирует короткий синус-тон в памяти (без внешних файлов).
func _make_tone(freq: float, duration: float, volume: float, sweep_up: bool = false) -> AudioStreamWAV:
	var mix_rate := 22050
	var sample_count := int(duration * mix_rate)
	var bytes := PackedByteArray()
	bytes.resize(sample_count * 2)
	for i in range(sample_count):
		var t := float(i) / mix_rate
		var f := freq
		if sweep_up:
			f = freq * (1.0 + t / duration * 0.6)
		var envelope: float = 1.0 - float(i) / float(sample_count)
		var sample: float = sin(TAU * f * t) * volume * envelope
		var v: int = clamp(int(sample * 32767.0), -32768, 32767)
		bytes[i * 2] = v & 0xFF
		bytes[i * 2 + 1] = (v >> 8) & 0xFF
	var stream := AudioStreamWAV.new()
	stream.format = AudioStreamWAV.FORMAT_16_BITS
	stream.mix_rate = mix_rate
	stream.stereo = false
	stream.data = bytes
	return stream

func play_sfx(sfx: int) -> void:
	if not bool(SaveManager.get_setting("sound", true)):
		return
	if not _sfx_streams.has(sfx):
		return
	var player: AudioStreamPlayer = _sfx_players[_pool_index]
	_pool_index = (_pool_index + 1) % _sfx_players.size()
	player.stream = _sfx_streams[sfx]
	player.play()

func play_music(track: String) -> void:
	if not bool(SaveManager.get_setting("music", true)):
		return
	var path: String = MUSIC_FILES.get(track, "")
	if path == "" or not FileAccess.file_exists(path):
		return
	var stream: AudioStream = load(path)
	if stream == null:
		return
	_music_player.stream = stream
	_music_player.play()

func stop_music() -> void:
	_music_player.stop()

func set_music_enabled(enabled: bool) -> void:
	SaveManager.set_setting("music", enabled)
	if not enabled:
		stop_music()

func set_sound_enabled(enabled: bool) -> void:
	SaveManager.set_setting("sound", enabled)
