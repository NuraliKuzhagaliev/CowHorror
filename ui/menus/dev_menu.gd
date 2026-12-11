extends PanelContainer
## PLACEHOLDER: development menu to host or join by IP, shown while the mouse is free.
## The lobby (Stage 2, task 3) replaces it.

signal host_requested
signal join_requested(address: String)
signal leave_requested
signal next_level_requested

@onready var _address: LineEdit = %Address
@onready var _status: Label = %Status


func _ready() -> void:
	(%Host as Button).pressed.connect(host_requested.emit)
	(%Join as Button).pressed.connect(func() -> void: join_requested.emit(_address.text.strip_edges()))
	(%Leave as Button).pressed.connect(leave_requested.emit)
	(%NextLevel as Button).pressed.connect(next_level_requested.emit)


func _process(_delta: float) -> void:
	visible = Input.mouse_mode == Input.MOUSE_MODE_VISIBLE
	(%NextLevel as Button).visible = Net.is_started and multiplayer.is_server()


func show_status(text: String) -> void:
	_status.text = text
