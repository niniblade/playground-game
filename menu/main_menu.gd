extends Control
@onready var main_buttons: VBoxContainer = $MainButtons
@onready var options: Panel = $Options

# Called when the node enters the scene tree for the first time.

# Called every frame. 'delta' is the elapsed time since the previous frame.
func _process(delta: float) -> void:
	pass
	
func _ready():
	main_buttons.visible=true
	options.visible=false


func _on_start_pressed() -> void:
	pass # Replace with function body.

func _on_options_pressed() -> void:
	print("Options pressed")
	main_buttons.visible=false
	options.visible=true


func _on_exit_pressed() -> void:
	get_tree().quit()


func _on_back_pressed() -> void:
	_ready()
