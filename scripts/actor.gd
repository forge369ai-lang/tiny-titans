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
var blob: MeshInstance3D      # soft round shadow used when real shadows are off
var anim_on := true

static var _blob_mesh: QuadMesh

static func blob_mesh() -> QuadMesh:
	if _blob_mesh == null:
		var img := Image.create(64, 64, false, Image.FORMAT_RGBA8)
		for y in 64:
			for x in 64:
				var d := Vector2(x - 31.5, y - 31.5).length() / 31.5
				img.set_pixel(x, y, Color(0, 0, 0, clampf(1.0 - d, 0.0, 1.0) * 0.55))
		var m := StandardMaterial3D.new()
		m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		m.albedo_texture = ImageTexture.create_from_image(img)
		m.render_priority = -1
		_blob_mesh = QuadMesh.new()
		_blob_mesh.size = Vector2(1, 1)
		_blob_mesh.orientation = PlaneMesh.FACE_Y
		_blob_mesh.material = m
	return _blob_mesh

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
	blob = MeshInstance3D.new()
	blob.mesh = blob_mesh()
	blob.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var w := maxf(bb.size.x, bb.size.z) * 0.8
	blob.scale = Vector3(w, 1, w)
	blob.position.y = 0.02 * base_len
	blob.visible = false
	add_child(blob)
	play("idle")

## Pause the skeleton when nobody can see it (saves a lot on phones).
func set_anim(on: bool) -> void:
	if ap and on != anim_on:
		anim_on = on
		ap.active = on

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
