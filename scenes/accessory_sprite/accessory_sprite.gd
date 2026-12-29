extends AnimatedSprite2D
class_name AccessorySprite

@export var accessory_parent: Marker2D
@export var worn_accessories: Array[AccessoryManager.Accessory] = []:
	set(val):
		worn_accessories = val
		_apply_appearance()
var _last_direction: Vector2 = Vector2.ZERO
var _accessory_sprites: Array[Sprite2D] = []


func _ready() -> void:
	_apply_appearance()


func sync_animation(velocity: Vector2) -> void:
	if not is_instance_valid(self):
		return

	var moving := velocity.length_squared() >= 3
	if moving:
		_last_direction = velocity.normalized()

	var angle := absf(_last_direction.angle_to(Vector2.DOWN))
	var facing: String
	if angle < PI / 8.0:
		facing = "front"
	elif angle < 3.0 * PI / 8.0:
		facing = "front-right"
	elif angle < 5.0 * PI / 8.0:
		facing = "right"
	elif angle < 7.0 * PI / 8.0:
		facing = "back-right"
	else:
		facing = "back"

	flip_h = facing.ends_with("right") and _last_direction.x < 0.0
	for overlay in _accessory_sprites:
		overlay.flip_h = flip_h
	var animation_name := StringName(("walk-" if moving else "idle-") + facing)
	if self.animation != animation_name or not self.is_playing():
		self.play(animation_name)
	self.speed_scale = maxf(0.2, log(velocity.length() / 50.0))

	# the accessory stuff
	var f := self.frame
	if moving:
		accessory_parent.position.y = 1 if f % 2 == 0 else 0
	else:
		accessory_parent.position.y = 1 if f == 1 or f == 2 else 0


func add_accessory(a: AccessoryManager.Accessory) -> void:
	if not worn_accessories.has(a):
		worn_accessories.append(a)
		_apply_appearance()


func clear_accessories() -> void:
	worn_accessories.clear()
	_apply_appearance()


func _apply_appearance() -> void:
	if not is_node_ready() or not is_instance_valid(self):
		return

	for overlay in _accessory_sprites:
		overlay.hide()
		overlay.queue_free()
	_accessory_sprites.clear()

	for accessory in worn_accessories:
		var tex := AccessoryManager.get_texture(accessory)
		if tex == null:
			continue

		var overlay := Sprite2D.new()
		overlay.texture = tex
		accessory_parent.add_child(overlay)
		_accessory_sprites.append(overlay)
