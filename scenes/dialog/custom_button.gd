extends Button
class_name CustomButton

@export var reg_texture: NinePatchRect
@export var hov_texture: NinePatchRect

func _ready() -> void:
	hover_texture(false)

func _notification(what: int) -> void:
	match what:
		NOTIFICATION_MOUSE_ENTER:
			hover_texture(true)
		NOTIFICATION_MOUSE_EXIT:
			hover_texture(false)
		NOTIFICATION_FOCUS_ENTER:
			hover_texture(true)
		NOTIFICATION_FOCUS_EXIT:
			hover_texture(false)

func hover_texture(hover: bool) -> void:
	reg_texture.visible = !hover
	hov_texture.visible = hover
	self.offset_transform_position.y = 2 if hover else 0
