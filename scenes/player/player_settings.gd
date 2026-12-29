extends Resource
class_name PlayerSettings

@export var name: String = "intern":
	set(val):
		name = val.to_lower()
@export var audio_settings: Dictionary[String, float] = {}
@export var worn_accessories: Array[AccessoryManager.Accessory] = []


func update_bus_volume(bus: StringName, volume_db: float) -> void:
	audio_settings.set(bus, volume_db)
