extends CanvasLayer

@onready var image : Sprite2D = $Sprite2D
var arrow_texture = preload("res://assets/ui/cursors/arrow.png")
var hand_texture = preload("res://assets/ui/cursors/hand.png")
var ibeam_texture = preload("res://assets/ui/cursors/ibeam.png")

var cursors := {
	DisplayServer.CURSOR_ARROW: {"tex": arrow_texture, "offset": Vector2(0, 0)},
	DisplayServer.CURSOR_POINTING_HAND: {"tex": hand_texture, "offset": Vector2(0,0)},
	DisplayServer.CURSOR_IBEAM: {"tex": ibeam_texture, "offset": Vector2(0, 0)},
}

func _ready() -> void:
	#hides main mouse and creates arrow as default yippee
	Input.mouse_mode = Input.MOUSE_MODE_HIDDEN
	set_cursor_shape(DisplayServer.CURSOR_ARROW)

func _process(_delta: float) -> void:
	#move to real mouse by frame
	image.global_position = image.get_global_mouse_position()
	var current_shape := DisplayServer.cursor_get_shape()
	#set to new shape (if one of the possible options)
	if cursors.has(current_shape) and image.texture != cursors[current_shape]["tex"]:
		set_cursor_shape(current_shape)

func set_cursor_shape(shape: DisplayServer.CursorShape) -> void:
	image.texture = cursors[shape]["tex"]
	image.offset = cursors[shape]["offset"]
	
#OMG i actually documented for once gj me
