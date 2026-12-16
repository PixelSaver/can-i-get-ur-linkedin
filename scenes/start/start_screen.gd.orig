extends PixelMenu
class_name StartScreen

<<<<<<< HEAD
@export var buttons: Array[CustomButton]
var all_t: Array[Tweenable] = []
var t: Tween


func _ready() -> void:
=======
@export var buttons: Array[DefaultButton]
var all_t : Array[Tweenable] = []
var t: Tween 

func _ready() -> void: 
>>>>>>> dialog
	all_t = get_all_tweenables(self)
	for but in buttons:
		but.pressed.connect(_on_button_pressed.bind(but.name))

<<<<<<< HEAD

func _on_button_pressed(_name: String) -> void:
=======
func _on_button_pressed(_name:String) -> void:
>>>>>>> dialog
	match _name.to_lower():
		"play":
			pass
		"settings":
			pass
		"credits":
			pass
		"quit":
			pass
		_:
			push_warning("PixelMenu(%s) failed to find button name <%s>" % [self, _name])

<<<<<<< HEAD

func start_anim() -> void:
	pass


func end_anim() -> void:
	pass
=======
func start_anim() -> void: pass
func end_anim() -> void: pass

>>>>>>> dialog
