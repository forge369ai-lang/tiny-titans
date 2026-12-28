## Scatters a world's nature pack in three rings, like the web game: normal-sized plants in the middle,
## bigger ones in the middle ring and giant ones at the edge, so the world still fits when you are huge.
## Everything is drawn with MultiMesh, cut into map squares so the phone only draws what the camera can see,
## and small things stop drawing once they are too far away to notice.
class_name Nature
extends Node3D

var obstacles: Array = []   # Vector3(x, z, radius)
var canopies: Array = []     # Vector4(x, z, half width, top height): the camera keeps out of these
var canopy_lo: Array = []    # for each canopy: how high its leaves (or cap) start; the camera may pass underneath
var canopy_trunk: Array = [] # for each canopy: trunk radius the camera must still avoid
static var _leaf_lo := {}

## How far up a model its outer parts (leaves, mushroom caps) begin, as a share of its height.
static func leaf_start(mesh: Mesh) -> float:
	if _leaf_lo.has(mesh):
		return _leaf_lo[mesh]
	var bb := mesh.get_aabb()
	var c := bb.get_center()
	var R := maxf(bb.size.x, bb.size.z) * 0.5
	var lo := bb.end.y
	for si in mesh.get_surface_count():
		var vs: PackedVector3Array = mesh.surface_get_arrays(si)[Mesh.ARRAY_VERTEX]
		var step := maxi(1, vs.size() / 4000)
		for i in range(0, vs.size(), step):
			var v := vs[i]
			if Vector2(v.x - c.x, v.z - c.z).length() > R * 0.45:
				lo = minf(lo, v.y)
	var f := clampf((lo - bb.position.y) / maxf(0.001, bb.size.y), 0.0, 1.0)
	_leaf_lo[mesh] = f
	return f

func _canopy(x: float, z: float, mesh: Mesh, xf: Transform3D, gy: float) -> void:
	var bb := mesh.get_aabb()
	var sx := xf.basis.get_scale()
	var h := bb.size.y * sx.y
	var base := gy + (bb.position.y) * sx.y
	canopies.append(Vector4(x, z, maxf(bb.size.x, bb.size.z) * sx.x * 0.5, base + h))
	var f := leaf_start(mesh)
	canopy_lo.append(base + h * f if f > 0.25 else -1.0e9)
	canopy_trunk.append(maxf(bb.size.x, bb.size.z) * sx.x * 0.09)

static var _foot := {}

## Where a model actually touches the ground and how thick it is there: [centre offset (x, z), radius],
## measured from its own vertices (a slice above the roots for trees, the lower half for rocks).
static func footprint(mesh: Mesh, tall: bool) -> Array:
	var key := "%s|%s" % [mesh.get_rid().get_id(), tall]
	if _foot.has(key):
		return _foot[key]
	var bb := mesh.get_aabb()
	var y0 := bb.position.y + bb.size.y * (0.08 if tall else 0.0)
	var y1 := bb.position.y + bb.size.y * (0.3 if tall else 0.5)
	var pts: Array = []
	for si in mesh.get_surface_count():
		var vs: PackedVector3Array = mesh.surface_get_arrays(si)[Mesh.ARRAY_VERTEX]
		var step := maxi(1, vs.size() / 6000)
		for i in range(0, vs.size(), step):
			var v := vs[i]
			if v.y >= y0 and v.y <= y1:
				pts.append(Vector2(v.x, v.z))
	var out: Array
	if pts.size() < 4:
		out = [Vector2(bb.get_center().x, bb.get_center().z), maxf(bb.size.x, bb.size.z) * 0.3]
	else:
		var c := Vector2.ZERO
		for q in pts:
			c += q
		c /= pts.size()
		var ds: Array = []
		for q in pts:
			ds.append(q.distance_to(c))
		ds.sort()
		# most of the outline, not the odd stray root or leaf
		out = [c, ds[int(ds.size() * 0.8)]]
	_foot[key] = out
	return out

## Add a blocker exactly where this model's trunk or body is.
func _block(mesh: Mesh, t: Transform3D, tall: bool, k := 1.0) -> Vector3:
	var f := footprint(mesh, tall)
	var off: Vector2 = f[0]
	var at := t * Vector3(off.x, 0, off.y)
	var r: float = f[1] * t.basis.get_scale().x * k
	var o := Vector3(at.x, at.z, r)
	obstacles.append(o)
	return o

# trees in the middle of the world are giants: tall trunks you can walk (and the camera can fly) under
const GIANT := 2.0
const GIANT_Y := 1.3
var _groups: Array = []      # [MultiMeshInstance3D, base visibility distance]
var vis_mul := 1.0

# rings: inner radius, outer radius, size multiplier, share of each plant's count, map square size
# trees grow more gently between rings than everything else (the web game: middle 14-30m, edge 40-90m)
const TREE_K := [1.0, 1.8, 4.5]
const RINGS := [
	[0.0, 88.0, 1.0, 0.55, 44.0],
	[85.0, 205.0, 3.2, 0.28, 100.0],
	[200.0, 352.0, 8.0, 0.17, 240.0],
]

# Forest pack. name, count, min size, max size, blocks movement, sized by height (else width), seen up to (m, inner ring)
const FOREST := [
	["round_oak", 50, 9.0, 18.0, true, true, 0.0], ["tall_pine", 44, 11.0, 24.0, true, true, 0.0],
	["twisted_old_tree", 20, 8.0, 15.0, true, true, 0.0], ["blossom_tree", 18, 7.0, 13.0, true, true, 0.0],
	["boulder", 60, 1.4, 4.5, true, false, 120.0], ["mossy_rock", 50, 1.2, 3.8, true, false, 110.0],
	["pointy_rock", 22, 1.6, 4.0, true, true, 120.0], ["flat_slab", 26, 1.2, 3.2, false, false, 70.0],
	["round_bush", 130, 0.8, 2.0, false, true, 60.0], ["berry_bush", 70, 0.8, 1.8, false, true, 60.0],
	["fern", 520, 0.6, 1.4, false, true, 42.0], ["grass_tuft", 1600, 0.35, 0.9, false, true, 30.0],
	["flowers_red", 170, 0.4, 0.8, false, true, 32.0], ["flowers_yellow", 170, 0.4, 0.8, false, true, 32.0],
	["flowers_purple", 170, 0.4, 0.8, false, true, 32.0], ["red_spotted", 60, 0.7, 2.4, false, true, 60.0],
	["tall_brown", 50, 0.9, 2.6, false, true, 60.0], ["glowing_blue_cluster", 34, 0.6, 1.6, false, true, 50.0],
	["pebbles_1", 130, 0.5, 1.4, false, false, 30.0], ["pebbles_2", 130, 0.5, 1.4, false, false, 30.0],
	["tree_stump", 32, 0.6, 1.4, false, true, 55.0], ["hollow_log", 22, 3.0, 6.0, false, false, 80.0],
	["mossy_log", 22, 3.0, 6.0, false, false, 80.0], ["tall_reeds", 90, 0.8, 1.8, false, true, 40.0],
]

# giant trees and boulders just past the edge, so the world never ends in empty space
const EDGE := [["tall_pine", 60.0, 110.0, true], ["round_oak", 55.0, 95.0, true], ["boulder", 18.0, 40.0, false], ["twisted_old_tree", 50.0, 90.0, true]]

func scatter(terrain: Terrain, rng: RandomNumberGenerator, dir := "res://assets/nature/forest/", defs: Array = FOREST, density := 1.0, edge_defs: Array = EDGE) -> void:
	var R := terrain.radius
	var info := {}
	for d in defs:
		info[d[0]] = _load(dir + d[0] + ".glb")
	for d in defs:
		var I: Dictionary = info[d[0]]
		var bb: AABB = I.bb
		var ref: float = maxf(bb.size.y if d[5] else maxf(bb.size.x, bb.size.z), 0.01)
		for ri in RINGS.size():
			var ring: Array = RINGS[ri]
			var k: float = TREE_K[ri] if d[4] and d[5] and d[2] >= 7.0 else ring[2]
			var n := int(round(d[1] * ring[3] * density * (0.6 if d[4] and d[5] and d[2] >= 7.0 and ri < 2 else 1.0)))
			var buckets := {}
			var tries := 0
			var placed := 0
			while placed < n and tries < n * 6:
				tries += 1
				var a := rng.randf() * TAU
				var r0: float = ring[0]
				var r1: float = minf(ring[1], R - 8.0)
				var r := sqrt(lerpf(r0 * r0 / (r1 * r1), 1.0, rng.randf())) * r1
				var x := cos(a) * r
				var z := sin(a) * r
				# keep the start area clear of anything taller than grass
				if r < 16.0 and d[6] > 30.0:
					continue
				if d[4] and r < 14.0:
					continue
				var s: float = rng.randf_range(d[2], d[3]) * k / ref
				var tree: bool = d[4] and d[5] and d[2] >= 7.0
				var sv := Vector3.ONE * s
				if tree and ri < 2:
					sv = Vector3(s * GIANT, s * GIANT * GIANT_Y, s * GIANT)
				var t := Transform3D(Basis(Vector3.UP, rng.randf() * TAU).scaled(sv), Vector3(x, terrain.height(x, z) - 0.05 * sv.y * bb.size.y, z))
				var key := Vector2i(floori(x / 60.0), floori(z / 60.0)) if ri == 0 and d[6] > 0.0 and d[6] <= 70.0 else Vector2i.ZERO
				if not buckets.has(key):
					buckets[key] = []
				buckets[key].append(t)
				placed += 1
				if t.basis.get_scale().y * bb.size.y > 2.0:
					_canopy(x, z, I.parts[0][0], t, terrain.height(x, z))
				if d[4]:
					_block(I.parts[0][0], t, d[5] and d[0] != "pointy_rock", 0.95)
			var vis: float = d[6] * k
			var shadow: bool = d[3] * k > 1.5
			for key in buckets:
				_add(I.parts, buckets[key], vis, shadow)
	# the giant edge ring
	var edge_x: Array = []
	for i in 70:
		var e: Array = edge_defs[i % edge_defs.size()]
		if not info.has(e[0]):
			info[e[0]] = _load(dir + e[0] + ".glb")
		var I: Dictionary = info[e[0]]
		var bb: AABB = I.bb
		var ref: float = maxf(bb.size.y if e[3] else maxf(bb.size.x, bb.size.z), 0.01)
		var a := float(i) / 70.0 * TAU + rng.randf_range(-0.03, 0.03)
		var r := R + rng.randf_range(4.0, 34.0)
		var x := cos(a) * r
		var z := sin(a) * r
		var s: float = rng.randf_range(e[1], e[2]) / ref
		var gy := terrain.height(x, z)
		edge_x.append([e[0], Transform3D(Basis(Vector3.UP, rng.randf() * TAU).scaled(Vector3.ONE * s), Vector3(x, gy - 0.05 * s * bb.size.y, z))])
		_canopy(x, z, I.parts[0][0], edge_x[edge_x.size() - 1][1], gy)
	var by_name := {}
	for it in edge_x:
		if not by_name.has(it[0]):
			by_name[it[0]] = []
		by_name[it[0]].append(it[1])
	for nm in by_name:
		_add(info[nm].parts, by_name[nm], 0.0, true)

# what grows close around you in each world (the web's world looks): [names], weights match the web
const NEAR := {
	"forest": {"mush": ["red_spotted", "red_spotted", "tall_brown", "glowing_blue_cluster"], "fern": ["fern", "fern", "fern", "grass_tuft", "tall_reeds", "tree_stump"],
		"rocks": ["boulder", "boulder", "mossy_rock", "mossy_rock", "pointy_rock", "flat_slab"], "log": ["hollow_log", "mossy_log"], "bush": ["round_bush", "berry_bush", "fern"],
		"flowers": ["flowers_red", "flowers_yellow", "flowers_purple"]},
	"safari": {"mush": ["termite_mound", "termite_mound", "red_outcrop", "dry_bush", "watering_hole_reeds"], "fern": ["short_grass", "tall_grass", "wild_aloe", "dead_log"],
		"rocks": ["red_boulder", "red_boulder", "red_outcrop", "red_slab"], "log": ["dead_log"], "bush": ["dry_bush", "tall_grass", "wild_aloe"], "flowers": ["sun_daisies", "coral_flowers"]},
	"amazon": {"mush": ["huge_leaves", "banana_plant", "scarlet_bromeliad", "purple_orchid"], "fern": ["rainforest_fern", "rainforest_fern", "jungle_rosette", "river_grass", "giant_lily_pad"],
		"rocks": ["mossy_rock", "mossy_rock", "mossy_slab"], "log": ["fallen_mossy_log"], "bush": ["huge_leaves", "banana_plant", "rainforest_fern"], "flowers": ["scarlet_bromeliad", "purple_orchid"]},
	"desert": {"mush": ["round_cactus", "prickly_pear", "agave", "skull_rock"], "fern": ["dry_shrub", "dry_shrub", "tumbleweed", "agave", "round_cactus"],
		"rocks": ["desert_boulders", "desert_boulders", "low_dune", "skull_rock"], "log": [], "bush": ["dry_shrub", "tumbleweed", "prickly_pear"], "flowers": ["round_cactus", "agave"]},
	"ice": {"mush": ["glowing_crystal_cluster", "glowing_frost_shards", "icicle_cluster", "snowman"], "fern": ["glowing_frost_shards", "ice_chunk", "snow_slab", "ice_floes"],
		"rocks": ["snow_boulder", "snow_boulder", "snow_rock_pile", "ice_chunk", "snow_drift"], "log": [], "bush": ["snow_mound", "snow_slab", "glowing_frost_shards"], "flowers": ["glowing_frost_shards"]},
}

## The close-in world from the web version: big mushrooms, rocks, logs and ferns all round the start,
## with bushes gathered at their feet and patches of flowers, so you feel small in a big place.
func scatter_near(terrain: Terrain, rng: RandomNumberGenerator, dir: String, key: String) -> void:
	var F: Dictionary = NEAR.get(key, NEAR.forest)
	var R1 := minf(88.0, terrain.radius - 8.0)
	var items := {}
	var info := {}
	var near_obs: Array = []
	var place := func(r: float) -> Vector2:
		for k in 40:
			var a := rng.randf() * TAU
			var d := sqrt(rng.randf()) * (R1 - 4.0)
			var p := Vector2(cos(a) * d, sin(a) * d)
			if p.length() < 6.0:
				continue
			var ok := true
			for o in near_obs:
				if Vector2(o.x, o.y).distance_to(p) < o.z + r + 1.5:
					ok = false
					break
			if ok:
				return p
		return Vector2.INF
	var add := func(nm: String, p: Vector2, size: float, by: String, block: float, cam := true) -> void:
		if not info.has(nm):
			if not ResourceLoader.exists(dir + nm + ".glb"):
				return
			info[nm] = _load(dir + nm + ".glb")
		var bb: AABB = info[nm].bb
		var ref: float = maxf(0.01, bb.size.y if by == "h" else (maxf(bb.size.x, bb.size.z) if by == "w" else maxf(bb.size.y, maxf(bb.size.x, bb.size.z))))
		var sc := size / ref
		var gy := terrain.height(p.x, p.y)
		var t := Transform3D(Basis(Vector3.UP, rng.randf() * TAU).scaled(Vector3.ONE * sc), Vector3(p.x, gy - 0.05 * sc * bb.size.y, p.y))
		if not items.has(nm):
			items[nm] = []
		items[nm].append(t)
		if block > 0.0:
			var ob := _block(info[nm].parts[0][0], t, by == "h", 0.95)
			near_obs.append(Vector3(p.x, p.y, maxf(block, ob.z)))
		if cam and sc * bb.size.y > 2.0:
			_canopy(p.x, p.y, info[nm].parts[0][0], t, gy)
	var pick := func(arr: Array) -> String:
		return arr[rng.randi() % arr.size()]
	# rocks
	for i in 34:
		var s := rng.randf_range(0.6, 1.8) if rng.randf() < 0.7 else rng.randf_range(2.5, 5.0)
		var p: Vector2 = place.call(s)
		if p != Vector2.INF:
			add.call(pick.call(F.rocks), p, s * 2.1, "w", s * 0.95)
	# mushrooms (or the world's tall plants)
	for i in 30:
		var s := rng.randf_range(1.2, 6.0)
		var p: Vector2 = place.call(s * 0.3)
		if p != Vector2.INF:
			add.call(pick.call(F.mush), p, s * 1.45 * rng.randf_range(0.9, 1.1), "h", s * 0.22)
	# logs
	if not F.log.is_empty():
		for i in 16:
			var p: Vector2 = place.call(1.5)
			if p != Vector2.INF:
				add.call(pick.call(F.log), p, rng.randf_range(3.0, 9.0), "w", 0.0, false)
	# big ferns
	for i in 90:
		var p: Vector2 = place.call(0.3)
		if p != Vector2.INF:
			add.call(pick.call(F.fern), p, rng.randf_range(0.8, 3.0) * 1.4 * rng.randf_range(0.85, 1.15), "m", 0.0, false)
	# undergrowth round the rocks and mushrooms
	for o in near_obs.duplicate():
		if rng.randf() < 0.45:
			continue
		for k in 1 + rng.randi() % 3:
			var a := rng.randf() * TAU
			var r: float = o.z + rng.randf_range(0.6, 1.6)
			var p := Vector2(o.x + cos(a) * r, o.y + sin(a) * r)
			add.call(pick.call(F.bush), p, rng.randf_range(0.6, 1.2) * 1.3, "m", 0.0, false)
	# flower patches in the open
	for i in 45:
		var a := rng.randf() * TAU
		var d := sqrt(rng.randf()) * (R1 - 4.0)
		if d < 5.0:
			continue
		var c := Vector2(cos(a) * d, sin(a) * d)
		for k in 5:
			var p := c + Vector2(rng.randf_range(-3, 3), rng.randf_range(-3, 3))
			var hit := false
			for o in near_obs:
				if Vector2(o.x, o.y).distance_to(p) < o.z + 0.5:
					hit = true
					break
			if not hit:
				add.call(pick.call(F.flowers), p, rng.randf_range(0.8, 1.3) * 0.6, "m", 0.0, false)
	for nm in items:
		var bb: AABB = info[nm].bb
		var big := false
		for t in items[nm]:
			if t.basis.get_scale().y * bb.size.y > 1.6:
				big = true
				break
		_add(info[nm].parts, items[nm], 110.0 if big else 55.0, big)

static var _mats := {}
var _fade := Vector2(-1, -1)

## Plants and rocks between the camera and you dissolve away (dithered) so they never block the view.
func set_fade(near: float, far: float) -> void:
	if absf(far - _fade.y) < far * 0.05:
		return
	_fade = Vector2(near, far)
	for k in _mats:
		var m: BaseMaterial3D = _mats[k]
		m.distance_fade_mode = BaseMaterial3D.DISTANCE_FADE_PIXEL_DITHER
		m.distance_fade_min_distance = near
		m.distance_fade_max_distance = far

func _load(path: String) -> Dictionary:
	# baked version: one mesh, one material, with levels of detail (made by tools/bake_nature.gd)
	var baked := path.get_base_dir() + "/baked/" + path.get_file().get_basename() + ".res"
	var mesh: Mesh
	if ResourceLoader.exists(baked):
		mesh = load(baked)
		var m: BaseMaterial3D = mesh.surface_get_material(0)
		if m:
			# every pack shares one palette texture, so one material serves them all (glowing ones keep their own)
			var key := "%s|%s" % [m.emission_enabled, m.emission]
			if not _mats.has(key):
				_mats[key] = m
			mesh.surface_set_material(0, _mats[key])
	else:
		var root := ModelUtil.instance(path)
		mesh = ModelUtil.merged_mesh(root)
		root.free()
	return {"bb": mesh.get_aabb(), "parts": [[mesh, Transform3D.IDENTITY]]}

func _add(parts: Array, xforms: Array, vis: float, shadow: bool) -> void:
	for p in parts:
		var mm := MultiMesh.new()
		mm.transform_format = MultiMesh.TRANSFORM_3D
		mm.mesh = p[0]
		mm.instance_count = xforms.size()
		for i in xforms.size():
			mm.set_instance_transform(i, xforms[i] * p[1])
		var mmi := MultiMeshInstance3D.new()
		mmi.multimesh = mm
		mmi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON if shadow else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		mmi.visibility_range_end = vis * vis_mul
		mmi.visibility_range_end_margin = vis * 0.1
		add_child(mmi)
		_groups.append([mmi, vis, shadow])

## Lower settings draw small plants over a shorter distance.
func set_vis_mul(m: float) -> void:
	vis_mul = m
	for g in _groups:
		g[0].visibility_range_end = g[1] * m

func set_shadows(on: bool) -> void:
	for g in _groups:
		if g[2]:
			g[0].cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON if on else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF

## A small round arena (Bug Hunt, Battles): a few things inside, a ring of trees and bushes around the edge.
func scatter_arena(terrain: Terrain, rng: RandomNumberGenerator, R: float, dir := "res://assets/nature/forest/", inside := true) -> void:
	var items := {}   # name -> transforms
	var info := {}
	var place := func(nm: String, x: float, z: float, sz: float, by_h: bool, blocks: float, cam := true):
		if not info.has(nm):
			info[nm] = _load(dir + nm + ".glb")
		var bb: AABB = info[nm].bb
		var ref: float = maxf(bb.size.y if by_h else maxf(bb.size.x, bb.size.z), 0.01)
		var s := sz / ref
		var gy := terrain.height(x, z)
		var t := Transform3D(Basis(Vector3.UP, rng.randf() * TAU).scaled(Vector3.ONE * s), Vector3(x, gy - 0.05 * s * bb.size.y, z))
		if not items.has(nm):
			items[nm] = []
		items[nm].append(t)
		if blocks > 0.0:
			obstacles.append(Vector3(x, z, blocks))
		if cam and s * bb.size.y > 2.0:
			_canopy(x, z, info[nm].parts[0][0], t, gy)
	var free := func(r: float) -> Vector2:
		for k in 50:
			var a := rng.randf() * TAU
			var d := sqrt(rng.randf()) * (R - 2.5)
			var p := Vector2(cos(a) * d, sin(a) * d)
			if p.length() < 3.5:
				continue
			var ok := true
			for o in obstacles:
				if Vector2(o.x, o.y).distance_to(p) < o.z + r + 1.0:
					ok = false
					break
			if ok:
				return p
		return Vector2(rng.randf_range(-8, 8), rng.randf_range(-8, 8))
	for i in (15 if inside else 0):
		var s := rng.randf_range(0.7, 1.5)
		var p: Vector2 = free.call(s)
		place.call(["boulder", "mossy_rock"][i % 2], p.x, p.y, s * 1.6, false, s * 0.95)
	for i in (10 if inside else 0):
		var s := rng.randf_range(1.2, 2.2)
		var p: Vector2 = free.call(s * 0.4)
		place.call(["red_spotted", "tall_brown"][i % 2], p.x, p.y, s * 1.3, true, s * 0.25)
	for i in (6 if inside else 0):
		var p: Vector2 = free.call(1.5)
		place.call(["hollow_log", "mossy_log"][i % 2], p.x, p.y, rng.randf_range(3.0, 5.0), false, 0.0)
	for i in (36 if inside else 0):
		var p: Vector2 = free.call(0.4)
		place.call("fern", p.x, p.y, rng.randf_range(0.8, 1.5), true, 0.0)
	for i in (16 if inside else 0):
		var p: Vector2 = free.call(0.8)
		place.call(["round_bush", "berry_bush"][i % 2], p.x, p.y, rng.randf_range(0.6, 1.1), true, 0.0)
	for i in (24 if inside else 0):
		var p: Vector2 = free.call(0.3)
		place.call(["flowers_red", "flowers_yellow", "flowers_purple"][i % 3], p.x, p.y, rng.randf_range(0.5, 0.8), true, 0.0)
	for i in 80:
		var p: Vector2 = free.call(0.2)
		place.call("grass_tuft", p.x, p.y, rng.randf_range(0.35, 0.7), true, 0.0)
	# the edge: rocks and ferns just outside, trees further back
	if not inside:
		# battle ring: a low wall of rocks, so the camera can look over it
		for i in 28:
			var a := float(i) / 28.0 * TAU
			var r := R + rng.randf_range(0.8, 2.2)
			place.call("boulder", cos(a) * r, sin(a) * r, rng.randf_range(1.0, 1.9), false, 0.0, false)
	for i in (56 if inside else 0):
		var a := float(i) / 56.0 * TAU
		var r := R + rng.randf_range(0.6, 2.4)
		place.call("boulder" if rng.randf() < 0.55 else "fern", cos(a) * r, sin(a) * r, rng.randf_range(1.6, 2.6), true, 0.0, false)
	for i in (34 if inside else 16):
		var a := float(i) / (34.0 if inside else 16.0) * TAU + rng.randf_range(-0.1, 0.1)
		var r := R + (rng.randf_range(5.0, 14.0) if inside else rng.randf_range(9.0, 16.0))
		place.call(["round_oak", "tall_pine", "blossom_tree", "twisted_old_tree"][i % 4], cos(a) * r, sin(a) * r, rng.randf_range(7.0, 13.0), true, 0.0)
	for i in (30 if inside else 22):
		var a := rng.randf() * TAU
		var r := R + (rng.randf_range(2.5, 9.0) if inside else rng.randf_range(3.0, 8.0))
		place.call("round_bush" if rng.randf() < 0.6 or not inside else "fern", cos(a) * r, sin(a) * r, rng.randf_range(1.0, 2.4) if inside else rng.randf_range(0.9, 1.7), true, 0.0, false)
	for nm in items:
		_add(info[nm].parts, items[nm], 0.0, true)
