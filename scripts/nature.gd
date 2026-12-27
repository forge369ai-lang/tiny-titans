## Scatters the Forest nature pack with MultiMesh, which draws thousands of plants cheaply.
class_name Nature
extends Node3D

const DIR := "res://assets/nature/forest/"
var obstacles: Array = []   # Vector3(x, z, radius)

# name, count, min size, max size, blocks movement, sized by height (else width)
const DEFS := [
	["round_oak", 70, 9.0, 18.0, true, true], ["tall_pine", 60, 11.0, 24.0, true, true],
	["twisted_old_tree", 26, 8.0, 15.0, true, true], ["blossom_tree", 22, 7.0, 13.0, true, true],
	["boulder", 60, 1.4, 4.5, true, false], ["mossy_rock", 50, 1.2, 3.8, true, false],
	["pointy_rock", 22, 1.6, 4.0, true, true], ["flat_slab", 26, 1.2, 3.2, false, false],
	["round_bush", 130, 0.8, 2.0, false, true], ["berry_bush", 70, 0.8, 1.8, false, true],
	["fern", 520, 0.6, 1.4, false, true], ["grass_tuft", 1600, 0.35, 0.9, false, true],
	["flowers_red", 170, 0.4, 0.8, false, true], ["flowers_yellow", 170, 0.4, 0.8, false, true],
	["flowers_purple", 170, 0.4, 0.8, false, true], ["red_spotted", 60, 0.7, 2.4, false, true],
	["tall_brown", 50, 0.9, 2.6, false, true], ["glowing_blue_cluster", 34, 0.6, 1.6, false, true],
	["pebbles_1", 130, 0.5, 1.4, false, false], ["pebbles_2", 130, 0.5, 1.4, false, false],
	["tree_stump", 32, 0.6, 1.4, false, true], ["hollow_log", 22, 3.0, 6.0, false, false],
	["mossy_log", 22, 3.0, 6.0, false, false], ["tall_reeds", 90, 0.8, 1.8, false, true],
]

func scatter(terrain: Terrain, rng: RandomNumberGenerator) -> void:
	var R := terrain.radius - 22.0
	for d in DEFS:
		var root := ModelUtil.instance(DIR + d[0] + ".glb")
		var bb := ModelUtil.aabb_of(root)
		var parts := ModelUtil.mesh_parts(root)
		root.free()
		var ref: float = bb.size.y if d[5] else maxf(bb.size.x, bb.size.z)
		ref = maxf(ref, 0.01)
		var xforms: Array[Transform3D] = []
		var tries := 0
		while xforms.size() < d[1] and tries < d[1] * 6:
			tries += 1
			var a := rng.randf() * TAU
			var r := sqrt(rng.randf()) * R
			var x := cos(a) * r
			var z := sin(a) * r
			if d[4] and r < 14.0:
				continue
			var s: float = rng.randf_range(d[2], d[3]) / ref
			var t := Transform3D(Basis(Vector3.UP, rng.randf() * TAU).scaled(Vector3.ONE * s), Vector3(x, terrain.height(x, z) - 0.05 * s * bb.size.y, z))
			xforms.append(t)
			if d[4]:
				var w := maxf(bb.size.x, bb.size.z) * s
				obstacles.append(Vector3(x, z, w * (0.16 if d[5] and d[0] != "pointy_rock" else 0.42)))
		for p in parts:
			var mm := MultiMesh.new()
			mm.transform_format = MultiMesh.TRANSFORM_3D
			mm.mesh = p[0]
			mm.instance_count = xforms.size()
			for i in xforms.size():
				mm.set_instance_transform(i, xforms[i] * p[1])
			var mmi := MultiMeshInstance3D.new()
			mmi.multimesh = mm
			# small plants don't need to cast shadows
			mmi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON if d[3] > 1.5 else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			mmi.visibility_range_end = 0.0
			add_child(mmi)
