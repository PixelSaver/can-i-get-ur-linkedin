extends Control
class_name ThoughtBubble

@export var _label: RichTextLabel
var anchor: Node2D
var _tween: Tween


func follow_node(node: Node2D) -> void:
	anchor = node


func _process(_delta: float) -> void:
	if not is_instance_valid(anchor) or not anchor.is_inside_tree():
		queue_free()
		return
	var viewport_position := anchor.get_canvas_transform() * anchor.global_position
	global_position = get_canvas_transform().affine_inverse() * viewport_position


func show_message(message: String) -> void:
	if message.is_empty():
		queue_free()
	if _tween and _tween.is_running():
		_tween.kill()
	_label.text = ""
	offset_transform_position.y = -38.0
	modulate.a = 1.0
	show()

	_tween = create_tween()
	_tween.tween_method(
		func(count: int) -> void:
			_label.text = message.left(count)
			reset_size(),
		0,
		message.length(),
		maxf(message.length() * 0.035, 0.01)
	)
	_tween.tween_interval(0.9)
	_tween.tween_property(self, "offset_transform_position:y", -46.0, 0.4)
	_tween.parallel().tween_property(self, "modulate:a", 0.0, 0.4)
	_tween.tween_callback(queue_free)
