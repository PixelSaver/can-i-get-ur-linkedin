extends MarginContainer
class_name CustomResponse

@export var text := "Response" :
	set(val):
		text = val
		_update_button_text()
@onready var button: Button = $CustomButton

func _ready() -> void:
	_update_button_text()
	
func _update_button_text():
	if not is_instance_valid(button): return
	button.text = text
