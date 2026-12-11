extends AudioStreamPlayer3D
## Sandbox only: a repeating beep for checking that 3D sound comes from the right direction.


func _ready() -> void:
	finished.connect(play)
	play()
