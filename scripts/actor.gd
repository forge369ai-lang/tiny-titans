## Anything with a model and animations: the player, wild creatures, bosses.
class_name Actor
extends Node3D

var model: Node3D
var ap: AnimationPlayer
var base_len := 1.0      # model length at scale 1
var foot := 0.0          # how far the model's lowest point sits below its origin
var cur_anim := ""
var action_left := 0.0   # while > 0 a one-shot animation is playing
var size := 1.0
var heading := 0.0
var facing := Vector3(0, 0, 1)

func setup_model(path: String, loops: Array = ["idle", "move", "fly"], fit_height := 0.0) -> void:
	model = ModelUtil.instance(path)
	add_child(model)
	ap = ModelUtil.find_anim(model)
	ModelUtil.loop_anims(ap, loops)
	var bb := ModelUtil.aabb_of(model)
	base_len = maxf(maxf(bb.size.x, bb.size.z), 0.01)
	if fit_height > 0.0:
		# coiled or upright creatures (like Pip) are sized by height instead of length
		base_len = maxf(bb.size.y / fit_height, 0.01)
	foot = bb.position.y
	model.position.y = -foot
	play("idle")

## size = length of the creature in metres
func set_size(s: float) -> void:
	size = s
	scale = Vector3.ONE * (s / base_len)

func play(nm: String, blend := 0.15) -> void:
	if not ap or cur_anim == nm or not ap.has_animation(nm):
		return
	cur_anim = nm
	ap.play(nm, blend)

func act(nm: String) -> void:
	if not ap or not ap.has_animation(nm):
		return
	cur_anim = nm
	ap.play(nm, 0.08)
	action_left = ap.get_animation(nm).length * 0.9

func anim_tick(dt: float, moving: bool) -> void:
	if action_left > 0.0:
		action_left -= dt
		return
	play("move" if moving else "idle")

func face_towards(dir: Vector3, dt: float, rate := 10.0) -> void:
	if dir.length_squared() < 0.0001:
		return
	var target := atan2(dir.x, dir.z)
	heading = lerp_angle(heading, target, clampf(dt * rate, 0.0, 1.0))
	rotation.y = heading
	facing = Vector3(sin(heading), 0, cos(heading))
