extends PanelContainer
## PLACEHOLDER: development menu to host or join by IP, shown while the mouse is free.
## The lobby (Stage 2, task 3) replaces it.

signal host_requested
signal steam_host_requested
signal join_requested(address: String)
signal leave_requested
signal next_level_requested
signal continue_requested
signal reload_requested
signal kill_requested
signal barn_requested

@onready var _address: LineEdit = %Address
@onready var _status: Label = %Status


func _ready() -> void:
	(%Host as Button).pressed.connect(host_requested.emit)
	(%SteamHost as Button).pressed.connect(steam_host_requested.emit)
	(%SteamHost as Button).disabled = not Net.steam.is_available
	(%Join as Button).pressed.connect(func() -> void: join_requested.emit(_address.text.strip_edges()))
	(%Leave as Button).pressed.connect(leave_requested.emit)
	(%NextLevel as Button).pressed.connect(next_level_requested.emit)
	(%Continue as Button).pressed.connect(continue_requested.emit)
	(%Reload as Button).pressed.connect(reload_requested.emit)
	(%Kill as Button).pressed.connect(kill_requested.emit)
	(%Barn as Button).pressed.connect(barn_requested.emit)
	var mode: OptionButton = %VoiceMode
	for title: String in ["Mic: hold V", "Mic: always open", "Mic: off"]:
		mode.add_item(title)
	mode.selected = Settings.voice_mode
	mode.item_selected.connect(_on_voice_mode)
	var detection: CheckBox = %MicDetection
	detection.button_pressed = Settings.mic_detection != Settings.MicDetection.OFF
	detection.toggled.connect(_on_mic_detection)


func _process(_delta: float) -> void:
	(%MicLevel as ProgressBar).value = VoiceChat.own_level
	visible = Input.mouse_mode == Input.MOUSE_MODE_VISIBLE and PauseMenu.dev_open
	(%NextLevel as Button).visible = Net.is_started and multiplayer.is_server()


func _on_voice_mode(index: int) -> void:
	Settings.voice_mode = index as Settings.VoiceMode
	Settings.save_voice()


func _on_mic_detection(is_on: bool) -> void:
	Settings.mic_detection = Settings.MicDetection.REDUCED if is_on else Settings.MicDetection.OFF
	Settings.save_voice()


func show_status(text: String) -> void:
	_status.text = text
