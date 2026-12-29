@tool
extends RigidBody2D
class_name InteractibleBody

enum Tint {
	WHITE,
	YELLOW,
	GREEN,
	RED,
}
var colors: Dictionary[Tint, Color] = {
	Tint.WHITE: Color("ffffff96"),
	Tint.YELLOW: Color.GOLDENROD,
	Tint.GREEN: Color.MEDIUM_SEA_GREEN,
	Tint.RED: Color.TOMATO,
}
const OUTLINE_MATERIAL: ShaderMaterial = preload("res://shaders/2d_outline_material.tres")
var last_dir := Vector2.ZERO

@export var sprite: Node2D:
	set(value):
		sprite = value
		if is_node_ready():
			set_process(Engine.is_editor_hint() or sprite is AnimatedSprite2D)
			_sync_sprite_shader()

@export_range(0.0, 32.0, 0.1) var animation_outline_width: float = 2.0:
	set(value):
		animation_outline_width = value
		if Engine.is_editor_hint() and _shader_material:
			_shader_material.set_shader_parameter("outline_width", value)
@export var e_marker: Marker2D
# @export var station: NPCStation
@export var can_interact := true

var outline_width: float = 0.0:
	set(value):
		outline_width = value
		if _shader_material and not Engine.is_editor_hint():
			_shader_material.set_shader_parameter("outline_width", value)

var _outline_tint := Tint.WHITE
var _shader_material: ShaderMaterial
var _bound_sprite: Node2D
var _original_material: Material
var _last_atlas_rect := Rect2()
var _last_draw_size := Vector2.ZERO
var _last_uv_orientation := Vector2.ONE
var _highlight_tween: Tween


func _ready() -> void:
	# if station:
	#	StationManager.register_station(station)
	set_process(Engine.is_editor_hint() or sprite is AnimatedSprite2D)
	_sync_sprite_shader()

	if not Engine.is_editor_hint():
		set_collision_layer_value(3, true)
		# set_collision_mask_value(3, true)


func _process(_delta: float) -> void:
	_sync_sprite_shader()


func _exit_tree() -> void:
	_unbind_sprite()
	request_ready()


## Function to get the final position of the e button interact for an interactible
func get_e_position() -> Vector2:
	return e_marker.position if e_marker != null else Vector2.ZERO


func _unbind_sprite() -> void:
	if is_instance_valid(_bound_sprite):
		if Engine.is_editor_hint():
			var saved_material := _bound_sprite.material
			var material_rid := saved_material.get_rid() if saved_material else RID()
			RenderingServer.canvas_item_set_material(_bound_sprite.get_canvas_item(), material_rid)
		elif _bound_sprite.material == _shader_material:
			_bound_sprite.material = _original_material

	_bound_sprite = null
	_original_material = null
	_shader_material = null


func _sync_sprite_shader() -> void:
	if (
		not is_instance_valid(sprite)
		or (sprite is Sprite2D and sprite.texture == null)
		or (sprite is AnimatedSprite2D and sprite.sprite_frames == null)
	):
		_unbind_sprite()
		return

	var source: Rect2
	var draw_size: Vector2
	if sprite is Sprite2D:
		source = Rect2(Vector2.ZERO, sprite.texture.get_size())
		if sprite.region_enabled:
			source = sprite.region_rect

		var frame_size := source.size / Vector2(sprite.hframes, sprite.vframes)
		source.position += Vector2(sprite.frame_coords) * frame_size
		source.size = frame_size

		var atlas_texture := sprite.texture as AtlasTexture
		if atlas_texture:
			source.position += atlas_texture.region.position

		draw_size = sprite.get_rect().size
	elif sprite is AnimatedSprite2D:
		var frames: SpriteFrames = sprite.sprite_frames
		if (
			not frames.has_animation(sprite.animation)
			or sprite.frame >= frames.get_frame_count(sprite.animation)
		):
			_unbind_sprite()
			return
		var texture: Texture2D = frames.get_frame_texture(sprite.animation, sprite.frame)
		if texture == null:
			_unbind_sprite()
			return
		var atlas_texture := texture as AtlasTexture
		source = atlas_texture.region if atlas_texture else Rect2(Vector2.ZERO, texture.get_size())
		draw_size = source.size
	else:
		_unbind_sprite()
		return

	var needs_bind := _shader_material == null or _bound_sprite != sprite
	if needs_bind:
		_unbind_sprite()
		_bound_sprite = sprite
		_original_material = sprite.material
		_shader_material = OUTLINE_MATERIAL.duplicate() as ShaderMaterial
		_shader_material.set_shader_parameter("outline_tint", colors[_outline_tint])
		_shader_material.set_shader_parameter(
			"outline_width", animation_outline_width if Engine.is_editor_hint() else outline_width
		)

	var uv_orientation := Vector2(-1.0 if sprite.flip_h else 1.0, -1.0 if sprite.flip_v else 1.0)
	if needs_bind or uv_orientation != _last_uv_orientation:
		_last_uv_orientation = uv_orientation
		_shader_material.set_shader_parameter("uv_orientation", uv_orientation)

	if needs_bind or source != _last_atlas_rect or draw_size != _last_draw_size:
		_last_atlas_rect = source
		_last_draw_size = draw_size
		_shader_material.set_shader_parameter("atlas_region_pos", source.position)
		_shader_material.set_shader_parameter("atlas_region_size", source.size)
		_shader_material.set_shader_parameter("draw_size", draw_size)

	if Engine.is_editor_hint():
		# Preview without replacing the material saved on the sprite.
		RenderingServer.canvas_item_set_material(
			sprite.get_canvas_item(), _shader_material.get_rid()
		)
	elif needs_bind:
		sprite.material = _shader_material


func set_tint(tint: Tint) -> void:
	_outline_tint = tint
	if _shader_material:
		_shader_material.set_shader_parameter("outline_tint", colors[tint])


func set_highlight(do_highlight: bool = false, tint: Tint = Tint.WHITE) -> void:
	if Engine.is_editor_hint():
		return
	if not can_interact:
		do_highlight = false

	set_tint(tint)
	Global.toggle_node_hover_e(self, do_highlight)
	_animate_outline(do_highlight)


func _animate_outline(do_highlight: bool) -> void:
	if _highlight_tween and _highlight_tween.is_running():
		_highlight_tween.kill()

	_highlight_tween = create_tween().set_ease(Tween.EASE_OUT)
	if do_highlight:
		_highlight_tween.set_trans(Tween.TRANS_ELASTIC)
		_highlight_tween.tween_property(self, "outline_width", animation_outline_width, 0.6)
	else:
		_highlight_tween.set_trans(Tween.TRANS_QUINT)
		_highlight_tween.tween_property(self, "outline_width", 0.0, 0.3)


func interact() -> void:
	if not can_interact:
		return
	outline_width = 0.0
	_animate_outline(true)
