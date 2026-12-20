@tool
extends VBoxContainer
class_name AudioSlider

@export var bus: StringName = &"Master"
@export var slider: Slider
@export var label: RichTextLabel
@export var db_range: Vector2 = Vector2(-24, 6)


func _ready() -> void:
	var index := AudioServer.get_bus_index(bus)
	if not Engine.is_editor_hint() and not AudioServer.is_bus_mute(index):
		slider.ratio = inverse_lerp(db_range.x, db_range.y, AudioServer.get_bus_volume_db(index))
	elif not Engine.is_editor_hint():
		slider.ratio = 0.0
	slider.value_changed.connect(_on_val_changed)
	_update_label()


func _on_val_changed(_val: float) -> void:
	if not Engine.is_editor_hint():
		var index := AudioServer.get_bus_index(bus)
		AudioServer.set_bus_mute(index, slider.ratio == 0.0)
		AudioServer.set_bus_volume_db(index, lerpf(db_range.x, db_range.y, slider.ratio))
	_update_label()


func _update_label() -> void:
	label.text = "%s Audio - %d%%" % [bus, slider.ratio * 100.]
