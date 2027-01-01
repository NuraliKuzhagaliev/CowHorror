extends ColorRect
## Between two chapters the picture is black and only sound goes on (script v23): breath and the rustle of the corn. The
## word "loading" comes only when it takes longer than a moment, so that nobody thinks the game has stopped.

const WORD_AFTER: float = 4.0
## It wells up out of the black only when somebody has to wait.
const STAIN_FROM: float = 1.5
const STAIN_TO: float = 6.0
const LOUD_DB: float = -8.0
const SILENT_DB: float = -50.0
const FADE_SECONDS: float = 0.8
const SOUNDS: Array[String] = ["breath_male_heavy", "amb_corn_ride"]

var _players: Array[AudioStreamPlayer] = []
var _shown: float = 0.0
var _fade: Tween
var _stain: TextureRect

@onready var _word: Label = $Text


func _ready() -> void:
	for sound: String in SOUNDS:
		var player: AudioStreamPlayer = AudioStreamPlayer.new()
		player.stream = AiSfx.loop(sound)
		player.bus = Settings.BUS_SFX
		player.volume_db = SILENT_DB
		add_child(player)
		_players.append(player)
	GrimTheme.wear(self)
	_stain = GrimTheme.stain(0.0)
	add_child(_stain)
	move_child(_stain, 0)
	visibility_changed.connect(_on_visibility_changed)
	_on_visibility_changed()


func _process(delta: float) -> void:
	if visible:
		_shown += delta
		_word.visible = _shown >= WORD_AFTER
		_stain.modulate.a = smoothstep(STAIN_FROM, STAIN_TO, _shown)


func _on_visibility_changed() -> void:
	_shown = 0.0
	_word.visible = false
	_stain.modulate.a = 0.0
	if _fade != null:
		_fade.kill()
	_fade = create_tween().set_parallel(true)
	for player: AudioStreamPlayer in _players:
		if visible and not player.playing:
			player.play()
		_fade.tween_property(player, ^"volume_db", LOUD_DB if visible else SILENT_DB, FADE_SECONDS)
	if not visible:
		_fade.chain().tween_callback(_silence)


func _silence() -> void:
	for player: AudioStreamPlayer in _players:
		player.stop()
