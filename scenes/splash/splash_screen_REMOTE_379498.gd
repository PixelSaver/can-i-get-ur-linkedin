extends PixelMenu
class_name SplashScreen

@export var anim_player: AnimationPlayer
var all_t : Array[Tweenable] = []
var t: Tween 

func _ready() -> void: 
	if OS.is_debug_build():
		start_anim()
	pass

func start_anim() -> void: 
	anim_player.play("SPLASH")
	anim_player.animation_finished.connect(func(_z):
		end_anim()
		, ConnectFlags.CONNECT_ONE_SHOT)

func end_anim() -> void: 
	Global.go_to_scene(Global.Scene.START)
	queue_free()

