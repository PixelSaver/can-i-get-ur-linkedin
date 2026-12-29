extends Control
class_name PlayerCustomizationControl

@export var accessory_sprite: AccessorySprite
@export var options: MenuButton
var pressed := false
var angle := 0.0:
	set(val):
		angle = fmod(val, 2 * PI)
		accessory_sprite.sync_animation(Vector2.DOWN.rotated(angle) * 10.)
var dir := Vector2.UP


func _ready() -> void:
	var popup := options.get_popup()
	popup.clear()
	popup.hide_on_checkable_item_selection = false
	for key: String in AccessoryManager.Accessory:
		var accessory: AccessoryManager.Accessory = AccessoryManager.Accessory[key]
		if not AccessoryManager.FILES.has(accessory):
			continue
		popup.add_check_item(key.to_lower(), accessory)

	popup.id_pressed.connect(toggle_accessory)


func toggle_accessory(id: int) -> void:
	var accessory = id as AccessoryManager.Accessory
	var worn := accessory_sprite.worn_accessories.duplicate()

	if worn.has(accessory):
		worn.erase(accessory)
	else:
		worn.append(accessory)

	accessory_sprite.worn_accessories = worn
	Global.player_settings.worn_accessories = worn

	var popup := options.get_popup()
	popup.set_item_checked(popup.get_item_index(id), worn.has(accessory))


func _gui_input(event: InputEvent) -> void:
	if event.is_action_pressed("left_click"):
		pressed = true
	elif event.is_action_released("left_click"):
		pressed = false
	elif event is InputEventMouseMotion and pressed:
		angle -= event.relative.x * .05


func _process(delta: float) -> void:
	if pressed:
		return
	angle += delta * 1.5
