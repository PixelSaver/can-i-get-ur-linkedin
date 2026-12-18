extends PixelMenu
class_name SplashScreen

@export var anim_player: AnimationPlayer
@export var linkedin_anim: AnimatedSprite2D
var all_t: Array[Tweenable] = []
var t: Tween


func _ready() -> void:
	start_anim()
	pass


func start_anim() -> void:
	anim_player.play("SPLASH")
	await anim_player.animation_finished
	linkedin_anim.play()
	await linkedin_anim.animation_finished
	t = default_tween()
	t.tween_property(self, "modulate:a", 0.0, 0.7)
	t.chain().tween_callback(func(): end_anim())


func end_anim() -> void:
	Global.go_to_scene(Global.Scene.START)
	queue_free()
