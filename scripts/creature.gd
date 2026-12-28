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
func apply_colors(cols: Dictionary, L: Dictionary = {}) -> void:
	var pat: String = L.get("pattern", "none")
	var adds: Array = L.get("addons", [])
	if cols.is_empty() and pat == "none" and adds.is_empty():
		return
	if _recolor == null:
		_recolor = load("res://scripts/recolor.gdshader")
	var part := {"Body": "body", "Belly": "belly", "Iris": "eyes"}
	var modes := {"none": 0, "spots": 1, "speckles": 2, "tiger": 3, "patches": 4}
	var glow := "glow" in adds
	var accent := Color(cols.get("accent", "#f2a23a"))
	var ms: Array = []
	_meshes(model, ms)
	for mi in ms:
		for si in mi.mesh.get_surface_count():
			var m: Material = mi.get_active_material(si)
			if not (m is BaseMaterial3D) or m.albedo_texture == null:
				continue
			var nm := String(m.resource_name)
			if not part.has(nm):
				continue
			var tinted: bool = cols.has(part[nm])
			var patterned: bool = nm == "Body" and pat != "none"
			if not tinted and not patterned and not glow:
				continue
			var sm := ShaderMaterial.new()
			sm.shader = _recolor
			sm.set_shader_parameter("albedo_tex", m.albedo_texture)
			sm.set_shader_parameter("tint", Color(cols.get(part[nm], "#ffffff")))
			sm.set_shader_parameter("amount", 1.0 if tinted else 0.0)
			sm.set_shader_parameter("roughness", m.roughness)
			if patterned:
				sm.set_shader_parameter("pat_mode", modes.get(pat, 0))
				sm.set_shader_parameter("pat_col", Color(cols.get("pattern", "#4a2e1a")))
				sm.set_shader_parameter("pat_size", float(L.get("pattern_size", 1.0)))
				sm.set_shader_parameter("seed", float(int(L.get("seed", 1)) % 997))
			if glow and nm != "Iris":
				sm.set_shader_parameter("glow_col", accent)
			if m.normal_enabled and m.normal_texture:
				sm.set_shader_parameter("normal_tex", m.normal_texture)
				sm.set_shader_parameter("has_normal", true)
				sm.set_shader_parameter("normal_scale", m.normal_scale)
			mi.set_surface_override_material(si, sm)
	_add_extras(adds, accent)

# ---------------------------------------------------------------- extras: spikes, horns, crest, wings, glow
var _extras: Array = []
var _wing_nodes: Array = []

func _add_extras(adds: Array, accent: Color) -> void:
	for e in _extras:
		if is_instance_valid(e):
			e.queue_free()
	_extras.clear()
	_wing_nodes.clear()
	if adds.is_empty():
		return
	var sks := model.find_children("*", "Skeleton3D", true, false)
	if sks.is_empty():
		return
	var sk: Skeleton3D = sks[0]
	# all rest-pose vertices of the creature, in skeleton space
	var pts := PackedVector3Array()
	var ms: Array = []
	_meshes(model, ms)
	var to_sk := sk.global_transform.affine_inverse()
	for mi in ms:
		var xf: Transform3D = to_sk * mi.global_transform
		# skinned meshes are drawn through their bones: use the bind pose to get the real rest shape
		if mi.skin and mi.skin.get_bind_count() > 0:
			var bi: int = mi.skin.get_bind_bone(0)
			if bi < 0:
				bi = sk.find_bone(mi.skin.get_bind_name(0))
			if bi >= 0:
				xf = sk.get_bone_global_rest(bi) * mi.skin.get_bind_pose(0)
		for si in mi.mesh.get_surface_count():
			var arr: Array = mi.mesh.surface_get_arrays(si)
			var vs: PackedVector3Array = arr[Mesh.ARRAY_VERTEX]
			var step := maxi(1, vs.size() / 2500)
			for i in range(0, vs.size(), step):
				pts.append(xf * vs[i])
	if pts.is_empty():
		return
	var lo := pts[0]
	var hi := pts[0]
	for p in pts:
		lo = lo.min(p)
		hi = hi.max(p)
	var span := (hi - lo).length()
	var bones := {}
	for i in sk.get_bone_count():
		bones[sk.get_bone_name(i)] = i
	var head := -1
	for n in ["Head", "Skull"]:
		if bones.has(n):
			head = bones[n]
			break
	var back: Array = []
	for n in bones:
		if String(n).begins_with("Spine") or n in ["Chest", "Pelvis", "Hips", "Shoulders", "Neck", "Body", "Thorax", "Shell", "Abdomen"]:
			back.append(bones[n])
	# the top of the body right above a point
	var top_at := func(p: Vector3, r: float) -> Vector3:
		var best := -1.0e9
		for q in pts:
			if absf(q.x - p.x) < r * 0.5 and absf(q.z - p.z) < r and q.y > best:
				best = q.y
		return Vector3(p.x, best if best > -1.0e8 else p.y, p.z)
	var mat := StandardMaterial3D.new()
	mat.albedo_color = accent
	mat.roughness = 0.5
	if "glow" in adds:
		mat.emission_enabled = true
		mat.emission = accent * 0.6
	var attach := func(bone: int, node: Node3D, at_sk: Vector3) -> void:
		var ba := BoneAttachment3D.new()
		ba.bone_idx = bone
		sk.add_child(ba)
		var rest := sk.get_bone_global_rest(bone)
		node.transform = rest.affine_inverse() * Transform3D(node.basis, at_sk)
		ba.add_child(node)
		_extras.append(ba)
	var cone := func(r: float, h: float) -> MeshInstance3D:
		var cm := CylinderMesh.new()
		cm.top_radius = 0.0
		cm.bottom_radius = r
		cm.height = h
		cm.radial_segments = 8
		cm.rings = 1
		var mi := MeshInstance3D.new()
		mi.mesh = cm
		mi.material_override = mat
		return mi
	if "spikes" in adds and not back.is_empty():
		back.sort_custom(func(a, b): return sk.get_bone_global_rest(a).origin.z > sk.get_bone_global_rest(b).origin.z)
		var n := back.size()
		for k in n:
			var b: int = back[k]
			var bp := sk.get_bone_global_rest(b).origin
			var t: Vector3 = top_at.call(bp, span * 0.06)
			var h := span * 0.07 * (1.0 - 0.45 * float(k) / maxf(1, n - 1))
			var c: MeshInstance3D = cone.call(h * 0.35, h)
			c.basis = Basis.IDENTITY
			attach.call(b, c, t + Vector3(0, h * 0.4, 0))
	if head >= 0:
		var hp := sk.get_bone_global_rest(head).origin
		var ht: Vector3 = top_at.call(hp, span * 0.05)
		var hw := span * 0.04
		for q in pts:
			if absf(q.z - hp.z) < span * 0.04:
				hw = maxf(hw, absf(q.x - hp.x) * 0.8)
		hw = minf(hw, span * 0.1)
		if "horns" in adds:
			for sd in [-1.0, 1.0]:
				var h := span * 0.09
				var c: MeshInstance3D = cone.call(h * 0.22, h)
				c.basis = Basis(Vector3(1, 0, 0), -0.5) * Basis(Vector3(0, 0, 1), -sd * 0.35)
				attach.call(head, c, ht + Vector3(sd * hw * 0.55, h * 0.3, -span * 0.01))
		if "crest" in adds:
			for i in 4:
				var h := span * (0.07 - i * 0.012)
				var c: MeshInstance3D = cone.call(h * 0.3, h)
				c.scale = Vector3(0.35, 1, 1)
				attach.call(head, c, ht + Vector3(0, h * 0.35, span * 0.03 - i * span * 0.035))
	if "wings" in adds and not back.is_empty():
		var wb: int = back[back.size() / 2] if back.size() > 1 else back[0]
		for n in ["Chest", "Shoulders", "Thorax", "Spine"]:
			if bones.has(n):
				wb = bones[n]
				break
		var wp := sk.get_bone_global_rest(wb).origin
		var wt: Vector3 = top_at.call(wp, span * 0.06)
		var wmat := mat.duplicate() as StandardMaterial3D
		wmat.cull_mode = BaseMaterial3D.CULL_DISABLED
		for sd in [-1.0, 1.0]:
			var st := SurfaceTool.new()
			st.begin(Mesh.PRIMITIVE_TRIANGLES)
			var L := minf(span * 0.32, (hi.y - lo.y) * 0.55)
			var tri := [Vector3(0, 0, span * 0.05), Vector3(sd * L, L * 0.35, -span * 0.02), Vector3(sd * L * 0.8, -L * 0.05, -span * 0.12),
				Vector3(0, 0, span * 0.05), Vector3(sd * L * 0.8, -L * 0.05, -span * 0.12), Vector3(sd * L * 0.45, -L * 0.1, -span * 0.16),
				Vector3(0, 0, span * 0.05), Vector3(sd * L * 0.45, -L * 0.1, -span * 0.16), Vector3(0, 0, -span * 0.1)]
			for v in tri:
				st.add_vertex(v)
			st.generate_normals()
			var mi := MeshInstance3D.new()
			mi.mesh = st.commit()
			mi.material_override = wmat
			var piv := Node3D.new()
			piv.add_child(mi)
			attach.call(wb, piv, wt + Vector3(0, span * 0.01, 0))
			_wing_nodes.append([piv, sd])
			set_process(true)
	if "glow" in adds:
		var ol := OmniLight3D.new()
		ol.light_color = accent
		ol.light_energy = 1.2
		ol.omni_range = span * 1.2
		ol.shadow_enabled = false
		add_child(ol)
		ol.position = Vector3(0, (hi.y - lo.y) * 0.9, 0)
		_extras.append(ol)

func _process(_dt: float) -> void:
	if _wing_nodes.is_empty():
		set_process(false)
		return
	_process_extras(Time.get_ticks_msec() * 0.001)

func _process_extras(t: float) -> void:
	for w in _wing_nodes:
		var piv: Node3D = w[0]
		if is_instance_valid(piv):
			piv.rotation = Vector3(0, 0, w[1] * (0.25 + sin(t * 4.0) * 0.35))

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
