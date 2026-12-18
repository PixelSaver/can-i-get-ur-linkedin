extends Control
## Scene that shows the player it can click E to interact
class_name HoverE


func _ready() -> void:
	self.show_behind_parent = true


func hover(toggle: bool = true) -> void:
	if toggle:
		self.offset_transform_position.y = 10
		self.modulate.a = 0.0
		var t = create_tween().set_trans(Tween.TRANS_QUINT)
		t.set_ease(Tween.EASE_OUT).set_parallel(true)
		t.tween_property(self, "modulate:a", 1.0, 0.6)
		t.tween_property(self, "offset_transform_position:y", 0., 0.6)
	else:
		var t = create_tween().set_trans(Tween.TRANS_QUINT)
		t.set_ease(Tween.EASE_OUT).set_parallel(true)
		t.tween_property(self, "modulate:a", 0.0, 0.6)
		t.tween_property(self, "offset_transform_position:y", 10., 0.6)
		await t.finished
		queue_free()
