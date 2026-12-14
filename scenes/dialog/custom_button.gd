@tool
extends Button
class_name CustomButton

@export var reg_texture: NinePatchRect
@export var hov_texture: NinePatchRect
@export_tool_button("Hello") var action: Callable = _preview_hover
var _hover := false

func _ready() -> void:
	hover_texture(false)

func _preview_hover() -> void:
	print("Preview pressed")
	hover_texture(!_hover)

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
	_hover = hover
	self.offset_transform_position.y = 2 if hover else 0
	if Engine.is_editor_hint():
		reg_texture.queue_redraw()
		hov_texture.queue_redraw()
		queue_redraw()
