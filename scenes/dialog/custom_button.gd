extends Button
class_name CustomButton

@export var top_texture: NinePatchRect
@export var mid_texture: NinePatchRect
@export var bot_texture: NinePatchRect
var _pressed_amount := 0.0:
	set(val):
		_pressed_amount = clampf(val, 0.0, 1.0)
		_update_button_texture()
var t: Tween


func _ready() -> void:
	_pressed_amount = 0.5
	self.button_up.connect(_on_button_updown.bind(true))
	self.button_down.connect(_on_button_updown.bind(false))


func _notification(what: int) -> void:
	match what:
		NOTIFICATION_MOUSE_ENTER:
			tween_pressed_amount(0.)
		NOTIFICATION_MOUSE_EXIT:
			tween_pressed_amount(0.5)
		NOTIFICATION_FOCUS_ENTER:
			tween_pressed_amount(0.)
		NOTIFICATION_FOCUS_EXIT:
			tween_pressed_amount(0.5)


func _on_button_updown(is_up: bool = false) -> void:
	if t and t.is_running():
		t.kill()
	t = create_tween().set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_QUINT)
	t.tween_property(self, "_pressed_amount", 0.5 if is_up else 1., 0.1)
	# t.chain()
	# t.set_ease(Tween.EASE_OUT)
	# t.tween_property(self, "_pressed_amount", 0, 0.4)


func tween_pressed_amount(target: float) -> void:
	if t and t.is_running():
		t.kill()
	t = create_tween().set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_QUINT)
	t.tween_property(self, "_pressed_amount", target, 0.4)


func _update_button_texture() -> void:
	var idx = mini(floori(_pressed_amount * 3.0), 2)
	match idx:
		0:
			top_texture.show()
			mid_texture.hide()
			bot_texture.hide()
		1:
			top_texture.hide()
			mid_texture.show()
			bot_texture.hide()
		2:
			top_texture.hide()
			mid_texture.hide()
			bot_texture.show()
		_:
			return
	self.offset_transform_position.y = idx * 4
