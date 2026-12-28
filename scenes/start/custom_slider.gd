@tool
extends HSlider
class_name CustomSlider

@export var grabber_node: Control
@export var progress_node: Control
@export_tool_button("Force update grabber") var update_action = _update_grabber


func _ready() -> void:
	value_changed.connect(_update_grabber.unbind(1))
	changed.connect(_update_grabber)
	resized.connect(_update_grabber)
	if is_instance_valid(grabber_node):
		grabber_node.resized.connect(_update_grabber)
	_update_grabber()


func _update_grabber() -> void:
	if not is_instance_valid(grabber_node):
		return
	grabber_node.offset_transform_enabled = true
	var grabber_x := ((size.x - 16) * ratio) / _get_scale_x(grabber_node) + 4
	grabber_node.offset_transform_position.x = grabber_x
	if is_instance_valid(progress_node):
		progress_node.size.x = grabber_x
		progress_node.set_offset(SIDE_LEFT, 0.0)
		progress_node.set_offset(SIDE_TOP, 0.0)
		progress_node.set_offset(SIDE_BOTTOM, 0.0)


func _get_scale_x(node: Control) -> float:
	return node.get_global_transform().get_scale().x
