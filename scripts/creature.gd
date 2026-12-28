## A playable creature (or a creature used as a boss), built from the species data.
## Handles its model, skin, animation roles, walking-backwards clips and face moods (blink, happy, hurt).
class_name Creature
extends Actor

# Every creature covers the same ground for the same game size: footprint = size x BODY (like the web game).
# "fp" in the species data nudges one creature if it looks off.
func _k() -> float:
	return S.get("fp", 1.0)

var species := "toonCobra"
var skin := ""
var S: Dictionary
var clips: Dictionary
var rev := false
var faces: Array = []      # [MeshInstance3D, {mood: blend index}]
var mood := {"blink": 0.0, "happy": 0.0, "angry": 0.0, "hurt": 0.0}
var mood_until := {"happy": 0.0, "angry": 0.0, "hurt": 0.0}
var next_blink := 1.5
var blink_t := -1.0
var extra_t := 7.0
var dead := false
var _clock := 0.0

static func model_path(sp: String, sk: String = "") -> String:
	var d: Dictionary = Data.SPECIES[sp]
	var key := sp
	if d.has("alt") and d.alt.has(sk):
		key = d.alt[sk]
	return "res://assets/creatures/%s/%s.glb" % [key, key]

func build(sp: String, sk: String = "") -> void:
	species = sp
	skin = sk
	S = Data.SPECIES[sp]
	clips = S.clips
	rev = S.get("rev", false)
	model = ModelUtil.instance(model_path(sp, sk))
	add_child(model)
	ap = ModelUtil.find_anim(model)
	ModelUtil.loop_anims(ap, [clip("idle"), clip("move")])
	_apply_skin()
	# measure the creature in its idle pose (rest poses can be stretched out, like Pip)
	var bb := _pose_bounds()
	var fit: String = S.fit
	var raw := maxf(bb.size.x, bb.size.z)
	if fit == "height":
		raw = bb.size.y * 1.5
	elif fit == "forward":
		raw = bb.size.z
	base_len = maxf(raw, 0.001) / _k()
	foot = bb.position.y
	model.position = Vector3(-(bb.position.x + bb.size.x * 0.5), -foot, -(bb.position.z + bb.size.z * 0.5))
	_find_faces()
	blob = MeshInstance3D.new()
	blob.mesh = Actor.blob_mesh()
	blob.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	blob.scale = Vector3(bb.size.x, 1, bb.size.z) * 1.1
	blob.position.y = 0.01 * bb.size.y
	blob.visible = false
	add_child(blob)
	play("idle")

func clip(role: String) -> String:
	return clips.get(role, role)

## How long the creature looks on the ground, in metres.
func footprint() -> float:
	return size * _k()

func set_footprint(m: float) -> void:
	set_size(m / _k())

## Footprint length in metres for a game size (same rule for every creature).
func set_game_size(s: float) -> void:
	set_size(s * 1.9)

func _pose_bounds() -> AABB:
	var sk := _find_skeleton(model)
	if ap and ap.has_animation(clip("idle")):
		ap.play(clip("idle"))
		ap.seek(0.8, true)
	if sk == null:
		return ModelUtil.aabb_of(model)
	# mesh bounds in the posed skeleton: rest bounds give the thickness, bone positions give the pose
	var rest := ModelUtil.aabb_of(model)
	var pts := AABB()
	var first := true
	var to_model := _xform_to(sk, model)
	for i in sk.get_bone_count():
		var p: Vector3 = to_model * sk.get_bone_global_pose(i).origin
		if first:
			pts = AABB(p, Vector3.ZERO)
			first = false
		else:
			pts = pts.expand(p)
	# bones sit inside the body: pad them by the body's thickness so the box covers the skin
	var pad := minf(rest.size.x, minf(rest.size.y, rest.size.z)) * 0.5
	pts = pts.grow(pad)
	pts.position.y = minf(pts.position.y, rest.position.y) if S.fit != "height" else pts.position.y
	return pts

func _xform_to(n: Node3D, root: Node3D) -> Transform3D:
	var t := Transform3D.IDENTITY
	var cur: Node = n
	while cur and cur != root:
		if cur is Node3D:
			t = (cur as Node3D).transform * t
		cur = cur.get_parent()
	return t

func _find_skeleton(n: Node) -> Skeleton3D:
	if n is Skeleton3D:
		return n
	for c in n.get_children():
		var s := _find_skeleton(c)
		if s:
			return s
	return null

func _meshes(n: Node, out: Array) -> void:
	if n is MeshInstance3D:
		out.append(n)
	for c in n.get_children():
		_meshes(c, out)

func _apply_skin() -> void:
	if skin == "" or not S.has("skins") or S.get("alt", {}).has(skin):
		return
	var keys: Array = S.skins.keys()
	if skin == keys[0]:
		return
	var path := "res://assets/skins/%s_%s.webp" % [species, skin]
	if not ResourceLoader.exists(path):
		return
	var tex: Texture2D = load(path)
	var ms: Array = []
	_meshes(model, ms)
	# swap the painted texture everywhere the body's texture is used (the bump map stays)
	var body_tex: Texture2D = null
	for mi in ms:
		for si in mi.mesh.get_surface_count():
			var m: Material = mi.get_active_material(si)
			if m is BaseMaterial3D and m.albedo_texture and m.resource_name == "Body":
				body_tex = m.albedo_texture
	for mi in ms:
		for si in mi.mesh.get_surface_count():
			var m: Material = mi.get_active_material(si)
			if m is BaseMaterial3D and m.albedo_texture and (body_tex == null or m.albedo_texture == body_tex):
				var nm: BaseMaterial3D = m.duplicate()
				nm.albedo_texture = tex
				if nm.emission_enabled and nm.emission_texture == body_tex:
					nm.emission_texture = tex
				mi.set_surface_override_material(si, nm)

static var _recolor: Shader

## Paint parts a new colour: {"body": Color, "belly": Color, "eyes": Color}. Empty means the model's own paint.
func apply_colors(cols: Dictionary) -> void:
	if cols.is_empty():
		return
	if _recolor == null:
		_recolor = load("res://scripts/recolor.gdshader")
	var part := {"Body": "body", "Belly": "belly", "Iris": "eyes"}
	var ms: Array = []
	_meshes(model, ms)
	for mi in ms:
		for si in mi.mesh.get_surface_count():
			var m: Material = mi.get_active_material(si)
			if not (m is BaseMaterial3D) or m.albedo_texture == null:
				continue
			var nm := String(m.resource_name)
			if not part.has(nm) or not cols.has(part[nm]):
				continue
			var sm := ShaderMaterial.new()
			sm.shader = _recolor
			sm.set_shader_parameter("albedo_tex", m.albedo_texture)
			sm.set_shader_parameter("tint", Color(cols[part[nm]]))
			sm.set_shader_parameter("roughness", m.roughness)
			if m.normal_enabled and m.normal_texture:
				sm.set_shader_parameter("normal_tex", m.normal_texture)
				sm.set_shader_parameter("has_normal", true)
				sm.set_shader_parameter("normal_scale", m.normal_scale)
			mi.set_surface_override_material(si, sm)

func _find_faces() -> void:
	var ms: Array = []
	_meshes(model, ms)
	for mi in ms:
		if mi.mesh is ArrayMesh and mi.mesh.get_blend_shape_count() > 0:
			var idx := {}
			for i in mi.mesh.get_blend_shape_count():
				var nm: String = mi.mesh.get_blend_shape_name(i)
				if mood.has(nm):
					idx[nm] = i
			if idx.size() > 0:
				faces.append([mi, idx])

# ---------------------------------------------------------------- animation roles
func play(nm: String, blend := 0.15) -> void:
	var c := clip(nm)
	if not ap or not ap.has_animation(c):
		return
	if cur_anim == nm:
		return
	cur_anim = nm
	if nm == "move" and rev:
		ap.play(c, blend, -1.0)
	else:
		ap.play(c, blend)

func act(nm: String) -> void:
	var c := clip(nm)
	if not ap or not ap.has_animation(c) or dead:
		return
	cur_anim = nm
	ap.play(c, 0.08)
	action_left = ap.get_animation(c).length * 0.95
	match nm:
		"attack", "react", "slash", "leap", "summon": set_mood("angry", 0.9)
		"hurt": set_mood("hurt", 0.6)
		"eat": set_mood("happy", 1.2)
		"happy": set_mood("happy", 1.6)
		"death": dead = true

func has_clip(nm: String) -> bool:
	return ap != null and ap.has_animation(clip(nm))

func set_mood(k: String, secs: float) -> void:
	if mood_until.has(k):
		mood_until[k] = _clock + secs

func anim_tick(dt: float, moving: bool) -> void:
	_clock += dt
	if faces.size() > 0:
		if _clock > next_blink and blink_t < 0.0:
			blink_t = _clock
			next_blink = _clock + randf_range(2.5, 6.0)
		var bl := 0.0
		if blink_t >= 0.0:
			var e := (_clock - blink_t) / 0.18
			bl = sin(e * PI) if e < 1.0 else 0.0
			if e >= 1.0:
				blink_t = -1.0
		for k in mood_until:
			var want := 1.0 if _clock < mood_until[k] else 0.0
			mood[k] += (want - mood[k]) * minf(1.0, dt * 10.0)
		mood.blink = 1.0 if dead else maxf(bl, mood.hurt * 0.6)
		for f in faces:
			for k in f[1]:
				f[0].set_blend_shape_value(f[1][k], mood[k])
	if action_left > 0.0:
		action_left -= dt
		return
	if dead:
		return
	# an idle flourish now and then (Pip's tongue, Bao's bamboo snack)
	if not moving and clips.has("extra") and _clock > extra_t:
		extra_t = _clock + randf_range(7.0, 13.0)
		act("extra")
		return
	play("move" if moving else "idle")
