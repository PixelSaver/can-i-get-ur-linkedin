extends PixelMenu
class_name SplashScreen

@export var anim_player: AnimationPlayer
<<<<<<< HEAD
var all_t: Array[Tweenable] = []
var t: Tween


func _ready() -> void:
=======
var all_t : Array[Tweenable] = []
var t: Tween 

func _ready() -> void: 
>>>>>>> dialog
	if OS.is_debug_build():
		start_anim()
	pass

<<<<<<< HEAD

func start_anim() -> void:
	anim_player.play("SPLASH")
	anim_player.animation_finished.connect(func(_z): end_anim(), ConnectFlags.CONNECT_ONE_SHOT)


func end_anim() -> void:
	Global.go_to_scene(Global.Scene.START)
	queue_free()
=======
func start_anim() -> void: 
	anim_player.play("SPLASH")
	anim_player.animation_finished.connect(func(_z):
		end_anim()
		, ConnectFlags.CONNECT_ONE_SHOT)

func end_anim() -> void: 
	Global.go_to_scene(Global.Scene.START)
	queue_free()

>>>>>>> dialog
