@tool
class_name ScaleContainer
extends Container

@export var content_scale := 1.0:
	set(value):
		content_scale = maxf(value, 0.001)
		queue_sort()


func _notification(what: int) -> void:
	if what != NOTIFICATION_SORT_CHILDREN:
		return

	var child_rect := Rect2(Vector2.ZERO, size / content_scale)

	for node in get_children():
		var child := node as Control
		if child == null or child.is_set_as_top_level():
			continue

		child.set_anchors_preset(Control.PRESET_TOP_LEFT)
		fit_child_in_rect(child, child_rect)
		child.scale = Vector2.ONE * content_scale
