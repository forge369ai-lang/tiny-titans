## Bakes each nature model into one mesh with one material and automatic levels of detail.
## Run: godot --headless --script res://tools/bake_nature.gd -- <pack folder>
extends SceneTree

func _init() -> void:
	var args := OS.get_cmdline_user_args()
	var dir: String = args[0] if args.size() > 0 else "res://assets/nature/forest/"
	var out := dir + "baked/"
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(out))
	for f in DirAccess.get_files_at(dir):
		if not f.ends_with(".glb"):
			continue
		var root: Node3D = load(dir + f).instantiate()
		var m := ModelUtil.merged_mesh(root)
		var arrays := m.surface_get_arrays(0)
		var im := ImporterMesh.new()
		im.add_surface(Mesh.PRIMITIVE_TRIANGLES, arrays, [], {}, m.surface_get_material(0))
		im.generate_lods(25.0, 60.0, [])
		var am := im.get_mesh()
		var lods := 0
		if am.get_surface_count() > 0:
			lods = RenderingServer.mesh_surface_get_format_index_stride(0, 0) if false else 0
		ResourceSaver.save(am, out + f.get_basename() + ".res")
		print(f, " tris=", arrays[Mesh.ARRAY_INDEX].size() / 3)
		root.free()
	quit()
