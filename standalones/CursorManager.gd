extends Node


var arrow_texture = preload("res://assets/ui/cursors/arrow.png") 
var hand_texture = preload("res://assets/ui/cursors/hand.png")
var ibeam_texture = preload("res://assets/ui/cursors/ibeam.png")

func _ready() -> void:
#	# Parameters: (texture, shape_enum, hotspot_offset)
	Input.set_custom_mouse_cursor(arrow_texture, Input.CURSOR_ARROW, Vector2(0, 0))
	Input.set_custom_mouse_cursor(hand_texture, Input.CURSOR_POINTING_HAND, Vector2(19, 4))
	Input.set_custom_mouse_cursor(ibeam_texture, Input.CURSOR_IBEAM, Vector2(13, 39))
#	scale_cursor(arrow_texture, Input.CURSOR_ARROW, Vector2(0, 0), 0.5)
#	scale_cursor(hand_texture, Input.CURSOR_POINTING_HAND, Vector2(0, 0), 0.5)
#	scale_cursor(ibeam_texture, Input.CURSOR_IBEAM, Vector2(0, 0), 0.5)
#
#func scale_cursor(tex: Texture2D, shape: Input.CursorShape, hotspot: Vector2, scale_factor: float) -> void:
#	var img: Image = tex.get_image()
#	var new_width: float = img.get_width() * scale_factor
#	var new_height: float = img.get_height() * scale_factor
#	img.resize(new_width, new_height, Image.INTERPOLATE_NEAREST)
#	var scaled_tex := ImageTexture.create_from_image(img)
#	Input.set_custom_mouse_cursor(scaled_tex, shape, hotspot * scale_factor)
