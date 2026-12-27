## Small helpers for the glTF models ChatGPT makes (Y up, +Z forward, metres).
class_name ModelUtil

static var _cache := {}

static func load_scene(path: String) -> PackedScene:
	if not _cache.has(path):
		_cache[path] = load(path)
	return _cache[path]

static func instance(path: String) -> Node3D:
	return load_scene(path).instantiate()

static func find_anim(n: Node) -> AnimationPlayer:
	if n is AnimationPlayer:
		return n
	for c in n.get_children():
		var a := find_anim(c)
		if a:
			return a
	return null

## Bounding box of every mesh under `root`, in root's own space (works before the node is in the tree).
static func aabb_of(root: Node3D) -> AABB:
	var out := AABB()
	var first := true
	var stack := [[root, Transform3D.IDENTITY]]
	while stack.size() > 0:
		var it = stack.pop_back()
		var n: Node = it[0]
		var t: Transform3D = it[1]
		if n is MeshInstance3D and n.mesh:
			var b: AABB = t * n.mesh.get_aabb()
			if first:
				out = b
				first = false
			else:
				out = out.merge(b)
		for c in n.get_children():
			if c is Node3D:
				stack.append([c, t * (c as Node3D).transform])
			else:
				stack.append([c, t])
	return out

## Every mesh part with its transform relative to root, for MultiMesh scattering.
static func mesh_parts(root: Node3D) -> Array:
	var parts := []
	var stack := [[root, Transform3D.IDENTITY]]
	while stack.size() > 0:
		var it = stack.pop_back()
		var n: Node = it[0]
		var t: Transform3D = it[1]
		if n is MeshInstance3D and n.mesh:
			var mi := n as MeshInstance3D
			# carry any per-node material overrides onto a copy of the mesh
			var m: Mesh = mi.mesh
			var has_override := false
			for s in m.get_surface_count():
				if mi.get_surface_override_material(s):
					has_override = true
			if has_override:
				m = m.duplicate()
				for s in m.get_surface_count():
					var mat := mi.get_surface_override_material(s)
					if mat:
						m.surface_set_material(s, mat)
			parts.append([m, t])
		for c in n.get_children():
			if c is Node3D:
				stack.append([c, t * (c as Node3D).transform])
	return parts

static func loop_anims(ap: AnimationPlayer, names: Array) -> void:
	if not ap:
		return
	for nm in names:
		if ap.has_animation(nm):
			ap.get_animation(nm).loop_mode = Animation.LOOP_LINEAR
