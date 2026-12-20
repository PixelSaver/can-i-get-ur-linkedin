@tool
extends VBoxContainer
class_name AudioSlider

@export var bus: StringName = &"Master"
@export var slider: Slider
@export var label: RichTextLabel
@export var db_range: Vector2 = Vector2(-24, 6)


func _ready() -> void:
	slider.value_changed.connect(_on_val_changed)
	_on_val_changed(slider.value)


func _on_val_changed(_val: float) -> void:
	AudioServer.set_bus_volume_db(AudioServer.get_bus_index(bus), slider.ratio)
	label.text = "%s Audio - %d%%" % [bus, slider.ratio * 100.]
