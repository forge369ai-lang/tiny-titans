## Tiny Titans: the open world. Grow from a hatchling to a Titan, then beat the world's boss.
## One scene per world: picking a world saves the choice and reloads the scene with that world's look.
extends Node3D

const MAXLVL := 80
const MAXSIZE := 39.9
const TITAN_XP := 0.06
const WORLD_R := 360.0
# grass colour (hue, saturation, lightness) and how much grass each world has
const GRASS_LOOK := {"forest": [0.2, 0.35, 0.42, 1.0], "safari": [0.1, 0.55, 0.5, 1.1], "amazon": [0.27, 0.6, 0.3, 1.3],
	"desert": [0.1, 0.4, 0.55, 0.1], "ice": [0.6, 0.2, 0.85, 0.12], "throne": [0.27, 0.5, 0.32, 0.8]}
const TITLES := ["Hatchling", "Young", "Grown", "Big", "Huge", "Giant", "Legend", "Titan", "Colossus", "Monster", "Kaiju", "Forest King"]
const BODY := 1.9   # creature length per unit of size (same as the web game)

var LEVELS: Array[float] = []

# ---------- scene ----------
var W: Dictionary        # the world being played (from Data.WORLDS or Data.MAIN_STAGES)
var look: Dictionary
var terrain: Terrain
var nature: Nature
var player: Creature
var cam: Camera3D
var sun: DirectionalLight3D
var env: Environment
var rng := RandomNumberGenerator.new()

# ---------- game state ----------
var state := "menu"
var psize := 0.6
var lvl := 0
var hp := 100.0
var max_hp := 100.0
var lives := 3
var vel_y := 0.0
var on_ground := true
var jumps := 0
var bite_cd := 0.0
var inv := 0.0
var time_played := 0.0
var cam_yaw := 0.0
var cam_look := Vector3.ZERO
var mobs: Array = []
var pending_cards := 0
var pw := {}      # auto-powers: spikes, bolt, shock, venom
var bo := {}      # boosts: speed, hp, magnet, power, jump
var swarm_t := 3.0
var titan_said := false
var eaten := 0
var start_level := 1

# skills (3 per creature) and the equipped artifact
var skills: Array = []
var skill_cd := [0.0, 0.0, 0.0]
var fx := {}                   # skill -> seconds left
var slam := ""                 # what happens when we land: jump, pound, pounce
var leap_v := Vector3.ZERO     # pounce flight
var dash_hit: Array = []
var spin_t := 0.0
var tornados: Array = []       # [node, vel, life, hit times {mob: t}]
var flames: CPUParticles3D
var art := ""
var art_lv := 0
var art_k := 1.0
var art_kd := 1.0
var art_t := {}
var claw_n := 0
var ember_used := false
var feather_t := 0.0
var slowmo := 0.0
var chest: Node3D = null
var chest_r := ""
var chest_t := 40.0
var found: Array = []
var skill_btns: Array = []
var bag_list: VBoxContainer
var lab_skills: GridContainer
var lab_arts: GridContainer
var lab_info: Label
var lab_pick: Array = []
var lab_art := ""
var lbl_dust: Label
var podium: Node3D
var mode := "world"            # world, hunt
var bound_r := WORLD_R          # how far you can walk
var hunt := {}
var hunt_birds: Array = []
var lbl_goals: Label
var run := {}
var run_tiles: Array = []
var run_items: Array = []
var run_meshes := {}
var lane_btns: Array = []
var swipe_from := Vector2.ZERO
var swipe_idx := -1
var opp: Mob = null
var tiers_open := 1
var porb: Node3D = null       # the purple power orb
var porb_t := 0.0
var porb_wait := 4.0
var new_tier := ""
var new_tier_t := 0.0
var building := {}            # species being built in the background
var bat := {}
var home_arrows: HBoxContainer
var home_chips: HFlowContainer
var home_stats: HBoxContainer
var home_best: Label
var home_boss: Button
var lab_bar: HBoxContainer
var lab_tab := ""
var lab_tab_btns := {}
var lab_sub := "colours"
var lab_sub_btns := {}
var lab_list_a: GridContainer
var lab_list_b: GridContainer
var lab_info_a: VBoxContainer
var lab_design: VBoxContainer
var lab_stats_card: PanelContainer
var lab_stats_box: VBoxContainer
var lab_collect: VBoxContainer
var lab_detail: Label
var world_sub: Label
var radar: Control
var home_cards: Array = []
var hero_boss: TextureRect
var home_badges := {}
var home_plate: PanelContainer
var home_arrows_list: Array = []
var home_hint: Label
var home_cx := 0.74
var preview_sp := ""
var crit_head: Label
var crit_count: Label
var crit_bar: ProgressBar
var hurt_fx: TextureRect
var lowhp_fx: TextureRect
var lvl_pop: Label
var lunge := 0.0
var settings_shake := true
var chest_busy := false
var auto_hit := false
var trophy_sv: SubViewport
var hp_panel: PanelContainer
var mode_best := {}
var sub_box: PanelContainer
var goals_panel: PanelContainer
var _skill_style_cache := {}
var cards_sub: Label
var grass: Grass = null
var grass_n := 0
var life: Life = null
var dragging := false
var drag_moved := 0.0
var bag_info: Label
var bag_chests: HBoxContainer
var bag_grid: GridContainer
var bag_egg: Label
var bag_hatch: Button

# orbs
var orbs: Array = []           # [pos: Vector3, val: float, pull: bool, sp: float, t: float]
var orb_mm: MultiMesh
var orb_mmi: MultiMeshInstance3D

# powers
var spikes_node: Node3D
var spike_a := 0.0
var bolt_t := 0.5
var shock_t := 1.0
var venom_t := 0.0
var fire_t := 0.0
var fire_last := Vector3(1.0e9, 0, 0)
var fire_patches: Array = []
var _fire_mesh: PlaneMesh = null
var shots: Array = []          # [node, target, dmg, life]

# boss
var boss: Mob = null
var boss_len := 30.0
var boss_dead := false
var boss_warn: MeshInstance3D
var blades: Array = []         # [ring node, at, R, t]

# input
var joy_index := -1
var joy_origin := Vector2.ZERO
var joy_vec := Vector2.ZERO
var want_jump := false
var want_bite := false

# ui
var ui: CanvasLayer
var uroot: Control
var hud: Control
var lbl_level: Label
var lbl_sub: Label
var lbl_name: Label
var bar_hp: ProgressBar
var bar_xp: ProgressBar
var lbl_fps: Label
var lbl_say: Label
var lbl_lives: Label
var say_t := 0.0
var panels := {}               # name -> Control (only one shows at a time)
var cards_row: HBoxContainer
var cards_title: Label
var end_title: Label
var end_body: Label
var boss_panel: Control
var boss_name_lbl: Label
var boss_bar: ProgressBar
var pw_bar: Label
var joy_base: Panel
var joy_knob: Panel
var btn_jump: Button
var btn_bite: Button
var card_opts: Array = []
var lbl_stats: Label
var btn_quality: Button
var home_name: Label
var home_blurb: Label
var world_list: VBoxContainer
var crit_grid: GridContainer
var skin_row: HBoxContainer
var crit_info: Label
var pick_sp := ""

# graphics quality: 0 high, 1 medium, 2 low. "auto" starts on medium and steps down if the phone struggles
var quality_mode := "auto"
var q_level := 1
var fps_acc := 0.0
var fps_n := 0
var fps_wait := 4.0
var show_stats := false
var test_tools := false

# reuse creatures instead of building new ones (building them causes hitches)
var mob_pool := {}
var _ring_mesh: TorusMesh
var _burst_mesh: SphereMesh
var _venom_mesh: SphereMesh
var _burst_mats := {}
var _thumbs := {}

const CARDS := {
	"spikes": {"pw": true, "icon": "🌀", "name": "Spike Orbit", "max": 5},
	"venom": {"pw": true, "icon": "🟢", "name": "Venom Shots", "max": 5},
	"shock": {"pw": true, "icon": "💥", "name": "Shockwave", "max": 5},
	"bolt": {"pw": true, "icon": "⚡", "name": "Chain Lightning", "max": 5},
	"fire": {"pw": true, "icon": "🔥", "name": "Fire Trail", "max": 5},
	"speed": {"pw": false, "icon": "👟", "name": "Swift Feet", "max": 5},
	"hp": {"pw": false, "icon": "❤️", "name": "Big Heart", "max": 5},
	"magnet": {"pw": false, "icon": "🧲", "name": "Magnet", "max": 5},
	"power": {"pw": false, "icon": "💪", "name": "Power", "max": 5},
	"haste": {"pw": false, "icon": "⏩", "name": "Haste", "max": 5},
	"armor": {"pw": false, "icon": "🛡️", "name": "Armour", "max": 5},
	"jump": {"pw": false, "icon": "🦘", "name": "Extra Jump", "max": 2},
}

func card_desc(k: String, l: int) -> String:
	match k:
		"spikes": return "%d golden spikes spin around you and hurt anything they touch" % (1 + l)
		"bolt": return "Lightning jumps between %d enemies every %.1fs" % [2 + l, 3.1 - 0.2 * l]
		"shock": return "A blast knocks back everything near you every %.1fs" % (4.4 - 0.4 * l)
		"venom": return "Fire %d homing venom shots every %.1fs" % [1 + l / 2, 2.1 - 0.2 * l]
		"speed": return "+%d%% speed" % (8 * l)
		"hp": return "+%d%% max health" % (15 * l)
		"magnet": return "Pull in XP orbs from much further away"
		"power": return "All attacks do +%d%% damage" % (12 * l)
		"fire": return "Leave burning ground behind you for %.1fs" % (2.0 + 0.3 * l)
		"haste": return "Powers recharge %d%% faster" % (10 * l)
		"armor": return "Take %d%% less damage" % (7 * l)
		"jump": return "Double jump! Press jump again in the air" if l == 1 else "Triple jump!"
	return ""

# =====================================================================
func _ready() -> void:
	rng.randomize()
	var old30 := 0.6 * pow(40.0 / 0.6, 29.0 / 59.0)
	for n in MAXLVL:
		var s := 0.0
		if n == 0:
			s = 0.0
		elif n <= 29:
			s = 0.6 * pow(40.0 / 0.6, n / 59.0)
		else:
			s = old30 * pow(MAXSIZE / old30, float(n - 29) / float(MAXLVL - 30))
		LEVELS.append(s)
	LEVELS[MAXLVL - 1] = MAXSIZE
	Engine.max_fps = 60
	_load_settings()
	test_tools = Save.test_all
	var pend: Dictionary = Save.pending
	Save.pending = {}
	for a in OS.get_cmdline_user_args():
		if a.begins_with("world="):
			pend = {"world": a.substr(6)} if a.substr(6) != "throne" else {"mode": "throne", "stage": 3}
		if a.begins_with("mode="):
			pend = {"mode": a.substr(5)}
	if pend.get("mode", "") == "throne":
		W = Data.MAIN_STAGES[clampi(int(pend.get("stage", 1)) - 1, 0, 2)]
	elif pend.get("mode", "") == "hunt":
		mode = "hunt"
		W = Data.world("forest")
		bound_r = 27.0
	elif pend.get("mode", "") == "runner":
		mode = "runner"
		W = Data.world("forest")
	elif pend.get("mode", "") == "battle":
		mode = "battle"
		W = Data.world("forest")
		bound_r = 9.0
	else:
		W = Data.world(pend.get("world", "forest"))
	look = Data.LOOKS.get(W.get("look", W.key), Data.LOOKS.forest)
	_build_world()
	_build_ui()
	apply_quality()
	if "--autotest" in OS.get_cmdline_user_args():
		_autotest()
		return
	Sfx.music("menu" if not pend.has("mode") else ("boss" if W.get("main", false) else "world"))
	if pend.has("mode") and not "--autotest" in OS.get_cmdline_user_args():
		start_game(int(pend.get("start_level", 1)))
	elif not Save.has_starter():
		_show("starter")
	else:
		_show_home()

func _build_world() -> void:
	var we := WorldEnvironment.new()
	env = Environment.new()
	var sky := Sky.new()
	var skym := PanoramaSkyMaterial.new()
	skym.panorama = load(look.sky)
	sky.sky_material = skym
	env.background_mode = Environment.BG_SKY
	env.sky = sky
	env.ambient_light_source = Environment.AMBIENT_SOURCE_SKY
	env.ambient_light_energy = look.amb
	env.tonemap_exposure = 0.95
	env.adjustment_enabled = true
	env.adjustment_contrast = 1.08
	env.adjustment_saturation = 1.05
	env.tonemap_mode = Environment.TONE_MAPPER_ACES
	env.fog_enabled = true
	env.fog_mode = Environment.FOG_MODE_DEPTH
	env.fog_light_color = look.fog
	env.fog_depth_begin = 60.0
	env.fog_depth_end = 220.0
	env.fog_sky_affect = 0.0
	we.environment = env
	add_child(we)

	# a cool rim light from behind, like the web, so creatures and plants stand out
	var rim_l := DirectionalLight3D.new()
	rim_l.rotation_degrees = Vector3(-30, 145, 0)
	rim_l.light_color = Color("bfe8ff")
	rim_l.light_energy = 0.35
	rim_l.shadow_enabled = false
	rim_l.light_specular = 0.2
	add_child(rim_l)
	sun = DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-52, -35, 0)
	sun.light_energy = look.sun_e
	sun.light_color = look.sun
	sun.shadow_enabled = true
	sun.directional_shadow_mode = DirectionalLight3D.SHADOW_ORTHOGONAL
	sun.shadow_blur = 1.5
	add_child(sun)

	_ring_mesh = TorusMesh.new()
	_ring_mesh.inner_radius = 0.9
	_ring_mesh.outer_radius = 1.0
	_ring_mesh.rings = 32
	_ring_mesh.ring_segments = 6
	_burst_mesh = SphereMesh.new()
	_burst_mesh.radius = 0.08
	_burst_mesh.height = 0.16
	_burst_mesh.radial_segments = 4
	_burst_mesh.rings = 2
	_venom_mesh = SphereMesh.new()
	_venom_mesh.radius = 0.16
	_venom_mesh.height = 0.32
	_venom_mesh.radial_segments = 8
	_venom_mesh.rings = 4
	var vm := StandardMaterial3D.new()
	vm.albedo_color = Color(0.6, 1.0, 0.35)
	vm.emission_enabled = true
	vm.emission = Color(0.4, 0.9, 0.2)
	_venom_mesh.material = vm

	terrain = Terrain.new({"world": WORLD_R, "hunt": 30.0, "battle": 11.0, "runner": 1.0e6}[mode])
	if mode == "hunt" or mode == "battle":
		terrain.calm = 0.25
	elif mode == "runner":
		terrain.calm = 0.0
	if mode != "runner":
		terrain.build(load(look.ground), look.tint)
		add_child(terrain)
	nature = Nature.new()
	add_child(nature)
	var r2 := RandomNumberGenerator.new()
	r2.seed = 42
	var pack_key: String = "amazon" if W.key == "throne" else W.key
	if mode == "runner":
		pass
	elif mode == "hunt":
		nature.scatter_arena(terrain, r2, 28.0)
	elif mode == "battle":
		nature.scatter_arena(terrain, r2, 9.5, "res://assets/nature/forest/", false)
		# the arena: a gold ring on the ground, and a lime and a red circle under the two fighters' starting spots
		var gm := StandardMaterial3D.new()
		gm.albedo_color = Color("ffcf3f")
		gm.emission_enabled = true
		gm.emission = Color("ffb52e") * 0.5
		var tor := TorusMesh.new()
		tor.inner_radius = 8.6
		tor.outer_radius = 8.9
		tor.rings = 64
		tor.ring_segments = 6
		tor.material = gm
		var ar := MeshInstance3D.new()
		ar.mesh = tor
		ar.position.y = terrain.height(0, 0) + 0.04
		ar.scale.y = 0.3
		add_child(ar)
		for i in 2:
			var dm := StandardMaterial3D.new()
			dm.albedo_color = Color(0.56, 0.88, 0.29, 0.35) if i == 0 else Color(1, 0.35, 0.3, 0.35)
			dm.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
			dm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
			var cyl := CylinderMesh.new()
			cyl.top_radius = 1.4
			cyl.bottom_radius = 1.4
			cyl.height = 0.02
			cyl.material = dm
			var dmi := MeshInstance3D.new()
			dmi.mesh = cyl
			var zz := 4.0 if i == 0 else -4.0
			dmi.position = Vector3(0, terrain.height(0, zz) + 0.03, zz)
			add_child(dmi)
	elif pack_key == "forest":
		nature.scatter(terrain, r2)
		nature.scatter_near(terrain, r2, "res://assets/nature/forest/", "forest")
	else:
		nature.scatter(terrain, r2, "res://assets/nature/%s/" % pack_key, Data.PACKS[pack_key], 1.0, Data.EDGES[pack_key])
		nature.scatter_near(terrain, r2, "res://assets/nature/%s/" % pack_key, pack_key)

	# swaying grass around the player, like the web version
	if mode != "runner":
		var G: Array = GRASS_LOOK.get(W.key, GRASS_LOOK.forest)
		grass = Grass.new()
		var gopts := {"bound": WORLD_R - 4.0}
		if mode == "hunt":
			gopts = {"bound": 29.0}
		elif mode == "battle":
			gopts = {"bound": 12.0}
		grass_n = roundi(5000 * float(G[3]))
		grass.setup(terrain, grass_n, [G[0], G[1], G[2]], 16.0, gopts)
		add_child(grass)
		life = Life.new()
		add_child(life)
		var cold: bool = W.key == "ice"
		life.setup(terrain, 2 if cold else 6, [Color("ffd23a"), Color("ff8ac8"), Color("8ad0ff"), Color("ffffff"), Color("ff9a3a")])

	# the stone podium your creature stands on at home
	podium = Node3D.new()
	# like the web's showcase: a big rock, a flat stone top with a gold ring, and a few blue crystals
	var rock_mesh: Mesh = load("res://assets/nature/forest/baked/boulder.res")
	if rock_mesh:
		var rbb := rock_mesh.get_aabb()
		var rk := 2.3 / maxf(rbb.size.x, rbb.size.z)
		var rmi0 := MeshInstance3D.new()
		rmi0.mesh = rock_mesh
		rmi0.scale = Vector3(rk, 0.46 / rbb.size.y, rk)
		rmi0.position.y = -rbb.position.y * rmi0.scale.y - 0.05
		podium.add_child(rmi0)
	var slab := StandardMaterial3D.new()
	slab.albedo_color = Color(0.5, 0.52, 0.56)
	slab.roughness = 0.85
	var top := CylinderMesh.new()
	top.top_radius = 0.98
	top.bottom_radius = 1.05
	top.height = 0.1
	top.radial_segments = 24
	top.material = slab
	var tmi := MeshInstance3D.new()
	tmi.mesh = top
	tmi.position.y = 0.44
	podium.add_child(tmi)
	var gold := StandardMaterial3D.new()
	gold.albedo_color = Color("ffcf3f")
	gold.metallic = 0.7
	gold.roughness = 0.3
	gold.emission_enabled = true
	gold.emission = Color("ffb52e") * 0.25
	var ring := TorusMesh.new()
	ring.inner_radius = 0.93
	ring.outer_radius = 1.0
	ring.rings = 40
	ring.ring_segments = 8
	ring.material = gold
	var rmi := MeshInstance3D.new()
	rmi.mesh = ring
	rmi.position.y = 0.5
	podium.add_child(rmi)
	var crys: Mesh = load("res://assets/nature/forest/baked/glowing_blue_cluster.res")
	if crys:
		var cbb := crys.get_aabb()
		for i in 3:
			var a := float(i) / 3.0 * TAU + 0.6
			var cmi := MeshInstance3D.new()
			cmi.mesh = crys
			var ck := (0.32 + 0.08 * i) / cbb.size.y
			cmi.scale = Vector3.ONE * ck
			cmi.position = Vector3(cos(a) * 1.15, 0.05, sin(a) * 1.15)
			cmi.rotation.y = a
			podium.add_child(cmi)
	podium.visible = false
	add_child(podium)

	_make_player()

	cam = Camera3D.new()
	cam.fov = 55.0
	cam.near = 0.1
	cam.far = 400.0
	add_child(cam)
	# build the bugs once up front so the first swarm doesn't stutter
	for k in ["beetle", "spider", "hopper", "fly"]:
		for i in (14 if k == "beetle" or k == "spider" else 8):
			var m := Mob.new()
			add_child(m)
			m.setup_model("res://assets/bugs/%s.glb" % k, ["idle", "move", "fly"])
			m.kind = k
			m.visible = false
			m.set_anim(false)
			if not mob_pool.has(k):
				mob_pool[k] = []
			mob_pool[k].append(m)

	orb_mm = MultiMesh.new()
	orb_mm.transform_format = MultiMesh.TRANSFORM_3D
	var om := SphereMesh.new()
	om.radius = 0.3
	om.height = 0.6
	om.radial_segments = 8
	om.rings = 4
	var omat := StandardMaterial3D.new()
	omat.albedo_color = Color(0.35, 1.0, 0.82)
	omat.emission_enabled = true
	omat.emission = Color(0.2, 0.9, 0.7)
	omat.emission_energy_multiplier = 1.6
	om.material = omat
	orb_mm.mesh = om
	orb_mm.instance_count = 300
	orb_mm.visible_instance_count = 0
	orb_mmi = MultiMeshInstance3D.new()
	orb_mmi.multimesh = orb_mm
	orb_mmi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(orb_mmi)

	# red warning ring under the boss's next attack
	boss_warn = MeshInstance3D.new()
	boss_warn.mesh = _ring_mesh
	var wm := StandardMaterial3D.new()
	wm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	wm.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	wm.albedo_color = Color(1, 0.23, 0.16, 0.0)
	boss_warn.material_override = wm
	boss_warn.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(boss_warn)

func _make_player() -> void:
	var at := Vector3.ZERO
	var yaw := 0.0
	if player:
		at = player.position
		yaw = player.heading
		player.queue_free()
	player = Creature.new()
	add_child(player)
	if preview_sp != "":
		# a creature you haven't unlocked yet: shown as a dark mystery shape
		player.build(preview_sp, "")
		var dm := StandardMaterial3D.new()
		dm.albedo_color = Color(0.06, 0.08, 0.14)
		dm.roughness = 0.4
		dm.rim_enabled = true
		dm.rim = 0.8
		dm.rim_tint = 0.2
		var ms: Array = []
		player._meshes(player.model, ms)
		for mi in ms:
			mi.material_override = dm
	else:
		player.build(Save.active_species(), Save.active_skin())
		var LO := Save.loadout(player.species)
		player.apply_colors(LO.colors, LO)
	player.position = at
	player.heading = yaw
	player.rotation.y = yaw
	player.set_game_size(psize)
	player.blob.visible = q_level >= 1

# =====================================================================
# Starting and levels
func start_game(from_level := 1) -> void:
	start_level = from_level
	for m in mobs.duplicate():
		drop_mob(m)
	mobs.clear()
	orbs.clear()
	for s in shots:
		s[0].queue_free()
	shots.clear()
	_clear_boss()
	if spikes_node:
		spikes_node.queue_free()
		spikes_node = null
	pw = {}
	for f in fire_patches:
		f[0].queue_free()
	fire_patches = []
	fire_last = Vector3(1.0e9, 0, 0)
	bo = {}
	pending_cards = 0
	titan_said = false
	eaten = 0
	time_played = 0.0
	swarm_t = 3.0
	lives = 3
	boss_dead = false
	_setup_kit()
	if porb:
		porb.queue_free()
		porb = null
	porb_wait = 4.0
	tiers_open = 1
	for L in Data.ORB_LEVELS:
		if from_level > L:
			tiers_open += 1
	for i in tiers_open:
		_prebuild(Data.TIERS[i])
	boss_panel.visible = false
	lvl = from_level - 1
	psize = LEVELS[lvl] if lvl > 0 else 0.6
	if W.get("main", false):
		lvl = MAXLVL - 1
		psize = MAXSIZE
	if lvl > 0:
		# skipping ahead: hand out a random build for the levels skipped in Titan Mode
		var picks := maxi(0, lvl + 1 - 30) if not W.get("main", false) else 10
		for i in picks:
			var o := card_options(1)
			if o.size() > 0:
				apply_card(o[0][0])
	podium.visible = false
	player.position = Vector3(0, terrain.height(0, 0), 0)
	player.visible = true
	player.dead = false
	vel_y = 0.0
	cam_yaw = 0.0
	apply_size()
	hp = max_hp
	state = "play"
	_show("")
	hud.visible = true
	render_pw()
	if mode == "hunt":
		_hunt_start()
		return
	if mode == "runner":
		_run_start()
		return
	if mode == "battle":
		_bat_start()
		return
	if lvl >= MAXLVL - 1:
		get_tree().create_timer(2.5).timeout.connect(start_boss)
	if W.get("main", false):
		say("The %s awaits. Good luck!" % W.boss_name, 2.5)
	elif from_level == 1:
		say("Eat the small bugs to grow! Bite the bigger ones." if W.key == "forest" else "%s: grow to level 80 to face %s!" % [W.name, W.boss_name], 3.0)
	else:
		say("Level %d!" % from_level, 2.0)

func titan() -> bool:
	return lvl + 1 >= 30

func cam_zoom() -> float:
	return 1.45 + minf(0.75, maxf(0.0, lvl - 15) * 0.012)

func apply_size() -> void:
	player.set_game_size(psize)
	var om := max_hp
	max_hp = 100.0 * (1.0 + 0.15 * bo.get("hp", 0))
	hp = minf(max_hp, hp + (max_hp - om))

func player_speed() -> float:
	var m: float = 1.0 + 0.08 * bo.get("speed", 0)
	if art == "swift_feather":
		m *= 1.0 + 0.1 * art_k
	elif art == "mantis_crown":
		m *= 1.15 + (art_lv - 1) * 0.05
	if fx.has("dash"):
		m *= 2.6
	if fx.has("climb"):
		m *= 1.15
	return 4.2 * (0.55 + 0.45 * pow(psize, 0.88)) * 1.3 * m

func dmg_base() -> float:
	var m: float = 1.0 + 0.12 * bo.get("power", 0)
	if art == "thunder_fang":
		m *= 1.0 + 0.25 * art_k
	elif art == "mantis_crown":
		m *= 1.25 + (art_lv - 1) * 0.05
	return 9.0 * pow(psize, 1.25) * m

## Share of damage that gets through (armour, shells, charms).
func def_mul() -> float:
	var m := 1.0
	match art:
		"shell_charm": m *= 1.0 - 0.2 * art_kd
		"ancient_shell": m *= 1.0 - 0.4 * art_kd
		"mantis_crown": m *= 1.0 - (0.25 + (art_lv - 1) * 0.05)
	if fx.has("armour"):
		m *= 0.45
	m *= 1.0 - 0.07 * bo.get("armor", 0)
	if fx.has("shellspin"):
		m *= 0.5
	return maxf(0.2, m)

func cd_mul() -> float:
	if art == "sand_hourglass":
		return 1.0 / (1.0 + 0.25 * art_k)
	if art == "phoenix_feather":
		return 1.0 / (1.0 + 0.4 * art_kd)
	return 1.0

func grow(gain: float) -> void:
	var before := lvl
	psize = minf(MAXSIZE, psize + gain)
	while lvl + 1 < MAXLVL and LEVELS[lvl + 1] <= psize:
		lvl += 1
	apply_size()
	if lvl > before:
		ring(player.position, Color(1, 0.85, 0.3), psize * 2.5)
		ring(player.position, Color(1, 1, 1), psize * 1.4)
		burst(player.position + Vector3(0, psize * 0.6, 0), Color(1, 0.85, 0.3), 24, psize * 0.8)
		Sfx.play("levelup", -4.0, 0.0)
		var t_old: String = TITLES[mini(11, before * 12 / MAXLVL)]
		var t_new: String = TITLES[mini(11, lvl * 12 / MAXLVL)]
		if not titan() or t_new != t_old:
			_level_pop(lvl + 1, t_new if t_new != t_old else "")
		if t_new != t_old:
			shake(0.3)
		var fresh := Save.record_stat("world", lvl + 1)
		if fresh.size() > 0:
			var names: Array = []
			for sp in fresh:
				names.append(Data.SPECIES[sp].name)
			get_tree().create_timer(2.0).timeout.connect(func(): if state == "play": say("Unlocked: %s!" % ", ".join(names), 2.6))
		if lvl + 1 >= 30 and lvl + 1 < MAXLVL:
			pending_cards += lvl - maxi(before, 28)
		if lvl == MAXLVL - 1 and boss == null:
			say("You are a TITAN! Here comes the boss...", 3.0)
			get_tree().create_timer(3.0).timeout.connect(start_boss)
		elif not titan():
			player.act("happy")

# =====================================================================
func _process(dt: float) -> void:
	dt = minf(dt, 0.05)
	_hall_tick(dt)
	_feel_tick(dt)
	if grass and player:
		var gs := psize if state != "menu" else player.footprint() / 1.9
		var gr := minf(70.0, 15.0 + gs * 3.0)
		if mode == "hunt":
			gr = 26.0
		elif mode == "battle":
			gr = 17.0
		var gsc := minf(3.2 if mode == "world" else 1.3, 0.85 + gs * 0.14)
		if mode == "battle":
			gsc = 0.8
		grass.follow(player.position, gr, gsc, (2.2 if state == "menu" else 1.2) * gsc)
		if life:
			life.follow(player.position, gs, time_played if state != "menu" else Time.get_ticks_msec() * 0.001)
	var fps := Engine.get_frames_per_second()
	lbl_fps.text = "%d FPS" % fps
	if show_stats:
		lbl_stats.text = "%s | %s\n%s quality, %d%% res | %d draws | %dk tris" % [
			RenderingServer.get_current_rendering_method(), RenderingServer.get_video_adapter_name(),
			["High", "Medium", "Low"][q_level], int(get_viewport().scaling_3d_scale * 100.0),
			RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME),
			RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_PRIMITIVES_IN_FRAME) / 1000]
	if state == "play" and quality_mode == "auto" and q_level < 2:
		fps_wait -= dt
		if fps_wait <= 0.0:
			fps_acc += 1.0 / maxf(dt, 0.001)
			fps_n += 1
			if fps_n >= 240:
				if fps_acc / fps_n < 50.0:
					q_level += 1
					apply_quality()
				fps_acc = 0.0
				fps_n = 0
				fps_wait = 2.0
	if say_t > 0.0:
		say_t -= dt
		if say_t <= 0.0:
			lbl_say.visible = false
	if state == "play":
		_tick_play(dt)
	elif state != "cards":
		player.anim_tick(dt, false)
		if boss and state == "win":
			boss.anim_tick(dt, false)
	_update_camera(dt)
	want_jump = false
	want_bite = false

func _tick_play(dt: float) -> void:
	time_played += dt
	if mode == "runner":
		_run_tick(dt)
		return
	if pending_cards > 0 and boss == null:
		open_cards()
		return
	var s := psize
	# ---- movement ----
	var mv := joy_vec
	var kx := float(Input.is_key_pressed(KEY_D) or Input.is_key_pressed(KEY_RIGHT)) - float(Input.is_key_pressed(KEY_A) or Input.is_key_pressed(KEY_LEFT))
	var kz := float(Input.is_key_pressed(KEY_S) or Input.is_key_pressed(KEY_DOWN)) - float(Input.is_key_pressed(KEY_W) or Input.is_key_pressed(KEY_UP))
	if kx != 0.0 or kz != 0.0:
		mv = Vector2(kx, kz).normalized()
	var fwd := -cam.global_transform.basis.z
	fwd.y = 0
	fwd = fwd.normalized()
	var right := cam.global_transform.basis.x
	right.y = 0
	right = right.normalized()
	var dir := (fwd * -mv.y + right * mv.x)
	if fx.has("dash") and dir.length() < 0.1:
		dir = player.facing
	var moving := dir.length() > 0.08
	var sp := player_speed()
	if moving:
		player.position += dir.limit_length(1.0) * sp * dt
		player.face_towards(dir, dt, 12.0)
		cam_yaw = lerp_angle(cam_yaw, player.heading, dt * 1.6)
	if leap_v.length_squared() > 0.0:
		player.position += leap_v * dt
	if not fx.has("climb"):
		_collide_player()
	else:
		_keep_in_world()
	# ---- jump & gravity ----
	var g := 26.0 * pow(maxf(s, 0.5), 0.5) * (0.25 if fx.has("glide") and vel_y < 0.0 else 1.0)
	if want_jump:
		if on_ground or jumps < 1 + bo.get("jump", 0):
			if not on_ground:
				ring(player.position, Color(0.7, 0.95, 1.0), s * 1.2)
			vel_y = sqrt(2.0 * g * 1.3 * s * BODY) * (1.0 if on_ground else 0.9)
			on_ground = false
			jumps += 1
			player.act("jump")
			Sfx.play("jump")
	vel_y -= g * dt
	player.position.y += vel_y * dt
	var gy := terrain.height(player.position.x, player.position.z)
	if player.position.y <= gy:
		player.position.y = gy
		vel_y = 0.0
		if not on_ground and slam != "":
			_land_slam()
		on_ground = true
		jumps = 0
		leap_v = Vector3.ZERO
	if lunge > 0.0:
		lunge -= dt
		var lp := player.position + player.facing * s * BODY * 1.6 * dt
		if Vector2(lp.x, lp.z).length() < bound_r:
			player.position.x = lp.x
			player.position.z = lp.z
	player.anim_tick(dt, moving)
	_skills_tick(dt)
	if player.blob.visible:
		player.blob.position.y = (gy - player.position.y) / player.scale.y + 0.01 * player.base_len
	# ---- bite ----
	bite_cd -= dt
	inv -= dt
	if want_bite and bite_cd <= 0.0:
		bite_cd = 0.4
		player.act("attack")
		Sfx.play("bite")
		var reach := s * BODY * 0.6
		var landed := false
		for m in mobs.duplicate():
			if not m.alive:
				continue
			var d: Vector3 = m.position - player.position
			d.y = 0
			if d.length() < reach + m.radius and (d.length() < m.radius or d.normalized().dot(player.facing) > 0.3):
				_bite_hit(m)
				landed = true
				if m == boss or m.size > s * 0.9:
					shake(0.25)
					hit_stop(0.045)
		# a quick lunge forward, and a snap ring where your jaws are
		lunge = 0.14
		if landed:
			var jaw := player.position + player.facing * s * BODY * 0.45 + Vector3(0, s * 0.35, 0)
			burst(jaw, Color(1, 0.95, 0.8), 6, s * 0.3)
	hp = minf(max_hp, hp + dt * max_hp * (0.012 + (0.012 * art_k if art == "jungle_vine" else 0.0)))
	for i in 3:
		skill_cd[i] = maxf(0.0, skill_cd[i] - dt)
	_art_tick(dt)
	_chest_tick(dt)
	# ---- world ----
	if mode == "hunt":
		_hunt_tick(dt)
		_hud()
		return
	if mode == "battle":
		_bat_tick(dt)
		return
	if titan():
		if not titan_said:
			titan_said = true
			if not W.get("main", false):
				say("TITAN MODE! Pick a new power every level. Collect the glowing orbs to grow!", 3.5)
			var reg: Array = mobs.filter(func(m): return not m.swarm and not m.is_boss)
			reg.sort_custom(func(a, b): return a.position.distance_to(player.position) > b.position.distance_to(player.position))
			for i in maxi(0, reg.size() - 12):
				drop_mob(reg[i])
		_powers(dt)
		if boss == null:
			_swarm_tick(dt)
	_orbs_tick(dt)
	if boss == null and not W.get("main", false):
		_porb_tick(dt)
	_mobs_tick(dt)
	if boss:
		_boss_tick(dt)
	_blades_tick(dt)
	if hp <= 0.0:
		_die()
	_hud()

func _keep_in_world() -> void:
	var l := Vector2(player.position.x, player.position.z).length()
	var lim := bound_r - (10.0 if mode == "world" else 0.5)
	if l > lim:
		player.position.x *= lim / l
		player.position.z *= lim / l

func _collide_player() -> void:
	var pr := psize * BODY * 0.3
	for o in nature.obstacles:
		if psize * BODY > o.z * 7.0:
			continue
		var dx: float = player.position.x - o.x
		var dz: float = player.position.z - o.y
		var dd := sqrt(dx * dx + dz * dz)
		var mn: float = o.z + pr
		if dd < mn and dd > 0.001:
			player.position.x = o.x + dx / dd * mn
			player.position.z = o.y + dz / dd * mn
	var l := Vector2(player.position.x, player.position.z).length()
	var lim := bound_r - (10.0 if mode == "world" else 0.5)
	if l > lim:
		player.position.x *= lim / l
		player.position.z *= lim / l

func _update_camera(dt: float) -> void:
	var s := psize
	var z := cam_zoom()
	var dist := (3.0 + s * 2.6) * z
	var h := (1.3 + s * 1.7) * z
	# same framing as the web: aim a little above the creature so you see out to the horizon
	var focus := player.position + Vector3(0, (s - 1.0) * 0.35, 0)
	if boss and boss.alive and state == "play":
		focus = focus.lerp(boss.position + Vector3(0, boss_len * 0.2, 0), 0.3)
		dist *= 1.15
	var back := Vector3(sin(cam_yaw), 0, cos(cam_yaw))
	var target := focus - back * dist + Vector3(0, h, 0)
	if state == "menu":
		nature.set_fade(0.3, 0.8)
		# the home screen: your creature on its podium, on the right of the screen, slowly turning
		var f := player.footprint()
		if not dragging:
			player.rotation.y += dt * 0.35
		if lab_tab == "collect" and panels.collect.visible:
			var hy := terrain.height(0, 0)
			cam.global_position = Vector3(0, hy + 1.9, 5.7)
			cam.look_at(Vector3(0, hy + 1.35, -0.6), Vector3.UP)
			return
		# home: creature sits right of centre, above its name plate (as on the web)
		var vr := get_viewport().get_visible_rect().size
		var asp := vr.x / maxf(1.0, vr.y)
		# the camera looks off to the side so the creature lands at home_cx across the screen
		var hdist := f * (2.25 if lab_tab == "" else 2.1)
		var half_w := hdist * tan(deg_to_rad(cam.fov * 0.5)) * asp
		var side := -(home_cx - 0.5) * 2.0 * half_w if lab_tab == "" else -f * 0.05
		var lift := -f * 0.05 if lab_tab == "" else f * 0.1
		focus = player.position + Vector3(side, lift, 0)
		target = player.position + Vector3(side, f * 0.55 + lift, hdist)
		cam.global_position = target
		cam.look_at(focus, Vector3.UP)
		cam.far = 300.0
		return
	if mode == "runner" and state != "menu":
		var want := Vector3(player.position.x * 0.55, 3.4, player.position.z + 6.8)
		cam.global_position = cam.global_position.lerp(want, clampf(dt * 6.0, 0.0, 1.0))
		cam.look_at(Vector3(player.position.x * 0.6, 0.9, player.position.z - 5.0), Vector3.UP)
		return
	if mode == "battle" and opp and state != "menu":
		var mid := player.position.lerp(opp.position, 0.5)
		var sep := player.position.distance_to(opp.position)
		var want := mid + Vector3(sin(cam_yaw), 0, cos(cam_yaw)) * -(4.6 + sep * 0.5) + Vector3(0, 2.6 + sep * 0.18, 0)
		var wl := Vector2(want.x, want.z).length()
		if wl > bound_r + 5.0:
			want.x *= (bound_r + 5.0) / wl
			want.z *= (bound_r + 5.0) / wl
		cam.global_position = cam.global_position.lerp(want, clampf(dt * 4.0, 0.0, 1.0))
		cam.look_at(mid + Vector3(0, 0.8, 0), Vector3.UP)
		return
	# no more pulling the camera in when trees get close: anything between it and you fades away instead
	var tl := Vector2(target.x, target.z).length()
	if tl > WORLD_R + 20.0:
		var k := (WORLD_R + 20.0) / tl
		target.x *= k
		target.z *= k
	var gmin := terrain.height(target.x, target.z) + 1.0
	target.y = maxf(target.y, gmin)
	cam.global_position = cam.global_position.lerp(target, clampf(dt * 5.0, 0.0, 1.0))
	var cdist := cam.global_position.distance_to(player.position)
	nature.set_fade(cdist * 0.84, cdist * 1.02)
	cam_look = cam_look.lerp(focus + Vector3(0, 0.8, 0), clampf(dt * 7.0, 0.0, 1.0))
	cam.look_at(cam_look, Vector3.UP)
	cam.far = 260.0 + s * 26.0
	# fog distances from the web version: soft haze that hides the far world
	env.fog_depth_begin = lerpf(env.fog_depth_begin, (30.0 + s * 3.0) * z, clampf(dt * 2.0, 0.0, 1.0))
	env.fog_depth_end = lerpf(env.fog_depth_end, (120.0 + s * 11.0) * z, clampf(dt * 2.0, 0.0, 1.0))
	sun.directional_shadow_max_distance = 30.0 + s * 9.0

## Slide the camera in front of any tree, rock or mushroom it would otherwise sit inside.
func _keep_out_of_trees(focus: Vector3, target: Vector3) -> Vector3:
	var t := 1.0
	var span := target - focus
	for ci in nature.canopies.size():
		var c: Vector4 = nature.canopies[ci]
		var lo: float = nature.canopy_lo[ci]
		var trunk: float = nature.canopy_trunk[ci]
		var dx: float = target.x - c.x
		var dz: float = target.z - c.y
		var reach: float = span.length() + c.z
		if dx * dx + dz * dz > reach * reach:
			continue
		# walk along the line from the creature to the camera and stop before the first canopy
		for k in range(16, 0, -1):
			var f := k / 16.0
			if f >= t:
				continue
			var p := focus + span * f
			var ex: float = p.x - c.x
			var ez: float = p.z - c.y
			var d2: float = ex * ex + ez * ez
			# leaves start high up on the giant trees: under them is fine, only the trunk is in the way
			var in_leaves: bool = d2 < c.z * c.z and p.y < c.w and p.y > lo - 0.6
			var in_trunk: bool = d2 < trunk * trunk and p.y < c.w
			if in_leaves or in_trunk:
				t = maxf(0.25, f - 0.1)
	return focus + span * t

# =====================================================================
# Wild creatures
func spawn_mob(kind: String, size: float, pos: Vector3, swarm := false) -> Mob:
	var m: Mob
	if mob_pool.has(kind) and mob_pool[kind].size() > 0:
		m = mob_pool[kind].pop_back()
	else:
		m = Mob.new()
		add_child(m)
		if Data.SPECIES.has(kind):
			m.build(kind, _wild_skin(kind))
		else:
			m.setup_model("res://assets/bugs/%s.glb" % kind, ["idle", "move", "fly"])
	m.reset()
	m.blob.visible = q_level >= 1
	m.kind = kind
	m.swarm = swarm
	m.fly = kind == "fly"
	if m.S.size() > 0:
		m.set_game_size(size)
	else:
		m.set_size(size * BODY)
	m.size = size
	m.radius = size * BODY * 0.32
	m.max_hp = 14.0 * pow(size, 1.6) + 6.0
	if swarm:
		m.max_hp = dmg_base() / (1.0 + 0.12 * bo.get("power", 0)) * (1.1 + (lvl - 29) * 0.03) * rng.randf_range(0.85, 1.15)
	m.hp = m.max_hp
	m.speed = (2.6 if m.S.size() > 0 else 2.4 if kind == "spider" or kind == "beetle" else 2.6 if m.fly else 1.8) * (0.6 + 0.4 * sqrt(size))
	if swarm:
		m.speed = player_speed() * rng.randf_range(0.55, 0.68)
	m.danger = not swarm and size > psize * 0.95
	m.wander = rng.randf() * TAU
	m.position = pos
	m.position.y = terrain.height(pos.x, pos.z) + (size * 1.2 if m.fly else 0.0)
	if m.fly:
		m.play("fly")
	mobs.append(m)
	return m

# ---- the prey ladder: power orbs open bigger kinds of prey
func _pick_tier() -> Dictionary:
	var open: Array = Data.TIERS.slice(0, tiers_open)
	if open.size() == 1:
		return open[0]
	var w: Array = []
	var tot := 0.0
	for i in open.size():
		var x := 1.2 if i == 0 else (2.2 if open[i].key == new_tier and new_tier_t > 0.0 else 1.0)
		w.append(x)
		tot += x
	var r := rng.randf() * tot
	for i in open.size():
		r -= w[i]
		if r <= 0.0:
			return open[i]
	return open[open.size() - 1]

func _spawn_tier(tier: Dictionary, p: Vector3) -> void:
	var size := clampf(psize * rng.randf_range(tier.band[0], tier.band[1]), 0.12, 95.0)
	var kind: String = tier.key
	if tier.has("species"):
		var ready: Array = tier.species.filter(func(sp): return mob_pool.has(sp) and mob_pool[sp].size() > 0)
		if tier.key == "spider" and rng.randf() < 0.7:
			kind = "spider"
		elif ready.size() > 0:
			kind = ready[rng.randi() % ready.size()]
		else:
			tier = Data.TIERS[rng.randi() % mini(3, tiers_open)]
			kind = tier.key
			size = clampf(psize * rng.randf_range(tier.band[0], tier.band[1]), 0.12, 95.0)
	spawn_mob(kind, size, p)

func _wild_skin(sp: String) -> String:
	var S: Dictionary = Data.SPECIES[sp]
	if not S.has("skins"):
		return ""
	var ks: Array = S.skins.keys().filter(func(k): return not S.get("alt", {}).has(k))
	return ks[rng.randi() % ks.size()]

## Build a few of each creature in a tier, one per frame, so collecting an orb doesn't freeze the game.
func _prebuild(tier: Dictionary) -> void:
	if not tier.has("species"):
		return
	for sp in tier.species:
		if building.has(sp):
			continue
		building[sp] = true
		for i in 3:
			await get_tree().process_frame
			if not is_inside_tree():
				return
			var m := Mob.new()
			add_child(m)
			m.build(sp, _wild_skin(sp))
			m.kind = sp
			m.visible = false
			m.set_anim(false)
			if not mob_pool.has(sp):
				mob_pool[sp] = []
			mob_pool[sp].append(m)

func _porb_tick(dt: float) -> void:
	new_tier_t -= dt
	if porb == null:
		if tiers_open < Data.TIERS.size() and lvl + 1 >= Data.ORB_LEVELS[tiers_open - 1]:
			porb_wait -= dt
			if porb_wait <= 0.0:
				_make_porb()
		return
	porb_t -= dt
	var k := maxf(1.0, psize * 0.7)
	porb.get_child(0).position.y = (1.1 + sin(time_played * 2.4) * 0.15)
	porb.get_child(1).scale = Vector3.ONE * (1.0 + sin(time_played * 4.0) * 0.12)
	porb.get_child(1).position.y = porb.get_child(0).position.y
	var d := Vector2(player.position.x - porb.position.x, player.position.z - porb.position.z).length()
	if d < psize * BODY * 0.3 + 0.9 * k:
		burst(porb.position + Vector3(0, 1.1 * k, 0), Color(0.85, 0.69, 1.0), 60, k)
		Sfx.play("orb", 0.0, 0.0)
		ring(porb.position, Color(0.75, 0.54, 1.0), 5.0 * k)
		porb.queue_free()
		porb = null
		porb_wait = 4.0
		var tier: Dictionary = Data.TIERS[tiers_open]
		tiers_open += 1
		new_tier = tier.key
		new_tier_t = 40.0
		_prebuild(tier)
		player.act("happy")
		say("New creatures: %s!%s" % [tier.name, " Watch out, some are bigger than you!" if tier.band[1] > 1.3 else ""], 3.4)
		get_tree().create_timer(1.0).timeout.connect(func():
			if state == "play":
				for i in 5:
					var a := rng.randf() * TAU
					var dd := rng.randf_range(20.0 + psize * 3.5, 40.0 + psize * 7.0)
					_spawn_tier(tier, player.position + Vector3(cos(a) * dd, 0, sin(a) * dd)))
		return
	if porb_t <= 0.0:
		burst(porb.position + Vector3(0, 1.1 * k, 0), Color(0.75, 0.54, 1.0), 24, k)
		_place_porb()
		say("Too slow! The orb moved somewhere else.", 2.2)

func _make_porb() -> void:
	porb = Node3D.new()
	var core := MeshInstance3D.new()
	var cm := SphereMesh.new()
	cm.radius = 0.45
	cm.height = 0.9
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color(0.79, 0.63, 1.0)
	mat.emission_enabled = true
	mat.emission = Color(0.6, 0.3, 1.0)
	mat.emission_energy_multiplier = 1.6
	cm.material = mat
	core.mesh = cm
	porb.add_child(core)
	var halo := MeshInstance3D.new()
	var hm := SphereMesh.new()
	hm.radius = 1.1
	hm.height = 2.2
	var ham := StandardMaterial3D.new()
	ham.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	ham.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	ham.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	ham.albedo_color = Color(0.69, 0.48, 1.0, 0.18)
	hm.material = ham
	halo.mesh = hm
	halo.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	porb.add_child(halo)
	var beam := MeshInstance3D.new()
	var bm := CylinderMesh.new()
	bm.top_radius = 0.3
	bm.bottom_radius = 0.7
	bm.height = 60.0
	bm.cap_top = false
	bm.cap_bottom = false
	var bmat := StandardMaterial3D.new()
	bmat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	bmat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	bmat.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	bmat.cull_mode = BaseMaterial3D.CULL_DISABLED
	bmat.disable_fog = true
	bmat.albedo_color = Color(0.82, 0.63, 1.0, 0.42)
	bm.material = bmat
	beam.mesh = bm
	beam.position.y = 30.0
	beam.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	porb.add_child(beam)
	add_child(porb)
	_place_porb()
	say("A power orb appeared! Follow the purple light and grab it within a minute!", 3.2)

func _place_porb() -> void:
	var s := psize
	var at := Vector3.ZERO
	for k in 30:
		var a := rng.randf() * TAU
		var d := rng.randf_range(14.0, 26.0) * maxf(1.0, pow(s, 0.75))
		at = player.position + Vector3(cos(a) * d, 0, sin(a) * d)
		if Vector2(at.x, at.z).length() < WORLD_R - 20.0:
			break
	var l := Vector2(at.x, at.z).length()
	if l > WORLD_R - 20.0:
		at *= (WORLD_R - 20.0) / l
	at.y = terrain.height(at.x, at.z)
	porb.position = at
	porb.scale = Vector3.ONE * maxf(1.0, s * 0.7)
	porb_t = 60.0

func drop_mob(m: Mob) -> void:
	mobs.erase(m)
	if m == boss:
		return
	m.alive = false
	m.visible = false
	m.set_anim(false)
	if not mob_pool.has(m.kind):
		mob_pool[m.kind] = []
	mob_pool[m.kind].append(m)

func hit_mob(m: Mob, dmg: float) -> void:
	if not m.alive:
		return
	# numbers: big gold for your own hits on big things, small for automatic powers
	var top := m.position + Vector3(0, m.size * (0.5 if m.is_boss else 0.7), 0)
	if not auto_hit or randf() < 0.35:
		var crit := not auto_hit and dmg > dmg_base() * 1.8
		var shown := dmg * (0.4 if auto_hit and m == boss else 1.0) * (2.0 if m == boss and boss and boss.dizzy > 0.0 else 1.0)
		if m == opp:
			shown = dmg / pow(psize, 1.25)
		pop_num(top, _fmt(shown), Color("ffd447") if crit else (Color("ff8a5a") if (m.is_boss or m == opp) else Color.WHITE), crit or m.is_boss)
	if m == opp:
		_bat_hurt_opp(dmg)
		return
	if m == boss:
		_boss_hurt(dmg)
		return
	if m.hit(dmg):
		eat(m)

func eat(m: Mob) -> void:
	if mode == "hunt":
		_hunt_eat(m)
		return
	m.alive = false
	var gain := pow(m.size, 1.5) * 0.16 / sqrt(psize) * (0.3 if m.swarm else 1.0) * (1.0 + 0.2 * art_k if art == "lucky_clover" else 1.0)
	hp = minf(max_hp, hp + max_hp * (0.02 if m.swarm else 0.08))
	burst(m.position + Vector3(0, m.size * 0.5, 0), Color(0.72, 0.95, 0.3), 10, m.size)
	eaten += 1
	drop_mob(m)
	Sfx.play("eat", -6.0 if m.swarm else 0.0)
	if titan():
		drop_orb(m.position, gain * TITAN_XP)
	else:
		grow(gain)
		player.act("eat")

func _mobs_tick(dt: float) -> void:
	var s := psize
	var want := 12 if titan() else 32
	var reg := 0
	for m in mobs:
		if not m.swarm and m != boss:
			reg += 1
	if boss == null and reg < want:
		var a := rng.randf() * TAU
		var d := rng.randf_range(14.0 + s * 3.5, 34.0 + s * 6.0)
		var p := player.position + Vector3(cos(a) * d, 0, sin(a) * d)
		if Vector2(p.x, p.z).length() < WORLD_R - 15.0:
			_spawn_tier(_pick_tier(), p)
	var pr := s * BODY * 0.3
	for m in mobs.duplicate():
		if m == boss or not m.alive:
			continue
		var d: Vector3 = player.position - m.position
		d.y = 0
		var dist := d.length()
		if dist > (80.0 + s * 10.0) and not m.swarm:
			drop_mob(m)
			continue
		if m.swarm and dist > 70.0 + s * 7.0:
			drop_mob(m)
			continue
		m.stun -= dt
		m.atk -= dt
		var v := Vector3.ZERO
		if m.stun <= 0.0:
			var notice := (9.0 * s + 6.0) * (0.45 if art == "shadow_cloak" else 1.0)
			if fx.has("camo") or fx.has("burrow"):
				notice = 0.0
			if (m.swarm and not fx.has("camo") and not fx.has("burrow")) or (m.danger and dist < notice):
				v = d.normalized() * m.speed
			elif m.size < s * 0.8 and dist < 6.0 * s + 3.0:
				v = -d.normalized() * m.speed * 1.1
			else:
				m.wander += dt * rng.randf_range(-1.0, 1.0)
				v = Vector3(cos(m.wander), 0, sin(m.wander)) * m.speed * 0.45
		if m.knock.length_squared() > 0.01:
			v += m.knock
			m.knock *= pow(0.02, dt)
		if art == "bug_magnet" and not m.swarm and not m.danger and dist < 14.0 * s:
			v += d.normalized() * m.speed * 0.6 * art_k
		m.position += v * dt * (0.4 if slowmo > 0.0 else 1.0)
		var gy := terrain.height(m.position.x, m.position.z)
		m.position.y = gy + (m.size * 1.2 + sin(Time.get_ticks_msec() * 0.004 + m.wander) * 0.2 * m.size if m.fly else 0.0)
		m.face_towards(v, dt, 8.0)
		var seen: bool = cam.is_position_in_frustum(m.position + Vector3(0, m.size * 0.5, 0)) or dist < m.radius * 4.0
		m.set_anim(seen)
		if seen and not m.fly:
			m.anim_tick(dt, v.length() > 0.2)
		# contact
		if dist < pr + m.radius:
			if m.swarm or m.danger:
				if m.atk <= 0.0 and inv <= 0.0:
					m.atk = 0.9 if m.swarm else 1.1
					m.act("attack")
					hurt_player(0.065 if m.swarm else 0.12 * (m.size / s))
			elif m.size < s * 0.4:
				eat(m)

func hurt_player(frac: float) -> void:
	if inv > 0.0 or fx.has("burrow"):
		return
	hp -= max_hp * frac * def_mul()
	Sfx.play("hurt", -3.0)
	inv = 0.35
	player.act("hurt")
	shake(0.2 + frac * 2.5)
	if hurt_fx:
		hurt_fx.modulate.a = 1.0
		var tw := create_tween()
		tw.tween_property(hurt_fx, "modulate:a", 0.0, 0.5)

## Out of health: lose a life and come back, or the run ends.
func _die() -> void:
	if art == "phoenix_ember" and not ember_used and not boss_dead:
		ember_used = true
		hp = max_hp * minf(1.0, 0.6 * art_kd)
		inv = 3.0
		ring(player.position, Color(1, 0.48, 0.16), 4.0 + psize * 2.0)
		burst(player.position + Vector3(0, psize * 0.6, 0), Color(1, 0.48, 0.16), 50, psize)
		say("Phoenix Ember! You rise again!", 2.4)
		return
	if lives > 1:
		lives -= 1
		hp = max_hp
		inv = 3.0
		if boss and boss.alive:
			var a := cam_yaw
			player.position = boss.position - Vector3(sin(a), 0, cos(a)) * boss_len * 1.25
			player.position.y = terrain.height(player.position.x, player.position.z)
			say("%s got you! %d %s left" % [W.boss_name, lives, "lives" if lives > 1 else "life"], 2.4)
		else:
			say("Ouch! %d %s left" % [lives, "lives" if lives > 1 else "life"], 2.4)
		ring(player.position, Color.WHITE, 3.0 + psize * 2.0)
		return
	lives = 0
	_end(false)

# =====================================================================
# Titan Mode: swarms, orbs, powers, cards
func _swarm_tick(dt: float) -> void:
	swarm_t -= dt
	var cur := 0
	for m in mobs:
		if m.swarm:
			cur += 1
	var cap := 36 if q_level < 2 else 26
	if swarm_t > 0.0 or cur >= cap:
		return
	var L := lvl + 1
	swarm_t = rng.randf_range(5.0, 8.0) * (0.8 if L > 60 else 1.0)
	var n := mini(cap - cur, 5 + (L - 30) / 6)
	var a0 := rng.randf() * TAU
	var dist := 16.0 + psize * 2.2
	for i in n:
		var a := a0 + rng.randf_range(-0.5, 0.5)
		var d := dist * rng.randf_range(0.9, 1.2)
		var p := player.position + Vector3(cos(a) * d, 0, sin(a) * d)
		var l := Vector2(p.x, p.z).length()
		if l > WORLD_R - 12.0:
			p *= (WORLD_R - 12.0) / l
		spawn_mob("beetle" if rng.randf() < 0.5 else "spider", psize * rng.randf_range(0.42, 0.52), p, true)
	if cur == 0 and L < 34:
		say("A swarm is coming! Your powers will fight back.", 2.0)

func drop_orb(pos: Vector3, val: float) -> void:
	if orbs.size() >= 290:
		orbs[0][1] += val
		return
	var p := pos + Vector3(rng.randf_range(-0.3, 0.3), 0, rng.randf_range(-0.3, 0.3)) * psize
	orbs.append([p, val, false, 0.0, rng.randf() * 6.0])

func _orbs_tick(dt: float) -> void:
	var s := psize
	var mag: float = (s * BODY * 0.3 * 3.0 + s * (1.5 + 1.2 * bo.get("magnet", 0))) * (1.0 + 0.5 * art_k if art == "bug_magnet" else 1.0)
	var got := 0.0
	var keep: Array = []
	var center := player.position + Vector3(0, s * 0.5, 0)
	for o in orbs:
		o[4] += dt
		var p: Vector3 = o[0]
		var dxz := Vector2(player.position.x - p.x, player.position.z - p.z).length()
		if dxz < mag:
			o[2] = true
		if o[2]:
			var to := center - p
			o[3] = maxf(o[3], 4.0 * s) + dt * 30.0 * s
			if to.length() < s * 0.6 or to.length() < o[3] * dt:
				got += o[1]
				continue
			o[0] = p + to.normalized() * o[3] * dt
		else:
			o[0].y = terrain.height(p.x, p.z) + (0.4 + 0.15 * sin(o[4] * 3.0)) * s
		keep.append(o)
	orbs = keep
	orb_mm.visible_instance_count = orbs.size()
	for i in orbs.size():
		var big: bool = orbs[i][1] > s * 0.004
		var sc := s * (0.55 if big else 0.38)
		orb_mm.set_instance_transform(i, Transform3D(Basis(Vector3.UP, orbs[i][4] * 2.0).scaled(Vector3.ONE * sc), orbs[i][0]))
	if got > 0.0 and not W.get("main", false):
		grow(got)

func card_options(n: int) -> Array:
	var all: Array = []
	for k in CARDS:
		var cur: int = pw.get(k, 0) if CARDS[k].pw else bo.get(k, 0)
		if cur < CARDS[k].max:
			all.append(k)
	all.shuffle()
	if pw.is_empty():
		for k in all:
			if CARDS[k].pw:
				all.erase(k)
				all.push_front(k)
				break
	var out: Array = []
	for i in mini(n, all.size()):
		var k: String = all[i]
		var cur: int = pw.get(k, 0) if CARDS[k].pw else bo.get(k, 0)
		out.append([k, cur + 1])
	return out

func apply_card(k: String) -> void:
	if CARDS[k].pw:
		pw[k] = pw.get(k, 0) + 1
	else:
		bo[k] = bo.get(k, 0) + 1
	apply_size()

func open_cards() -> void:
	_joy_reset()
	card_opts = card_options(3)
	if card_opts.is_empty():
		pending_cards = 0
		return
	state = "cards"
	lbl_say.visible = false
	cards_title.text = "⚡ LEVEL %d!" % (lvl + 1)
	cards_sub.text = "Pick a power%s" % ("" if pending_cards <= 1 else " (%d to pick)" % pending_cards)
	for c in cards_row.get_children():
		c.queue_free()
	for i in card_opts.size():
		var k: String = card_opts[i][0]
		var l: int = card_opts[i][1]
		var C: Dictionary = CARDS[k]
		var col := UIS.ORANGE if C.pw else Color("4ab8ff")
		var bg := Color(0.2, 0.15, 0.06, 0.95) if C.pw else Color(0.05, 0.2, 0.24, 0.95)
		var b := Button.new()
		b.focus_mode = Control.FOCUS_NONE
		b.custom_minimum_size = Vector2(400, 290)
		b.add_theme_stylebox_override("normal", UIS.glow(bg, col, 5, 32))
		b.add_theme_stylebox_override("hover", UIS.glow(bg.lightened(0.08), col, 5, 32))
		b.add_theme_stylebox_override("pressed", UIS.glow(bg.lightened(0.15), col, 6, 32))
		b.add_theme_stylebox_override("focus", StyleBoxEmpty.new())
		b.pressed.connect(pick_card.bind(i))
		var kn := UIS.label(str(i + 1), 18, UIS.MUTED)
		kn.position = Vector2(16, 10)
		kn.mouse_filter = Control.MOUSE_FILTER_IGNORE
		b.add_child(kn)
		var v := UIS.vbox(4)
		v.set_anchors_preset(Control.PRESET_FULL_RECT)
		v.offset_left = 12
		v.offset_right = -12
		v.offset_top = 12
		v.offset_bottom = -12
		v.alignment = BoxContainer.ALIGNMENT_CENTER
		v.mouse_filter = Control.MOUSE_FILTER_IGNORE
		b.add_child(v)
		for it in [[C.icon, 60, false], [C.name, 28, true]]:
			var lb := UIS.label(it[0], it[1], Color.WHITE, it[2])
			lb.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
			v.add_child(lb)
		var chip := UIS.chip("NEW" if l == 1 else "LEVEL %d" % l, col)
		(chip.get_child(0) as Label).add_theme_font_size_override("font_size", 18)
		chip.add_theme_stylebox_override("panel", UIS.box(col, col, 0, 10, 2))
		(chip.get_child(0) as Label).add_theme_color_override("font_color", UIS.DARK_TEXT)
		chip.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
		v.add_child(chip)
		var d := UIS.label(card_desc(k, l), 20, Color("d8e8d8"))
		d.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		d.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		v.add_child(d)
		var cat := UIS.heading("Auto-power" if C.pw else "Boost", col, 17)
		cat.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		v.add_child(cat)
		cards_row.add_child(b)
	_show("cards")

func pick_card(i: int) -> void:
	if state != "cards" or i >= card_opts.size():
		return
	var k: String = card_opts[i][0]
	Sfx.play("ding", -3.0, 0.0)
	apply_card(k)
	render_pw()
	_show("")
	hud.visible = true
	pending_cards = maxi(0, pending_cards - 1)
	state = "play"
	say("%s!" % CARDS[k].name, 1.2)
	ring(player.position, Color(1, 0.6, 0.2) if CARDS[k].pw else Color(0.3, 0.7, 1), psize * 3.0)

func render_pw() -> void:
	var parts: Array = []
	for k in pw:
		parts.append("%s %d" % [CARDS[k].icon, pw[k]])
	for k in bo:
		parts.append("%s %d" % [CARDS[k].icon, bo[k]])
	pw_bar.text = "  ".join(parts)

## Fire Trail: burning patches behind you that hurt anything standing in them.
func _fire_trail(dt: float, s: float, B: float) -> void:
	if pw.has("fire"):
		fire_t -= dt
		var moved := fire_last.x > 1.0e8 or Vector2(player.position.x - fire_last.x, player.position.z - fire_last.z).length() > s * BODY * 0.3 * 0.9
		if fire_t <= 0.0 and moved and fire_patches.size() < 40:
			fire_t = 0.15
			fire_last = player.position
			if _fire_mesh == null:
				var pm := PlaneMesh.new()
				pm.size = Vector2(2, 2)
				var fm := StandardMaterial3D.new()
				fm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
				fm.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
				fm.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
				fm.albedo_color = Color(1.0, 0.25, 0.0, 0.45)
				var gt := GradientTexture2D.new()
				var gr := Gradient.new()
				gr.set_color(0, Color(1, 0.8, 0.3, 1))
				gr.set_color(1, Color(1, 0.2, 0, 0))
				gt.gradient = gr
				gt.fill = GradientTexture2D.FILL_RADIAL
				gt.fill_from = Vector2(0.5, 0.5)
				gt.fill_to = Vector2(1.0, 0.5)
				fm.albedo_texture = gt
				fm.no_depth_test = false
				pm.material = fm
				_fire_mesh = pm
			var o := MeshInstance3D.new()
			o.mesh = _fire_mesh
			o.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			var r := s * BODY * 0.3 * 1.2 + 0.3 * s
			o.scale = Vector3(r, 1, r)
			add_child(o)
			o.global_position = Vector3(player.position.x, terrain.height(player.position.x, player.position.z) + 0.05 * s, player.position.z)
			var life: float = 2.0 + 0.3 * pw.fire
			fire_patches.append([o, life, 0.0, life])
	var keep: Array = []
	for f in fire_patches:
		f[1] -= dt
		var o: MeshInstance3D = f[0]
		if f[1] <= 0.0:
			o.queue_free()
			continue
		o.transparency = 1.0 - clampf(f[1] / 0.5, 0.0, 1.0) * (0.85 + 0.15 * sin(time_played * 20.0 + f[3]))
		f[2] -= dt
		if f[2] <= 0.0:
			f[2] = 0.4
			var R: float = o.scale.x
			for m in mobs.duplicate():
				if m.alive and Vector2(m.position.x - o.position.x, m.position.z - o.position.z).length() < R + m.radius * 0.6:
					hit_mob(m, B * (0.14 + 0.05 * pw.get("fire", 1)))
		keep.append(f)
	fire_patches = keep

func _nearest(from: Vector3, r: float, skip: Array) -> Mob:
	var best: Mob = null
	var bd := r
	for m in mobs:
		if not m.alive or m in skip:
			continue
		var d: float = m.position.distance_to(from) - m.radius
		if d < bd:
			bd = d
			best = m
	return best

func _powers(dt: float) -> void:
	auto_hit = true
	_powers_inner(dt)
	auto_hit = false

func _powers_inner(dt: float) -> void:
	var s := psize
	var B := dmg_base()
	var haste: float = 1.0 - 0.1 * bo.get("haste", 0)
	_fire_trail(dt, s, B)
	var center := player.position + Vector3(0, s * 0.5, 0)
	# spike orbit
	if pw.has("spikes"):
		var n: int = 1 + pw.spikes
		if spikes_node == null or spikes_node.get_child_count() != n:
			if spikes_node:
				spikes_node.queue_free()
			spikes_node = Node3D.new()
			add_child(spikes_node)
			var cone := CylinderMesh.new()
			cone.top_radius = 0.0
			cone.bottom_radius = 0.14
			cone.height = 0.55
			cone.radial_segments = 6
			var mat := StandardMaterial3D.new()
			mat.albedo_color = Color(1.0, 0.82, 0.35)
			mat.metallic = 0.5
			mat.emission_enabled = true
			mat.emission = Color(0.7, 0.45, 0.05)
			cone.material = mat
			for i in n:
				var mi := MeshInstance3D.new()
				mi.mesh = cone
				mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
				spikes_node.add_child(mi)
		spike_a += dt * (2.4 + 0.25 * pw.spikes)
		var R: float = s * BODY * 0.3 * 1.6 + 0.35 * s
		spikes_node.position = center
		var i := 0
		for c in spikes_node.get_children():
			var a := spike_a + float(i) / n * TAU
			c.position = Vector3(cos(a) * R, 0, sin(a) * R)
			c.scale = Vector3.ONE * s * 0.6
			c.rotation = Vector3(0, -a, -PI / 2)
			i += 1
			for m in mobs.duplicate():
				if not m.alive or m.spike_t > time_played:
					continue
				if m.position.distance_to(c.global_position) < m.radius + 0.35 * s + (m.radius * 0.3 if m == boss else 0.0):
					m.spike_t = time_played + 0.45
					hit_mob(m, B * (0.4 + 0.1 * pw.spikes))
	# chain lightning
	if pw.has("bolt"):
		bolt_t -= dt
		if bolt_t <= 0.0:
			bolt_t = (3.1 - 0.2 * pw.bolt) * haste
			var hit_list: Array = []
			var from := center
			var pts: Array = [from]
			for i in 2 + pw.bolt:
				var t := _nearest(from, (7.0 if i > 0 else 13.0) * s, hit_list)
				if t == null:
					break
				hit_list.append(t)
				var th: float = boss_len * 0.3 if t == boss else t.size
				var tp: Vector3 = t.position + Vector3(0, th * 0.5, 0)
				for j in range(1, 4):
					var q := from.lerp(tp, j / 4.0)
					q += Vector3(rng.randf_range(-0.4, 0.4), rng.randf_range(-0.3, 0.3), rng.randf_range(-0.4, 0.4)) * s
					pts.append(q)
				pts.append(tp)
				hit_mob(t, B * (0.55 + 0.1 * pw.bolt))
				if t != boss and is_instance_valid(t):
					t.stun = maxf(t.stun, 0.4)
				from = tp
			if pts.size() > 1:
				_lightning(pts, s)
	# shockwave
	if pw.has("shock"):
		shock_t -= dt
		if shock_t <= 0.0:
			shock_t = (4.4 - 0.4 * pw.shock) * haste
			var R: float = s * BODY * 0.3 * (3.0 + 0.6 * pw.shock) + 0.8 * s
			ring(player.position, Color(1, 0.9, 0.55), R)
			for m in mobs.duplicate():
				if m.alive and m.position.distance_to(player.position) < R + m.radius:
					hit_mob(m, B * (0.65 + 0.15 * pw.shock))
					if m != boss and is_instance_valid(m):
						var kd: Vector3 = m.position - player.position
						kd.y = 0
						m.knock = kd.normalized() * (6.0 + pw.shock) * sqrt(s)
	# venom shots
	if pw.has("venom"):
		venom_t -= dt
		if venom_t <= 0.0:
			venom_t = (2.1 - 0.2 * pw.venom) * haste
			var used: Array = []
			for i in 1 + pw.venom / 2:
				var t := _nearest(player.position, 16.0 * s, used)
				if t == null:
					break
				used.append(t)
				var ball := MeshInstance3D.new()
				ball.mesh = _venom_mesh
				ball.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
				ball.scale = Vector3.ONE * s
				add_child(ball)
				ball.global_position = center
				shots.append([ball, t, B * (0.8 + 0.12 * pw.venom), 3.0])


# =====================================================================
# Bosses: the same moves as the web game (bite up close, a bark shockwave you jump over,
# a charge from phase 2 that leaves them dizzy), plus the Mantis King's own moves.
func start_boss() -> void:
	if boss or state != "play":
		return
	shake(0.6)
	for m in mobs.duplicate():
		drop_mob(m)
	orbs.clear()
	boss = Mob.new()
	add_child(boss)
	boss.build(W.boss, W.get("skin", ""))
	boss.is_boss = true
	boss.kind = W.boss
	boss.name_txt = W.boss_name
	# the boss is about one and a half times your footprint
	boss_len = maxf(30.0, player.footprint() * 1.6)
	boss.set_footprint(boss_len)
	boss.size = boss_len
	boss.radius = boss_len * 0.32
	# tougher than the web: about 2.2x the health, so a boss is a real fight even with a full set of powers
	boss.max_hp = dmg_base() * 48.0 * W.hp * 2.2
	boss.hp = boss.max_hp
	var a := cam_yaw + PI * 0.5
	boss.position = player.position + Vector3(sin(a), 0, cos(a)) * (boss_len * 1.2)
	if Vector2(boss.position.x, boss.position.z).length() > WORLD_R - boss_len * 0.6:
		boss.position = player.position - Vector3(sin(a), 0, cos(a)) * (boss_len * 1.2)
	boss.position.y = terrain.height(boss.position.x, boss.position.z)
	boss.face_towards(player.position - boss.position, 1.0, 100.0)
	boss.blob.visible = q_level >= 1
	boss.speed = player_speed() * 0.92
	mobs.append(boss)
	boss.cd = 1.5
	boss.bark_t = 5.0
	boss.charge_t = 12.0
	boss.phase = 3 if W.get("angry", false) else 1
	boss.act("react")
	ring(boss.position, Color(1, 0.35, 0.23), boss_len * 1.2)
	burst(boss.position + Vector3(0, boss_len * 0.3, 0), Color.WHITE, 40, boss_len * 0.2)
	boss_name_lbl.text = "%s  -  %s" % [W.boss_name.to_upper(), W.boss_title]
	boss_panel.visible = true
	say("BOSS: %s!" % W.boss_name.to_upper(), 3.0)
	Sfx.play("roar", 2.0, 0.0)
	Sfx.music("boss")

func _clear_boss() -> void:
	if boss:
		mobs.erase(boss)
		boss.queue_free()
		boss = null
	for b in blades:
		b[0].queue_free()
	blades.clear()
	if boss_warn:
		(boss_warn.material_override as StandardMaterial3D).albedo_color.a = 0.0

func _boss_tick(dt: float) -> void:
	var m := boss
	if boss_dead:
		m.anim_tick(dt, false)
		return
	var L := boss_len
	var d: Vector3 = player.position - m.position
	d.y = 0
	var dist := d.length()
	var frac := m.hp / m.max_hp
	var ph := 3 if W.get("angry", false) else (3 if frac < 0.33 else 2 if frac < 0.66 else 1)
	if ph > m.phase:
		m.phase = ph
		say("%s is getting mad!" % m.name_txt if ph == 2 else "%s is FURIOUS!" % m.name_txt, 1.8)
		m.act("react")
	var spd: float = player_speed() * (1.05 if ph == 3 else 0.92 if ph == 2 else 0.8) * float(W.spd)
	m.cd -= dt
	m.bark_t -= dt
	m.charge_t -= dt
	var v := Vector3.ZERO
	var reach := m.radius + psize * BODY * 0.3 + L * 0.12
	if m.wind > 0.0:
		m.wind -= dt
		m.face_towards(m.charge_dir, dt, 8.0)
		if m.wind <= 0.0:
			m.charge = 1.1
	elif m.charge > 0.0:
		m.charge -= dt
		v = m.charge_dir * spd * 2.6
		if dist < reach and m.cd <= 0.0:
			m.cd = 1.0
			_boss_hit_player(0.16)
		if m.charge <= 0.0:
			m.dizzy = 2.2
			say("%s is dizzy! Hit now for double damage!" % m.name_txt, 1.4)
			burst(m.position + Vector3(0, L * 0.5, 0), Color(1, 0.95, 0.4), 18, L * 0.25)
	elif m.dizzy > 0.0:
		m.dizzy -= dt
	elif W.get("main", false) and _mantis_tick(m, dt, d, dist, reach, ph):
		pass
	else:
		if dist > reach * 0.85:
			v = d.normalized() * spd
		if dist < reach and m.cd <= 0.0:
			m.cd = 0.85 if ph == 3 else (1.1 if ph == 2 else 1.35)
			m.warn_t = 0.5
			m.warn_r = reach * 1.15
			m.warn_at = m.position
			m.act("attack")
			get_tree().create_timer(0.45).timeout.connect(_boss_bite.bind(m, reach))
		if m.bark_t <= 0.0:
			m.bark_t = 3.6 if ph == 3 else 5.0 if ph == 2 else 6.5
			m.warn_t = 0.45
			m.warn_r = L * 1.5
			m.warn_at = m.position
			m.act("react")
			say("%s Jump!" % W.shout, 0.8)
			get_tree().create_timer(0.3).timeout.connect(_boss_bark.bind(m))
		if ph >= 2 and m.charge_t <= 0.0 and dist > reach * 1.5:
			m.charge_t = 5.5 if ph == 3 else 8.0
			m.wind = 0.7
			m.charge_dir = d.normalized()
			m.warn_t = 0.7
			m.warn_r = m.radius * 1.6
			m.warn_at = m.position
			m.act("react")
			say("%s is charging! Jump aside!" % m.name_txt, 1.2)
	if v.length_squared() > 0.01:
		m.position += v * dt * (0.4 if slowmo > 0.0 else 1.0)
		if m.charge <= 0.0:
			m.face_towards(v, dt, 6.0)
	elif dist > 1.0 and m.dizzy <= 0.0 and m.wind <= 0.0:
		m.face_towards(d, dt, 4.0)
	var l := Vector2(m.position.x, m.position.z).length()
	if l > WORLD_R - L * 0.6:
		m.position.x *= (WORLD_R - L * 0.6) / l
		m.position.z *= (WORLD_R - L * 0.6) / l
	m.position.y = terrain.height(m.position.x, m.position.z)
	m.anim_tick(dt, v.length() > 0.1)
	# warning ring
	m.warn_t = maxf(0.0, m.warn_t - dt)
	var on := m.warn_t > 0.0 or m.wind > 0.0
	var wp: Vector3 = m.leap.to if m.leap.size() > 0 else (m.position if m.wind > 0.0 else m.warn_at)
	boss_warn.position = Vector3(wp.x, terrain.height(wp.x, wp.z) + 0.3, wp.z)
	var wr: float = m.warn_r if m.warn_r > 0.0 else reach
	boss_warn.scale = Vector3(wr, wr * 0.3, wr)
	(boss_warn.material_override as StandardMaterial3D).albedo_color.a = (0.45 + 0.4 * sin(time_played * 30.0)) if on else 0.0
	# you can't walk through the boss
	if dist < m.radius + psize * BODY * 0.18 and dist > 0.01:
		player.position += d.normalized() * (m.radius + psize * BODY * 0.18 - dist)
	boss_bar.value = frac * 100.0

func _boss_bite(m: Mob, reach: float) -> void:
	if boss != m or boss_dead or state != "play":
		return
	var dd: Vector3 = player.position - m.position
	dd.y = 0
	if dd.length() < reach * 1.15:
		_boss_hit_player(0.12)

func _boss_bark(m: Mob) -> void:
	if boss != m or boss_dead or state != "play":
		return
	ring(m.position, Color(1, 0.94, 0.63), boss_len * 1.5)
	shake(0.35)
	var dd: Vector3 = player.position - m.position
	dd.y = 0
	if dd.length() < boss_len * 1.5 and on_ground:
		_boss_hit_player(0.08)

func _boss_slash(m: Mob, reach: float, f: float) -> void:
	if boss != m or boss_dead or state != "play":
		return
	var dd: Vector3 = player.position - m.position
	dd.y = 0
	if dd.length() < reach * 1.2:
		_boss_hit_player(f)

## The Mantis King's own moves: a slash combo up close, a leap strike, and blades that burst from the ground.
func _mantis_tick(m: Mob, dt: float, d: Vector3, dist: float, reach: float, ph: int) -> bool:
	var L := boss_len
	var tp: float = W.get("tempo", 1.0)
	if m.leap_t < 0.0 and m.sum_t < 0.0:
		m.leap_t = 6.0 / tp
		m.sum_t = 9.0 / tp
	m.leap_t -= dt
	m.sum_t -= dt
	if m.leap.size() > 0:
		var lp := m.leap
		lp.t += dt
		var k := clampf((lp.t - 0.35) / 1.05, 0.0, 1.0)
		m.position.x = lerpf(lp.from.x, lp.to.x, k)
		m.position.z = lerpf(lp.from.z, lp.to.z, k)
		if k >= 1.0 and not lp.hit:
			lp.hit = true
			ring(lp.to, Color(0.48, 0.85, 0.31), L * 0.9)
			ring(lp.to, Color(1, 0.78, 0.23), L * 0.6)
			burst(lp.to + Vector3(0, 1, 0), Color(0.6, 0.88, 0.44), 30, L * 0.2)
			var dd: Vector3 = player.position - m.position
			dd.y = 0
			if dd.length() < L * 0.9 and on_ground:
				_boss_hit_player(0.15)
		if lp.t > 1.9:
			m.leap = {}
		return true
	if m.busy > 0.0:
		m.busy -= dt
		return true
	if ph >= 2 and m.leap_t <= 0.0 and dist > reach:
		m.leap_t = (6.0 if ph == 3 else 8.0) / tp
		m.leap = {"from": m.position, "to": Vector3(player.position.x, 0, player.position.z), "t": 0.0, "hit": false}
		m.warn_t = 1.4
		m.warn_r = L * 0.9
		m.face_towards(d, 1.0, 100.0)
		m.act("leap" if m.has_clip("leap") else "attack")
		say("The Mantis King leaps! Jump or run!", 1.1)
		return true
	if m.sum_t <= 0.0:
		m.sum_t = (8.0 if ph == 3 else 11.0) / tp
		m.busy = 1.2 / sqrt(tp)
		m.act("summon" if m.has_clip("summon") else "react")
		say("Blades from the ground! Move!", 1.1)
		var n: int = (5 if ph == 3 else 3) + int(W.get("stage", 1)) - 1
		for i in n:
			var a := rng.randf() * TAU
			var r := 0.0 if i == 0 else rng.randf_range(2.0, 6.0) * psize * 0.35
			var at := player.position + Vector3(cos(a) * r, 0, sin(a) * r)
			at.y = terrain.height(at.x, at.z)
			var R := maxf(2.5, psize * 0.55)
			var mi := MeshInstance3D.new()
			mi.mesh = _ring_mesh
			var mm := StandardMaterial3D.new()
			mm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
			mm.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
			mm.albedo_color = Color(0.48, 0.85, 0.31, 0.7)
			mi.material_override = mm
			mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			add_child(mi)
			mi.position = at + Vector3(0, 0.25, 0)
			mi.scale = Vector3(R, R * 0.3, R)
			blades.append([mi, at, R, 1.0 + i * 0.12])
		return true
	if dist < reach and m.cd <= 0.0 and rng.randf() < 0.6:
		m.cd = (1.6 if ph == 3 else 2.2) / tp
		m.busy = 1.5 / sqrt(tp)
		m.warn_t = 1.4
		m.warn_r = reach * 1.2
		m.warn_at = m.position
		m.act("slash" if m.has_clip("slash") else "attack")
		get_tree().create_timer(0.27).timeout.connect(_boss_slash.bind(m, reach, 0.06))
		get_tree().create_timer(0.8).timeout.connect(_boss_slash.bind(m, reach, 0.06))
		get_tree().create_timer(1.33).timeout.connect(_boss_slash.bind(m, reach, 0.09))
		return true
	return false

func _blades_tick(dt: float) -> void:
	var keep: Array = []
	for b in blades:
		b[3] -= dt
		if b[3] <= 0.0:
			ring(b[1], Color(0.6, 0.88, 0.44), b[2] * 1.2)
			burst(b[1] + Vector3(0, b[2] * 0.4, 0), Color(0.85, 0.94, 0.63), 20, b[2] * 0.3)
			var dd: Vector3 = player.position - b[1]
			dd.y = 0
			if dd.length() < b[2] and not boss_dead:
				_boss_hit_player(0.09)
			b[0].queue_free()
		else:
			keep.append(b)
	blades = keep

func _boss_hit_player(frac: float) -> void:
	if inv > 0.0:
		return
	# the boss hits harder the more hurt (and angry) it gets
	var rage := 1.0 - clampf(boss.hp / maxf(1.0, boss.max_hp), 0.0, 1.0) if boss else 0.0
	hurt_player(frac * (1.3 + 0.5 * rage))

func _boss_hurt(dmg: float) -> void:
	# automatic Titan powers only scratch a boss: biting and skills are how you win
	if auto_hit:
		dmg *= 0.4
	if boss.dizzy > 0.0:
		dmg *= 2.0
	boss.hp -= dmg
	boss.flash = 0.15
	if not auto_hit:
		boss.flash_hit()
	if boss.hp <= 0.0 and boss.alive and not boss_dead:
		boss.alive = false
		boss_dead = true
		# the knockout: slow motion, a white flash and a big shake
		shake(1.0)
		_flash_screen(Color(1, 1, 1, 0.8), 0.6)
		Engine.time_scale = 0.25
		get_tree().create_timer(1.3, true, false, true).timeout.connect(func(): Engine.time_scale = 1.0)
		boss.act("death")
		(boss_warn.material_override as StandardMaterial3D).albedo_color.a = 0.0
		say("You beat %s!" % W.boss_name.to_upper(), 3.0)
		for i in 8:
			get_tree().create_timer(i * 0.28).timeout.connect(_victory_ring.bind(i))
		get_tree().create_timer(0.6).timeout.connect(func(): player.act("happy"))
		get_tree().create_timer(3.0).timeout.connect(func(): _end(true))

func _victory_ring(i: int) -> void:
	if not boss:
		return
	var cols := [Color(1, 0.78, 0.23), Color(0.72, 0.95, 0.3), Color(1, 0.48, 0.35), Color(0.48, 0.85, 1)]
	ring(boss.position, cols[i % 4], boss_len * (0.6 + i * 0.25))
	burst(boss.position + Vector3(0, boss_len * 0.4, 0), cols[i % 3], 30, boss_len * 0.15)


# =====================================================================
# Skills, artifacts and chests (the same set as the web game)
func _setup_kit() -> void:
	var L := Save.loadout(player.species)
	skills = L.skills
	art = L.artifact
	art_lv = Save.art_level(art) if art != "" else 0
	art_k = 1.0 + (art_lv - 1) * 0.2 if art_lv > 0 else 1.0
	art_kd = 1.0 + (art_lv - 1) * 0.1 if art_lv > 0 else 1.0
	skill_cd = [0.0, 0.0, 0.0]
	fx = {}
	slam = ""
	leap_v = Vector3.ZERO
	art_t = {}
	claw_n = 0
	ember_used = false
	feather_t = 0.0
	slowmo = 0.0
	found = []
	chest_t = 40.0
	if chest:
		chest.queue_free()
		chest = null
	for t in tornados:
		t[0].queue_free()
	tornados.clear()
	_set_ghost(false)
	for i in skill_btns.size():
		skill_btns[i].visible = i < skills.size()
	_skill_hud()

func _targets(at: Vector3, r: float) -> Array:
	var out: Array = []
	for m in mobs:
		if not m.alive:
			continue
		var d: Vector3 = m.position - at
		d.y = 0
		if d.length() < r + m.radius:
			out.append(m)
	return out

func _knock(m: Mob, from: Vector3, power: float, stun := 0.0) -> void:
	if m == boss or not is_instance_valid(m) or not m.alive:
		return
	var d: Vector3 = m.position - from
	d.y = 0
	m.knock = d.normalized() * power * sqrt(psize)
	m.stun = maxf(m.stun, stun)

func _skill_dmg(web: float) -> float:
	return dmg_base() * web / 9.0

func use_skill(i: int) -> void:
	if i >= skills.size() or skill_cd[i] > 0.0 or state != "play":
		return
	var k: String = skills[i]
	var S: Dictionary = Data.SKILLS[k]
	skill_cd[i] = S.cd * cd_mul()
	if S.has("dur"):
		fx[k] = S.dur
	var u := psize
	var P := player.position
	var F := player.facing
	var jv := sqrt(2.0 * 26.0 * pow(maxf(u, 0.5), 0.5) * 1.3 * u * BODY)
	match k:
		"superjump":
			vel_y = jv * 1.75
			on_ground = false
			slam = "jump"
			ring(P, Color(0.72, 0.95, 0.3), 2.4 * u)
			player.act("jump")
		"tongue":
			player.act("react")
			var best: Mob = null
			var bd := 7.5 * u
			for m in mobs:
				if m.alive and m != boss and m.position.distance_to(P) < bd:
					bd = m.position.distance_to(P)
					best = m
			if best:
				if best.size < u * 0.8 and not best.swarm:
					eat(best)
				else:
					best.position = best.position.lerp(P + F * (best.radius + u), 0.85)
					hit_mob(best, _skill_dmg(6))
			for o in orbs:
				if o[0].distance_to(P) < 7.5 * u * 1.5:
					o[2] = true
		"camo":
			_set_ghost(true)
		"venom", "web":
			_shoot(k)
		"tailwhip":
			player.act("react")
			ring(P, Color(1, 0.8, 0.4), 2.8 * u)
			for m in _targets(P, 2.6 * u):
				hit_mob(m, _skill_dmg(12))
				_knock(m, P, 6.0)
		"fire", "icebreath":
			player.act("react")
			_flame(k == "icebreath")
		"dash":
			dash_hit = []
		"glide":
			vel_y = maxf(vel_y, jv * 0.35)
			on_ground = false
		"nightvision":
			slowmo = Data.SKILLS[k].dur
		"megabite":
			player.act("attack")
			for m in _targets(P, 2.2 * u):
				var d: Vector3 = m.position - P
				d.y = 0
				if d.length() < m.radius or d.normalized().dot(F) > 0.3:
					hit_mob(m, _skill_dmg(26))
					burst(m.position + Vector3(0, m.size * 0.5, 0), Color.WHITE, 20, u * 0.6)
		"burrow":
			burst(P + Vector3(0, 0.2 * u, 0), Color(0.54, 0.42, 0.23), 26, u * 0.6)
			ring(P, Color(0.54, 0.42, 0.23), 2.0 * u)
			player.visible = false
		"groundpound":
			if on_ground:
				vel_y = jv * 0.7
				on_ground = false
				get_tree().create_timer(0.22).timeout.connect(func(): if not on_ground: vel_y = -26.0 * sqrt(u) * 2.0)
			else:
				vel_y = -26.0 * sqrt(u) * 2.0
			slam = "pound"
		"sandtornado":
			_tornado()
		"shellspin":
			ring(P, Color(0.42, 0.82, 0.63), 2.4 * u)
			spin_t = 0.0
		"pounce":
			var best: Mob = null
			var bd := 9.0 * u
			for m in mobs:
				if m.alive and m.position.distance_to(P) < bd:
					bd = m.position.distance_to(P)
					best = m
			var dir := F
			if best:
				dir = best.position - P
				dir.y = 0
				dir = dir.normalized()
				player.face_towards(dir, 1.0, 100.0)
			leap_v = dir * minf(16.0, 4.0 + bd / u * 1.6) * u * 0.9
			vel_y = jv * 0.85
			on_ground = false
			slam = "pounce"
			player.act("jump")
	say("%s!" % S.name, 0.9)
	Sfx.play("skill")

func _set_ghost(on: bool) -> void:
	var ms: Array = []
	player._meshes(player.model, ms)
	for mi in ms:
		mi.transparency = 0.75 if on else 0.0

func _land_slam() -> void:
	shake(0.45)
	var u := psize
	var P := player.position
	var kind := slam
	slam = ""
	match kind:
		"pound":
			ring(P, Color(1, 0.69, 0.23), 4.5 * u)
			ring(P, Color.WHITE, 3.0 * u)
			burst(P + Vector3(0, 0.3 * u, 0), Color(0.78, 0.63, 0.44), 30, u * 0.8)
			for m in _targets(P, 3.6 * u):
				hit_mob(m, _skill_dmg(18))
				_knock(m, P, 7.0, 1.0)
		"pounce":
			ring(P, Color(1, 0.83, 0.28), 2.4 * u)
			for m in _targets(P, 1.9 * u + psize * BODY * 0.3):
				hit_mob(m, _skill_dmg(22))
				_knock(m, P, 2.0, 0.6)
				burst(m.position + Vector3(0, m.size * 0.5, 0), Color.WHITE, 16, u * 0.5)
		"jump":
			ring(P, Color(0.72, 0.95, 0.3), 3.0 * u)
			for m in _targets(P, 2.2 * u):
				hit_mob(m, _skill_dmg(12))

## Venom, web and the Titan venom power: shots home in on their target (all modes, not just Titan Mode).
func _shots_tick(dt: float) -> void:
	var s := psize
	var keep: Array = []
	for sh in shots:
		sh[3] -= dt
		var t = sh[1]
		if not is_instance_valid(t) or not t.alive:
			var nt := _nearest(sh[0].global_position, 10.0 * s, [])
			if nt:
				sh[1] = nt
				t = nt
			else:
				sh[3] = 0.0
		if sh[3] > 0.0:
			var hy: float = boss_len * 0.3 if t == boss else t.size
			var to: Vector3 = (t.position + Vector3(0, hy * 0.4, 0)) - sh[0].global_position
			var step := (14.0 + 6.0 * sqrt(s)) * sqrt(s) * dt * 2.0
			if to.length() < t.radius + 0.3 * s or to.length() < step:
				auto_hit = sh.size() <= 4
				hit_mob(t, sh[2])
				auto_hit = false
				if sh.size() > 4 and sh[4] == "web" and t != boss and is_instance_valid(t):
					t.stun = maxf(t.stun, 1.8)
				burst(sh[0].global_position, Color(0.6, 1, 0.35), 8, s * 0.5)
				sh[3] = 0.0
			else:
				sh[0].global_position += to.normalized() * step
		if sh[3] <= 0.0:
			sh[0].queue_free()
		else:
			keep.append(sh)
	shots = keep

func _skills_tick(dt: float) -> void:
	_shots_tick(dt)
	var u := psize
	var P := player.position
	slowmo = maxf(0.0, slowmo - dt)
	for k in fx.keys():
		fx[k] -= dt
		if fx[k] <= 0.0:
			fx.erase(k)
			match k:
				"camo":
					_set_ghost(false)
				"burrow":
					player.visible = true
					ring(P, Color(0.54, 0.42, 0.23), 3.2 * u)
					burst(P + Vector3(0, 0.3 * u, 0), Color(0.54, 0.42, 0.23), 30, u * 0.7)
					player.act("react")
					for m in _targets(P, 2.8 * u):
						hit_mob(m, _skill_dmg(16))
						_knock(m, P, 9.0, 0.5)
				"fire", "icebreath":
					if flames:
						flames.emitting = false
	# breath: a cone in front of you
	for k in ["fire", "icebreath"]:
		if fx.has(k):
			if flames:
				flames.global_position = P + player.facing * psize * BODY * 0.4 + Vector3(0, u * 0.45, 0)
				flames.direction = player.facing
			for m in _targets(P, 4.0 * u + psize * BODY * 0.3):
				var d: Vector3 = m.position - P
				d.y = 0
				if d.length() < m.radius or d.normalized().dot(player.facing) > 0.55:
					hit_mob(m, _skill_dmg(24 if k == "fire" else 12) * dt)
					if k == "icebreath" and m != boss:
						m.stun = maxf(m.stun, 0.5)
	if fx.has("shellspin"):
		player.rotation.y += dt * 18.0
		spin_t -= dt
		if spin_t <= 0.0:
			spin_t = 0.3
			for m in _targets(P, psize * BODY * 0.3 + 0.5 * u):
				hit_mob(m, _skill_dmg(7))
				_knock(m, P, 6.0)
	if fx.has("dash"):
		for m in _targets(P, psize * BODY * 0.3 + 0.2 * u):
			if not m in dash_hit:
				dash_hit.append(m)
				hit_mob(m, _skill_dmg(10))
				if m != boss and is_instance_valid(m):
					m.knock = player.facing * 7.0 * sqrt(u)
	# tornados travel on their own
	var keep: Array = []
	for t in tornados:
		t[2] -= dt
		var n: Node3D = t[0]
		n.position += t[1] * dt
		n.position.y = terrain.height(n.position.x, n.position.z)
		n.rotation.y += dt * 9.0
		for m in _targets(n.position, 1.6 * u):
			if m != boss:
				var d: Vector3 = n.position - m.position
				d.y = 0
				m.position += d.normalized() * dt * 4.0 * u + t[1] * dt * 0.8
			var nt: float = t[3].get(m, 0.0) - dt
			if nt <= 0.0:
				t[3][m] = 0.45
				hit_mob(m, _skill_dmg(7))
				if m != boss and is_instance_valid(m):
					m.stun = maxf(m.stun, 0.5)
			else:
				t[3][m] = nt
		if t[2] <= 0.0:
			n.queue_free()
		else:
			keep.append(t)
	tornados = keep
	_skill_hud()

func _shoot(k: String) -> void:
	var u := psize
	var ball := MeshInstance3D.new()
	ball.mesh = _venom_mesh
	ball.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	if k == "web":
		var wm := StandardMaterial3D.new()
		wm.albedo_color = Color(0.96, 0.96, 0.96)
		ball.material_override = wm
	ball.scale = Vector3.ONE * u * 1.4
	add_child(ball)
	ball.global_position = player.position + player.facing * psize * BODY * 0.4 + Vector3(0, u * 0.5, 0)
	# aim at the nearest thing in front of you, or anything close if nothing is ahead
	var t := _nearest(player.position + player.facing * 6.0 * u, 8.0 * u, [])
	if t == null:
		t = _nearest(player.position, 5.0 * u, [])
	if t == null:
		# nothing ahead: fly straight and fade out
		var tw := create_tween()
		tw.tween_property(ball, "global_position", ball.global_position + player.facing * 12.0 * u, 0.6)
		tw.tween_callback(ball.queue_free)
		return
	shots.append([ball, t, _skill_dmg(15) if k == "venom" else _skill_dmg(6), 3.0, k])

func _flame(ice: bool) -> void:
	if flames == null:
		flames = CPUParticles3D.new()
		flames.amount = 60
		flames.lifetime = 0.45
		var fm := SphereMesh.new()
		fm.radius = 0.12
		fm.height = 0.24
		fm.radial_segments = 6
		fm.rings = 3
		var mat := StandardMaterial3D.new()
		mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		mat.vertex_color_use_as_albedo = true
		fm.material = mat
		flames.mesh = fm
		flames.spread = 18.0
		flames.gravity = Vector3.ZERO
		add_child(flames)
	var u := psize
	flames.color_ramp = Gradient.new()
	flames.color_ramp.set_color(0, Color(0.75, 0.94, 1.0) if ice else Color(1.0, 0.85, 0.3))
	flames.color_ramp.set_color(1, Color(0.23, 0.66, 1.0, 0.0) if ice else Color(1.0, 0.3, 0.1, 0.0))
	flames.initial_velocity_min = 7.0 * u
	flames.initial_velocity_max = 10.0 * u
	flames.scale_amount_min = u * 1.5
	flames.scale_amount_max = u * 2.6
	flames.emitting = true

func _tornado() -> void:
	var u := psize
	var g := Node3D.new()
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.albedo_color = Color(0.88, 0.72, 0.47, 0.55)
	mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	for i in 4:
		var c := CylinderMesh.new()
		c.top_radius = 0.55 + i * 0.32
		c.bottom_radius = 0.12 + i * 0.18
		c.height = 0.9
		c.cap_top = false
		c.cap_bottom = false
		c.radial_segments = 12
		var mi := MeshInstance3D.new()
		mi.mesh = c
		mi.material_override = mat
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		mi.position.y = 0.45 + i * 0.75
		g.add_child(mi)
	g.scale = Vector3.ONE * u
	add_child(g)
	g.position = player.position + player.facing * (psize * BODY * 0.4 + 0.6 * u)
	tornados.append([g, player.facing * 7.0 * sqrt(u) * u, 3.0, {}])

## A bite, with whatever the equipped artifact adds to it.
func _bite_hit(m: Mob) -> void:
	var d := dmg_base()
	if art == "rhino_horn":
		d *= 1.0 + 0.15 * art_k
		_knock(m, player.position, 8.0)
	if art == "celestial_claw":
		claw_n += 1
		if claw_n % 5 == 0:
			d *= 3.0 * art_kd
			if m != boss:
				m.stun = maxf(m.stun, 1.0)
			ring(m.position, Color(0.78, 0.72, 1.0), 2.5 * psize)
			burst(m.position + Vector3(0, m.size * 0.5, 0), Color.WHITE, 26, psize * 0.6)
			say("Star strike!", 0.7)
	hit_mob(m, d)
	if (art == "frost_crystal" or art == "frost_fang") and m != boss and is_instance_valid(m) and m.alive:
		m.stun = maxf(m.stun, (1.4 if art == "frost_fang" else 0.9) * art_kd)
		burst(m.position + Vector3(0, m.size * 0.5, 0), Color(0.62, 0.91, 1.0), 10, psize * 0.4)

func _art_tick(dt: float) -> void:
	if art == "":
		return
	var u := psize
	var P := player.position
	var pr := psize * BODY * 0.3
	match art:
		"thorn_crown":
			art_t.th = art_t.get("th", 0.0) - dt
			if art_t.th <= 0.0:
				art_t.th = 0.5
				for m in _targets(P, pr + 1.2 * u):
					hit_mob(m, _skill_dmg(7) * art_k)
					burst(m.position + Vector3(0, 0.4 * u, 0), Color(1, 0.78, 0.23), 8, u * 0.4)
		"lokis_collar":
			art_t.bark = art_t.get("bark", 3.0) - dt
			if art_t.bark <= 0.0:
				var near := _targets(P, pr + 3.2 * u)
				if near.size() > 0:
					art_t.bark = 7.0 / art_kd
					ring(P, Color(1, 0.78, 0.23), 4.5 * u)
					say("WOOF!", 0.8)
					for m in near:
						hit_mob(m, _skill_dmg(6))
						_knock(m, P, 9.0, 0.6)
				else:
					art_t.bark = 0.5
		"sun_stone":
			art_t.sun = art_t.get("sun", 4.0) - dt
			if art_t.sun <= 0.0:
				var near := _targets(P, pr + 3.0 * u)
				if near.size() > 0:
					art_t.sun = 6.0 / art_kd
					ring(P, Color(1, 0.88, 0.48), 4.2 * u)
					burst(P + Vector3(0, u, 0), Color(1, 0.94, 0.63), 24, u * 0.7)
					for m in near:
						hit_mob(m, _skill_dmg(11) * art_k)
				else:
					art_t.sun = 0.5
		"phoenix_feather":
			feather_t -= dt
			if feather_t <= 0.0 and hp > 0.0 and hp < max_hp * 0.3:
				feather_t = 60.0 / art_kd
				_flame(false)
				fx["fire"] = 1.4
				ring(P, Color(1, 0.48, 0.16), 4.5 * u)
				burst(P + Vector3(0, 0.8 * u, 0), Color(1, 0.63, 0.25), 40, u)
				say("Phoenix Feather!", 1.2)
				for m in _targets(P, pr + 3.4 * u):
					hit_mob(m, _skill_dmg(22) * art_k)
					_knock(m, P, 8.0)

# ---- chests: every minute or so one appears nearby, marked by a beam of light
func _chest_tick(dt: float) -> void:
	if boss or W.get("main", false):
		return
	var u := psize
	if chest == null:
		chest_t -= dt
		if chest_t <= 0.0:
			chest_r = _roll_chest(minf(12.0, (lvl + 1) / 4.0))
			var a := cam_yaw + rng.randf_range(-0.9, 0.9)
			var d := rng.randf_range(10.0, 20.0) * maxf(u, 0.8)
			var at := player.position + Vector3(sin(a), 0, cos(a)) * d
			var l := Vector2(at.x, at.z).length()
			if l > WORLD_R - 20.0:
				at *= (WORLD_R - 20.0) / l
			at.y = terrain.height(at.x, at.z)
			chest = _make_chest(chest_r, u * 1.1)
			chest.position = at
			var rn: String = Data.RARITY[chest_r].name
			say("%s %s chest appeared nearby! Follow the light." % ["An" if rn[0] in "AEIOU" else "A", rn], 2.6)
		return
	chest.rotation.y += dt * 0.6
	var dd := Vector2(player.position.x - chest.position.x, player.position.z - chest.position.z).length()
	if dd < psize * BODY * 0.3 + u * 0.9:
		Save.add_chest(chest_r)
		found.append(chest_r)
		Sfx.play("chest", 0.0, 0.0)
		ring(chest.position, Data.RARITY[chest_r].color, 3.0 * u)
		burst(chest.position + Vector3(0, 0.6 * u, 0), Color(1, 0.78, 0.23), 40, u)
		say("%s chest! Open it in your Bag." % Data.RARITY[chest_r].name, 2.4)
		chest.queue_free()
		chest = null
		chest_t = rng.randf_range(55.0, 85.0)

func _roll_chest(bias: float) -> String:
	var w := [["common", 60.0 - bias * 2.0], ["rare", 28.0 + bias], ["epic", 10.0 + bias * 0.6], ["legendary", 2.0 + bias * 0.4]]
	var tot := 0.0
	for e in w:
		tot += maxf(0.0, e[1])
	var r := rng.randf() * tot
	for e in w:
		r -= maxf(0.0, e[1])
		if r <= 0.0:
			return e[0]
	return "common"

func _make_chest(rarity: String, size: float) -> Node3D:
	var g := Node3D.new()
	var m := ModelUtil.instance("res://assets/props/chest_%s.glb" % rarity)
	var bb := ModelUtil.aabb_of(m)
	m.scale = Vector3.ONE * size / maxf(0.01, maxf(bb.size.x, bb.size.z))
	g.add_child(m)
	var ap := ModelUtil.find_anim(m)
	if ap and ap.has_animation("idle"):
		ModelUtil.loop_anims(ap, ["idle"])
		ap.play("idle")
	var beam := MeshInstance3D.new()
	var cm := CylinderMesh.new()
	cm.top_radius = 0.22
	cm.bottom_radius = 0.32
	cm.height = 1.0
	cm.cap_top = false
	cm.cap_bottom = false
	beam.mesh = cm
	var bm := StandardMaterial3D.new()
	bm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	bm.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	bm.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	bm.cull_mode = BaseMaterial3D.CULL_DISABLED
	var c: Color = Data.RARITY[rarity].color
	bm.albedo_color = Color(c.r, c.g, c.b, 0.35)
	beam.material_override = bm
	beam.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	beam.scale = Vector3(size, size * 12.0, size)
	beam.position.y = size * 6.0
	g.add_child(beam)
	add_child(g)
	return g

## A round on-screen button like the web's .cbtn: glass circle with a thin ring.
func _round_btn(t: String, d: float, bg: Color, ring: Color, fs: int) -> Button:
	var b := Button.new()
	b.text = t
	b.focus_mode = Control.FOCUS_NONE
	b.mouse_filter = Control.MOUSE_FILTER_IGNORE
	b.add_theme_font_size_override("font_size", fs)
	for st in ["font_color", "font_hover_color", "font_pressed_color", "font_focus_color"]:
		b.add_theme_color_override(st, Color.WHITE)
	var r := int(d / 2)
	b.add_theme_stylebox_override("normal", UIS.box(bg, ring, 3, r, 0))
	b.add_theme_stylebox_override("hover", UIS.box(bg, ring, 3, r, 0))
	b.add_theme_stylebox_override("pressed", UIS.box(Color(184 / 255.0, 242 / 255.0, 76 / 255.0, 0.35), ring, 3, r, 0))
	b.add_theme_stylebox_override("focus", StyleBoxEmpty.new())
	b.pivot_offset = Vector2(d, d) / 2
	return b

## A HUD button in the web style: dark glass with a coloured ring.
func _hud_btn(t: String, ring: Color, radius: int, fs: int) -> Button:
	var b := Button.new()
	b.text = t
	b.focus_mode = Control.FOCUS_NONE
	b.add_theme_font_size_override("font_size", fs)
	for st in ["font_color", "font_hover_color", "font_pressed_color", "font_focus_color"]:
		b.add_theme_color_override(st, UIS.TEXT)
	var bg := Color(0.04, 0.1, 0.06, 0.62)
	b.add_theme_stylebox_override("normal", UIS.box(bg, ring, 3, radius, 4))
	b.add_theme_stylebox_override("hover", UIS.box(bg, ring, 3, radius, 4))
	b.add_theme_stylebox_override("pressed", UIS.box(Color(ring.r, ring.g, ring.b, 0.45), ring, 3, radius, 4))
	b.add_theme_stylebox_override("focus", StyleBoxEmpty.new())
	return b

func _skill_hud() -> void:
	for i in skill_btns.size():
		if i >= skills.size():
			continue
		var b: Button = skill_btns[i]
		var S: Dictionary = Data.SKILLS[skills[i]]
		var cd: float = skill_cd[i]
		var il: Label = b.get_meta("icon")
		var nl: Label = b.get_meta("name")
		var sh: ColorRect = b.get_meta("shade")
		il.text = S.icon
		nl.text = S.name
		var full: float = maxf(0.1, float(S.cd) * cd_mul())
		var p := clampf(cd / full, 0.0, 1.0)
		sh.offset_top = -b.size.y * p
		var active: bool = fx.has(skills[i])
		var key := "a" if active else ("r" if cd <= 0.0 else "c")
		if _skill_style_cache.get(i, "") != key:
			_skill_style_cache[i] = key
			var K := 1.6
			var edge := UIS.LIME if active else (Color("ffb53c") if cd <= 0.0 else Color("6b5420"))
			var sb := UIS.box(Color(42 / 255.0, 35 / 255.0, 16 / 255.0, 0.85), edge, 3, int(18 * K), 0)
			if key != "c":
				sb.shadow_color = Color(edge.r, edge.g, edge.b, 0.4)
				sb.shadow_size = int(8 * K)
			for st in ["normal", "hover", "pressed", "disabled"]:
				b.add_theme_stylebox_override(st, sb)
			b.add_theme_stylebox_override("focus", StyleBoxEmpty.new())


# =====================================================================
# Bug Hunt: a small arena, a shopping list of bugs per level, a timer and birds
const HUNT_NAMES := {"cricket": ["cricket", "crickets"], "fly": ["fly", "flies"], "golden": ["golden hopper", "golden hoppers"], "beetle": ["beetle", "beetles"]}

func _hunt_goals(L: int) -> Dictionary:
	match L:
		1: return {"cricket": 5}
		2: return {"cricket": 6, "fly": 2}
		3: return {"cricket": 6, "fly": 3, "golden": 1}
		4: return {"cricket": 7, "fly": 3, "beetle": 1}
		5: return {"cricket": 8, "fly": 4, "golden": 1, "beetle": 1}
	return {"cricket": mini(14, 6 + L), "fly": mini(9, 2 + L / 2), "golden": mini(4, L / 3), "beetle": mini(4, (L - 2) / 2)}

func _hunt_start() -> void:
	psize = 1.0
	lvl = 0
	apply_size()
	hunt = {"level": 0, "goal": {}, "got": {}, "time": 0.0, "score": 0, "bird_t": 8.0}
	for b in hunt_birds:
		b.node.queue_free()
		b.shadow.queue_free()
	hunt_birds.clear()
	goals_panel.visible = true
	_hunt_next(true)

func _hunt_goal_text() -> String:
	var parts: Array = []
	for k in hunt.goal:
		var n: int = hunt.goal[k]
		parts.append("%d %s" % [n, HUNT_NAMES[k][1] if n > 1 else HUNT_NAMES[k][0]])
	return ", ".join(parts)

func _hunt_next(first: bool) -> void:
	hunt.level += 1
	if not first:
		_level_pop(hunt.level, "")
		Sfx.play("levelup", -4.0, 0.0)
		burst(player.position + Vector3(0, 0.5, 0), Color(1, 0.85, 0.3), 20, 0.8)
	var L: int = hunt.level
	hunt.goal = _hunt_goals(L)
	hunt.got = {}
	var n := 0
	for k in hunt.goal:
		hunt.got[k] = 0
		n += hunt.goal[k]
	var add := roundi(40 + n * 5.5)
	hunt.time = minf(180.0, (0.0 if first else hunt.time) + add)
	var want_b := 0 if L < 4 else 1 if L < 7 else 2 if L < 10 else 3
	if hunt.goal.has("beetle"):
		want_b = maxi(want_b, 1)
	var cur := mobs.filter(func(m): return m.tag == "beetle" and m.alive).size()
	for i in range(cur, want_b):
		_hunt_beetle()
	_hunt_render()
	if first:
		say("Level 1: catch 5 crickets!", 2.6)
	else:
		say("LEVEL %d!  %s  (+%ds)" % [L, _hunt_goal_text(), add], 2.6)
		ring(player.position, Color(1, 0.83, 0.28), 5.0)
		burst(player.position + Vector3(0, 1, 0), Color(1, 0.83, 0.28), 40, 1.0)
		player.act("happy")

func _hunt_render() -> void:
	var icons := {"cricket": "🦗", "fly": "🪰", "golden": "✨", "beetle": "🪲"}
	var lines: Array = ["LEVEL %d" % hunt.level]
	for k in hunt.goal:
		var g: int = mini(hunt.goal[k], hunt.got[k])
		var done: bool = g >= hunt.goal[k]
		lines.append("%s  %s" % [icons.get(k, "🐛"), "✅" if done else "%d / %d" % [g, hunt.goal[k]]])
	lbl_goals.text = "\n".join(lines)

func _hunt_free_spot() -> Vector3:
	for k in 40:
		var a := rng.randf() * TAU
		var d := sqrt(rng.randf()) * (bound_r - 2.5)
		var p := Vector3(cos(a) * d, 0, sin(a) * d)
		if p.distance_to(player.position) < 3.5:
			continue
		var ok := true
		for o in nature.obstacles:
			if Vector2(o.x, o.y).distance_to(Vector2(p.x, p.z)) < o.z + 1.0:
				ok = false
				break
		if ok:
			return p
	return Vector3(rng.randf_range(-8, 8), 0, rng.randf_range(-8, 8))

func _hunt_beetle() -> void:
	var m := spawn_mob("beetle", 0.75, _hunt_free_spot())
	m.tag = "beetle"
	m.danger = false
	m.max_hp = 45.0 + hunt.level * 3.0
	m.hp = m.max_hp
	m.speed = 2.8

func _hunt_add_bug() -> void:
	var need := func(k): return hunt.goal.has(k) and hunt.got[k] < hunt.goal[k]
	var alive := func(k): return mobs.filter(func(m): return m.alive and m.tag == k).size()
	var r := rng.randf()
	var t := "cricket" if r < 0.55 else "fly" if r < 0.9 else "golden"
	if need.call("golden") and alive.call("golden") < 1 and rng.randf() < 0.5:
		t = "golden"
	elif need.call("fly") and alive.call("fly") < 3 and rng.randf() < 0.4:
		t = "fly"
	var m := spawn_mob("fly" if t == "fly" else "hopper", 0.45, _hunt_free_spot())
	m.tag = t
	m.danger = false
	m.max_hp = 1.0
	m.hp = 1.0
	m.hop = rng.randf_range(0.2, 1.5)
	m.hop_k = 1.0
	m.goal = m.position
	if t == "golden":
		m.set_tint(Color(1.0, 0.82, 0.25))

func _hunt_eat(m: Mob) -> void:
	m.alive = false
	var pts: int = {"cricket": 10, "fly": 20, "golden": 50, "beetle": 40}.get(m.tag, 10)
	hunt.score += pts
	burst(m.position + Vector3(0, 0.3, 0), Color(1, 0.78, 0.23) if m.tag == "golden" else Color(0.72, 0.95, 0.3), 12, 0.6)
	pop_num(m.position + Vector3(0, 0.5, 0), "+%d" % pts, Color("ffd447") if pts >= 40 else Color("8fe04a"), pts >= 40)
	if m.tag == "beetle":
		say("Beetle beaten!", 0.8)
		shake(0.2)
	var t := m.tag
	drop_mob(m)
	player.act("eat")
	if hunt.goal.has(t) and hunt.got[t] < hunt.goal[t]:
		hunt.got[t] += 1
		_hunt_render()
		var all := true
		for k in hunt.goal:
			if hunt.got[k] < hunt.goal[k]:
				all = false
		if all:
			get_tree().create_timer(0.4).timeout.connect(func(): if state == "play" and mode == "hunt": _hunt_next(false))
	if t == "beetle":
		get_tree().create_timer(5.0).timeout.connect(func():
			if state == "play" and mode == "hunt":
				var L: int = hunt.level
				var want := maxi(0 if L < 4 else 1 if L < 7 else 2 if L < 10 else 3, 1 if hunt.goal.has("beetle") and hunt.got.beetle < hunt.goal.beetle else 0)
				if mobs.filter(func(x): return x.tag == "beetle" and x.alive).size() < want:
					_hunt_beetle())

func _hunt_tick(dt: float) -> void:
	hunt.time -= dt
	if hunt.time <= 0.0:
		_hunt_end()
		return
	var es := 0.4 if slowmo > 0.0 else 1.0
	var P := player.position
	var catch_r := psize * BODY * 0.3 + (0.9 if fx.has("dash") else 0.55)
	while mobs.filter(func(m): return m.alive and m.tag != "beetle").size() < 18:
		_hunt_add_bug()
	for m in mobs.duplicate():
		if not m.alive:
			continue
		var d: Vector3 = P - m.position
		d.y = 0
		var dist := d.length()
		var seen: bool = cam.is_position_in_frustum(m.position)
		m.set_anim(seen)
		match m.tag:
			"beetle":
				m.stun -= dt
				m.atk -= dt
				var v := Vector3.ZERO
				if m.stun <= 0.0:
					if dist < 7.0 * (0.45 if art == "shadow_cloak" else 1.0) and not fx.has("camo") and not fx.has("burrow"):
						v = d.normalized() * m.speed * es
					else:
						m.wander += dt * 0.6
						v = Vector3(cos(m.wander), 0, sin(m.wander * 1.3)) * 1.1 * es
				if m.knock.length_squared() > 0.01:
					v += m.knock
					m.knock *= pow(0.02, dt)
				m.position += v * dt
				var l := Vector2(m.position.x, m.position.z).length()
				if l > bound_r - 1.0:
					m.position.x *= (bound_r - 1.0) / l
					m.position.z *= (bound_r - 1.0) / l
				m.position.y = terrain.height(m.position.x, m.position.z)
				m.face_towards(v, dt, 8.0)
				if seen:
					m.anim_tick(dt, v.length() > 0.2)
				if dist < m.radius + psize * BODY * 0.3 and m.atk <= 0.0 and m.stun <= 0.0 and on_ground and inv <= 0.0 and not fx.has("armour") and not fx.has("dash") and not fx.has("burrow"):
					m.atk = 1.2
					hunt.score = maxi(0, hunt.score - 15)
					inv = 1.0
					leap_v = -d.normalized() * 5.0
					get_tree().create_timer(0.25).timeout.connect(func(): leap_v = Vector3.ZERO)
					m.act("attack")
					player.act("hurt")
					say("Beetle pinch! -15", 0.9)
			"fly":
				if m.position.distance_to(m.goal) < 0.5:
					var a := rng.randf() * TAU
					var r := rng.randf_range(1.0, bound_r - 1.0)
					m.goal = Vector3(cos(a) * r, 0, sin(a) * r)
					m.goal.y = terrain.height(m.goal.x, m.goal.z) + rng.randf_range(0.5, 1.3)
				var v: Vector3 = (m.goal - m.position).normalized() * 2.2 * es
				m.position += v * dt
				m.face_towards(v, dt, 10.0)
			_:
				m.hop -= dt * es
				if m.hop <= 0.0:
					m.hop = rng.randf_range(0.9, 2.0)
					var away := -d.normalized() if m.tag == "golden" else Vector3(rng.randf_range(-1, 1), 0, rng.randf_range(-1, 1)).normalized()
					m.hop_from = m.position
					m.hop_to = m.position + away * rng.randf_range(1.5, 3.0)
					var l := Vector2(m.hop_to.x, m.hop_to.z).length()
					if l > bound_r - 1.0:
						m.hop_to *= (bound_r - 1.0) / l
					m.hop_k = 0.0
					m.face_towards(away, 1.0, 100.0)
					if m.has_clip("jump"):
						m.act("jump")
				if m.hop_k < 1.0:
					m.hop_k = minf(1.0, m.hop_k + dt * 2.2 * es)
					m.position = m.hop_from.lerp(m.hop_to, m.hop_k)
					m.position.y = terrain.height(m.position.x, m.position.z) + sin(m.hop_k * PI) * 0.8
				else:
					m.position.y = terrain.height(m.position.x, m.position.z)
				if seen:
					m.anim_tick(dt, false)
		if m.tag != "beetle":
			if art == "bug_magnet" and dist < 4.5 * art_k:
				m.position = m.position.lerp(P + Vector3(0, 0.4, 0), minf(1.0, dt * 4.0))
			var near: Vector3 = m.position - P
			near.y *= 0.6
			if near.length() < catch_r + 0.25:
				eat(m)
	# birds: a shadow grows where you are standing, then the bird swoops
	if hunt.level >= 3:
		hunt.bird_t -= dt
		if hunt.bird_t <= 0.0:
			hunt.bird_t = maxf(3.5, rng.randf_range(6.0, 9.0) - hunt.level * 0.3)
			_hunt_bird()
			say("Bird! Watch the shadow!", 1.0)
	var keep: Array = []
	for b in hunt_birds:
		b.t += dt * es
		var k: float = b.t / 1.6
		var sm: StandardMaterial3D = b.shadow.material_override
		sm.albedo_color.a = minf(0.55, k * 0.55)
		b.shadow.scale = Vector3.ONE * (0.6 + minf(k, 1.0) * 0.6) * 2.8
		if k < 1.0:
			b.node.position = (b.target + Vector3(-14, 9, 0)).lerp(b.target + Vector3(0, 0.6, 0), k)
		else:
			b.node.position += Vector3(14.0 * dt, 9.0 * dt * (k - 1.0) * 2.0, 0)
			if not b.hit:
				b.hit = true
				if player.position.distance_to(b.target) < 1.6 and not fx.has("armour") and not fx.has("camo") and not fx.has("dash") and not fx.has("burrow") and player.position.y - terrain.height(P.x, P.z) < 1.2:
					hunt.score = maxi(0, hunt.score - 20)
					inv = 1.0
					burst(player.position + Vector3(0, 0.8, 0), Color.WHITE, 20, 0.8)
					player.act("hurt")
					say("Caught by the bird! -20", 1.2)
		var flap: float = sin(b.t * 14.0) * 0.5
		b.node.get_child(1).rotation.x = flap
		b.node.get_child(2).rotation.x = -flap
		if k > 2.2:
			b.node.queue_free()
			b.shadow.queue_free()
		else:
			keep.append(b)
	hunt_birds = keep

func _hunt_bird() -> void:
	var target := player.position
	target.y = terrain.height(target.x, target.z)
	var sh := MeshInstance3D.new()
	var disc := CylinderMesh.new()
	disc.top_radius = 0.5
	disc.bottom_radius = 0.5
	disc.height = 0.02
	disc.radial_segments = 24
	sh.mesh = disc
	var sm := StandardMaterial3D.new()
	sm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	sm.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	sm.albedo_color = Color(0, 0, 0, 0)
	sh.material_override = sm
	sh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(sh)
	sh.position = target + Vector3(0, 0.05, 0)
	# a simple dark bird: body and two wings
	var bd := Node3D.new()
	var body := MeshInstance3D.new()
	var bm := SphereMesh.new()
	bm.radius = 0.5
	bm.height = 0.7
	body.mesh = bm
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color(0.25, 0.2, 0.18)
	body.material_override = mat
	body.scale = Vector3(1.6, 0.8, 0.9)
	bd.add_child(body)
	for side in [-1.0, 1.0]:
		var pivot := Node3D.new()
		pivot.position = Vector3(0, 0.1, 0.35 * side)
		var w := MeshInstance3D.new()
		var wm := BoxMesh.new()
		wm.size = Vector3(0.9, 0.06, 1.6)
		w.mesh = wm
		w.material_override = mat
		w.position = Vector3(0, 0, 0.8 * side)
		pivot.add_child(w)
		bd.add_child(pivot)
	add_child(bd)
	bd.position = target + Vector3(-14, 9, 0)
	hunt_birds.append({"node": bd, "shadow": sh, "target": target, "t": 0.0, "hit": false})

func _hunt_end() -> void:
	if state != "play":
		return
	state = "dead"
	Sfx.play("win", 0.0, 0.0)
	goals_panel.visible = false
	var sc: int = hunt.score
	var L: int = hunt.level
	var nb := Save.set_best("hunt", sc)
	var nl := Save.set_best("huntLevel", L)
	if L >= 6:
		Save.add_chest("rare")
	elif L >= 3:
		Save.add_chest("common")
	var fresh := Save.record_stat("hunt", sc)
	end_title.text = "New best level!" if nl and L > 1 else "Time's up!"
	var lines: Array = ["Level %d  -  %d points" % [L, sc], "Best: Level %d, %d points" % [Save.best("huntLevel"), Save.best("hunt")]]
	if L >= 6:
		lines.append("You found a Rare chest!")
	elif L >= 3:
		lines.append("You found a Common chest!")
	if fresh.size() > 0:
		lines.append("Unlocked: %s!" % ", ".join(fresh.map(func(sp): return Data.SPECIES[sp].name)))
	lines.append_array(_egg_lines())
	_show_end(lines)


# =====================================================================
# Endless Runner: three lanes, jump the logs and rocks, collect bugs, it keeps getting faster
const LANES := [-1.7, 0.0, 1.7]

func _run_mesh(nm: String) -> Mesh:
	if not run_meshes.has(nm):
		run_meshes[nm] = nature._load("res://assets/nature/forest/%s.glb" % nm)
	return run_meshes[nm].parts[0][0]

func _run_prop(nm: String, at: Vector3, size: float, by_h := true) -> MeshInstance3D:
	var mesh := _run_mesh(nm)
	var bb: AABB = run_meshes[nm].bb
	var ref: float = maxf(bb.size.y if by_h else maxf(bb.size.x, bb.size.z), 0.01)
	var mi := MeshInstance3D.new()
	mi.mesh = mesh
	mi.scale = Vector3.ONE * size / ref
	mi.rotation.y = rng.randf() * TAU
	add_child(mi)
	mi.position = at - Vector3(0, 0.05 * size, 0)
	return mi

## A low log lying ACROSS all three lanes: you have to jump it.
func _run_log(z: float) -> void:
	var lg := _run_prop("hollow_log", Vector3(0, 0.0, z), 6.2, false)
	var lb: AABB = run_meshes["hollow_log"].bb
	var along_x: bool = lb.size.x >= lb.size.z
	lg.rotation.y = 0.0 if along_x else PI * 0.5
	var ln: float = maxf(lb.size.x, lb.size.z)
	var dp: float = minf(lb.size.x, lb.size.z)
	lg.scale = Vector3(6.2 / ln, 0.7 / lb.size.y, 0.8 / dp) if along_x else Vector3(0.8 / dp, 0.7 / lb.size.y, 6.2 / ln)
	lg.position.y = -lb.position.y * lg.scale.y - 0.04
	run_items.append({"kind": "log", "x": 0.0, "z": z, "h": 0.62, "wide": true, "node": lg})

func _run_start() -> void:
	psize = 0.65
	apply_size()
	player.position = Vector3.ZERO
	player.heading = 0.0
	player.rotation.y = PI
	player.facing = Vector3(0, 0, -1)
	run = {"lane": 1, "speed": 9.0, "dist": 0.0, "bugs": 0, "hearts": 3, "next_z": -18.0, "next_chest": 350.0, "ember": false}
	for t in run_tiles:
		for n in t.nodes:
			n.queue_free()
	run_tiles.clear()
	for it in run_items:
		it.node.queue_free()
	run_items.clear()
	for lb in lane_btns:
		lb.visible = true
	btn_bite.visible = false
	hp_panel.visible = false
	for i in 6:
		_run_tile(-i * 40.0)
	cam.global_position = Vector3(0, 3.4, 7.0)
	say("Swipe or tap the arrows to change lanes. Jump the logs!", 3.0)

func _run_tile(z: float) -> void:
	var nodes: Array = []
	var path := MeshInstance3D.new()
	var pm := PlaneMesh.new()
	pm.size = Vector2(7.5, 40)
	var mat := StandardMaterial3D.new()
	mat.albedo_texture = load("res://assets/textures/dirt_path.png")
	mat.uv1_scale = Vector3(1.5, 8, 1)
	mat.roughness = 0.95
	pm.material = mat
	path.mesh = pm
	add_child(path)
	path.position = Vector3(0, 0.0, z - 20.0)
	nodes.append(path)
	var side := MeshInstance3D.new()
	var sm := PlaneMesh.new()
	sm.size = Vector2(80, 40)
	var gm := StandardMaterial3D.new()
	gm.albedo_texture = load("res://assets/textures/forest_grass.png")
	gm.albedo_color = Color(0.62, 0.72, 0.52)
	gm.uv1_scale = Vector3(10, 5, 1)
	sm.material = gm
	side.mesh = sm
	add_child(side)
	side.position = Vector3(0, -0.03, z - 20.0)
	nodes.append(side)
	for i in 9:
		var tz := z - rng.randf_range(0.0, 40.0)
		var tx := (-1.0 if rng.randf() < 0.5 else 1.0) * rng.randf_range(8.0, 22.0)
		nodes.append(_run_prop(["round_oak", "tall_pine", "blossom_tree", "twisted_old_tree"][i % 4], Vector3(tx, 0, tz), rng.randf_range(8.0, 15.0)))
	for i in 12:
		var tz := z - rng.randf_range(0.0, 40.0)
		var tx := (-1.0 if rng.randf() < 0.5 else 1.0) * rng.randf_range(4.4, 10.0)
		nodes.append(_run_prop(["round_bush", "fern", "flowers_red", "flowers_yellow", "red_spotted", "mossy_rock"][i % 6], Vector3(tx, 0, tz), rng.randf_range(0.7, 1.6)))
	run_tiles.append({"z": z, "nodes": nodes})

func _run_spawn() -> void:
	var z: float = run.next_z
	var r := rng.randf()
	if r < 0.38:
		var lane := rng.randi() % 3
		var rs := rng.randf_range(0.9, 1.15)
		run_items.append({"kind": "rock", "x": LANES[lane], "z": z, "h": 1.0, "node": _run_prop("boulder", Vector3(LANES[lane], 0, z), rs, false)})
		if rng.randf() < 0.4:
			var l2 := (lane + 1 + rng.randi() % 2) % 3
			run_items.append({"kind": "rock", "x": LANES[l2], "z": z, "h": 1.0, "node": _run_prop("boulder", Vector3(LANES[l2], 0, z), rs, false)})
	elif r < 0.62:
		_run_log(z)

	if run.dist > run.next_chest:
		run.next_chest = run.dist + rng.randf_range(700.0, 1100.0)
		var cl := rng.randi() % 3
		var rr := _roll_chest(minf(10.0, run.dist / 600.0))
		var ch := _make_chest(rr, 0.9)
		ch.position = Vector3(LANES[cl], 0, z - 7.0)
		run_items.append({"kind": "chest", "x": LANES[cl], "z": z - 7.0, "rarity": rr, "node": ch})
	var lane := rng.randi() % 3
	for i in 4 + rng.randi() % 4:
		var gold := rng.randf() < 0.15
		var bz := z - 3.0 - i * 1.4
		var b := Node3D.new()
		var mi := MeshInstance3D.new()
		mi.mesh = orb_mm.mesh
		if gold:
			var gm := StandardMaterial3D.new()
			gm.albedo_color = Color(1, 0.8, 0.25)
			gm.emission_enabled = true
			gm.emission = Color(1, 0.65, 0.1)
			mi.material_override = gm
		b.add_child(mi)
		add_child(b)
		b.position = Vector3(LANES[lane], 0.7, bz)
		run_items.append({"kind": "bug", "gold": gold, "x": LANES[lane], "z": bz, "node": b})
	run.next_z -= rng.randf_range(10.0, 16.0) * minf(1.4, run.speed / 9.0)

func _run_lane(step: int) -> void:
	if state == "play" and mode == "runner":
		run.lane = clampi(run.lane + step, 0, 2)

func _run_score() -> int:
	return int(run.dist / 2.0) + run.bugs * 10

func _run_tick(dt: float) -> void:
	run.speed = minf(24.0, run.speed + dt * 0.22)
	var sp: float = run.speed * (1.6 if fx.has("dash") else 1.0)
	player.position.z -= sp * dt
	run.dist += sp * dt
	player.position.x += (LANES[run.lane] - player.position.x) * minf(1.0, dt * 12.0)
	# jump and land
	var g := 26.0 * pow(maxf(psize, 0.5), 0.5) * (0.25 if fx.has("glide") and vel_y < 0.0 else 1.0)
	if want_jump and on_ground:
		vel_y = maxf(9.6, sqrt(2.0 * g * 1.3 * psize * BODY))
		on_ground = false
		player.act("jump")
	vel_y -= g * dt
	player.position.y += vel_y * dt
	if player.position.y <= 0.0:
		player.position.y = 0.0
		vel_y = 0.0
		on_ground = true
		slam = ""
	player.anim_tick(dt, true)
	for i in 3:
		skill_cd[i] = maxf(0.0, skill_cd[i] - dt)
	_skills_tick(dt)
	inv -= dt
	# skills that clear the way: anything in front gets smashed
	if want_bite or fx.has("fire") or fx.has("icebreath") or fx.has("shellspin"):
		var rng_ahead := 2.4 if want_bite else 5.0
		for it in run_items:
			if it.kind == "rock" or it.kind == "log":
				var dz: float = player.position.z - it.z
				if dz > -0.5 and dz < rng_ahead and (it.get("wide", false) or absf(it.x - player.position.x) < 1.2):
					it.dead = true
					burst(it.node.position + Vector3(0, 0.6, 0), Color(1, 0.54, 0.16) if fx.has("fire") else Color(0.86, 0.86, 0.86), 22, 0.8)
		if want_bite:
			player.act("attack")
	while run.next_z > player.position.z - 90.0:
		_run_spawn()
	var last: Dictionary = run_tiles[run_tiles.size() - 1]
	if last.z > player.position.z - 160.0:
		_run_tile(last.z - 40.0)
	while run_tiles.size() > 0 and run_tiles[0].z > player.position.z + 60.0:
		for n in run_tiles[0].nodes:
			n.queue_free()
		run_tiles.pop_front()
	var immune := fx.has("armour") or fx.has("dash") or fx.has("camo") or inv > 0.0
	var P := player.position
	for it in run_items:
		if it.get("dead", false):
			continue
		match it.kind:
			"chest":
				it.node.rotation.y += dt
				if absf(it.z - P.z) < 1.0 and absf(it.x - P.x) < 1.1:
					it.dead = true
					Save.add_chest(it.rarity)
					found.append(it.rarity)
					burst(it.node.position + Vector3(0, 0.6, 0), Data.RARITY[it.rarity].color, 30, 0.8)
					say("%s chest!" % Data.RARITY[it.rarity].name, 1.4)
			"bug":
				it.node.rotation.y += dt * 3.0
				it.node.position.y = 0.7 + sin(time_played * 6.0 + it.z) * 0.12
				var pull: bool = art == "bug_magnet" and it.z < P.z + 1.0 and P.z - it.z < 7.0 and absf(it.x - P.x) < 2.2
				if pull:
					it.node.position = it.node.position.lerp(P + Vector3(0, 0.7, 0), minf(1.0, dt * 8.0))
					it.x = it.node.position.x
					it.z = it.node.position.z
				if absf(it.z - P.z) < 0.9 and absf(it.x - P.x) < 0.95 and P.y < 1.6:
					it.dead = true
					run.bugs += 5 if it.gold else 1
					pop_num(it.node.position + Vector3(0, 0.5, 0), "+%d" % (50 if it.gold else 10), Color("ffd447") if it.gold else Color("8fe04a"), it.gold)
					Sfx.play("coin", -8.0)
					burst(it.node.position, Color(1, 0.78, 0.23) if it.gold else Color(0.72, 0.95, 0.3), 10, 0.5)
			_:
				if absf(it.z - P.z) < 0.75 and (it.get("wide", false) or absf(it.x - P.x) < 1.0) and P.y < it.h:
					if immune or fx.has("glide"):
						continue
					it.dead = true
					burst(it.node.position + Vector3(0, 0.6, 0), Color(0.86, 0.86, 0.86), 18, 0.8)
					run.hearts -= 1
					inv = 1.3
					player.act("hurt")
					say("Ouch!", 0.7)
					shake(0.5)
					hit_stop(0.06)
					if hurt_fx:
						hurt_fx.modulate.a = 1.0
						create_tween().tween_property(hurt_fx, "modulate:a", 0.0, 0.6)
					if run.hearts <= 0:
						if art == "phoenix_ember" and not run.ember:
							run.ember = true
							run.hearts = 1
							inv = 2.5
							say("Phoenix Ember! Back in the race!", 1.8)
						else:
							_run_over()
							return
	var keep: Array = []
	for it in run_items:
		if it.get("dead", false) or it.z > player.position.z + 8.0:
			it.node.queue_free()
		else:
			keep.append(it)
	run_items = keep
	lbl_level.text = "%d" % _run_score()
	lbl_sub.text = "🐛 %d  ·  %d m" % [run.bugs, int(run.dist)]
	bar_xp.visible = false
	bar_hp.visible = false
	lbl_lives.text = "❤️".repeat(maxi(0, run.hearts)) + "🤍".repeat(maxi(0, 3 - run.hearts))

func _run_over() -> void:
	state = "dead"
	Sfx.play("lose", 0.0, 0.0)
	for lb in lane_btns:
		lb.visible = false
	var sc := _run_score()
	var nb := Save.set_best("runner", sc)
	var fresh := Save.record_stat("runner", sc)
	end_title.text = "New high score!" if nb else "Game over"
	var lines: Array = ["%d points" % sc, "Distance %d m  -  %d bugs" % [int(run.dist), run.bugs], "Best: %d" % Save.best("runner")]
	if found.size() > 0:
		lines.append("Chests found: %s" % ", ".join(found.map(func(r): return Data.RARITY[r].name)))
	if fresh.size() > 0:
		lines.append("Unlocked: %s!" % ", ".join(fresh.map(func(sp): return Data.SPECIES[sp].name)))
	lines.append_array(_egg_lines())
	_show_end(lines)

# =====================================================================
# Creature Battles: one against one in a small ring, best of three rounds
func _bat_start() -> void:
	psize = 1.0
	apply_size()
	var pool: Array = Data.ORDER.filter(func(sp): return sp != player.species and sp != "mantis")
	var sp: String = pool[rng.randi() % pool.size()]
	var S: Dictionary = Data.SPECIES[sp]
	var sk := ""
	if S.has("skins"):
		var ks: Array = S.skins.keys()
		sk = ks[rng.randi() % ks.size()]
	var oskills: Array = Data.SKILLS.keys()
	oskills.shuffle()
	bat = {"round": 1, "wins": [0, 0], "sp": sp, "skin": sk, "skills": oskills.slice(0, 3), "done": false, "count": 0.0, "ember": false}
	_bat_round()

func _bat_round() -> void:
	if opp:
		mobs.erase(opp)
		opp.queue_free()
	opp = Mob.new()
	add_child(opp)
	opp.build(bat.sp, bat.skin)
	opp.kind = bat.sp
	opp.set_game_size(1.0)
	opp.size = 1.0
	opp.radius = BODY * 0.3
	opp.max_hp = 100.0
	opp.hp = 100.0
	opp.speed = player_speed() * 0.82
	opp.position = Vector3(0, terrain.height(0, -4), -4)
	opp.face_towards(Vector3(0, 0, 1), 1.0, 100.0)
	opp.blob.visible = q_level >= 1
	opp.cd = 1.0
	opp.wind = 0.0
	opp.charge = 0.0
	mobs = [opp]
	player.position = Vector3(0, terrain.height(0, 4), 4)
	player.face_towards(Vector3(0, 0, -1), 1.0, 100.0)
	hp = max_hp
	skill_cd = [0.0, 0.0, 0.0]
	fx = {}
	bat.done = false
	bat.count = 2.2
	bat.ai_t = 1.0
	bat.strafe = 1.0 if rng.randf() < 0.5 else -1.0
	bat.ocd = [0.0, 0.0, 0.0]
	bat.ofx = {}
	cam_yaw = PI
	boss_name_lbl.text = "%s  -  %s" % [Data.SPECIES[bat.sp].name, "you %d - %d them" % [bat.wins[0], bat.wins[1]]]
	boss_bar.value = 100
	boss_panel.visible = true
	_round_pop(bat.round)

func _round_pop(n: int) -> void:
	_level_pop(0, "")
	lvl_pop.text = "ROUND %d" % n
	Sfx.play("ding", -2.0, 0.0)
	await get_tree().create_timer(1.3).timeout
	if state == "play" and mode == "battle":
		_level_pop(0, "")
		lvl_pop.text = "FIGHT!"
		shake(0.25)
		Sfx.play("roar", -6.0, 0.0)

func _bat_hurt_opp(dmg: float) -> void:
	if bat.done or bat.count > 0.0:
		return
	if bat.ofx.has("armour") or bat.ofx.has("shellspin"):
		dmg *= 0.5
	opp.hp -= dmg / pow(psize, 1.25)
	opp.flash = 0.15
	opp.flash_hit()
	if opp.hp <= 0.0:
		_bat_round_end(true)

func _bat_hurt_me(web: float) -> void:
	if bat.done or bat.count > 0.0:
		return
	if fx.has("dash") or fx.has("burrow"):
		return
	if fx.has("camo") and rng.randf() < 0.6:
		return
	hp -= web * def_mul()
	player.act("hurt")
	if hp <= 0.0:
		if art == "phoenix_ember" and not bat.ember:
			bat.ember = true
			hp = max_hp * minf(1.0, 0.5 * art_kd)
			say("Phoenix Ember! You rise again!", 2.0)
			return
		_bat_round_end(false)

func _bat_round_end(won: bool) -> void:
	bat.done = true
	bat.wins[0 if won else 1] += 1
	(player if won else opp).act("happy")
	(opp if won else player).act("hurt")
	_level_pop(0, "")
	lvl_pop.text = "ROUND WON!" if won else "ROUND LOST"
	shake(0.4)
	if won:
		hit_stop(0.08)
	get_tree().create_timer(1.8).timeout.connect(func():
		if state != "play" or mode != "battle":
			return
		if bat.wins[0] >= 2 or bat.wins[1] >= 2:
			_bat_finish()
		else:
			bat.round += 1
			_bat_round())

func _bat_finish() -> void:
	state = "dead"
	var won: bool = bat.wins[0] > bat.wins[1]
	Save.battle_result(won)
	Sfx.play("win" if won else "lose", 0.0, 0.0)
	var fresh: Array = []
	var lines: Array = ["%d - %d" % [bat.wins[0], bat.wins[1]], "vs %s" % Data.SPECIES[bat.sp].name]
	if won:
		fresh = Save.record_stat("wins", 1, true)
		var r := rng.randf()
		if r < 0.15:
			Save.add_chest("rare")
			lines.append("You found a Rare chest!")
		elif r < 0.55:
			Save.add_chest("common")
			lines.append("You found a Common chest!")
		for k in Save.check_art_goals():
			lines.append("New artifact: %s!" % Data.ARTIFACTS[k].name)
	lines.append("Battles won: %d" % Save.stat("wins"))
	if fresh.size() > 0:
		lines.append("Unlocked: %s!" % ", ".join(fresh.map(func(sp): return Data.SPECIES[sp].name)))
	end_title.text = "Victory!" if won else "Defeated!"
	lines.append_array(_egg_lines())
	boss_panel.visible = false
	_show_end(lines)

func _bat_tick(dt: float) -> void:
	_hud()
	bar_xp.visible = false
	lbl_lives.visible = false
	sub_box.visible = false
	lbl_level.text = "%d - %d" % [bat.wins[0], bat.wins[1]]
	lbl_sub.text = "Round %d" % bat.round
	boss_bar.value = maxf(0.0, opp.hp)
	if bat.count > 0.0:
		bat.count -= dt
		opp.anim_tick(dt, false)
		if bat.count <= 0.0:
			say("FIGHT!", 0.8)
		return
	if bat.done:
		opp.anim_tick(dt, false)
		return
	var es := 0.45 if slowmo > 0.0 else 1.0
	var d: Vector3 = player.position - opp.position
	d.y = 0
	var dist := d.length()
	var reach := opp.radius + psize * BODY * 0.3 + 0.9
	opp.stun -= dt
	opp.cd -= dt
	bat.ai_t -= dt
	for i in 3:
		bat.ocd[i] -= dt
	for k in bat.ofx.keys():
		bat.ofx[k] -= dt
		if bat.ofx[k] <= 0.0:
			bat.ofx.erase(k)
	var mv := Vector3.ZERO
	if opp.stun <= 0.0:
		if dist > 2.1:
			mv = d.normalized()
		else:
			mv = Vector3(-d.z, 0, d.x).normalized() * bat.strafe * 0.6
			if rng.randf() < dt * 0.5:
				bat.strafe *= -1.0
		if fx.has("camo"):
			mv *= 0.3
		if opp.hp < 35.0 and dist < 3.0:
			mv = -d.normalized()
		opp.position += mv * opp.speed * es * (2.6 if bat.ofx.has("dash") else 1.0) * dt
		opp.face_towards(d, dt, 10.0)
		# bite
		if dist < reach and opp.cd <= 0.0 and rng.randf() < dt * 2.2 * 10.0:
			opp.cd = 0.45 / es
			opp.act("attack")
			_bat_hurt_me(9.0)
		# a skill now and then
		if bat.ai_t <= 0.0:
			bat.ai_t = rng.randf_range(0.8, 1.8)
			var i := rng.randi() % 3
			var k: String = bat.skills[i]
			if bat.ocd[i] <= 0.0 and _bat_skill_ok(k, dist):
				bat.ocd[i] = Data.SKILLS[k].cd
				_bat_opp_skill(k, d, dist)
	if opp.knock.length_squared() > 0.01:
		opp.position += opp.knock * dt
		opp.knock *= pow(0.02, dt)
	var l := Vector2(opp.position.x, opp.position.z).length()
	if l > bound_r:
		opp.position.x *= bound_r / l
		opp.position.z *= bound_r / l
	opp.position.y = terrain.height(opp.position.x, opp.position.z)
	opp.anim_tick(dt, mv.length() > 0.1)
	# keep the two apart
	var sep := player.position - opp.position
	sep.y = 0
	var mn := psize * BODY * 0.3 + opp.radius * 0.9
	if sep.length() < mn and sep.length() > 0.0001:
		var push := sep.normalized() * (mn - sep.length()) * 0.5
		player.position += push
		opp.position -= push

func _bat_skill_ok(k: String, dist: float) -> bool:
	match k:
		"superjump", "glide": return dist < 3.0
		"tongue", "pounce": return dist < 9.0 and dist > 2.5
		"camo": return opp.hp < 60.0
		"venom", "web": return dist < 9.0
		"tailwhip": return dist < 2.6
		"fire", "icebreath": return dist < 4.0
		"dash": return dist < 6.0
		"armour", "burrow": return opp.hp < 70.0
		"megabite": return dist < 2.2
		"groundpound": return dist < 3.2
		"sandtornado": return dist < 10.0
		"shellspin": return dist < 2.8
	return true

## The opponent's version of each skill, using the web game's damage numbers.
func _bat_opp_skill(k: String, d: Vector3, dist: float) -> void:
	var O := opp.position
	var dir := d.normalized()
	opp.face_towards(dir, 1.0, 100.0)
	var S: Dictionary = Data.SKILLS[k]
	if S.has("dur"):
		bat.ofx[k] = S.dur
	opp.act("react" if opp.has_clip("react") else "attack")
	var hit_if := func(r: float, dmg: float, stun := 0.0):
		var dd := player.position - opp.position
		dd.y = 0
		if dd.length() < r:
			_bat_hurt_me(dmg)
			if stun > 0.0:
				inv = maxf(inv, 0.0)
	match k:
		"venom", "web", "tongue":
			var dmg := 15.0 if k == "venom" else 6.0
			get_tree().create_timer(dist / 16.0).timeout.connect(func(): if not bat.done: _bat_hurt_me(dmg))
			var ball := MeshInstance3D.new()
			ball.mesh = _venom_mesh
			add_child(ball)
			ball.global_position = O + Vector3(0, 0.6, 0)
			var tw := create_tween()
			tw.tween_property(ball, "global_position", player.position + Vector3(0, 0.6, 0), dist / 16.0)
			tw.tween_callback(ball.queue_free)
		"tailwhip":
			ring(O, Color(1, 0.8, 0.4), 2.8)
			hit_if.call(2.6 + 0.6, 12.0)
		"megabite":
			hit_if.call(2.2 + 0.6, 26.0)
		"fire", "icebreath":
			var tot := 24.0 * 1.4 if k == "fire" else 12.0 * 1.3
			for j in 5:
				get_tree().create_timer(j * 0.28).timeout.connect(func():
					if bat.done:
						return
					burst(opp.position + opp.facing * 1.2 + Vector3(0, 0.6, 0), Color(1, 0.55, 0.15) if k == "fire" else Color(0.6, 0.9, 1.0), 12, 0.6)
					var dd := player.position - opp.position
					dd.y = 0
					if dd.length() < 4.6 and dd.normalized().dot(opp.facing) > 0.55:
						_bat_hurt_me(tot / 5.0))
		"groundpound", "superjump":
			get_tree().create_timer(0.5).timeout.connect(func():
				if bat.done:
					return
				ring(opp.position, Color(1, 0.69, 0.23), 4.5)
				var dd := player.position - opp.position
				dd.y = 0
				if dd.length() < 3.6 and on_ground:
					_bat_hurt_me(18.0 if k == "groundpound" else 12.0))
		"pounce":
			var tw := create_tween()
			tw.tween_property(opp, "position", player.position - dir * 1.2, 0.45)
			tw.tween_callback(func():
				ring(opp.position, Color(1, 0.83, 0.28), 2.4)
				var dd := player.position - opp.position
				dd.y = 0
				if dd.length() < 2.5:
					_bat_hurt_me(22.0))
		"sandtornado":
			get_tree().create_timer(dist / 7.0).timeout.connect(func():
				if bat.done:
					return
				burst(player.position + Vector3(0, 0.5, 0), Color(0.88, 0.72, 0.47), 20, 0.8)
				_bat_hurt_me(14.0))
		"shellspin":
			for j in 6:
				get_tree().create_timer(j * 0.35).timeout.connect(func():
					if bat.done:
						return
					var dd := player.position - opp.position
					dd.y = 0
					if dd.length() < 2.2:
						_bat_hurt_me(7.0))
		"dash":
			get_tree().create_timer(0.3).timeout.connect(func():
				var dd := player.position - opp.position
				dd.y = 0
				if dd.length() < 1.8 and not bat.done:
					_bat_hurt_me(10.0))
		"burrow":
			opp.visible = false
			get_tree().create_timer(2.2).timeout.connect(func():
				if not is_instance_valid(opp):
					return
				opp.visible = true
				opp.position = player.position - dir * 1.5
				ring(opp.position, Color(0.54, 0.42, 0.23), 3.2)
				var dd := player.position - opp.position
				dd.y = 0
				if dd.length() < 3.0 and not bat.done:
					_bat_hurt_me(16.0))
	say("%s uses %s!" % [Data.SPECIES[bat.sp].name.split(" the ")[0], S.name], 0.9)

# =====================================================================
# Effects
# ---------------------------------------------------------------- game feel: shake, hit-stop, numbers
var trauma := 0.0
var _nums: Array = []
var _num_i := 0
var _stop_until := 0

## Shake the camera (0..1). Bigger hits shake more; it settles by itself.
func shake(a: float) -> void:
	if not settings_shake:
		return
	trauma = minf(1.0, trauma + a)

## Freeze the action for a blink on a big hit, so it lands.
func hit_stop(sec: float) -> void:
	if Time.get_ticks_msec() < _stop_until:
		return
	_stop_until = Time.get_ticks_msec() + int(sec * 1000) + 120
	Engine.time_scale = 0.05
	get_tree().create_timer(sec, true, false, true).timeout.connect(func(): Engine.time_scale = 1.0)

## A number that pops out of whatever you hit and floats up.
func pop_num(at: Vector3, txt: String, col: Color, big := false) -> void:
	if _nums.is_empty():
		for i in 24:
			var l := Label3D.new()
			l.billboard = BaseMaterial3D.BILLBOARD_ENABLED
			l.no_depth_test = true
			l.fixed_size = true
			l.pixel_size = 0.0011
			l.font = UIS.title_font()
			l.font_size = 64
			l.outline_size = 14
			l.outline_modulate = Color(0.1, 0.06, 0.02, 0.9)
			l.render_priority = 10
			l.visible = false
			add_child(l)
			_nums.append(l)
	var l: Label3D = _nums[_num_i]
	_num_i = (_num_i + 1) % _nums.size()
	l.text = txt
	l.modulate = col
	l.font_size = 84 if big else 60
	l.position = at + Vector3(randf_range(-0.3, 0.3), 0, randf_range(-0.3, 0.3)) * psize
	l.visible = true
	l.scale = Vector3.ONE * 0.4
	var tw := create_tween()
	tw.tween_property(l, "scale", Vector3.ONE * (1.25 if big else 1.0), 0.12).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tw.parallel().tween_property(l, "position", l.position + Vector3(0, psize * 1.2, 0), 0.8).set_ease(Tween.EASE_OUT)
	tw.tween_property(l, "modulate:a", 0.0, 0.25)
	tw.tween_callback(func(): l.visible = false)

func _feel_tick(dt: float) -> void:
	var real := dt / maxf(0.05, Engine.time_scale)
	trauma = maxf(0.0, trauma - real * 1.5)
	if cam:
		var k := trauma * trauma
		var tt := Time.get_ticks_msec() * 0.001
		cam.h_offset = (sin(tt * 41.0) + sin(tt * 67.0) * 0.5) * k * 0.35 * maxf(1.0, psize * 0.5)
		cam.v_offset = (sin(tt * 53.0 + 1.3) + sin(tt * 29.0) * 0.5) * k * 0.3 * maxf(1.0, psize * 0.5)
	if lowhp_fx and state == "play":
		var low := hp < max_hp * 0.3 and mode != "runner"
		lowhp_fx.modulate.a = (0.45 + 0.35 * sin(Time.get_ticks_msec() * 0.006)) if low else 0.0

func _flash_screen(c: Color, t: float) -> void:
	var r := ColorRect.new()
	r.color = c
	r.set_anchors_preset(Control.PRESET_FULL_RECT)
	r.mouse_filter = Control.MOUSE_FILTER_IGNORE
	uroot.add_child(r)
	var tw := create_tween()
	tw.tween_property(r, "color:a", 0.0, t)
	tw.tween_callback(r.queue_free)

## The big "LEVEL 12" in the middle of the screen, with the new title when it changes.
func _level_pop(n: int, title: String) -> void:
	if lvl_pop == null:
		return
	lvl_pop.text = "LEVEL %d" % n if title == "" else "LEVEL %d\n%s!" % [n, title.to_upper()]
	lvl_pop.visible = true
	lvl_pop.pivot_offset = lvl_pop.size * 0.5
	lvl_pop.scale = Vector2(0.3, 0.3)
	lvl_pop.modulate = Color.WHITE
	var tw := create_tween()
	tw.tween_property(lvl_pop, "scale", Vector2(1.08, 1.08), 0.22).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tw.tween_property(lvl_pop, "scale", Vector2.ONE, 0.12)
	tw.tween_interval(0.55 if title == "" else 1.0)
	tw.tween_property(lvl_pop, "modulate:a", 0.0, 0.3)
	tw.tween_callback(func(): lvl_pop.visible = false)

func _fmt(n: float) -> String:
	if n >= 10000:
		return "%.1fk" % (n / 1000.0)
	return str(maxi(1, roundi(n)))

func ring(at: Vector3, col: Color, r: float) -> void:
	var mi := MeshInstance3D.new()
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.albedo_color = col
	mi.mesh = _ring_mesh
	mi.material_override = m
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(mi)
	mi.global_position = at + Vector3(0, 0.2, 0)
	mi.scale = Vector3.ONE * r * 0.2
	var tw := create_tween().set_parallel(true)
	tw.tween_property(mi, "scale", Vector3(r, r * 0.3, r), 0.45)
	tw.tween_property(m, "albedo_color:a", 0.0, 0.45)
	tw.chain().tween_callback(mi.queue_free)

func burst(at: Vector3, col: Color, n: int, sc: float) -> void:
	var p := CPUParticles3D.new()
	p.one_shot = true
	p.amount = maxi(4, n)
	p.lifetime = 0.6
	p.explosiveness = 0.95
	var ck := col.to_html()
	if not _burst_mats.has(ck):
		var m := StandardMaterial3D.new()
		m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		m.albedo_color = col
		_burst_mats[ck] = m
	p.mesh = _burst_mesh
	p.material_override = _burst_mats[ck]
	p.direction = Vector3.UP
	p.spread = 70.0
	p.initial_velocity_min = 2.0 * sc
	p.initial_velocity_max = 4.0 * sc
	p.gravity = Vector3(0, -9.0 * sc, 0)
	p.scale_amount_min = sc
	p.scale_amount_max = sc * 1.5
	add_child(p)
	p.global_position = at
	p.emitting = true
	get_tree().create_timer(1.2).timeout.connect(p.queue_free)

func _lightning(pts: Array, s: float) -> void:
	var im := ImmediateMesh.new()
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.albedo_color = Color(0.75, 0.95, 1.0)
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	var w := 0.09 * s
	im.surface_begin(Mesh.PRIMITIVE_TRIANGLES, m)
	var cp := cam.global_position
	for i in pts.size() - 1:
		var a: Vector3 = pts[i]
		var b: Vector3 = pts[i + 1]
		var side := (b - a).cross(cp - a).normalized() * w
		im.surface_add_vertex(a - side); im.surface_add_vertex(a + side); im.surface_add_vertex(b + side)
		im.surface_add_vertex(a - side); im.surface_add_vertex(b + side); im.surface_add_vertex(b - side)
	im.surface_end()
	var mi := MeshInstance3D.new()
	mi.mesh = im
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(mi)
	var tw := create_tween()
	tw.tween_property(m, "albedo_color:a", 0.0, 0.25)
	tw.tween_callback(mi.queue_free)

func say(t: String, secs: float) -> void:
	lbl_say.text = t
	lbl_say.visible = true
	say_t = secs

# =====================================================================
# UI helpers
func _box(bg: Color, border: Color = Color(0, 0, 0, 0), bw := 0, radius := 14) -> StyleBoxFlat:
	return UIS.box(bg, border, bw, radius)

func _label(t: String, size := 20, col := Color.WHITE) -> Label:
	return UIS.label(t, size, UIS.TEXT if col == Color.WHITE else col)

func _button(t: String, size := 26, col := Color(0.56, 0.88, 0.29)) -> Button:
	var kind = col
	if col.s < 0.12 and col.v > 0.6:
		kind = "dark"
	elif col == Color(0.56, 0.88, 0.29):
		kind = "primary"
	var b := UIS.button(t, kind, int(size * 0.85))
	b.pressed.connect(func(): Sfx.play("click", -6.0, 0.0))
	return b

func _panel(nm: String, w: float, h: float) -> VBoxContainer:
	var pc := PanelContainer.new()
	pc.set_anchors_preset(Control.PRESET_CENTER)
	pc.offset_left = -w / 2
	pc.offset_right = w / 2
	pc.offset_top = -h / 2
	pc.offset_bottom = h / 2
	pc.add_theme_stylebox_override("panel", UIS.box(UIS.PANEL_SOLID, UIS.EDGE, 1, 22, 18))
	pc.visible = false
	uroot.add_child(pc)
	panels[nm] = pc
	var v := VBoxContainer.new()
	v.alignment = BoxContainer.ALIGNMENT_CENTER
	v.add_theme_constant_override("separation", 12)
	pc.add_child(v)
	return v

func _show(nm: String) -> void:
	var was_on: bool = panels.has(nm) and panels[nm].visible
	for k in panels:
		panels[k].visible = k == nm
	# a quick fade and lift as each screen comes in
	if nm != "" and panels.has(nm) and not was_on and nm != "cards":
		var pn: Control = panels[nm]
		pn.modulate.a = 0.0
		var tw := create_tween()
		tw.tween_property(pn, "modulate:a", 1.0, 0.18).set_ease(Tween.EASE_OUT)
	if nm == "home":
		_home_enter()
	# the trophy hall replaces your creature while the Collection is open
	var col := nm == "collect"
	if hall:
		hall.visible = col
	if player and state == "menu":
		player.visible = not col
		podium.visible = not col
	if lab_bar:
		lab_bar.visible = nm in ["creatures", "bag", "collect", "edit"]
		if not lab_bar.visible:
			lab_tab = ""
	if nm != "":
		hud.visible = false

func _thumb(sp: String) -> Texture2D:
	if not _thumbs.has(sp):
		var p := "res://assets/thumbs/%s.webp" % sp
		_thumbs[sp] = load(p) if ResourceLoader.exists(p) else null
	return _thumbs[sp]

# =====================================================================
# UI
func _build_ui() -> void:
	ui = CanvasLayer.new()
	add_child(ui)
	uroot = Control.new()
	uroot.set_anchors_preset(Control.PRESET_FULL_RECT)
	uroot.mouse_filter = Control.MOUSE_FILTER_IGNORE
	uroot.theme = UIS.theme()
	ui.add_child(uroot)

	# ---- HUD ----
	hud = Control.new()
	hud.set_anchors_preset(Control.PRESET_FULL_RECT)
	hud.mouse_filter = Control.MOUSE_FILTER_IGNORE
	hud.visible = false
	uroot.add_child(hud)
	# Sizes and colours copied from the web game's style sheet (game.html), times K
	# (one web pixel on a phone held sideways is about 1.6 of our screen units).
	var K := 1.6
	var line := Color("2b4a36")
	var glass := Color(10 / 255.0, 24 / 255.0, 15 / 255.0, 0.72)
	# health: name and bar
	var lp := PanelContainer.new()
	hp_panel = lp
	lp.add_theme_stylebox_override("panel", UIS.box(glass, line, 1, int(12 * K), int(7 * K)))
	lp.position = Vector2(12 * K, 10 * K)
	lp.custom_minimum_size = Vector2(240 * K, 0)
	lp.mouse_filter = Control.MOUSE_FILTER_IGNORE
	hud.add_child(lp)
	var hpbox := UIS.vbox(int(3 * K))
	lp.add_child(hpbox)
	lbl_name = UIS.label(Data.SPECIES[player.species].name, int(12 * K), Color("9db7a2"))
	lbl_name.clip_text = true
	hpbox.add_child(lbl_name)
	bar_hp = ProgressBar.new()
	bar_hp.custom_minimum_size = Vector2(0, 10 * K)
	bar_hp.show_percentage = false
	bar_hp.add_theme_stylebox_override("background", UIS.box(Color("0c1a12"), Color(0, 0, 0, 0), 0, int(6 * K), 0))
	bar_hp.add_theme_stylebox_override("fill", UIS.box(Color("8fe85a"), Color(0, 0, 0, 0), 0, int(6 * K), 0))
	hpbox.add_child(bar_hp)
	# centre: the level box and, beside it, the growth bar and hearts
	var top_mid := UIS.hbox(int(8 * K))
	top_mid.set_anchors_preset(Control.PRESET_CENTER_TOP)
	top_mid.grow_horizontal = Control.GROW_DIRECTION_BOTH
	top_mid.offset_top = 10 * K
	top_mid.alignment = BoxContainer.ALIGNMENT_CENTER
	top_mid.mouse_filter = Control.MOUSE_FILTER_IGNORE
	hud.add_child(top_mid)
	var sc_box := PanelContainer.new()
	sc_box.add_theme_stylebox_override("panel", UIS.box(glass, line, 1, int(14 * K), int(4 * K)))
	sc_box.custom_minimum_size = Vector2(96 * K, 0)
	sc_box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	top_mid.add_child(sc_box)
	var mid := UIS.vbox(0)
	mid.alignment = BoxContainer.ALIGNMENT_CENTER
	sc_box.add_child(mid)
	lbl_level = UIS.label("Level 1", int(20 * K), UIS.LIME, true)
	lbl_level.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	mid.add_child(lbl_level)
	lbl_sub = UIS.label("", int(10 * K), Color("9db7a2"))
	lbl_sub.uppercase = true
	lbl_sub.add_theme_constant_override("shadow_offset_y", 0)
	lbl_sub.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	mid.add_child(lbl_sub)
	sub_box = PanelContainer.new()
	sub_box.add_theme_stylebox_override("panel", UIS.box(glass, Color(0, 0, 0, 0), 0, int(14 * K), int(5 * K)))
	sub_box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	top_mid.add_child(sub_box)
	var xr := UIS.vbox(int(3 * K))
	xr.alignment = BoxContainer.ALIGNMENT_CENTER
	sub_box.add_child(xr)
	bar_xp = ProgressBar.new()
	bar_xp.custom_minimum_size = Vector2(110 * K, 8 * K)
	bar_xp.show_percentage = false
	bar_xp.add_theme_stylebox_override("background", UIS.box(Color("0c1a12"), Color(0, 0, 0, 0), 0, int(5 * K), 0))
	bar_xp.add_theme_stylebox_override("fill", UIS.box(Color("dcd844"), Color(0, 0, 0, 0), 0, int(5 * K), 0))
	xr.add_child(bar_xp)
	lbl_lives = UIS.label("", int(13 * K), Color("ff8a7a"))
	lbl_lives.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	xr.add_child(lbl_lives)
	pw_bar = UIS.label("", int(13 * K), UIS.GOLD)
	pw_bar.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	pw_bar.set_anchors_preset(Control.PRESET_CENTER_TOP)
	pw_bar.offset_left = -300 * K / 1.6
	pw_bar.offset_right = 300 * K / 1.6
	pw_bar.offset_top = 66 * K
	pw_bar.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	hud.add_child(pw_bar)
	# pause, and the radar beside it
	var menu_btn := Button.new()
	menu_btn.text = "❚❚"
	menu_btn.focus_mode = Control.FOCUS_NONE
	menu_btn.add_theme_font_size_override("font_size", int(16 * K))
	for st in ["normal", "hover", "pressed"]:
		menu_btn.add_theme_stylebox_override(st, UIS.box(glass if st != "pressed" else Color(0.72, 0.95, 0.3, 0.35), line, 1, int(12 * K), 0))
	menu_btn.add_theme_stylebox_override("focus", StyleBoxEmpty.new())
	menu_btn.set_anchors_preset(Control.PRESET_TOP_RIGHT)
	menu_btn.offset_left = -(12 + 44) * K
	menu_btn.offset_right = -12 * K
	menu_btn.offset_top = 10 * K
	menu_btn.offset_bottom = (10 + 44) * K
	menu_btn.pressed.connect(func():
		if state == "play":
			_joy_reset()
			state = "paused"
			_show("pause"))
	hud.add_child(menu_btn)
	radar = preload("res://scripts/radar.gd").new()
	radar.g = self
	radar.set_anchors_preset(Control.PRESET_TOP_RIGHT)
	radar.offset_left = -(12 + 54 + 86) * K
	radar.offset_right = -(12 + 54) * K
	radar.offset_top = 8 * K
	radar.offset_bottom = (8 + 86) * K
	radar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	hud.add_child(radar)
	radar.visible = mode == "world"
	lbl_fps = UIS.label("", 12, Color(0.8, 1, 0.8))
	lbl_fps.set_anchors_preset(Control.PRESET_TOP_RIGHT)
	lbl_fps.offset_left = -120
	lbl_fps.offset_right = -12 * K
	lbl_fps.offset_top = (10 + 46) * K
	lbl_fps.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	lbl_fps.visible = show_stats
	hud.add_child(lbl_fps)

	# Bug Hunt shopping list (web: gold-edged glass card, top right)
	lbl_goals = UIS.label("", int(15 * K), Color.WHITE)
	var gp := PanelContainer.new()
	gp.add_theme_stylebox_override("panel", UIS.box(Color(10 / 255.0, 24 / 255.0, 15 / 255.0, 0.78), Color(1, 0.83, 0.28, 0.5), 2, int(18 * K), int(9 * K)))
	gp.set_anchors_preset(Control.PRESET_TOP_RIGHT)
	gp.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	gp.offset_right = -12 * K
	gp.offset_top = (12 + 54) * K
	gp.mouse_filter = Control.MOUSE_FILTER_IGNORE
	gp.add_child(lbl_goals)
	hud.add_child(gp)
	goals_panel = gp
	gp.visible = false

	# red edges when you get hurt, and a slow red pulse when health is low
	for i in 2:
		var vr := TextureRect.new()
		var vg := Gradient.new()
		vg.offsets = PackedFloat32Array([0.0, 0.55, 1.0])
		vg.colors = PackedColorArray([Color(0.8, 0, 0, 0), Color(0.8, 0, 0, 0.05), Color(0.85, 0.05, 0.02, 0.55)])
		var vt := GradientTexture2D.new()
		vt.gradient = vg
		vt.fill = GradientTexture2D.FILL_RADIAL
		vt.fill_from = Vector2(0.5, 0.5)
		vt.fill_to = Vector2(1.1, 0.5)
		vr.texture = vt
		vr.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		vr.stretch_mode = TextureRect.STRETCH_SCALE
		vr.set_anchors_preset(Control.PRESET_FULL_RECT)
		vr.mouse_filter = Control.MOUSE_FILTER_IGNORE
		vr.modulate.a = 0.0
		hud.add_child(vr)
		hud.move_child(vr, 0)
		if i == 0:
			hurt_fx = vr
		else:
			lowhp_fx = vr
	lvl_pop = UIS.label("", 64, Color("ffd447"), true)
	lvl_pop.add_theme_color_override("font_shadow_color", Color("6a3a08"))
	lvl_pop.add_theme_constant_override("shadow_offset_x", 0)
	lvl_pop.add_theme_constant_override("shadow_offset_y", 6)
	lvl_pop.add_theme_color_override("font_outline_color", Color(0.15, 0.08, 0.0))
	lvl_pop.add_theme_constant_override("outline_size", 10)
	lvl_pop.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	lvl_pop.set_anchors_preset(Control.PRESET_CENTER)
	lvl_pop.grow_horizontal = Control.GROW_DIRECTION_BOTH
	lvl_pop.grow_vertical = Control.GROW_DIRECTION_BOTH
	lvl_pop.offset_top = -170
	lvl_pop.offset_bottom = -20
	lvl_pop.offset_left = -400
	lvl_pop.offset_right = 400
	lvl_pop.visible = false
	lvl_pop.mouse_filter = Control.MOUSE_FILTER_IGNORE
	hud.add_child(lvl_pop)
	lbl_stats = _label("", 13, Color(0.85, 1, 0.85))
	lbl_stats.set_anchors_preset(Control.PRESET_BOTTOM_LEFT)
	lbl_stats.offset_left = 16
	lbl_stats.offset_top = -52
	lbl_stats.offset_right = 600
	lbl_stats.offset_bottom = -8
	lbl_stats.visible = show_stats
	uroot.add_child(lbl_stats)

	# messages: Bungee, white with a dark drop, about a quarter of the way down
	lbl_say = UIS.label("", int(15 * K), Color.WHITE, true)
	lbl_say.add_theme_color_override("font_shadow_color", Color(0, 0, 0, 0.5))
	lbl_say.add_theme_constant_override("shadow_offset_x", 0)
	lbl_say.add_theme_constant_override("shadow_offset_y", int(3 * K))
	lbl_say.set_anchors_preset(Control.PRESET_CENTER_TOP)
	lbl_say.offset_top = 720 * 0.3
	lbl_say.offset_left = -460
	lbl_say.offset_right = 460
	lbl_say.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	lbl_say.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	lbl_say.visible = false
	uroot.add_child(lbl_say)

	# boss bar: gold-edged, red fill
	boss_panel = VBoxContainer.new()
	boss_panel.set_anchors_preset(Control.PRESET_CENTER_TOP)
	boss_panel.grow_horizontal = Control.GROW_DIRECTION_BOTH
	boss_panel.offset_top = (8 + 64) * K + 30
	boss_panel.offset_left = -260 * K
	boss_panel.offset_right = 260 * K
	boss_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	boss_panel.visible = false
	boss_panel.add_theme_constant_override("separation", 8)
	hud.add_child(boss_panel)
	boss_name_lbl = UIS.label("", int(17 * K), Color("ffd84a"), true)
	boss_name_lbl.add_theme_color_override("font_shadow_color", Color(0, 0, 0, 0.6))
	boss_name_lbl.add_theme_constant_override("shadow_offset_y", 3)
	boss_name_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	boss_panel.add_child(boss_name_lbl)
	boss_bar = ProgressBar.new()
	boss_bar.custom_minimum_size = Vector2(0, 20 * K)
	boss_bar.show_percentage = false
	boss_bar.value = 100
	boss_bar.add_theme_stylebox_override("background", UIS.box(Color(20 / 255.0, 8 / 255.0, 8 / 255.0, 0.75), Color("ffd84a"), 3, int(12 * K), 0))
	boss_bar.add_theme_stylebox_override("fill", UIS.box(Color("ff5a30"), Color(0, 0, 0, 0), 0, int(12 * K), 0))
	boss_panel.add_child(boss_bar)

	# touch controls (web: #joy, .cbtn, .skillbtn)
	joy_base = Panel.new()
	joy_base.add_theme_stylebox_override("panel", UIS.box(Color(1, 1, 1, 0.07), Color(1, 1, 1, 0.18), 2, int(65 * K), 0))
	joy_base.size = Vector2(130, 130) * K
	joy_base.visible = false
	joy_base.mouse_filter = Control.MOUSE_FILTER_IGNORE
	hud.add_child(joy_base)
	joy_knob = Panel.new()
	joy_knob.add_theme_stylebox_override("panel", UIS.box(Color(184 / 255.0, 242 / 255.0, 76 / 255.0, 0.55), Color(1, 1, 1, 0.4), 2, int(30 * K), 0))
	joy_knob.size = Vector2(60, 60) * K
	joy_knob.visible = false
	joy_knob.mouse_filter = Control.MOUSE_FILTER_IGNORE
	hud.add_child(joy_knob)
	var pad := 14 * K
	var jb := _round_btn("⤒", 78 * K, Color(184 / 255.0, 242 / 255.0, 76 / 255.0, 0.25), UIS.LIME, int(26 * K))
	jb.set_anchors_preset(Control.PRESET_BOTTOM_RIGHT)
	jb.offset_right = -pad
	jb.offset_left = -pad - 78 * K
	jb.offset_bottom = -pad
	jb.offset_top = -pad - 78 * K
	btn_jump = jb
	hud.add_child(jb)
	var bb := _round_btn("🦷", 64 * K, Color(10 / 255.0, 24 / 255.0, 15 / 255.0, 0.7), Color(1, 1, 1, 0.25), int(22 * K))
	bb.set_anchors_preset(Control.PRESET_BOTTOM_RIGHT)
	bb.offset_right = -pad - (78 + 10) * K
	bb.offset_left = bb.offset_right - 64 * K
	bb.offset_bottom = -pad
	bb.offset_top = -pad - 64 * K
	btn_bite = bb
	hud.add_child(bb)
	# runner: left and right lane buttons, bottom left
	for i in 2:
		var lb := _round_btn("‹" if i == 0 else "›", 64 * K, Color(10 / 255.0, 24 / 255.0, 15 / 255.0, 0.7), Color(1, 1, 1, 0.25), int(44 * K))
		lb.set_anchors_preset(Control.PRESET_BOTTOM_LEFT)
		lb.offset_left = pad + i * (64 + 10) * K
		lb.offset_right = lb.offset_left + 64 * K
		lb.offset_bottom = -pad
		lb.offset_top = -pad - 64 * K
		lb.visible = false
		hud.add_child(lb)
		lane_btns.append(lb)
	# three skill buttons in a row above BITE and JUMP
	var sw := 70 * K
	var sg := 8 * K
	for i in 3:
		var sb := Button.new()
		sb.focus_mode = Control.FOCUS_NONE
		sb.mouse_filter = Control.MOUSE_FILTER_IGNORE
		sb.clip_contents = true
		sb.set_anchors_preset(Control.PRESET_BOTTOM_RIGHT)
		sb.offset_right = -pad - (2 - i) * (sw + sg)
		sb.offset_left = sb.offset_right - sw
		sb.offset_bottom = -pad - 78 * K - 10 * K
		sb.offset_top = sb.offset_bottom - sw
		var cd_shade := ColorRect.new()
		cd_shade.color = Color(0, 0, 0, 0.6)
		cd_shade.set_anchors_preset(Control.PRESET_BOTTOM_WIDE)
		cd_shade.offset_top = 0
		cd_shade.mouse_filter = Control.MOUSE_FILTER_IGNORE
		sb.add_child(cd_shade)
		var sv := UIS.vbox(int(2 * K))
		sv.set_anchors_preset(Control.PRESET_FULL_RECT)
		sv.alignment = BoxContainer.ALIGNMENT_CENTER
		sv.mouse_filter = Control.MOUSE_FILTER_IGNORE
		sb.add_child(sv)
		var il := UIS.label("", int(24 * K), Color("ffb53c"))
		il.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		il.mouse_filter = Control.MOUSE_FILTER_IGNORE
		sv.add_child(il)
		var nl := UIS.label("", int(9.5 * K), UIS.TEXT)
		nl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		nl.add_theme_constant_override("shadow_offset_y", 0)
		nl.mouse_filter = Control.MOUSE_FILTER_IGNORE
		sv.add_child(nl)
		sb.set_meta("icon", il)
		sb.set_meta("name", nl)
		sb.set_meta("shade", cd_shade)
		hud.add_child(sb)
		skill_btns.append(sb)
	_skill_style_cache = {}

	_build_home()
	_build_starter()
	_build_worlds()
	_build_lab()
	_build_bag()
	_build_pause()

	_build_end()

	# ---- cards ----
	var cwrap := ColorRect.new()
	cwrap.color = Color(6 / 255.0, 10 / 255.0, 8 / 255.0, 0.72)
	cwrap.set_anchors_preset(Control.PRESET_FULL_RECT)
	cwrap.visible = false
	uroot.add_child(cwrap)
	panels["cards"] = cwrap
	var cp := VBoxContainer.new()
	cp.set_anchors_preset(Control.PRESET_FULL_RECT)
	cp.alignment = BoxContainer.ALIGNMENT_CENTER
	cp.add_theme_constant_override("separation", 6)
	cwrap.add_child(cp)
	cards_title = UIS.label("", 50, Color("ffd447"), true)
	cards_title.add_theme_color_override("font_shadow_color", Color("6a3a08"))
	cards_title.add_theme_constant_override("shadow_offset_x", 0)
	cards_title.add_theme_constant_override("shadow_offset_y", 5)
	cards_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	cp.add_child(cards_title)
	cards_sub = UIS.label("", 24)
	cards_sub.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	cp.add_child(cards_sub)
	var gap := Control.new()
	gap.custom_minimum_size = Vector2(0, 14)
	cp.add_child(gap)
	cards_row = HBoxContainer.new()
	cards_row.alignment = BoxContainer.ALIGNMENT_CENTER
	cards_row.add_theme_constant_override("separation", 18)
	cp.add_child(cards_row)

# ---- home: the title, your creature turning on the spot, and where to go
func _build_home() -> void:
	# the whole home screen is one layer; the creature on its podium shows through the middle
	var root := Control.new()
	root.set_anchors_preset(Control.PRESET_FULL_RECT)
	root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.visible = false
	uroot.add_child(root)
	panels["home"] = root
	# a soft dark fade behind the left side so the cards stand out from the world
	var wash := TextureRect.new()
	var wg := Gradient.new()
	wg.offsets = PackedFloat32Array([0.0, 0.42, 0.58])
	wg.colors = PackedColorArray([Color(4 / 255.0, 12 / 255.0, 8 / 255.0, 0.72), Color(4 / 255.0, 12 / 255.0, 8 / 255.0, 0.45), Color(4 / 255.0, 12 / 255.0, 8 / 255.0, 0.0)])
	var wt := GradientTexture2D.new()
	wt.gradient = wg
	wt.fill_from = Vector2(0, 0.5)
	wt.fill_to = Vector2(1, 0.5)
	wt.width = 256
	wt.height = 4
	wash.texture = wt
	wash.stretch_mode = TextureRect.STRETCH_SCALE
	wash.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	wash.set_anchors_preset(Control.PRESET_FULL_RECT)
	wash.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(wash)
	# cinematic edges and drifting golden motes
	var vig := TextureRect.new()
	var vg := Gradient.new()
	vg.offsets = PackedFloat32Array([0.0, 0.6, 1.0])
	vg.colors = PackedColorArray([Color(0, 0, 0, 0), Color(0, 0, 0, 0.08), Color(0.0, 0.03, 0.01, 0.5)])
	var vt := GradientTexture2D.new()
	vt.gradient = vg
	vt.fill = GradientTexture2D.FILL_RADIAL
	vt.fill_from = Vector2(0.55, 0.45)
	vt.fill_to = Vector2(1.15, 0.45)
	vig.texture = vt
	vig.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	vig.stretch_mode = TextureRect.STRETCH_SCALE
	vig.set_anchors_preset(Control.PRESET_FULL_RECT)
	vig.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(vig)
	var motes := CPUParticles2D.new()
	motes.amount = 26
	motes.lifetime = 9.0
	motes.preprocess = 9.0
	motes.emission_shape = CPUParticles2D.EMISSION_SHAPE_RECTANGLE
	motes.emission_rect_extents = Vector2(1000, 20)
	motes.position = Vector2(800, 760)
	motes.direction = Vector2(0, -1)
	motes.spread = 25.0
	motes.gravity = Vector2.ZERO
	motes.initial_velocity_min = 25.0
	motes.initial_velocity_max = 60.0
	motes.scale_amount_min = 2.0
	motes.scale_amount_max = 4.5
	var mg := Gradient.new()
	mg.offsets = PackedFloat32Array([0.0, 0.2, 0.8, 1.0])
	mg.colors = PackedColorArray([Color(1, 0.9, 0.5, 0), Color(1, 0.9, 0.5, 0.7), Color(1, 0.9, 0.5, 0.5), Color(1, 0.9, 0.5, 0)])
	motes.color_ramp = mg
	root.add_child(motes)
	var K := 1.6
	# logo
	var logo := Control.new()
	logo.position = Vector2(30, 14)
	logo.rotation = deg_to_rad(-3)
	logo.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(logo)
	var tiny_f := FontVariation.new()
	tiny_f.base_font = UIS.title_font()
	tiny_f.spacing_glyph = 9
	var t1 := Label.new()
	t1.text = "TINY"
	t1.add_theme_font_override("font", tiny_f)
	t1.add_theme_font_size_override("font_size", 28)
	t1.add_theme_color_override("font_color", Color("bff36a"))
	t1.add_theme_color_override("font_shadow_color", Color("1d4a14"))
	t1.add_theme_constant_override("shadow_offset_x", 0)
	t1.add_theme_constant_override("shadow_offset_y", 4)
	t1.position = Vector2(5, 0)
	logo.add_child(t1)
	var t2 := Label.new()
	t2.text = "TITANS"
	t2.add_theme_font_override("font", load("res://assets/fonts/bungee_shade.woff2"))
	t2.add_theme_font_size_override("font_size", 62)
	t2.add_theme_color_override("font_color", Color("ffcf3f"))
	t2.add_theme_color_override("font_shadow_color", Color("8a4b0e"))
	t2.add_theme_constant_override("shadow_offset_x", 0)
	t2.add_theme_constant_override("shadow_offset_y", 6)
	t2.position = Vector2(0, 26)
	logo.add_child(t2)
	var lt := create_tween().set_loops()
	lt.tween_property(logo, "rotation", deg_to_rad(-1.5), 1.8).set_trans(Tween.TRANS_SINE)
	lt.tween_property(logo, "rotation", deg_to_rad(-3.5), 1.8).set_trans(Tween.TRANS_SINE)
	var LX := 30.0
	var LW := 730.0
	mode_best = {}
	# the hero: Open World, big
	var hero := _home_card(Vector2(LX, 128), Vector2(LW, 222), Color("3f9a3a"), Color("0f3a22"), Color("8fe04a"))
	root.add_child(hero)
	home_cards = [hero]
	var hv := UIS.vbox(2)
	hv.position = Vector2(28, 20)
	hv.size = Vector2(LW * 0.6, 190)
	hv.mouse_filter = Control.MOUSE_FILTER_IGNORE
	hero.add_child(hv)
	var htag := UIS.label("🌍  ADVENTURE", 17, Color("cfff9a"))
	htag.add_theme_constant_override("shadow_offset_y", 0)
	hv.add_child(htag)
	hv.add_child(UIS.label("Open World", 50, Color.WHITE, true))
	var hd := UIS.label("Grow from a tiny hatchling to a Titan. Five worlds, five bosses.", 19, Color(1, 1, 1, 0.85))
	hd.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	hv.add_child(hd)
	var hb := UIS.label("", 19, Color("ffd447"))
	hv.add_child(hb)
	mode_best["world"] = hb
	hero_boss = TextureRect.new()
	hero_boss.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	hero_boss.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	hero_boss.position = Vector2(LW - 290, 6)
	hero_boss.size = Vector2(250, 150)
	hero_boss.mouse_filter = Control.MOUSE_FILTER_IGNORE
	hero.add_child(hero_boss)
	var play := PanelContainer.new()
	var psb := UIS.box(UIS.LIME, Color(0, 0, 0, 0), 0, 40, 0)
	psb.content_margin_left = 30
	psb.content_margin_right = 30
	psb.content_margin_top = 10
	psb.content_margin_bottom = 10
	psb.shadow_color = Color(0.72, 0.95, 0.3, 0.45)
	psb.shadow_size = 14
	play.add_theme_stylebox_override("panel", psb)
	play.position = Vector2(LW - 240, 150)
	play.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var pl := UIS.label("▶  PLAY", 30, UIS.DARK_TEXT, true)
	pl.add_theme_constant_override("shadow_offset_y", 0)
	play.add_child(pl)
	hero.add_child(play)
	play.pivot_offset = Vector2(105, 30)
	var pt := create_tween().set_loops()
	pt.tween_property(play, "scale", Vector2(1.06, 1.06), 0.7).set_trans(Tween.TRANS_SINE)
	pt.tween_property(play, "scale", Vector2.ONE, 0.7).set_trans(Tween.TRANS_SINE)
	# a band of light that sweeps across the big card now and then
	var shine := TextureRect.new()
	var sg := Gradient.new()
	sg.offsets = PackedFloat32Array([0.0, 0.5, 1.0])
	sg.colors = PackedColorArray([Color(1, 1, 1, 0), Color(1, 1, 1, 0.16), Color(1, 1, 1, 0)])
	var sgt := GradientTexture2D.new()
	sgt.gradient = sg
	sgt.width = 64
	sgt.height = 4
	shine.texture = sgt
	shine.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	shine.stretch_mode = TextureRect.STRETCH_SCALE
	shine.size = Vector2(140, 300)
	shine.rotation = deg_to_rad(18)
	shine.position = Vector2(-200, -40)
	shine.mouse_filter = Control.MOUSE_FILTER_IGNORE
	hero.clip_contents = true
	hero.add_child(shine)
	var sw := create_tween().set_loops()
	sw.tween_interval(2.2)
	sw.tween_property(shine, "position:x", LW + 60, 1.1).from(-200.0).set_trans(Tween.TRANS_SINE)
	hero.pressed.connect(func():
		Sfx.play("click", -6.0, 0.0)
		_refresh_worlds()
		_show("worlds"))
	# three more modes as coloured tiles
	var tiles := [
		["🏃", "Endless Runner", "runner", Color("ff9a3a"), Color("5a2a0a")],
		["🐛", "Bug Hunt", "hunt", Color("e8c23a"), Color("4a3a08")],
		["⚔️", "Creature Battles", "battle", Color("ff5a4a"), Color("4a1010")],
	]
	var tw := (LW - 24.0) / 3.0
	for i in tiles.size():
		var T: Array = tiles[i]
		var c := _home_card(Vector2(LX + i * (tw + 12), 366), Vector2(tw, 176), T[3], T[4], T[3])
		root.add_child(c)
		home_cards.append(c)
		var cv := UIS.vbox(0)
		cv.position = Vector2(20, 14)
		cv.size = Vector2(tw - 40, 150)
		cv.mouse_filter = Control.MOUSE_FILTER_IGNORE
		c.add_child(cv)
		cv.add_child(UIS.label(T[0], 44))
		var tn := UIS.label(T[1], 22, Color.WHITE, true)
		tn.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		cv.add_child(tn)
		var tb := UIS.label("", 16, Color(1, 1, 1, 0.85))
		tb.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		tb.add_theme_constant_override("shadow_offset_y", 0)
		cv.add_child(tb)
		mode_best[T[2]] = tb
		var key: String = T[2]
		c.pressed.connect(func():
			Sfx.play("click", -6.0, 0.0)
			_go({"mode": key}))
	# the Lab, in three buttons with little counters
	home_badges = {}
	var util := [["🎒", "Creatures", "creatures"], ["🎁", "Artifacts", "bag"], ["🏆", "Collection", "collect"]]
	for i in util.size():
		var U: Array = util[i]
		var c := _home_card(Vector2(LX + i * (tw + 12), 556), Vector2(tw, 74), Color("1c3426"), Color("0e1d14"), Color(1, 1, 1, 0.14))
		root.add_child(c)
		home_cards.append(c)
		var h := UIS.hbox(8)
		h.position = Vector2(16, 0)
		h.size = Vector2(tw - 26, 74)
		h.mouse_filter = Control.MOUSE_FILTER_IGNORE
		c.add_child(h)
		var ic := UIS.label(U[0], 30)
		ic.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		h.add_child(ic)
		var ul := UIS.label(U[1], 19, Color.WHITE, true)
		ul.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		ul.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		h.add_child(ul)
		var badge := PanelContainer.new()
		badge.add_theme_stylebox_override("panel", UIS.box(Color("ff5a4a"), Color(0, 0, 0, 0), 0, 20, 4))
		badge.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		badge.mouse_filter = Control.MOUSE_FILTER_IGNORE
		var bl := UIS.label("", 15, Color.WHITE)
		bl.add_theme_constant_override("shadow_offset_y", 0)
		badge.add_child(bl)
		h.add_child(badge)
		home_badges[U[2]] = [badge, bl]
		var tab: String = U[2]
		c.pressed.connect(func():
			Sfx.play("click", -6.0, 0.0)
			_open_lab_tab(tab))
	home_best = UIS.label("", 16, Color("9db7a2"))
	home_best.visible = false
	root.add_child(home_best)
	# settings, top right
	var gear := _round_btn("⚙️", 64, Color(10 / 255.0, 24 / 255.0, 15 / 255.0, 0.55), Color(1, 1, 1, 0.25), 30)
	gear.mouse_filter = Control.MOUSE_FILTER_STOP
	gear.set_anchors_preset(Control.PRESET_TOP_RIGHT)
	gear.offset_left = -88
	gear.offset_right = -24
	gear.offset_top = 18
	gear.offset_bottom = 82
	gear.pressed.connect(func(): _show("settings"))
	root.add_child(gear)
	# the creature side: arrows either side, a name plate under the podium
	var CX := 0.0  # set by anchors below: centre of the right-hand space
	for i in 2:
		var ab := _round_btn("‹" if i == 0 else "›", 72, Color(10 / 255.0, 24 / 255.0, 15 / 255.0, 0.55), Color(1, 1, 1, 0.25), 52)
		ab.mouse_filter = Control.MOUSE_FILTER_STOP
		ab.anchor_left = 0.0
		ab.anchor_right = 0.0
		ab.anchor_top = 0.42
		ab.anchor_bottom = 0.42
		ab.offset_top = -36
		ab.offset_bottom = 36
		home_arrows_list.append(ab)
		ab.pressed.connect(_cycle_creature.bind(-1 if i == 0 else 1))
		root.add_child(ab)
	var hint := UIS.label("Drag to spin · tap to say hi", 16, Color(1, 1, 1, 0.6))
	hint.mouse_filter = Control.MOUSE_FILTER_IGNORE
	home_hint = hint
	root.add_child(hint)
	var card := PanelContainer.new()
	var csb := UIS.box(Color(10 / 255.0, 22 / 255.0, 15 / 255.0, 0.88), Color(1, 207 / 255.0, 63 / 255.0, 0.45), 2, 26, 14)
	csb.shadow_color = Color(0, 0, 0, 0.4)
	csb.shadow_size = 14
	card.add_theme_stylebox_override("panel", csb)
	card.anchor_top = 1.0
	card.anchor_bottom = 1.0
	card.grow_vertical = Control.GROW_DIRECTION_BEGIN
	card.offset_bottom = -22
	card.custom_minimum_size = Vector2(560, 0)
	home_plate = card
	root.add_child(card)
	var cv2 := UIS.vbox(6)
	card.add_child(cv2)
	var nrow := UIS.hbox(10)
	cv2.add_child(nrow)
	home_name = UIS.label("", 30, Color.WHITE, true)
	home_name.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	nrow.add_child(home_name)
	var be := UIS.button("🎨 Edit", "dark", 18)
	be.custom_minimum_size = Vector2(110, 44)
	be.pressed.connect(func(): _open_lab_tab("edit"))
	nrow.add_child(be)
	home_blurb = UIS.label("", 16, Color("9db7a2"))
	home_blurb.visible = false
	cv2.add_child(home_blurb)
	home_chips = HFlowContainer.new()
	home_chips.add_theme_constant_override("h_separation", 8)
	home_chips.add_theme_constant_override("v_separation", 6)
	cv2.add_child(home_chips)
	home_stats = UIS.hbox(8)
	home_stats.visible = false
	cv2.add_child(home_stats)
	home_boss = UIS.button("", Color("ffc83a"), 20)
	for st in ["normal", "hover", "pressed"]:
		home_boss.add_theme_stylebox_override(st, UIS.box(Color("2a3a1e") if st != "pressed" else Color("3a4a2e"), Color("ffc83a"), 2, 20, 10))
	for st in ["font_color", "font_hover_color", "font_pressed_color"]:
		home_boss.add_theme_color_override(st, Color("ffd447"))
	home_boss.position = Vector2(LX + LW - 380, 82)
	home_boss.custom_minimum_size = Vector2(380, 40)
	home_boss.pressed.connect(func():
		var nxt := mini(3, Save.mantis_stage() + 1)
		_go({"mode": "throne", "stage": nxt}))
	root.add_child(home_boss)
	_place_home_right()
	get_viewport().size_changed.connect(_place_home_right)
	_build_settings()

## A game-mode card: coloured icon tile, name and a line about it.
## A big tappable menu card: rounded gradient, bright edge, presses down a little.
func _home_card(pos: Vector2, sz: Vector2, c1: Color, c2: Color, edge: Color) -> Button:
	var b := Button.new()
	b.focus_mode = Control.FOCUS_NONE
	b.position = pos
	b.size = sz
	b.custom_minimum_size = sz
	for st in ["normal", "hover", "pressed", "focus"]:
		b.add_theme_stylebox_override(st, StyleBoxEmpty.new())
	var g := UIS.grad(c1.darkened(0.15), c2, 26.0, Color(edge.r, edge.g, edge.b, 0.55), 2.5, Color(1, 1, 1, 0.12))
	g.set_anchors_preset(Control.PRESET_FULL_RECT)
	b.add_child(g)
	b.pivot_offset = sz * 0.5
	b.button_down.connect(func():
		b.scale = Vector2(0.97, 0.97))
	b.button_up.connect(func():
		create_tween().tween_property(b, "scale", Vector2.ONE, 0.12))
	return b

## Put the creature's arrows, hint and name plate in the middle of the space right of the cards.
func _place_home_right() -> void:
	if home_plate == null:
		return
	var W := get_viewport().get_visible_rect().size.x
	var cx := (790.0 + W) * 0.5
	home_cx = cx / W
	home_plate.offset_left = cx - 280
	home_plate.offset_right = cx + 280
	home_arrows_list[0].offset_left = cx - 300
	home_arrows_list[0].offset_right = cx - 228
	home_arrows_list[1].offset_left = cx + 228
	home_arrows_list[1].offset_right = cx + 300
	home_hint.position = Vector2(cx - 120, 24)

func _mode_card(icon: String, nm: String, desc: String, col: Color) -> Button:
	var K := 1.6
	var b := Button.new()
	b.focus_mode = Control.FOCUS_NONE
	b.clip_contents = true
	b.custom_minimum_size = Vector2(220 * K, 70 * K)
	var bg := Color(22 / 255.0, 42 / 255.0, 30 / 255.0, 0.95)
	b.add_theme_stylebox_override("normal", UIS.box(bg, Color(1, 1, 1, 0.08), 2, int(18 * K)))
	b.add_theme_stylebox_override("hover", UIS.box(bg, col, 2, int(18 * K)))
	b.add_theme_stylebox_override("pressed", UIS.box(bg.lightened(0.06), col, 2, int(18 * K)))
	b.add_theme_stylebox_override("focus", StyleBoxEmpty.new())
	# the soft coloured circle in the corner
	var blob := Panel.new()
	blob.add_theme_stylebox_override("panel", UIS.box(Color(col.r, col.g, col.b, 0.1), Color(0, 0, 0, 0), 0, int(55 * K), 0))
	blob.size = Vector2(110, 110) * K
	blob.set_anchors_preset(Control.PRESET_BOTTOM_RIGHT)
	blob.offset_left = -80 * K
	blob.offset_top = -70 * K
	blob.offset_right = 30 * K
	blob.offset_bottom = 40 * K
	blob.mouse_filter = Control.MOUSE_FILTER_IGNORE
	b.add_child(blob)
	var tile := PanelContainer.new()
	tile.add_theme_stylebox_override("panel", UIS.box(Color(0.05, 0.1, 0.07).lerp(col, 0.22), Color(col.r, col.g, col.b, 0.6), 2, int(12 * K), 0))
	tile.position = Vector2(12 * K, 12 * K)
	tile.size = Vector2(38, 38) * K
	tile.custom_minimum_size = Vector2(38, 38) * K
	tile.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var il := UIS.label(icon, int(20 * K))
	il.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	il.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	tile.add_child(il)
	b.add_child(tile)
	var v := UIS.vbox(int(1 * K))
	v.position = Vector2(60 * K, 11 * K)
	v.size = Vector2(150 * K, 50 * K)
	v.mouse_filter = Control.MOUSE_FILTER_IGNORE
	b.add_child(v)
	var n := UIS.label(nm, int(15 * K), Color.WHITE, true)
	v.add_child(n)
	var d := UIS.label(desc, int(11.5 * K), Color("9db7a2"))
	d.add_theme_constant_override("shadow_offset_y", 0)
	d.clip_text = true
	v.add_child(d)
	var best := UIS.label("", int(11 * K), col)
	best.add_theme_constant_override("shadow_offset_y", 0)
	v.add_child(best)
	b.set_meta("best", best)
	return b

func _build_settings() -> void:
	var v := _panel("settings", 520, 470)
	var t := UIS.label("Settings", 30, UIS.GOLD, true)
	t.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	v.add_child(t)
	btn_quality = UIS.button("", "dark", 17)
	btn_quality.pressed.connect(_cycle_quality)
	v.add_child(btn_quality)
	var bsn := UIS.button("🔊  Sound: on" if Sfx.sound_on else "🔇  Sound: off", "dark", 17)
	bsn.pressed.connect(func():
		Sfx.set_sound_on(not Sfx.sound_on)
		bsn.text = "🔊  Sound: on" if Sfx.sound_on else "🔇  Sound: off")
	v.add_child(bsn)
	var bmu := UIS.button("🎵  Music: on" if Sfx.music_on else "🎵  Music: off", "dark", 17)
	bmu.pressed.connect(func():
		Sfx.set_music_on(not Sfx.music_on)
		bmu.text = "🎵  Music: on" if Sfx.music_on else "🎵  Music: off")
	v.add_child(bmu)
	var bs := UIS.button("📊  Show stats" if not show_stats else "📊  Hide stats", "dark", 17)
	bs.pressed.connect(func():
		show_stats = not show_stats
		lbl_stats.visible = show_stats
		bs.text = "📊  Hide stats" if show_stats else "📊  Show stats"
		_save_settings())
	v.add_child(bs)
	var bt := UIS.button("🧪  Test tools: on (everything unlocked)" if test_tools else "🧪  Test tools: off", "dark", 15)
	bt.pressed.connect(func():
		test_tools = not test_tools
		Save.test_all = test_tools
		bt.text = "🧪  Test tools: on (everything unlocked)" if test_tools else "🧪  Test tools: off"
		_show_home())
	v.add_child(bt)
	var done := UIS.button("Done", "primary", 18)
	done.pressed.connect(_show_home)
	v.add_child(done)

func _place_on_podium() -> void:
	var f := player.footprint()
	var gy := terrain.height(0, 0)
	podium.position = Vector3(0, gy, 0)
	podium.scale = Vector3(f * 0.62, f * 0.62, f * 0.62)
	podium.visible = true
	player.position = Vector3(0, gy + 0.49 * f * 0.62, 0)

## Home screen arrows: step through the creatures you have.
func _cycle_creature(step: int) -> void:
	var open: Array = Data.ORDER.filter(func(sp): return Save.is_unlocked(sp))
	var i := open.find(player.species)
	var sp: String = open[(i + step + open.size()) % open.size()]
	Save.set_active(sp, "")
	_make_player()
	lbl_name.text = Data.SPECIES[sp].name
	_show_home()

func _show_home() -> void:
	_end_preview()
	state = "menu"
	_clear_boss()
	for m in mobs.duplicate():
		drop_mob(m)
	orbs.clear()
	orb_mm.visible_instance_count = 0
	psize = 0.6
	player.set_game_size(psize)
	_place_on_podium()
	player.dead = false
	player.play("idle")
	var S: Dictionary = Data.SPECIES[player.species]
	home_name.text = Save.display_name(player.species)
	home_blurb.text = S.blurb
	for c in home_chips.get_children():
		c.queue_free()
	var L := Save.loadout(player.species)
	var pill := func(t: String, fg: Color, bgc: Color, edge: Color) -> PanelContainer:
		var pc := PanelContainer.new()
		pc.add_theme_stylebox_override("panel", UIS.box(bgc, edge, 1, 40, 5))
		var lb := UIS.label(t, 21, fg)
		lb.add_theme_constant_override("shadow_offset_y", 0)
		pc.add_child(lb)
		pc.mouse_filter = Control.MOUSE_FILTER_IGNORE
		return pc
	for k in L.skills:
		home_chips.add_child(pill.call("%s %s" % [Data.SKILLS[k].icon, Data.SKILLS[k].name], Color("ffb53c"), Color("2a2310"), Color("6b5420")))
	if L.artifact != "":
		var rc: Color = Data.RARITY[Data.ARTIFACTS[L.artifact].rarity].color
		home_chips.add_child(pill.call("💎 " + Data.ARTIFACTS[L.artifact].name, rc.lightened(0.3), Color(rc.r, rc.g, rc.b, 0.15), Color(rc.r, rc.g, rc.b, 0.6)))
	if L.skills.is_empty():
		home_chips.add_child(pill.call("Pick 3 skills in Edit", Color("9db7a2"), Color(1, 1, 1, 0.05), Color(1, 1, 1, 0.15)))
	for c in home_stats.get_children():
		c.queue_free()
	var names := ["SPEED", "JUMP", "STRENGTH", "STEALTH", "DEFENSE"]
	for i in 5:
		var sv := UIS.vbox(2)
		sv.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		var hl := UIS.label(names[i], 16, Color("9db7a2"))
		hl.add_theme_constant_override("shadow_offset_y", 0)
		sv.add_child(hl)
		sv.add_child(UIS.bar(S.stats[i] * 10.0, Color("b8e04a"), 11.0))
		home_stats.add_child(sv)
	(mode_best.runner as Label).text = "Best  %d" % Save.best("runner") if Save.best("runner") > 0 else "Dodge, jump, grab bugs"
	(mode_best.hunt as Label).text = "Best  %d" % Save.best("hunt") if Save.best("hunt") > 0 else "Catch every bug on the list"
	(mode_best.battle as Label).text = "%d wins" % Save.stat("wins") if Save.stat("wins") > 0 else "Best of 3 rounds"
	# the hero card shows the next world to beat and its boss
	var nxt_w: Dictionary = Data.WORLDS[0]
	for w in Data.WORLDS:
		if not Save.world_beaten(w.key):
			nxt_w = w
			break
	(mode_best.world as Label).text = "⭐ %d stars   ·   Next: %s" % [Save.total_stars(), nxt_w.name]
	hero_boss.texture = _thumb(nxt_w.boss)
	hero_boss.modulate = Color.WHITE if Save.world_beaten(nxt_w.key) else Color(0.02, 0.08, 0.04, 0.85)
	# little red counters on the Lab buttons
	var got := 0
	for x in Data.ORDER:
		got += 1 if Save.is_unlocked(x) else 0
	_set_badge("creatures", "%d" % got, Color("2b6a3a"))
	_set_badge("bag", str(Save.chests().size()) if Save.chests().size() > 0 else "", Color("ff5a4a"))
	_set_badge("collect", "!" if Save.can_hatch() else ("%d/5" % Save.feathers().size()), Color("ff5a4a") if Save.can_hatch() else Color("8a6a10"))
	home_best.text = ""
	home_boss.visible = Save.all_worlds_beaten()
	if home_boss.visible:
		var nxt := mini(3, Save.mantis_stage() + 1)
		home_boss.text = "👑  MAIN BOSS:  %s  (stage %d of 3)" % [Data.MAIN_STAGES[nxt - 1].boss_name, nxt]
	hud.visible = false
	_show("home")

## The start screen arrives: cards rise in one after another, the logo and PLAY button come alive.
func _home_enter() -> void:
	var i := 0
	for c in home_cards:
		var b: Control = c
		if not b.has_meta("y0"):
			b.set_meta("y0", b.position.y)
		var y0: float = b.get_meta("y0")
		b.position.y = y0 + 34
		b.modulate.a = 0.0
		var tw := create_tween()
		tw.tween_interval(0.04 * i)
		tw.tween_property(b, "position:y", y0, 0.32).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		tw.parallel().tween_property(b, "modulate:a", 1.0, 0.22)
		i += 1

func _set_badge(k: String, t: String, c: Color) -> void:
	if not home_badges.has(k):
		return
	var b: PanelContainer = home_badges[k][0]
	(home_badges[k][1] as Label).text = t
	b.visible = t != ""
	b.add_theme_stylebox_override("panel", UIS.box(c, Color(0, 0, 0, 0), 0, 20, 5))

# ---- first launch: pick a starter
func _build_starter() -> void:
	var v := _panel("starter", 760, 420)
	var t := UIS.label("Pick your first creature!", 34, UIS.LIME, true)
	t.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	v.add_child(t)
	var row := HBoxContainer.new()
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_theme_constant_override("separation", 18)
	v.add_child(row)
	for sp in Data.STARTERS:
		var b := _crit_button(sp, true)
		b.custom_minimum_size = Vector2(210, 250)
		b.pressed.connect(_choose_starter.bind(sp))
		row.add_child(b)
	var n := _label("You unlock the others by playing.", 16, Color(0.8, 0.9, 0.8))
	n.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	v.add_child(n)

func _choose_starter(sp: String) -> void:
	Save.set_starter(sp)
	_make_player()
	lbl_name.text = Data.SPECIES[sp].name
	_show_home()

func _crit_button(sp: String, open: bool) -> Button:
	var b := Button.new()
	b.icon = _thumb(sp)
	b.expand_icon = true
	b.icon_alignment = HORIZONTAL_ALIGNMENT_CENTER
	b.vertical_icon_alignment = VERTICAL_ALIGNMENT_TOP
	b.text = Data.SPECIES[sp].name.split(" the ")[0] if open else "Locked"
	b.add_theme_font_size_override("font_size", 16)
	for cn in ["font_color", "font_hover_color", "font_pressed_color", "font_disabled_color"]:
		b.add_theme_color_override(cn, Color.WHITE if open else Color(1, 1, 1, 0.5))
	var col := Color(1, 0.84, 0.28) if Data.SPECIES[sp].get("legendary", false) else Color(0.5, 0.9, 0.3)
	b.add_theme_stylebox_override("normal", _box(Color(0.1, 0.18, 0.12, 0.95), col if open else Color(0.4, 0.4, 0.4), 3, 16))
	b.add_theme_stylebox_override("hover", _box(Color(0.16, 0.26, 0.18, 0.95), col, 4, 16))
	b.add_theme_stylebox_override("pressed", _box(Color(0.2, 0.32, 0.2, 0.95), col, 4, 16))
	b.add_theme_stylebox_override("disabled", _box(Color(0.06, 0.08, 0.07, 0.95), Color(0.3, 0.3, 0.3), 2, 16))
	b.focus_mode = Control.FOCUS_NONE
	if not open:
		b.modulate = Color(0.55, 0.55, 0.55)
	return b

# ---- worlds
const WORLD_LOOK := {
	"forest": ["🌲", "2f7a3a", "17402a"], "safari": ["🦒", "b7892a", "6b4a1a"], "amazon": ["🌴", "1f7a55", "0f3d33"],
	"desert": ["🏜️", "8a6a4a", "4a3324"], "ice": ["❄️", "5a6a86", "262c40"], "throne": ["👑", "7a3a6a", "2c1630"]}

func _build_worlds() -> void:
	var v := _panel("worlds", 1180, 560)
	var t := UIS.label("Choose a world", 34, UIS.LIME, true)
	t.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	v.add_child(t)
	world_sub = UIS.label("", 17, UIS.MUTED)
	world_sub.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	v.add_child(world_sub)
	var sc := ScrollContainer.new()
	sc.custom_minimum_size = Vector2(1140, 360)
	sc.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_AUTO
	v.add_child(sc)
	world_list = VBoxContainer.new()
	world_list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	world_list.add_theme_constant_override("separation", 12)
	sc.add_child(world_list)
	var back := UIS.button("Back", "primary", 20)
	back.custom_minimum_size = Vector2(160, 52)
	back.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	back.pressed.connect(_show_home)
	v.add_child(back)

## One coloured world card: icon, name, blurb, boss, stars and how to play or unlock it.
func _world_card(key: String, nm: String, desc: String, boss: String, boss_name: String, open: bool, stars: Array, foot: String) -> Button:
	var L: Array = WORLD_LOOK.get(key, WORLD_LOOK.forest)
	var c1 := Color(L[1])
	var c2 := Color(L[2])
	if not open:
		c1 = c1.lerp(Color(0.3, 0.3, 0.32), 0.5)
		c2 = c2.lerp(Color(0.15, 0.15, 0.17), 0.5)
	var b := Button.new()
	b.focus_mode = Control.FOCUS_NONE
	b.custom_minimum_size = Vector2(212, 300)
	b.clip_contents = true
	var sb := UIS.box(c1, Color(1, 1, 1, 0.12), 1, 18, 0)
	b.add_theme_stylebox_override("normal", sb)
	b.add_theme_stylebox_override("hover", UIS.box(c1.lightened(0.08), UIS.LIME if open else Color(1, 1, 1, 0.2), 2, 18, 0))
	b.add_theme_stylebox_override("pressed", UIS.box(c1.lightened(0.15), UIS.LIME, 3, 18, 0))
	b.add_theme_stylebox_override("disabled", sb)
	b.add_theme_stylebox_override("focus", StyleBoxEmpty.new())
	# soft top-to-bottom shade
	var g := Gradient.new()
	g.set_color(0, Color(c1, 0.0))
	g.set_color(1, Color(c2, 1.0))
	var gt := GradientTexture2D.new()
	gt.gradient = g
	gt.fill_from = Vector2(0, 0)
	gt.fill_to = Vector2(0, 1)
	var shade := Panel.new()
	var stx := StyleBoxTexture.new()
	stx.texture = gt
	shade.add_theme_stylebox_override("panel", stx)
	shade.set_anchors_preset(Control.PRESET_FULL_RECT)
	shade.offset_left = 2
	shade.offset_right = -2
	shade.offset_top = 40
	shade.offset_bottom = -2
	shade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	b.add_child(shade)
	var v := UIS.vbox(6)
	v.set_anchors_preset(Control.PRESET_FULL_RECT)
	v.offset_left = 14
	v.offset_right = -14
	v.offset_top = 14
	v.offset_bottom = -14
	v.mouse_filter = Control.MOUSE_FILTER_IGNORE
	b.add_child(v)
	var ic := UIS.label(L[0], 30)
	if not open:
		ic.modulate = Color(1, 1, 1, 0.5)
	v.add_child(ic)
	v.add_child(UIS.label(nm, 24, UIS.TEXT if open else UIS.MUTED, true))
	var d := UIS.label(desc, 13, Color(1, 1, 1, 0.9) if open else UIS.MUTED)
	d.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	d.custom_minimum_size = Vector2(0, 54)
	v.add_child(d)
	var bh := UIS.hbox(8)
	var tr := TextureRect.new()
	tr.texture = _thumb(boss)
	tr.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	tr.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	tr.custom_minimum_size = Vector2(52, 44)
	tr.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var beaten := foot.begins_with("Beaten")
	if not beaten:
		tr.modulate = Color(0, 0, 0, 0.85)
	bh.add_child(tr)
	var bl := UIS.label("Boss: " + (boss_name if beaten else "???"), 14, UIS.TEXT if open else UIS.MUTED)
	bl.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	bh.add_child(bl)
	v.add_child(bh)
	var sp := Control.new()
	sp.size_flags_vertical = Control.SIZE_EXPAND_FILL
	sp.mouse_filter = Control.MOUSE_FILTER_IGNORE
	v.add_child(sp)
	if not stars.is_empty():
		var sl := ""
		for s2 in stars:
			sl += "⭐" if s2 else "☆"
		v.add_child(UIS.label(sl, 20, UIS.GOLD))
	var fl := UIS.label(foot, 15, UIS.GOLD if open else UIS.MUTED)
	fl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	v.add_child(fl)
	b.disabled = not open
	return b

func _refresh_worlds() -> void:
	for c in world_list.get_children():
		c.queue_free()
	var sp := player.species
	var row := UIS.hbox(12)
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	world_list.add_child(row)
	var got := 0
	for i in Data.WORLDS.size():
		var w: Dictionary = Data.WORLDS[i]
		var open := Save.world_open(i) or test_tools
		var st := Save.world_stars(sp, w.key)
		for s2 in st:
			got += 1 if s2 else 0
		var beaten := Save.world_beaten(w.key)
		var foot := ("Beaten ✓ · play again" if beaten else "▶  Play") if open else "🔒 Beat %s to unlock" % Data.WORLDS[i - 1].boss_name
		var col := UIS.vbox(6)
		row.add_child(col)
		var b := _world_card(w.key, w.name, w.desc, w.boss, w.boss_name, open, st, foot)
		b.pressed.connect(_go.bind({"mode": "world", "world": w.key, "start_level": 1}))
		col.add_child(b)
		if test_tools and open:
			var tr2 := UIS.hbox(4)
			for L in [30, 60, 80]:
				var tb := UIS.button("L%d" % L, Color(1.0, 0.6, 0.35), 14)
				tb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
				tb.pressed.connect(_go.bind({"mode": "world", "world": w.key, "start_level": L}))
				tr2.add_child(tb)
			col.add_child(tr2)
	world_sub.text = "Stars for %s: %d / %d" % [Save.display_name(sp), got, Data.WORLDS.size() * 3]
	# the final boss: open once every world is beaten
	if Save.all_worlds_beaten() or test_tools:
		var done := Save.mantis_stage()
		var nxt := mini(3, done + 1)
		var S: Dictionary = Data.MAIN_STAGES[nxt - 1]
		var mr := UIS.hbox(10)
		mr.alignment = BoxContainer.ALIGNMENT_CENTER
		world_list.add_child(mr)
		var b := UIS.button("👑  MAIN BOSS: %s  ·  %s" % [S.boss_name, "all 3 stages beaten" if done >= 3 else "Stage %d of 3" % nxt], "gold", 20)
		b.custom_minimum_size = Vector2(560, 60)
		b.pressed.connect(_go.bind({"mode": "throne", "stage": nxt}))
		mr.add_child(b)
		if done >= 3 or test_tools:
			for k in 3:
				var rb := UIS.button("Stage %d" % (k + 1), "dark", 15)
				rb.custom_minimum_size = Vector2(0, 60)
				rb.pressed.connect(_go.bind({"mode": "throne", "stage": k + 1}))
				mr.add_child(rb)
	else:
		var n := UIS.label("👑  Beat every world's boss to face the Main Boss.", 16, UIS.MUTED)
		n.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		world_list.add_child(n)
	_touch_scroll(world_list)

## Load the chosen world fresh (each world has its own look and plants).
func _go(pend: Dictionary) -> void:
	Save.pending = pend
	get_tree().reload_current_scene()

# ---- the Lab: My Creatures, Artifacts, Collection and Edit, with your creature in the middle
const LAB_ZOOM := 1.3
const LAB_TABS := [["creatures", "🎒  My Creatures"], ["bag", "🎁  Artifacts"], ["collect", "🏆  Collection"], ["edit", "🎨  Edit"]]
const SWATCHES := ["3fbf4a", "2e7d3a", "b8f24c", "2a63d6", "3ec6e0", "7a4fd6", "e0403a", "f08a2a", "f5c43a", "d0a26a", "7a4a2a", "3a2f28", "7a7468", "efe0c0", "f6f3ea", "ff7ab8", "18181a", "b07a4a"]

func _build_lab() -> void:
	var bar_layer := Control.new()
	bar_layer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	uroot.add_child(bar_layer)
	_zoom_layer(bar_layer, LAB_ZOOM)
	lab_bar = UIS.hbox(10)
	lab_bar.set_anchors_preset(Control.PRESET_TOP_WIDE)
	lab_bar.offset_left = 16
	lab_bar.offset_right = -16
	lab_bar.offset_top = 10
	lab_bar.offset_bottom = 58
	lab_bar.visible = false
	bar_layer.add_child(lab_bar)
	var back := UIS.button("←  Back", "dark", 17)
	back.custom_minimum_size = Vector2(130, 0)
	back.pressed.connect(func():
		_save_lab()
		_show_home())
	lab_bar.add_child(back)
	for t in LAB_TABS:
		var b := UIS.button(t[1], "dark", 17)
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		b.pressed.connect(_open_lab_tab.bind(t[0]))
		lab_bar.add_child(b)
		lab_tab_btns[t[0]] = b
	# My Creatures: the full list on the left, details on the right
	var root := Control.new()
	root.set_anchors_preset(Control.PRESET_FULL_RECT)
	root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.visible = false
	uroot.add_child(root)
	panels["creatures"] = root
	var hv := UIS.vbox(4)
	hv.set_anchors_preset(Control.PRESET_CENTER_TOP)
	hv.grow_horizontal = Control.GROW_DIRECTION_BOTH
	hv.offset_top = 70
	hv.offset_left = -180
	hv.offset_right = 180
	hv.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(hv)
	crit_count = UIS.label("", 15, Color("d8e8d8"))
	crit_count.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	hv.add_child(crit_count)
	crit_bar = UIS.bar(0.0, UIS.LIME, 8.0)
	hv.add_child(crit_bar)
	crit_head = UIS.label("", 28, Color.WHITE, true)
	crit_head.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	crit_head.add_theme_color_override("font_shadow_color", Color(0, 0, 0, 0.5))
	crit_head.add_theme_constant_override("shadow_offset_y", 3)
	hv.add_child(crit_head)
	var left := _lab_column(root, true, 330)
	lab_list_a = GridContainer.new()
	lab_list_a.columns = 2
	lab_list_a.add_theme_constant_override("h_separation", 8)
	lab_list_a.add_theme_constant_override("v_separation", 8)
	left.add_child(lab_list_a)
	var right := _lab_column(root, false, 380)
	lab_info_a = UIS.vbox(8)
	right.add_child(lab_info_a)
	# Edit: creature list on the left, design tools on the right
	var er := Control.new()
	er.set_anchors_preset(Control.PRESET_FULL_RECT)
	er.mouse_filter = Control.MOUSE_FILTER_IGNORE
	er.visible = false
	uroot.add_child(er)
	panels["edit"] = er
	var el := _lab_column(er, true, 300)
	el.add_child(UIS.heading("1  Pick a creature"))
	lab_list_b = GridContainer.new()
	lab_list_b.columns = 2
	lab_list_b.add_theme_constant_override("h_separation", 8)
	lab_list_b.add_theme_constant_override("v_separation", 8)
	el.add_child(lab_list_b)
	var erc := _lab_column(er, false, 400)
	erc.add_child(UIS.heading("2  Design it"))
	var sub := GridContainer.new()
	sub.columns = 3
	sub.add_theme_constant_override("h_separation", 6)
	sub.add_theme_constant_override("v_separation", 6)
	erc.add_child(sub)
	for t in [["colours", "🎨 Colours"], ["pattern", "🐆 Pattern"], ["extras", "✨ Extras"], ["skills", "⚡ Skills"], ["artifact", "💎 Artifact"], ["name", "✏️ Nickname"]]:
		var b := UIS.button(t[1], "dark", 14)
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		b.pressed.connect(func():
			lab_sub = t[0]
			_refresh_edit())
		sub.add_child(b)
		lab_sub_btns[t[0]] = b
	lab_design = UIS.vbox(8)
	erc.add_child(lab_design)
	_touch_scroll(erc)
	# power stats under the creature
	lab_stats_card = UIS.panel(UIS.PANEL, 16, 12)
	lab_stats_card.anchor_left = 0.5
	lab_stats_card.anchor_right = 0.5
	lab_stats_card.anchor_top = 1.0
	lab_stats_card.anchor_bottom = 1.0
	lab_stats_card.offset_left = -250
	lab_stats_card.offset_right = 170
	lab_stats_card.offset_top = -132
	lab_stats_card.offset_bottom = -14
	er.add_child(lab_stats_card)
	lab_stats_box = UIS.vbox(6)
	lab_stats_card.add_child(lab_stats_box)
	_zoom_layer(root, LAB_ZOOM)
	_zoom_layer(er, LAB_ZOOM)
	# Collection: feathers, the golden egg and stars
	var cr := Control.new()
	cr.set_anchors_preset(Control.PRESET_FULL_RECT)
	cr.mouse_filter = Control.MOUSE_FILTER_IGNORE
	cr.visible = false
	uroot.add_child(cr)
	panels["collect"] = cr
	# the trophy hall: the 3D feathers and golden egg stand in the world; this is the writing around them
	var K := 1.6
	var vig := TextureRect.new()
	var vg := Gradient.new()
	vg.offsets = PackedFloat32Array([0.0, 0.45, 1.0])
	vg.colors = PackedColorArray([Color(0.1, 0.07, 0.0, 0.0), Color(0.06, 0.05, 0.02, 0.25), Color(0.03, 0.03, 0.02, 0.8)])
	var vt := GradientTexture2D.new()
	vt.gradient = vg
	vt.fill = GradientTexture2D.FILL_RADIAL
	vt.fill_from = Vector2(0.5, 0.55)
	vt.fill_to = Vector2(1.05, 0.55)
	vig.texture = vt
	vig.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	vig.stretch_mode = TextureRect.STRETCH_SCALE
	vig.set_anchors_preset(Control.PRESET_FULL_RECT)
	vig.mouse_filter = Control.MOUSE_FILTER_IGNORE
	cr.add_child(vig)
	cr.get_parent().move_child(cr, 0)
	var tt := UIS.label("Celestial Feathers", int(26 * K), Color("ffd447"), true)
	tt.add_theme_color_override("font_shadow_color", Color("6b4300"))
	tt.add_theme_constant_override("shadow_offset_x", 0)
	tt.add_theme_constant_override("shadow_offset_y", 5)
	tt.set_anchors_preset(Control.PRESET_CENTER_TOP)
	tt.grow_horizontal = Control.GROW_DIRECTION_BOTH
	tt.offset_top = 70
	tt.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	cr.add_child(tt)
	hall_sub = UIS.label("", int(13 * K), Color.WHITE)
	hall_sub.set_anchors_preset(Control.PRESET_CENTER_TOP)
	hall_sub.grow_horizontal = Control.GROW_DIRECTION_BOTH
	hall_sub.offset_top = 70 + 26 * K * 1.25
	hall_sub.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	cr.add_child(hall_sub)
	hall_tags = Control.new()
	hall_tags.set_anchors_preset(Control.PRESET_FULL_RECT)
	hall_tags.mouse_filter = Control.MOUSE_FILTER_IGNORE
	cr.add_child(hall_tags)
	# the egg's own card at the bottom
	var ec := PanelContainer.new()
	var esb := UIS.box(Color(20 / 255.0, 16 / 255.0, 4 / 255.0, 0.88), Color(1, 212 / 255.0, 71 / 255.0, 0.6), 2, int(20 * K), int(10 * K))
	esb.shadow_color = Color(1, 0.8, 0.2, 0.25)
	esb.shadow_size = 14
	ec.add_theme_stylebox_override("panel", esb)
	ec.set_anchors_preset(Control.PRESET_CENTER_BOTTOM)
	ec.grow_horizontal = Control.GROW_DIRECTION_BOTH
	ec.grow_vertical = Control.GROW_DIRECTION_BEGIN
	ec.offset_bottom = -14 * K
	ec.custom_minimum_size = Vector2(360 * K, 0)
	cr.add_child(ec)
	var ev := UIS.vbox(int(3 * K))
	ec.add_child(ev)
	hall_egg_title = UIS.label("", int(16 * K), Color("ffd447"), true)
	hall_egg_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	ev.add_child(hall_egg_title)
	hall_egg_line = UIS.label("", int(12 * K), Color("e8d8b0"))
	hall_egg_line.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	hall_egg_line.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	ev.add_child(hall_egg_line)
	hall_egg_bar = UIS.bar(0.0, Color("ffd447"), 10.0 * K)
	ev.add_child(hall_egg_bar)
	hall_hatch = UIS.button("🥚  Hatch the Golden Egg!", "gold", int(16 * K))
	hall_hatch.custom_minimum_size = Vector2(0, 38 * K)
	hall_hatch.pressed.connect(_hall_hatch)
	ev.add_child(hall_hatch)
	# stars, small, bottom left
	var sc_col := PanelContainer.new()
	sc_col.add_theme_stylebox_override("panel", UIS.box(Color(10 / 255.0, 24 / 255.0, 15 / 255.0, 0.8), Color("2b4a36"), 1, int(16 * K), int(9 * K)))
	sc_col.set_anchors_preset(Control.PRESET_BOTTOM_LEFT)
	sc_col.grow_vertical = Control.GROW_DIRECTION_BEGIN
	sc_col.offset_left = 16
	sc_col.offset_bottom = -14 * K
	cr.add_child(sc_col)
	lab_collect = UIS.vbox(4)
	sc_col.add_child(lab_collect)

## Let a finger drag scroll a list even when it starts on a button, and don't count that drag as a tap.
func _touch_scroll(root: Node) -> void:
	for b in root.find_children("*", "BaseButton", true, false):
		var btn := b as BaseButton
		if btn.has_meta("ts"):
			continue
		btn.set_meta("ts", true)
		btn.mouse_filter = Control.MOUSE_FILTER_PASS
		if btn.has_theme_stylebox_override("normal"):
			btn.add_theme_stylebox_override("disabled", btn.get_theme_stylebox("normal"))
		btn.add_theme_color_override("font_disabled_color", btn.get_theme_color("font_color"))
		btn.gui_input.connect(func(ev):
			if ev is InputEventScreenTouch or (ev is InputEventMouseButton and ev.button_index == MOUSE_BUTTON_LEFT):
				if ev.pressed:
					btn.set_meta("p0", ev.position)
				else:
					if btn.disabled and btn.get_meta("drag", false):
						btn.set_meta("drag", false)
						btn.set_deferred("disabled", false)
			elif (ev is InputEventScreenDrag or (ev is InputEventMouseMotion and ev.button_mask & MOUSE_BUTTON_MASK_LEFT)) and btn.has_meta("p0"):
				if (ev.position - btn.get_meta("p0")).length() > 14.0 and not btn.disabled:
					btn.set_meta("drag", true)
					btn.disabled = true)

## Make a full-screen layer lay itself out smaller and draw K times bigger (bigger text and buttons on phones).
func _zoom_layer(c: Control, k: float) -> void:
	c.set_anchors_preset(Control.PRESET_TOP_LEFT)
	c.position = Vector2.ZERO
	c.scale = Vector2(k, k)
	var fit := func():
		c.size = get_viewport().get_visible_rect().size / k
	fit.call()
	get_viewport().size_changed.connect(fit)

## A scrolling glass column on the left or right side of the Lab.
func _lab_column(parent: Control, left: bool, w: float) -> VBoxContainer:
	var pc := UIS.panel(UIS.PANEL, 18, 12)
	if left:
		pc.set_anchors_preset(Control.PRESET_LEFT_WIDE)
		pc.offset_left = 16
		pc.offset_right = 16 + w
	else:
		pc.set_anchors_preset(Control.PRESET_RIGHT_WIDE)
		pc.offset_left = -16 - w
		pc.offset_right = -16
	pc.offset_top = 70
	pc.offset_bottom = -14
	parent.add_child(pc)
	var sc := ScrollContainer.new()
	sc.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	sc.scroll_deadzone = 12
	pc.add_child(sc)
	var v := UIS.vbox(8)
	v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	sc.add_child(v)
	return v

func _open_lab_tab(t: String) -> void:
	if t != "creatures":
		_end_preview()
	_save_lab()
	lab_tab = t
	var L := Save.loadout(player.species)
	lab_pick = L.skills.duplicate()
	lab_art = L.artifact
	if t == "bag":
		_open_bag()
	else:
		_show(t)
	match t:
		"creatures":
			_fill_list(lab_list_a)
			_lab_info()
		"edit":
			_fill_list(lab_list_b)
			_refresh_edit()
		"collect":
			_refresh_collect()
	for k in lab_tab_btns:
		var on: bool = k == t
		var b: Button = lab_tab_btns[k]
		b.add_theme_stylebox_override("normal", UIS.lip(UIS.LIME if on else Color(0.13, 0.24, 0.17, 0.96), UIS.LIME.darkened(0.45) if on else Color(0.03, 0.07, 0.05, 0.95), Color(0, 0, 0, 0), 16, 5))
		b.add_theme_stylebox_override("hover", b.get_theme_stylebox("normal"))
		for st in ["font_color", "font_hover_color", "font_pressed_color"]:
			b.add_theme_color_override(st, UIS.DARK_TEXT if on else UIS.TEXT)

func _save_lab() -> void:
	if lab_tab != "" and preview_sp == "":
		Save.set_loadout(player.species, lab_pick, lab_art)

func _fill_list(g: GridContainer) -> void:
	var sc := g.get_parent().get_parent() as ScrollContainer
	var keep_y := sc.scroll_vertical if sc else 0
	for c in g.get_children():
		g.remove_child(c)
		c.queue_free()
	for sp in Data.ORDER:
		var open := Save.is_unlocked(sp)
		var b := _crit_tile(sp, open, sp == player.species)
		# let a finger drag scroll the list, and only count a tap if the list didn't move
		b.mouse_filter = Control.MOUSE_FILTER_PASS
		b.button_down.connect(func(): b.set_meta("y0", sc.scroll_vertical if sc else 0))
		b.pressed.connect(func():
			if sc and absi(sc.scroll_vertical - int(b.get_meta("y0", sc.scroll_vertical))) > 8:
				return
			_lab_choose(sp))
		g.add_child(b)
	if sc:
		await get_tree().process_frame
		sc.scroll_vertical = keep_y

## A creature tile: picture, name, and how to unlock it when it's locked.
func _crit_tile(sp: String, open: bool, on: bool) -> Button:
	var S: Dictionary = Data.SPECIES[sp]
	var b := Button.new()
	b.focus_mode = Control.FOCUS_NONE
	b.custom_minimum_size = Vector2(140, 150)
	var col := UIS.GOLD if S.get("legendary", false) else UIS.LIME
	b.add_theme_stylebox_override("normal", UIS.box(Color(0.08, 0.16, 0.11, 0.95), col if on else Color(1, 1, 1, 0.08), 3 if on else 1, 14))
	b.add_theme_stylebox_override("hover", UIS.box(Color(0.11, 0.2, 0.14, 0.95), col, 2, 14))
	b.add_theme_stylebox_override("pressed", UIS.box(Color(0.13, 0.23, 0.16, 0.95), col, 3, 14))
	b.add_theme_stylebox_override("focus", StyleBoxEmpty.new())
	var v := UIS.vbox(2)
	v.set_anchors_preset(Control.PRESET_FULL_RECT)
	v.offset_left = 6
	v.offset_right = -6
	v.offset_top = 6
	v.offset_bottom = -6
	v.alignment = BoxContainer.ALIGNMENT_CENTER
	v.mouse_filter = Control.MOUSE_FILTER_IGNORE
	b.add_child(v)
	var tr := TextureRect.new()
	tr.texture = _thumb(sp)
	tr.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	tr.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	tr.custom_minimum_size = Vector2(0, 74)
	tr.mouse_filter = Control.MOUSE_FILTER_IGNORE
	if not open:
		tr.modulate = Color(0.08, 0.1, 0.16)
	v.add_child(tr)
	var nl := UIS.label(("🔒 " if not open else "") + S.name, 13, UIS.GOLD if not open else UIS.TEXT)
	nl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	nl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	v.add_child(nl)
	if not open:
		var g: Array = Data.GOALS.get(sp, [])
		if not g.is_empty():
			var pr := _goal_progress(g)
			if int(pr[1]) > 1:
				var pb := UIS.bar(float(pr[0]) / pr[1] * 100.0, Color("ffb53c"), 6.0)
				pb.mouse_filter = Control.MOUSE_FILTER_IGNORE
				v.add_child(pb)
	return b

## Progress towards unlocking a creature: [have, need].
func _goal_progress(g: Array) -> Array:
	var need := int(g[1])
	var have := Save.mantis_stage() if g[0] == "mantisStage" else Save.stat(g[0])
	return [mini(have, need), need]

func _end_preview() -> void:
	if preview_sp != "":
		preview_sp = ""
		_make_player()
		_place_on_podium()

func _lab_choose(sp: String) -> void:
	if not Save.is_unlocked(sp):
		# look at a locked creature: its shadow on the podium and how to get it
		if lab_tab != "creatures":
			lab_tab = "creatures"
		preview_sp = sp
		_make_player()
		_place_on_podium()
		Sfx.play("click", -6.0, 0.0)
		_open_lab_tab("creatures")
		return
	_save_lab()
	if preview_sp != "":
		preview_sp = ""
		_make_player()
		_place_on_podium()
	if sp != player.species:
		Save.set_active(sp, "")
		_make_player()
		lbl_name.text = Save.display_name(sp)
		_place_on_podium()
	var L := Save.loadout(sp)
	lab_pick = L.skills.duplicate()
	lab_art = L.artifact
	player.act("happy")
	_open_lab_tab(lab_tab)

func _lab_info() -> void:
	for c in lab_info_a.get_children():
		c.queue_free()
	var sp := player.species
	var S: Dictionary = Data.SPECIES[sp]
	var open := preview_sp == ""
	# collection counter over the podium
	var got := 0
	for x in Data.ORDER:
		got += 1 if Save.is_unlocked(x) else 0
	crit_count.text = "🎒  %d of %d creatures" % [got, Data.ORDER.size()]
	crit_bar.value = float(got) / Data.ORDER.size() * 100.0
	crit_head.text = (Save.display_name(sp) if open else S.name)
	crit_head.add_theme_color_override("font_color", Color("ffd447") if S.get("legendary", false) else Color.WHITE)
	# kind of creature
	var tag_t := "LEGENDARY" if S.get("legendary", false) else ("STARTER" if sp in Data.STARTERS else "UNLOCKED")
	var tag_c := Color("ffd447") if S.get("legendary", false) else (Color("8fe04a") if sp in Data.STARTERS else Color("4ab8ff"))
	if not open:
		tag_t = "LOCKED"
		tag_c = Color("9db7a2")
	var tag := PanelContainer.new()
	tag.add_theme_stylebox_override("panel", UIS.box(tag_c, Color(0, 0, 0, 0), 0, 10, 3))
	tag.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	var tl := UIS.label(("🔒 " if not open else "") + tag_t, 13, UIS.DARK_TEXT)
	tl.add_theme_constant_override("shadow_offset_y", 0)
	tag.add_child(tl)
	lab_info_a.add_child(tag)
	lab_info_a.add_child(UIS.label(S.name, 24, Color.WHITE, true))
	var bl := UIS.label(S.blurb, 14, UIS.MUTED)
	bl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	lab_info_a.add_child(bl)
	if not open:
		# how to unlock it, with a progress bar
		var gp := PanelContainer.new()
		gp.add_theme_stylebox_override("panel", UIS.box(Color(42 / 255.0, 35 / 255.0, 16 / 255.0, 0.9), Color("6b5420"), 2, 16, 12))
		var gv := UIS.vbox(6)
		gp.add_child(gv)
		gv.add_child(UIS.heading("How to unlock", Color("ffb53c"), 14))
		var gl := UIS.label(Data.goal_text(sp), 18, Color.WHITE)
		gl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		gv.add_child(gl)
		var g: Array = Data.GOALS.get(sp, [])
		if not g.is_empty():
			var pr := _goal_progress(g)
			if int(pr[1]) > 1:
				gv.add_child(UIS.bar(float(pr[0]) / pr[1] * 100.0, Color("ffb53c"), 12.0))
				gv.add_child(UIS.label("%d / %d" % [pr[0], pr[1]], 14, UIS.TEXT))
			var go_mode: String = {"world": "world", "hunt": "hunt", "runner": "runner", "wins": "battle", "boss": "world", "iceboss": "world"}.get(g[0], "")
			if go_mode != "":
				var names := {"world": "Open World", "hunt": "Bug Hunt", "runner": "Endless Runner", "battle": "Creature Battles"}
				var gb := UIS.button("▶  Play %s" % names[go_mode], "primary", 16)
				gb.custom_minimum_size = Vector2(0, 46)
				gb.pressed.connect(func():
					_end_preview()
					if go_mode == "world":
						_refresh_worlds()
						_show("worlds")
					else:
						_go({"mode": go_mode}))
				gv.add_child(gb)
		lab_info_a.add_child(gp)
		lab_info_a.add_child(UIS.heading("Power stats", UIS.MUTED, 13))
		lab_info_a.add_child(_stat_rows(S))
		return
	lab_info_a.add_child(UIS.heading("Power stats", UIS.MUTED, 13))
	lab_info_a.add_child(_stat_rows(S))
	lab_info_a.add_child(UIS.heading("Stars", UIS.MUTED, 13))
	var sr := GridContainer.new()
	sr.columns = 2
	sr.add_theme_constant_override("h_separation", 16)
	for w in Data.WORLDS:
		var line := ""
		for b2 in Save.world_stars(sp, w.key):
			line += "★" if b2 else "☆"
		sr.add_child(UIS.label("%s %s" % [WORLD_LOOK.get(w.key, WORLD_LOOK.forest)[0], w.name], 14))
		sr.add_child(UIS.label(line, 15, Color("ffd447")))
	lab_info_a.add_child(sr)
	if S.has("skins"):
		lab_info_a.add_child(UIS.heading("Skins", UIS.MUTED, 13))
		lab_info_a.add_child(_skin_row(sp))
	_touch_scroll(lab_info_a)
	var row := UIS.hbox(8)
	var go := UIS.button("🎨  Edit", "dark", 16)
	go.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	go.custom_minimum_size = Vector2(0, 46)
	go.pressed.connect(_open_lab_tab.bind("edit"))
	row.add_child(go)
	var pl := UIS.button("▶  Play", "primary", 16)
	pl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	pl.custom_minimum_size = Vector2(0, 46)
	pl.pressed.connect(func():
		_save_lab()
		_show_home())
	row.add_child(pl)
	lab_info_a.add_child(row)

func _stat_rows(S: Dictionary) -> VBoxContainer:
	var v := UIS.vbox(4)
	var names := ["Speed", "Jump", "Strength", "Stealth", "Defense"]
	for i in 5:
		var h := UIS.hbox(8)
		var l := UIS.label(names[i], 13, UIS.MUTED)
		l.custom_minimum_size = Vector2(80, 0)
		h.add_child(l)
		var pb := UIS.bar(S.stats[i] * 10.0, UIS.LIME.lerp(UIS.GOLD, 0.4), 8.0)
		pb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		pb.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		h.add_child(pb)
		h.add_child(UIS.label(str(S.stats[i]), 13))
		v.add_child(h)
	return v

func _skin_row(sp: String) -> GridContainer:
	var S: Dictionary = Data.SPECIES[sp]
	var g := GridContainer.new()
	g.columns = 3
	g.add_theme_constant_override("h_separation", 6)
	g.add_theme_constant_override("v_separation", 6)
	var cur := player.skin if player.skin != "" else String(S.skins.keys()[0])
	for sk in S.skins:
		var ok := Save.skin_unlocked(sk)
		var on: bool = sk == cur
		var b := UIS.button(("" if ok else "🔒 ") + S.skins[sk], "primary" if on else "dark", 13)
		b.custom_minimum_size = Vector2(0, 40)
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		b.tooltip_text = "" if ok else "Unlock: " + _skin_goal(sk)
		b.pressed.connect(func():
			if not ok:
				lab_toast("%s: %s" % [S.skins[sk], _skin_goal(sk)])
				return
			Save.set_active(sp, sk)
			_make_player()
			_place_on_podium()
			player.act("happy")
			_open_lab_tab(lab_tab))
		g.add_child(b)
	return g

func _skin_goal(sk: String) -> String:
	var g: Array = Data.SKIN_GOALS.get(sk, [])
	if g.is_empty():
		return ""
	if g[0] == "mantisStage":
		return "beat the Angry Mantis King"
	return Data.goal_line(g).to_lower()

func lab_toast(t: String) -> void:
	say(t, 2.0)
	lbl_say.visible = true

func _refresh_edit() -> void:
	for k in lab_sub_btns:
		var on: bool = k == lab_sub
		var b: Button = lab_sub_btns[k]
		b.add_theme_stylebox_override("normal", UIS.lip(UIS.LIME if on else Color(0.13, 0.24, 0.17, 0.96), UIS.LIME.darkened(0.45) if on else Color(0.03, 0.07, 0.05, 0.95), Color(0, 0, 0, 0), 16, 5))
		b.add_theme_stylebox_override("hover", b.get_theme_stylebox("normal"))
		for st in ["font_color", "font_hover_color", "font_pressed_color"]:
			b.add_theme_color_override(st, UIS.DARK_TEXT if on else UIS.TEXT)
	for c in lab_design.get_children():
		c.queue_free()
	var sp := player.species
	var S: Dictionary = Data.SPECIES[sp]
	match lab_sub:
		"colours":
			if S.has("skins"):
				lab_design.add_child(UIS.heading("Skin", UIS.MUTED, 13))
				lab_design.add_child(_skin_row(sp))
			var cols: Dictionary = Save.loadout(sp).colors
			for part in [["body", "Body"], ["belly", "Belly"], ["pattern", "Pattern"], ["eyes", "Eyes"], ["accent", "Extras (spikes, horns, wings)"]]:
				lab_design.add_child(UIS.heading(part[1], UIS.MUTED, 13))
				var g := GridContainer.new()
				g.columns = 9
				g.add_theme_constant_override("h_separation", 6)
				g.add_theme_constant_override("v_separation", 6)
				for hx in SWATCHES:
					var c := Color(hx)
					var on: bool = cols.get(part[0], "") == "#" + hx
					var sw := Button.new()
					sw.focus_mode = Control.FOCUS_NONE
					sw.custom_minimum_size = Vector2(34, 34)
					sw.add_theme_stylebox_override("normal", UIS.box(c, Color.WHITE if on else Color(0, 0, 0, 0.3), 3 if on else 1, 17, 0))
					sw.add_theme_stylebox_override("hover", UIS.box(c.lightened(0.1), Color.WHITE, 2, 17, 0))
					sw.add_theme_stylebox_override("pressed", UIS.box(c, Color.WHITE, 3, 17, 0))
					sw.pressed.connect(_set_color.bind(part[0], "#" + hx))
					g.add_child(sw)
				lab_design.add_child(g)
			var rs := UIS.button("↺  Original colours", "dark", 14)
			rs.pressed.connect(func():
				Save.set_colors(sp, {})
				_make_player()
				_place_on_podium()
				_refresh_edit())
			lab_design.add_child(rs)
		"pattern":
			var LO := Save.loadout(sp)
			lab_design.add_child(UIS.label("Lay a pattern over the body. Pick its colour in Colours.", 14, UIS.MUTED))
			var g := GridContainer.new()
			g.columns = 2
			g.add_theme_constant_override("h_separation", 6)
			g.add_theme_constant_override("v_separation", 6)
			for k in Data.PATTERNS:
				var ok := Save.goal_met(Data.PATTERN_GOALS, k)
				var b := UIS.button(("" if ok else "🔒 ") + Data.PATTERNS[k], "gold" if LO.pattern == k else "dark", 14)
				b.custom_minimum_size = Vector2(0, 42)
				b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
				b.pressed.connect(func():
					if not ok:
						lab_toast("%s: %s" % [Data.PATTERNS[k], Data.goal_line(Data.PATTERN_GOALS[k])])
						return
					Save.set_look(sp, "pattern", k)
					_restyle())
				g.add_child(b)
			lab_design.add_child(g)
			lab_design.add_child(UIS.heading("Size", UIS.MUTED, 13))
			var sr := UIS.hbox(6)
			for z in [[0.7, "Small"], [1.0, "Medium"], [1.4, "Big"]]:
				var b := UIS.button(z[1], "gold" if absf(LO.pattern_size - z[0]) < 0.05 else "dark", 14)
				b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
				b.pressed.connect(func():
					Save.set_look(sp, "pattern_size", z[0])
					_restyle())
				sr.add_child(b)
			lab_design.add_child(sr)
			var sh := UIS.button("🔀  Shuffle the pattern", "dark", 15)
			sh.pressed.connect(func():
				Save.set_look(sp, "seed", randi() % 100000 + 1)
				_restyle())
			lab_design.add_child(sh)
		"extras":
			var LO := Save.loadout(sp)
			lab_design.add_child(UIS.label("Add extras. Pick their colour in Colours.", 14, UIS.MUTED))
			for k in Data.ADDONS:
				var ok := Save.goal_met(Data.ADDON_GOALS, k)
				var on: bool = k in LO.addons
				var b := UIS.button("%s  %s%s" % [Data.ADDONS[k].icon if ok else "🔒", Data.ADDONS[k].name, "  ✓" if on else ""], "gold" if on else "dark", 15)
				b.custom_minimum_size = Vector2(0, 42)
				b.alignment = HORIZONTAL_ALIGNMENT_LEFT
				b.pressed.connect(func():
					if not ok:
						lab_toast("%s: %s" % [Data.ADDONS[k].name, Data.goal_line(Data.ADDON_GOALS[k])])
						return
					var cur: Array = Save.loadout(sp).addons.duplicate()
					if k in cur:
						cur.erase(k)
					else:
						cur.append(k)
					Save.set_look(sp, "addons", cur)
					_restyle())
				lab_design.add_child(b)
		"skills":
			lab_design.add_child(UIS.label("Pick 3 skills (%d picked)" % lab_pick.size(), 14, UIS.MUTED))
			var g := GridContainer.new()
			g.columns = 2
			g.add_theme_constant_override("h_separation", 6)
			g.add_theme_constant_override("v_separation", 6)
			for k in Data.SKILLS:
				var K: Dictionary = Data.SKILLS[k]
				var ok := Save.skill_unlocked(k)
				var on: bool = k in lab_pick
				var b := UIS.button("%s  %s" % [K.icon if ok else "🔒", K.name], "gold" if on else "dark", 13)
				b.custom_minimum_size = Vector2(0, 42)
				b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
				b.alignment = HORIZONTAL_ALIGNMENT_LEFT
				b.pressed.connect(_lab_skill.bind(k))
				g.add_child(b)
			lab_design.add_child(g)
			lab_detail = UIS.label("Tap a skill to add or remove it.", 14)
			lab_detail.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
			lab_design.add_child(lab_detail)
		"artifact":
			lab_design.add_child(UIS.label("Equip one artifact. Find more in chests.", 14, UIS.MUTED))
			var g := GridContainer.new()
			g.columns = 4
			g.add_theme_constant_override("h_separation", 6)
			g.add_theme_constant_override("v_separation", 6)
			var none := UIS.button("None", "gold" if lab_art == "" else "dark", 14)
			none.custom_minimum_size = Vector2(80, 80)
			none.pressed.connect(func():
				lab_art = ""
				_save_lab()
				_refresh_edit())
			g.add_child(none)
			for k in Data.ART_ORDER:
				if not Save.owns(k):
					continue
				var b := _art_button(k, k == lab_art)
				b.custom_minimum_size = Vector2(80, 80)
				b.pressed.connect(func():
					lab_art = k
					_save_lab()
					_refresh_edit())
				g.add_child(b)
			lab_design.add_child(g)
			if lab_art != "":
				var d := UIS.label("%s (Level %d): %s" % [Data.ARTIFACTS[lab_art].name, Save.art_level(lab_art), Data.art_desc(lab_art, Save.art_level(lab_art), Save.mantis_stage())], 14)
				d.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
				lab_design.add_child(d)
		"name":
			lab_design.add_child(UIS.label("Give your creature a nickname", 14, UIS.MUTED))
			var le := LineEdit.new()
			le.text = Save.loadout(sp).nick
			le.placeholder_text = S.name
			le.max_length = 18
			le.add_theme_font_size_override("font_size", 20)
			le.add_theme_stylebox_override("normal", UIS.box(Color(0, 0, 0, 0.3), Color(1, 1, 1, 0.2), 1, 12))
			le.text_changed.connect(func(t):
				Save.set_nick(sp, t)
				lbl_name.text = Save.display_name(sp))
			lab_design.add_child(le)
	# stats under the creature
	for c in lab_stats_box.get_children():
		c.queue_free()
	var top := UIS.hbox(8)
	top.add_child(UIS.label(Save.display_name(sp), 20))
	lab_stats_box.add_child(top)
	var chips := UIS.hbox(6)
	for k in lab_pick:
		chips.add_child(UIS.chip("%s %s" % [Data.SKILLS[k].icon, Data.SKILLS[k].name]))
	if lab_pick.is_empty():
		chips.add_child(UIS.chip("No skills yet. Pick 3 in Skills.", UIS.MUTED))
	lab_stats_box.add_child(chips)
	var sh := UIS.hbox(10)
	var names := ["SPEED", "JUMP", "STRENGTH", "STEALTH", "DEFENSE"]
	for i in 5:
		var sv := UIS.vbox(2)
		sv.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		sv.add_child(UIS.heading(names[i], UIS.MUTED, 10))
		sv.add_child(UIS.bar(S.stats[i] * 10.0, UIS.LIME.lerp(UIS.GOLD, 0.4), 6.0))
		sh.add_child(sv)
	lab_stats_box.add_child(sh)
	_touch_scroll(lab_design)

## Rebuild the creature with its new look and keep it on the podium.
func _restyle() -> void:
	_make_player()
	_place_on_podium()
	player.act("happy")
	_refresh_edit()

func _set_color(part: String, hx: String) -> void:
	var sp := player.species
	var cols: Dictionary = Save.loadout(sp).colors.duplicate()
	cols[part] = hx
	Save.set_colors(sp, cols)
	_make_player()
	_place_on_podium()
	_refresh_edit()

func _lab_skill(k: String) -> void:
	var K: Dictionary = Data.SKILLS[k]
	if not Save.skill_unlocked(k):
		lab_detail.text = "%s %s: %s\n🔒 Unlock: %s" % [K.icon, K.name, K.desc, Data.goal_line(Data.SKILL_GOALS[k])]
		return
	if k in lab_pick:
		lab_pick.erase(k)
	elif lab_pick.size() < 3:
		lab_pick.append(k)
	else:
		lab_pick.pop_front()
		lab_pick.append(k)
	_save_lab()
	_refresh_edit()
	lab_detail.text = "%s %s: %s" % [K.icon, K.name, K.desc]

func _refresh_collect() -> void:
	_build_hall()
	var have := Save.feathers()
	hall_sub.text = "%d of 5 found  ·  collect them all to find the Golden Egg" % have.size() if Save.stat("hatched") == 0 else "All 5 found  ·  the Golden Egg has hatched"
	var e := Save.egg()
	var hatched := Save.stat("hatched") > 0
	if hatched:
		hall_egg_title.text = "Gryff has hatched!"
		hall_egg_line.text = "Gryff the Griffin is in My Creatures. Legendary!"
		hall_egg_bar.value = 100.0
	elif Save.can_hatch():
		hall_egg_title.text = "The Golden Egg is ready!"
		hall_egg_line.text = "Something is moving inside..."
		hall_egg_bar.value = 100.0
	elif e.since:
		hall_egg_title.text = "The Golden Egg"
		hall_egg_line.text = "Play %d more games to keep it warm and hatch it." % (Data.EGG_GAMES - int(e.games))
		hall_egg_bar.value = float(e.games) / Data.EGG_GAMES * 100.0
	else:
		hall_egg_title.text = "The Golden Egg"
		hall_egg_line.text = "Find all 5 feathers and the egg will appear."
		hall_egg_bar.value = have.size() / 5.0 * 100.0
	hall_hatch.visible = Save.can_hatch()
	# stars table
	for c in lab_collect.get_children():
		c.queue_free()
	var st_t := UIS.label("⭐ Stars  %d" % Save.total_stars(), 20, Color("ffd447"), true)
	lab_collect.add_child(st_t)
	var g := GridContainer.new()
	g.columns = 6
	g.add_theme_constant_override("h_separation", 10)
	g.add_theme_constant_override("v_separation", 2)
	g.add_child(UIS.label("", 13))
	for w in Data.WORLDS:
		g.add_child(UIS.label(WORLD_LOOK.get(w.key, WORLD_LOOK.forest)[0], 16))
	var rows := 0
	for sp in Data.ORDER:
		if not Save.is_unlocked(sp) or rows >= 5:
			continue
		rows += 1
		g.add_child(UIS.label(Data.SPECIES[sp].name.split(" the ")[0], 14))
		for w in Data.WORLDS:
			var line := ""
			for b2 in Save.world_stars(sp, w.key):
				line += "★" if b2 else "☆"
			g.add_child(UIS.label(line, 14, Color("ffd447")))
	lab_collect.add_child(g)

# ---- the trophy hall: golden egg on the podium, five feathers on stones around it
var hall: Node3D = null
var hall_egg: Node3D = null
var hall_items: Array = []     # [key, node, label]
var hall_sub: Label
var hall_tags: Control
var hall_egg_title: Label
var hall_egg_line: Label
var hall_egg_bar: ProgressBar
var hall_hatch: Button

func _build_hall() -> void:
	if hall:
		hall.queue_free()
	for c in hall_tags.get_children():
		c.queue_free()
	hall_items.clear()
	hall = Node3D.new()
	add_child(hall)
	var gy := terrain.height(0, 0)
	hall.position = Vector3(0, gy, 0)
	var dark := StandardMaterial3D.new()
	dark.albedo_color = Color(0.55, 0.62, 0.75, 0.28)
	dark.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	dark.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	var stone := StandardMaterial3D.new()
	stone.albedo_color = Color(0.46, 0.48, 0.52)
	stone.roughness = 0.85
	var gold := StandardMaterial3D.new()
	gold.albedo_color = Color("ffcf3f")
	gold.metallic = 0.7
	gold.roughness = 0.3
	var have := Save.feathers()
	var keys := Data.FEATHERS.keys()
	var icons := {"forest": "🌲", "wind": "🌬️", "hunter": "🐛", "champion": "⚔️", "collector": "🏆"}
	for i in keys.size():
		var k: String = keys[i]
		# a row of five stone columns behind the egg; the middle one is tallest so it rises above the egg
		var xo := (i - 2) * 1.95
		var colh: float = [0.5, 0.85, 1.75, 0.85, 0.5][i]
		var pos := Vector3(xo, colh - 0.36, -1.3 + absf(xo) * 0.12)
		var ped := MeshInstance3D.new()
		var cm := CylinderMesh.new()
		cm.top_radius = 0.28
		cm.bottom_radius = 0.34
		cm.height = colh
		cm.radial_segments = 16
		cm.material = stone
		ped.mesh = cm
		ped.position = Vector3(pos.x, colh * 0.5, pos.z)
		hall.add_child(ped)
		var rim := MeshInstance3D.new()
		var tm := TorusMesh.new()
		tm.inner_radius = 0.26
		tm.outer_radius = 0.3
		tm.material = gold
		rim.mesh = tm
		rim.position = pos + Vector3(0, 0.37, 0)
		hall.add_child(rim)
		var f := ModelUtil.instance("res://assets/trophies/%s.glb" % k)
		var bb := ModelUtil.aabb_of(f)
		var sc := 1.45 / maxf(0.01, bb.size.y)
		var holder := Node3D.new()
		holder.position = pos + Vector3(0, 0.42 - bb.position.y * sc, 0)
		holder.scale = Vector3.ONE * sc
		holder.add_child(f)
		hall.add_child(holder)
		var got: bool = k in have
		var ap := ModelUtil.find_anim(f)
		if ap and ap.has_animation("idle"):
			ModelUtil.loop_anims(ap, ["idle"])
			ap.play("idle")
		if got:
			var ol := OmniLight3D.new()
			ol.light_color = Color("ffd447")
			ol.light_energy = 1.4
			ol.omni_range = 1.4
			ol.position = pos + Vector3(0, 0.9, 0.3)
			hall.add_child(ol)
		else:
			for mi in f.find_children("*", "MeshInstance3D", true, false):
				(mi as MeshInstance3D).material_override = dark
		# a name tag that follows the feather on screen
		var tag := PanelContainer.new()
		tag.add_theme_stylebox_override("panel", UIS.box(Color(10 / 255.0, 24 / 255.0, 15 / 255.0, 0.82), Color("ffd447") if got else Color(1, 1, 1, 0.12), 2 if got else 1, 16, 7))
		tag.mouse_filter = Control.MOUSE_FILTER_IGNORE
		var tv := UIS.vbox(0)
		tag.add_child(tv)
		var tn := UIS.label("%s %s" % [icons[k], Data.FEATHERS[k].name.replace(" Feather", "")], 17, Color("ffd447") if got else UIS.TEXT)
		tn.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		tv.add_child(tn)
		var tg := UIS.label("✓ Found" if got else Data.FEATHERS[k].goal, 13, Color("8fe04a") if got else Color("9db7a2"))
		tg.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		tg.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		tg.custom_minimum_size = Vector2(150, 0)
		tv.add_child(tg)
		hall_tags.add_child(tag)
		hall_items.append([k, holder, tag, got])
	# the golden egg in the middle
	var ped2 := MeshInstance3D.new()
	var c2 := CylinderMesh.new()
	c2.top_radius = 0.62
	c2.bottom_radius = 0.72
	c2.height = 0.42
	c2.radial_segments = 24
	c2.material = stone
	ped2.mesh = c2
	ped2.position = Vector3(0, 0.21, 0)
	hall.add_child(ped2)
	var r2 := MeshInstance3D.new()
	var t2 := TorusMesh.new()
	t2.inner_radius = 0.6
	t2.outer_radius = 0.66
	t2.material = gold
	r2.mesh = t2
	r2.position = Vector3(0, 0.43, 0)
	hall.add_child(r2)
	hall_egg = ModelUtil.instance("res://assets/trophies/egg.glb")
	var eb := ModelUtil.aabb_of(hall_egg)
	var es := 1.35 / maxf(0.01, eb.size.y)
	var eh := Node3D.new()
	eh.position = Vector3(0, 0.45 - eb.position.y * es, 0)
	eh.scale = Vector3.ONE * es
	eh.add_child(hall_egg)
	hall.add_child(eh)
	var egg_on: bool = Save.egg().since or Save.stat("hatched") > 0
	var eap := ModelUtil.find_anim(hall_egg)
	if eap and eap.has_animation("idle"):
		ModelUtil.loop_anims(eap, ["idle"])
		eap.play("idle")
	if not egg_on:
		for mi in hall_egg.find_children("*", "MeshInstance3D", true, false):
			(mi as MeshInstance3D).material_override = dark
	else:
		var el := OmniLight3D.new()
		el.light_color = Color("ffd447")
		el.light_energy = 2.2 if Save.can_hatch() else 1.4
		el.omni_range = 2.6
		el.position = Vector3(0, 1.3, 0.8)
		hall.add_child(el)
		var sp := CPUParticles3D.new()
		sp.amount = 26
		sp.lifetime = 2.2
		sp.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE
		sp.emission_sphere_radius = 0.7
		sp.gravity = Vector3(0, 0.25, 0)
		var qm := QuadMesh.new()
		qm.size = Vector2(0.06, 0.06)
		var pm := StandardMaterial3D.new()
		pm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		pm.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
		pm.albedo_color = Color(1, 0.86, 0.35)
		pm.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
		qm.material = pm
		sp.mesh = qm
		sp.position = Vector3(0, 1.0, 0)
		hall.add_child(sp)

func _hall_tick(dt: float) -> void:
	if hall == null or not panels.collect.visible:
		return
	for it in hall_items:
		var h: Node3D = it[1]
		if it[3]:
			h.rotation.y += dt * 0.8
		var tag: Control = it[2]
		var sp := cam.unproject_position(h.global_position + Vector3(0, 0.9, 0))
		tag.position = sp - Vector2(tag.size.x * 0.5, tag.size.y + 6)
	if hall_egg and Save.can_hatch():
		hall_egg.rotation.z = sin(Time.get_ticks_msec() * 0.012) * 0.06

func _hall_hatch() -> void:
	if not Save.hatch():
		return
	hall_hatch.visible = false
	Sfx.play("levelup", 0.0, 0.0)
	var eap := ModelUtil.find_anim(hall_egg)
	var t := 1.8
	if eap and eap.has_animation("hatch"):
		eap.play("hatch")
		t = eap.get_animation("hatch").length
	await get_tree().create_timer(t * 0.8).timeout
	burst(hall.position + Vector3(0, 1.0, 0), Color(1, 0.84, 0.3), 60, 1.2)
	Sfx.play("win", 0.0, 0.0)
	await get_tree().create_timer(0.6).timeout
	Save.set_active("gryff", "")
	_make_player()
	lab_tab = ""
	_open_lab_tab("creatures")
	say("Gryff the Griffin hatched! Legendary!", 3.0)


func _art_button(k: String, on: bool) -> Button:
	var A: Dictionary = Data.ARTIFACTS[k]
	var b := Button.new()
	var p := "res://assets/icons/art_%s.webp" % k
	b.icon = load(p) if ResourceLoader.exists(p) else null
	b.expand_icon = true
	b.custom_minimum_size = Vector2(84, 84)
	b.tooltip_text = A.name
	var col: Color = Data.RARITY[A.rarity].color
	b.add_theme_stylebox_override("normal", _box(Color(0.1, 0.14, 0.12, 0.95), col if on else col.darkened(0.5), 4 if on else 2, 16))
	b.add_theme_stylebox_override("hover", _box(Color(0.16, 0.22, 0.18, 0.95), col, 4, 16))
	b.add_theme_stylebox_override("pressed", _box(Color(0.2, 0.28, 0.2, 0.95), col, 4, 16))
	b.focus_mode = Control.FOCUS_NONE
	return b

# ---- Artifacts: chests on the left, the chosen artifact in the middle, your collection on the right
var art_sel := ""
var art_chests_box: VBoxContainer
var art_grid: GridContainer
var art_detail: VBoxContainer
var art_filter := "all"
var art_filter_btns := {}

func _build_bag() -> void:
	var root := Control.new()
	root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.visible = false
	uroot.add_child(root)
	panels["bag"] = root
	_zoom_layer(root, LAB_ZOOM)
	# dust, top centre under the tabs
	var dp := PanelContainer.new()
	dp.add_theme_stylebox_override("panel", UIS.box(Color(30 / 255.0, 18 / 255.0, 48 / 255.0, 0.9), Color(0.75, 0.55, 1.0, 0.7), 2, 40, 6))
	dp.set_anchors_preset(Control.PRESET_CENTER_TOP)
	dp.grow_horizontal = Control.GROW_DIRECTION_BOTH
	dp.offset_top = 66
	dp.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(dp)
	lbl_dust = UIS.label("", 18, Color(0.9, 0.8, 1.0))
	dp.add_child(lbl_dust)
	# left: chests
	var lc := _lab_column(root, true, 250)
	lc.get_parent().get_parent().offset_top = 104
	lc.add_child(UIS.heading("🎁  Chests", Color("ffd447"), 16))
	art_chests_box = UIS.vbox(8)
	lc.add_child(art_chests_box)
	# right: the collection grid with filters
	var rc := _lab_column(root, false, 520)
	rc.get_parent().get_parent().offset_top = 104
	var fr := UIS.hbox(6)
	rc.add_child(fr)
	for f in [["all", "All"], ["owned", "Mine"], ["common", "Common"], ["rare", "Rare"], ["epic", "Epic"], ["legendary", "Legendary"]]:
		var fb := UIS.button(f[1], "dark", 13)
		fb.custom_minimum_size = Vector2(0, 34)
		fb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		fb.pressed.connect(func():
			art_filter = f[0]
			_refresh_bag())
		fr.add_child(fb)
		art_filter_btns[f[0]] = fb
	art_grid = GridContainer.new()
	art_grid.columns = 4
	art_grid.add_theme_constant_override("h_separation", 8)
	art_grid.add_theme_constant_override("v_separation", 8)
	rc.add_child(art_grid)
	# middle: the chosen artifact, big
	var mid := PanelContainer.new()
	mid.add_theme_stylebox_override("panel", UIS.glass(Color(14 / 255.0, 29 / 255.0, 20 / 255.0, 0.94), 24, 14))
	mid.anchor_left = 0.0
	mid.anchor_right = 1.0
	mid.anchor_top = 0.0
	mid.anchor_bottom = 1.0
	mid.offset_left = 16 + 250 + 14
	mid.offset_right = -(16 + 520 + 14)
	mid.offset_top = 104
	mid.offset_bottom = -14
	root.add_child(mid)
	var msc := ScrollContainer.new()
	msc.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	msc.scroll_deadzone = 12
	mid.add_child(msc)
	art_detail = UIS.vbox(5)
	art_detail.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	msc.add_child(art_detail)

func _open_bag() -> void:
	if art_sel == "":
		var L := Save.loadout(player.species)
		art_sel = L.artifact if L.artifact != "" else ""
	_refresh_bag()
	_show("bag")

func _art_tile(k: String) -> Button:
	var A: Dictionary = Data.ARTIFACTS[k]
	var col: Color = Data.RARITY[A.rarity].color
	var lv := Save.art_level(k)
	var on: bool = k == art_sel
	var eq: bool = k == lab_art
	var b := Button.new()
	b.focus_mode = Control.FOCUS_NONE
	b.custom_minimum_size = Vector2(118, 132)
	b.mouse_filter = Control.MOUSE_FILTER_PASS
	var bg := Color(0.06, 0.1, 0.08, 0.95).lerp(col, 0.12 if lv > 0 else 0.0)
	var sb := UIS.box(bg, col if (on or lv > 0) else Color(1, 1, 1, 0.08), 3 if on else (2 if lv > 0 else 1), 16, 4)
	if on:
		sb.shadow_color = Color(col.r, col.g, col.b, 0.5)
		sb.shadow_size = 10
	for st in ["normal", "hover", "pressed"]:
		b.add_theme_stylebox_override(st, sb)
	b.add_theme_stylebox_override("focus", StyleBoxEmpty.new())
	var v := UIS.vbox(2)
	v.set_anchors_preset(Control.PRESET_FULL_RECT)
	v.offset_left = 6
	v.offset_right = -6
	v.offset_top = 6
	v.offset_bottom = -6
	v.mouse_filter = Control.MOUSE_FILTER_IGNORE
	b.add_child(v)
	var tr := TextureRect.new()
	var ip := "res://assets/icons/art_%s.webp" % k
	tr.texture = load(ip) if ResourceLoader.exists(ip) else null
	tr.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	tr.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	tr.custom_minimum_size = Vector2(0, 64)
	tr.mouse_filter = Control.MOUSE_FILTER_IGNORE
	if lv == 0:
		tr.modulate = Color(0.15, 0.15, 0.18, 0.9)
	v.add_child(tr)
	var nl := UIS.label(A.name if lv > 0 else "???", 12, UIS.TEXT if lv > 0 else UIS.MUTED)
	nl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	nl.clip_text = true
	nl.add_theme_constant_override("shadow_offset_y", 0)
	v.add_child(nl)
	if lv > 0:
		var pips := ""
		for i in Save.art_max(k):
			pips += "●" if i < lv else "○"
		var pl := UIS.label(pips, 12, col)
		pl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		pl.add_theme_constant_override("shadow_offset_y", 0)
		v.add_child(pl)
		var nx := Save.art_next(k)
		if nx.size() > 0:
			v.add_child(UIS.bar(float(nx[0]) / nx[1] * 100.0, col, 5.0))
	else:
		var ll := UIS.label("🔒", 14)
		ll.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		v.add_child(ll)
	if eq:
		var badge := PanelContainer.new()
		badge.add_theme_stylebox_override("panel", UIS.box(UIS.LIME, Color(0, 0, 0, 0), 0, 10, 3))
		var bl := UIS.label("ON", 11, UIS.DARK_TEXT)
		bl.add_theme_constant_override("shadow_offset_y", 0)
		badge.add_child(bl)
		badge.position = Vector2(6, 6)
		badge.mouse_filter = Control.MOUSE_FILTER_IGNORE
		b.add_child(badge)
	b.pressed.connect(func():
		art_sel = k
		Sfx.play("click", -8.0, 0.0)
		_refresh_bag())
	return b

func _refresh_bag() -> void:
	lbl_dust.text = "✨  Dust  %d" % Save.dust()
	# chests, grouped by rarity
	for c in art_chests_box.get_children():
		c.queue_free()
	var counts := {}
	for r in Save.chests():
		counts[r] = int(counts.get(r, 0)) + 1
	if counts.is_empty():
		var n := UIS.label("No chests yet. Find them in Open World and the Endless Runner.", 14, UIS.MUTED)
		n.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		art_chests_box.add_child(n)
	for r in ["legendary", "epic", "rare", "common"]:
		if not counts.has(r):
			continue
		var col: Color = Data.RARITY[r].color
		var card := Button.new()
		card.focus_mode = Control.FOCUS_NONE
		card.custom_minimum_size = Vector2(0, 92)
		card.mouse_filter = Control.MOUSE_FILTER_PASS
		var sb := UIS.box(Color(0.06, 0.1, 0.08, 0.95).lerp(col, 0.18), col, 2, 16, 8)
		sb.shadow_color = Color(col.r, col.g, col.b, 0.35)
		sb.shadow_size = 8
		for st in ["normal", "hover", "pressed"]:
			card.add_theme_stylebox_override(st, sb)
		card.add_theme_stylebox_override("focus", StyleBoxEmpty.new())
		var h := UIS.hbox(8)
		h.set_anchors_preset(Control.PRESET_FULL_RECT)
		h.offset_left = 10
		h.offset_right = -10
		h.mouse_filter = Control.MOUSE_FILTER_IGNORE
		card.add_child(h)
		var ic := UIS.label("🎁", 40)
		ic.mouse_filter = Control.MOUSE_FILTER_IGNORE
		ic.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		h.add_child(ic)
		var cv := UIS.vbox(0)
		cv.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		cv.mouse_filter = Control.MOUSE_FILTER_IGNORE
		h.add_child(cv)
		cv.add_child(UIS.label("%s chest" % Data.RARITY[r].name, 17, col, true))
		cv.add_child(UIS.label("× %d   ·   tap to open" % counts[r], 13, UIS.TEXT))
		var rr: String = r
		card.pressed.connect(func(): _open_chest(Save.chests().find(rr)))
		art_chests_box.add_child(card)
	# filters
	for f in art_filter_btns:
		var on: bool = f == art_filter
		var fb: Button = art_filter_btns[f]
		fb.add_theme_stylebox_override("normal", UIS.lip(UIS.LIME if on else Color(0.13, 0.24, 0.17, 0.96), UIS.LIME.darkened(0.45) if on else Color(0.03, 0.07, 0.05, 0.95), Color(0, 0, 0, 0), 16, 5))
		fb.add_theme_stylebox_override("hover", fb.get_theme_stylebox("normal"))
		for st in ["font_color", "font_hover_color", "font_pressed_color"]:
			fb.add_theme_color_override(st, UIS.DARK_TEXT if on else UIS.TEXT)
	# grid: yours first, then the rest
	for c in art_grid.get_children():
		art_grid.remove_child(c)
		c.queue_free()
	var mine: Array = []
	var rest: Array = []
	for k in Data.ART_ORDER:
		var A: Dictionary = Data.ARTIFACTS[k]
		if art_filter == "owned" and not Save.owns(k):
			continue
		if art_filter in Data.RARITY and A.rarity != art_filter:
			continue
		(mine if Save.owns(k) else rest).append(k)
	for k in mine + rest:
		art_grid.add_child(_art_tile(k))
	_touch_scroll(art_grid)
	_touch_scroll(art_chests_box)
	if art_sel == "" and not mine.is_empty():
		art_sel = mine[0]
	_art_detail()
	_touch_scroll(art_detail)

func _art_detail() -> void:
	for c in art_detail.get_children():
		c.queue_free()
	if art_sel == "":
		var t := UIS.label("Pick an artifact", 22, Color("ffd447"), true)
		t.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		art_detail.add_child(t)
		var e := UIS.label("Artifacts give your creature a special power. Open chests to find them, then equip one here.", 15, UIS.MUTED)
		e.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		e.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		art_detail.add_child(e)
		return
	var k := art_sel
	var A: Dictionary = Data.ARTIFACTS[k]
	var col: Color = Data.RARITY[A.rarity].color
	var lv := Save.art_level(k)
	var own := lv > 0
	# rarity ribbon
	var rib := PanelContainer.new()
	rib.add_theme_stylebox_override("panel", UIS.box(col, Color(0, 0, 0, 0), 0, 12, 4))
	rib.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	var rl := UIS.label(Data.RARITY[A.rarity].name.to_upper(), 13, UIS.DARK_TEXT)
	rl.add_theme_constant_override("shadow_offset_y", 0)
	rib.add_child(rl)
	art_detail.add_child(rib)
	# the big icon in a glow
	var glow := PanelContainer.new()
	var gsb := UIS.box(Color(col.r, col.g, col.b, 0.12), Color(col.r, col.g, col.b, 0.6), 2, 80, 10)
	gsb.shadow_color = Color(col.r, col.g, col.b, 0.45 if own else 0.0)
	gsb.shadow_size = 22
	glow.add_theme_stylebox_override("panel", gsb)
	glow.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	glow.custom_minimum_size = Vector2(112, 112)
	var tr := TextureRect.new()
	var ip := "res://assets/icons/art_%s.webp" % k
	tr.texture = load(ip) if ResourceLoader.exists(ip) else null
	tr.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	tr.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	if not own:
		tr.modulate = Color(0.15, 0.15, 0.18)
	glow.add_child(tr)
	art_detail.add_child(glow)
	var nm := UIS.label(A.name if own else "Unknown artifact", 24, Color.WHITE, true)
	nm.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	art_detail.add_child(nm)
	if own:
		var pips := ""
		for i in Save.art_max(k):
			pips += "★" if i < lv else "☆"
		var pl := UIS.label("%s   Level %d of %d" % [pips, lv, Save.art_max(k)], 16, col)
		pl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		art_detail.add_child(pl)
		var d := UIS.label(Data.art_desc(k, lv, Save.mantis_stage()), 16, UIS.TEXT)
		d.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		d.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		art_detail.add_child(d)
		var nx := Save.art_next(k)
		if nx.size() > 0:
			var nd := UIS.label("Next level: " + Data.art_desc(k, lv + 1, Save.mantis_stage()), 13, UIS.MUTED)
			nd.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
			nd.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
			art_detail.add_child(nd)
			var cl := UIS.label("Copies  %d / %d" % [nx[0], nx[1]], 13, UIS.TEXT)
			cl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
			art_detail.add_child(cl)
			art_detail.add_child(UIS.bar(float(nx[0]) / nx[1] * 100.0, col, 10.0))
		var row := UIS.hbox(8)
		art_detail.add_child(row)
		var eq: bool = k == lab_art
		var be := UIS.button("✓  Equipped on %s" % Save.display_name(player.species).split(" the ")[0] if eq else "Equip on %s" % Save.display_name(player.species).split(" the ")[0], "dark" if eq else "primary", 16)
		be.custom_minimum_size = Vector2(0, 50)
		be.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		be.pressed.connect(func():
			lab_art = "" if eq else k
			lab_tab = "bag"
			_save_lab()
			Sfx.play("ding", -4.0, 0.0)
			_refresh_bag())
		row.add_child(be)
		if nx.size() > 0:
			var cost := Save.copy_cost(k)
			var bc := UIS.button("+1 copy\n✨ %d" % cost, Color(0.75, 0.6, 1.0), 13)
			bc.custom_minimum_size = Vector2(110, 50)
			bc.disabled = Save.dust() < cost
			bc.pressed.connect(_buy_copy.bind(k))
			row.add_child(bc)
	else:
		var how: String = A.goal[2] if A.has("goal") else ("Found in legendary chests" if A.rarity == "legendary" else "Found in chests")
		var hl := UIS.label("🔎  " + how, 16, UIS.TEXT)
		hl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		hl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		art_detail.add_child(hl)
		var gap := Control.new()
		gap.size_flags_vertical = Control.SIZE_EXPAND_FILL
		art_detail.add_child(gap)
		if not A.has("goal") and A.rarity != "mythic":
			var cost: int = Data.RARITY[A.rarity].cost
			var bb := UIS.button("Buy with dust   ✨ %d" % cost, Color(0.75, 0.6, 1.0), 16)
			bb.custom_minimum_size = Vector2(0, 50)
			bb.disabled = Save.dust() < cost
			bb.pressed.connect(_buy_art.bind(k))
			art_detail.add_child(bb)

## Opening a chest is a moment: it shakes, bursts open, and what you found rises out of it.
func _open_chest(i: int) -> void:
	if i < 0 or i >= Save.chests().size() or chest_busy:
		return
	chest_busy = true
	var rar: String = Save.chests()[i]
	var r := Save.open_chest(i)
	if r.is_empty():
		chest_busy = false
		return
	var A: Dictionary = Data.ARTIFACTS[r.key]
	var col: Color = Data.RARITY[A.rarity].color
	var root := Control.new()
	root.set_anchors_preset(Control.PRESET_FULL_RECT)
	root.mouse_filter = Control.MOUSE_FILTER_STOP
	uroot.add_child(root)
	var bg := TextureRect.new()
	var g := Gradient.new()
	g.offsets = PackedFloat32Array([0.0, 0.65])
	var cc: Color = Data.RARITY[rar].color
	g.colors = PackedColorArray([Color(cc.r, cc.g, cc.b, 0.35), Color(0.02, 0.04, 0.03, 0.92)])
	var gt := GradientTexture2D.new()
	gt.gradient = g
	gt.fill = GradientTexture2D.FILL_RADIAL
	gt.fill_from = Vector2(0.5, 0.45)
	gt.fill_to = Vector2(1.0, 0.45)
	bg.texture = gt
	bg.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	bg.stretch_mode = TextureRect.STRETCH_SCALE
	bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(bg)
	var svc := SubViewportContainer.new()
	svc.stretch = true
	svc.set_anchors_preset(Control.PRESET_CENTER)
	svc.offset_left = -260
	svc.offset_right = 260
	svc.offset_top = -300
	svc.offset_bottom = 120
	svc.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(svc)
	var sv := SubViewport.new()
	sv.transparent_bg = true
	sv.own_world_3d = true
	sv.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	svc.add_child(sv)
	var w := Node3D.new()
	sv.add_child(w)
	var c3 := Camera3D.new()
	c3.fov = 30
	c3.position = Vector3(0, 0.62, 1.9)
	c3.look_at_from_position(Vector3(0, 0.62, 1.9), Vector3(0, 0.22, 0), Vector3.UP)
	w.add_child(c3)
	var key := DirectionalLight3D.new()
	key.rotation_degrees = Vector3(-40, 25, 0)
	key.light_energy = 1.5
	w.add_child(key)
	var fill := DirectionalLight3D.new()
	fill.rotation_degrees = Vector3(-10, 200, 0)
	fill.light_color = cc
	fill.light_energy = 0.9
	w.add_child(fill)
	var we := WorldEnvironment.new()
	var e3 := Environment.new()
	e3.background_mode = Environment.BG_CLEAR_COLOR
	e3.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	e3.ambient_light_color = Color(1, 0.96, 0.9)
	e3.ambient_light_energy = 0.7
	we.environment = e3
	w.add_child(we)
	var ch := ModelUtil.instance("res://assets/props/chest_%s.glb" % rar)
	var cb := ModelUtil.aabb_of(ch)
	var chold := Node3D.new()
	chold.scale = Vector3.ONE * (0.62 / maxf(0.01, cb.size.x))
	ch.position = Vector3(-cb.get_center().x, -cb.position.y, -cb.get_center().z)
	chold.add_child(ch)
	w.add_child(chold)
	var ap := ModelUtil.find_anim(ch)
	var hint := UIS.label("Tap the chest!", 24, Color.WHITE, true)
	hint.set_anchors_preset(Control.PRESET_CENTER)
	hint.grow_horizontal = Control.GROW_DIRECTION_BOTH
	hint.offset_top = 140
	hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	root.add_child(hint)
	var tapped := [false]
	root.gui_input.connect(func(ev):
		if (ev is InputEventMouseButton or ev is InputEventScreenTouch) and ev.pressed:
			tapped[0] = true)
	# shake until tapped (or a few seconds pass)
	var waited := 0.0
	while not tapped[0] and waited < 4.0:
		if ap and ap.has_animation("shake") and not ap.is_playing():
			ap.play("shake")
		Sfx.play("click", -14.0, 0.0) if fmod(waited, 0.8) < 0.02 else null
		await get_tree().process_frame
		waited += get_process_delta_time()
	tapped[0] = false
	hint.text = ""
	Sfx.play("chest", 0.0, 0.0)
	var ot := 0.6
	if ap and ap.has_animation("open"):
		ap.play("open")
		ot = minf(1.0, ap.get_animation("open").length)
	await get_tree().create_timer(ot * 0.7).timeout
	# burst of light and the find rising up
	var flash := ColorRect.new()
	flash.color = Color(cc.r, cc.g, cc.b, 0.0)
	flash.set_anchors_preset(Control.PRESET_FULL_RECT)
	flash.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(flash)
	var ftw := create_tween()
	ftw.tween_property(flash, "color:a", 0.55, 0.12)
	ftw.tween_property(flash, "color:a", 0.0, 0.5)
	var card := PanelContainer.new()
	var csb := UIS.box(Color(0.06, 0.1, 0.08, 0.96).lerp(col, 0.15), col, 3, 24, 16)
	csb.shadow_color = Color(col.r, col.g, col.b, 0.55)
	csb.shadow_size = 26
	card.add_theme_stylebox_override("panel", csb)
	card.set_anchors_preset(Control.PRESET_CENTER)
	card.grow_horizontal = Control.GROW_DIRECTION_BOTH
	card.grow_vertical = Control.GROW_DIRECTION_BOTH
	card.custom_minimum_size = Vector2(420, 0)
	card.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(card)
	var cv := UIS.vbox(6)
	card.add_child(cv)
	var top := UIS.label("NEW!" if not r.dup else ("LEVEL UP!" if r.up else ("+%d DUST" % r.dust if r.dust > 0 else "+1 COPY")), 30, Color("ffd447"), true)
	top.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	cv.add_child(top)
	var it := TextureRect.new()
	var ip := "res://assets/icons/art_%s.webp" % r.key
	it.texture = load(ip) if ResourceLoader.exists(ip) else null
	it.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	it.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	it.custom_minimum_size = Vector2(0, 150)
	cv.add_child(it)
	var nl := UIS.label(A.name, 26, Color.WHITE, true)
	nl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	cv.add_child(nl)
	var rl := UIS.label(Data.RARITY[A.rarity].name, 18, col)
	rl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	cv.add_child(rl)
	var txt := ""
	if not r.dup:
		txt = Data.art_desc(r.key, 1, Save.mantis_stage())
	elif r.dust > 0:
		txt = "Already at top level, so it turned into dust."
	elif r.up:
		txt = "Reached Level %d!" % r.level
	else:
		var nx := Save.art_next(r.key)
		txt = "%d / %d copies to the next level" % [nx[0], nx[1]] if nx.size() > 0 else ""
	var dl := UIS.label(txt, 16, UIS.TEXT)
	dl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	dl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	cv.add_child(dl)
	var tc := UIS.label("Tap to carry on", 14, Color(1, 1, 1, 0.6))
	tc.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	cv.add_child(tc)
	card.scale = Vector2(0.4, 0.4)
	card.pivot_offset = Vector2(210, 200)
	card.modulate = Color(1, 1, 1, 0)
	var ctw := create_tween()
	ctw.tween_property(card, "scale", Vector2.ONE, 0.35).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	ctw.parallel().tween_property(card, "modulate", Color.WHITE, 0.25)
	ctw.parallel().tween_property(svc, "modulate", Color(1, 1, 1, 0.25), 0.3)
	Sfx.play("levelup" if not r.dup or r.up else "coin", 0.0, 0.0)
	await get_tree().create_timer(0.6).timeout
	var life := 0.0
	while not tapped[0] and life < 8.0:
		await get_tree().process_frame
		life += get_process_delta_time()
	var tw2 := create_tween()
	tw2.tween_property(root, "modulate", Color(1, 1, 1, 0), 0.25)
	await tw2.finished
	root.queue_free()
	art_sel = r.key
	chest_busy = false
	_refresh_bag()

func _buy_copy(k: String) -> void:
	var r := Save.buy_copy(k)
	if r.size() > 0:
		Sfx.play("levelup" if r.up else "coin", -2.0, 0.0)
		say("%s: %s" % [Data.ARTIFACTS[k].name, "Level %d!" % r.level if r.up else "+1 copy"], 1.6)
	_refresh_bag()

func _buy_art(k: String) -> void:
	if Save.buy_artifact(k):
		Sfx.play("levelup", -2.0, 0.0)
		say("You got %s!" % Data.ARTIFACTS[k].name, 1.6)
	_refresh_bag()

# ---- pause
func _build_pause() -> void:
	var v := _panel("pause", 460, 330)
	var t := UIS.label("Paused", 34, UIS.GOLD, true)
	t.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	v.add_child(t)
	var b1 := _button("Keep playing", 24)
	b1.pressed.connect(func():
		state = "play"
		_show("")
		hud.visible = true)
	v.add_child(b1)
	var b2 := _button("Restart this world", 20, Color(1.0, 0.68, 0.3))
	b2.pressed.connect(func(): _go(_replay(start_level)))
	v.add_child(b2)
	var b3 := _button("Quit to home", 20, Color(0.85, 0.85, 0.8))
	b3.pressed.connect(func(): _go({}))
	v.add_child(b3)

func _replay(from_level: int) -> Dictionary:
	if mode != "world":
		return {"mode": mode}
	return {"mode": "throne" if W.get("main", false) else "world", "world": W.key, "stage": W.get("stage", 1), "start_level": from_level}

# ---- results
var end_list: VBoxContainer

func _build_end() -> void:
	var root := Control.new()
	root.set_anchors_preset(Control.PRESET_FULL_RECT)
	root.visible = false
	uroot.add_child(root)
	panels["end"] = root
	var dim := ColorRect.new()
	dim.color = Color(6 / 255.0, 10 / 255.0, 8 / 255.0, 0.6)
	dim.set_anchors_preset(Control.PRESET_FULL_RECT)
	root.add_child(dim)
	var card := PanelContainer.new()
	var sb := UIS.glass(Color("13261b"), 34, 26)
	sb.border_color = Color(1, 0.83, 0.28, 0.35)
	sb.set_border_width_all(2)
	sb.shadow_size = 30
	card.add_theme_stylebox_override("panel", sb)
	card.set_anchors_preset(Control.PRESET_CENTER)
	card.grow_horizontal = Control.GROW_DIRECTION_BOTH
	card.grow_vertical = Control.GROW_DIRECTION_BOTH
	card.custom_minimum_size = Vector2(820, 0)
	root.add_child(card)
	var v := UIS.vbox(14)
	card.add_child(v)
	end_title = UIS.label("", 56, Color("ffd447"), true)
	end_title.add_theme_color_override("font_shadow_color", Color("6a3a08"))
	end_title.add_theme_constant_override("shadow_offset_x", 0)
	end_title.add_theme_constant_override("shadow_offset_y", 5)
	end_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	v.add_child(end_title)
	end_body = UIS.label("", 20)
	end_body.visible = false
	v.add_child(end_body)
	var sc := ScrollContainer.new()
	sc.custom_minimum_size = Vector2(0, 330)
	sc.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	v.add_child(sc)
	end_list = UIS.vbox(8)
	end_list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	sc.add_child(end_list)
	var row := UIS.hbox(14)
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	v.add_child(row)
	var again := UIS.button("▶  Play again", "primary", 26)
	again.custom_minimum_size = Vector2(280, 72)
	again.pressed.connect(func(): _go(_replay(1)))
	row.add_child(again)
	var home := UIS.button("🏠  Home", "dark", 26)
	home.custom_minimum_size = Vector2(220, 72)
	home.pressed.connect(func(): _go({}))
	row.add_child(home)

## The results, one row at a time: plain lines for how you did, glowing chips for what you won.
func _show_end(lines: Array) -> void:
	_show("end")
	for c in end_list.get_children():
		c.queue_free()
	var kinds := [["Feather", "🪶", Color("ffd447")], ["Egg", "🥚", Color("ffd447")], ["chest", "🎁", Color("b06cff")], ["artifact", "💎", Color("4ab8ff")],
		["joins your team", "🎉", Color("8fe04a")], ["nlocked", "🎉", Color("8fe04a")], ["new star", "⭐", Color("ffd447")], ["Level %d!", "⬆️", Color("8fe04a")], ["copy", "💎", Color("4ab8ff")], ["dust", "✨", Color("c9a8ff")]]
	var rows: Array = []
	for ln in lines:
		var t: String = ln
		var icon := ""
		var col := Color.WHITE
		for k in kinds:
			if t.findn(k[0]) >= 0 or (k[0] == "Level %d!" and t.ends_with("!") and t.findn("Level") >= 0 and t.findn(":") >= 0):
				icon = k[1]
				col = k[2]
				break
		var r: Control
		if icon != "":
			var pc := PanelContainer.new()
			var psb := UIS.box(Color(col.r, col.g, col.b, 0.12), Color(col.r, col.g, col.b, 0.7), 2, 18, 10)
			pc.add_theme_stylebox_override("panel", psb)
			var h := UIS.hbox(12)
			pc.add_child(h)
			h.add_child(UIS.label(icon, 30))
			var l := UIS.label(t, 22, col.lerp(Color.WHITE, 0.35))
			l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
			l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			l.size_flags_vertical = Control.SIZE_SHRINK_CENTER
			h.add_child(l)
			r = pc
		else:
			var l := UIS.label(t, 22, Color("d8e8d8"))
			l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
			l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
			r = l
		r.modulate.a = 0.0
		end_list.add_child(r)
		rows.append([r, icon != ""])
	end_title.pivot_offset = end_title.size * 0.5
	end_title.scale = Vector2(0.5, 0.5)
	var tw := create_tween()
	tw.tween_property(end_title, "scale", Vector2.ONE, 0.3).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	for it in rows:
		tw.tween_interval(0.16 if it[1] else 0.08)
		tw.tween_callback(func(): Sfx.play("coin" if it[1] else "click", -8.0 if it[1] else -14.0, 0.0))
		tw.tween_property(it[0], "modulate:a", 1.0, 0.18)

func _trophy_pops(list: Array) -> void:
	await get_tree().create_timer(0.6).timeout
	for it in list:
		await _trophy_pop(it[0], it[1], it[2])

func _trophy_pop(k: String, title: String, sub: String) -> void:
	var root := Control.new()
	root.set_anchors_preset(Control.PRESET_FULL_RECT)
	root.mouse_filter = Control.MOUSE_FILTER_STOP
	uroot.add_child(root)
	var bg := TextureRect.new()
	var g := Gradient.new()
	g.offsets = PackedFloat32Array([0.0, 0.6])
	g.colors = PackedColorArray([Color(1, 0.83, 0.28, 0.4), Color(0.02, 0.05, 0.04, 0.88)])
	var gt := GradientTexture2D.new()
	gt.gradient = g
	gt.fill = GradientTexture2D.FILL_RADIAL
	gt.fill_from = Vector2(0.5, 0.42)
	gt.fill_to = Vector2(1.0, 0.42)
	bg.texture = gt
	bg.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	bg.stretch_mode = TextureRect.STRETCH_SCALE
	bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(bg)
	# a little 3D stage of its own for the trophy
	var svc := SubViewportContainer.new()
	svc.stretch = true
	svc.set_anchors_preset(Control.PRESET_CENTER)
	svc.offset_left = -180
	svc.offset_right = 180
	svc.offset_top = -330
	svc.offset_bottom = 110
	svc.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(svc)
	var sv := SubViewport.new()
	sv.transparent_bg = true
	sv.own_world_3d = true
	sv.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	svc.add_child(sv)
	trophy_sv = sv
	var w := Node3D.new()
	sv.add_child(w)
	var c3 := Camera3D.new()
	c3.fov = 30
	c3.position = Vector3(0, 0.1, 6.0)
	w.add_child(c3)
	var key := DirectionalLight3D.new()
	key.rotation_degrees = Vector3(-35, 30, 0)
	key.light_energy = 1.6
	w.add_child(key)
	var rim := DirectionalLight3D.new()
	rim.rotation_degrees = Vector3(-10, 200, 0)
	rim.light_color = Color("ffe08a")
	rim.light_energy = 1.2
	w.add_child(rim)
	var env3 := WorldEnvironment.new()
	var e3 := Environment.new()
	e3.background_mode = Environment.BG_CLEAR_COLOR
	e3.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	e3.ambient_light_color = Color(1, 0.95, 0.85)
	e3.ambient_light_energy = 0.8
	env3.environment = e3
	w.add_child(env3)
	var m := ModelUtil.instance("res://assets/trophies/%s.glb" % k)
	var bb := ModelUtil.aabb_of(m)
	var holder := Node3D.new()
	var sc := 2.6 / maxf(0.01, bb.size.y)
	holder.scale = Vector3.ONE * sc
	m.position = -bb.get_center()
	holder.add_child(m)
	w.add_child(holder)
	var ap := ModelUtil.find_anim(m)
	if ap:
		if ap.has_animation("idle"):
			ModelUtil.loop_anims(ap, ["idle"])
		if ap.has_animation("idle"):
			ap.play("idle")
	# words underneath
	var tl := UIS.label(title, 56, Color("ffd447"), true)
	tl.add_theme_color_override("font_shadow_color", Color("6b4300"))
	tl.add_theme_constant_override("shadow_offset_x", 0)
	tl.add_theme_constant_override("shadow_offset_y", 5)
	tl.set_anchors_preset(Control.PRESET_CENTER)
	tl.grow_horizontal = Control.GROW_DIRECTION_BOTH
	tl.offset_top = 118
	tl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	root.add_child(tl)
	var sl := UIS.label(sub, 26)
	sl.set_anchors_preset(Control.PRESET_CENTER)
	sl.grow_horizontal = Control.GROW_DIRECTION_BOTH
	sl.offset_top = 190
	sl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	root.add_child(sl)
	var hint := UIS.label("Tap to carry on", 18, Color(1, 1, 1, 0.6))
	hint.set_anchors_preset(Control.PRESET_CENTER)
	hint.grow_horizontal = Control.GROW_DIRECTION_BOTH
	hint.offset_top = 236
	hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	root.add_child(hint)
	Sfx.play("levelup", 0.0, 0.0)
	# drift down and settle, then sway
	holder.position = Vector3(0, 3.5, 0)
	holder.rotation = Vector3(0, 0, -0.7)
	root.modulate = Color(1, 1, 1, 0)
	var tw := create_tween()
	tw.tween_property(root, "modulate", Color.WHITE, 0.35)
	tw.parallel().tween_property(holder, "position", Vector3.ZERO, 1.6).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	tw.parallel().tween_property(holder, "rotation", Vector3.ZERO, 1.6).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	var done := [false]
	var t0 := Time.get_ticks_msec()
	root.gui_input.connect(func(ev):
		if (ev is InputEventMouseButton or ev is InputEventScreenTouch) and ev.pressed and Time.get_ticks_msec() - t0 > 900:
			done[0] = true)
	var life := 0.0
	while not done[0] and life < 6.0 and is_instance_valid(root):
		await get_tree().process_frame
		life += get_process_delta_time()
		if life > 1.6:
			holder.rotation.y += get_process_delta_time() * 0.9
	var tw2 := create_tween()
	tw2.tween_property(root, "modulate", Color(1, 1, 1, 0), 0.35)
	await tw2.finished
	root.queue_free()

func _egg_lines() -> Array:
	var a := Save.after_game()
	var out: Array = []
	for k in a.fresh:
		out.append("Celestial Feather: %s! (%d of 5)" % [Data.FEATHERS[k].name, a.count])
	# the big moment: each new feather (or the egg) floats down in front of you
	var pops: Array = []
	for k in a.fresh:
		pops.append([k, "%s!" % Data.FEATHERS[k].name, "%d of 5 Celestial Feathers" % a.count])
	if a.egg_new:
		pops.append(["egg", "The Golden Egg!", "Something legendary is inside. Play 3 more games."])
	if not pops.is_empty():
		_trophy_pops(pops)
	if a.egg_new:
		out.append("The Golden Egg appeared! Something legendary is inside... play 3 more games.")
	elif a.cracked and not a.ready:
		out.append("The Golden Egg cracked a little (%d of %d games)." % [Save.egg().games, Data.EGG_GAMES])
	if a.ready:
		out.append("The Golden Egg is ready to hatch! Open Collection in the Lab.")
	return out

func _end(win: bool) -> void:
	if state == "win" or state == "dead":
		return
	state = "win" if win else "dead"
	Sfx.music("")
	Sfx.play("win" if win else "lose", 0.0, 0.0)
	var mins := "%d:%02d" % [int(time_played) / 60, int(time_played) % 60]
	var lines: Array = []
	if win and W.get("main", false):
		var stg: int = W.stage
		var was := Save.mantis_stage()
		Save.record_mantis(stg)
		end_title.text = "You beat the %s!" % W.boss_name
		if stg < 3:
			lines.append("Stage %d of 3 done. The %s awaits..." % [stg, Data.MAIN_STAGES[stg].boss_name])
		elif was < 3:
			lines.append("The Mantis King joins your team!")
	elif win:
		var r := Save.record_world_win(W.key, player.species, lives == 3, time_played < 1200.0)
		end_title.text = "You beat %s!" % W.boss_name
		var st := ""
		for b in r.stars:
			st += "*  " if b else "-  "
		lines.append("Stars for %s:  %s" % [Data.SPECIES[player.species].name, st])
		lines.append("* Beat the boss   * Never lost a life   * Under 20 minutes")
		if r.new_stars > 0:
			lines.append("+%d new star%s!" % [r.new_stars, "s" if r.new_stars > 1 else ""])
		if r.opened.size() > 0:
			lines.append("New world unlocked: %s!" % r.opened.name)
		if W.key == "forest" and r.first:
			lines.append("Loki joins your team!")
		elif r.joined != "":
			lines.append("%s joins your team!" % Data.SPECIES[r.joined].name)
		if not r.first and Data.BOSS_ART.has(W.key):
			var bc := Save.boss_copy(Data.BOSS_ART[W.key])
			if bc.size() > 0:
				var an: String = Data.ARTIFACTS[Data.BOSS_ART[W.key]].name
				lines.append("%s: %s" % [an, "Level %d!" % bc.level if bc.up else ("+%d dust" % bc.dust if bc.dust > 0 else "+1 copy")])
	else:
		end_title.text = "Oh no!"
	if win:
		Save.record_stat("wins", 0)
		for k in Save.check_art_goals():
			lines.append("New artifact: %s!" % Data.ARTIFACTS[k].name)
	if found.size() > 0:
		lines.append("Chests found: %s (open them in the Lab)" % ", ".join(found.map(func(r): return Data.RARITY[r].name)))
	lines.append("Level %d  -  ate %d bugs  -  %s played" % [lvl + 1, eaten, mins])
	lines.append_array(_egg_lines())
	_show_end(lines)

func _hud() -> void:
	bar_hp.value = hp / max_hp * 100.0
	if mode == "hunt":
		lbl_level.text = "Level %d" % hunt.level
		radar.visible = false
		lbl_sub.text = "%d points  ·  %ds left" % [hunt.score, ceili(hunt.time)]
		lbl_sub.add_theme_color_override("font_color", Color(1, 0.45, 0.4) if hunt.time < 10.0 else Color(0.85, 0.95, 0.85))
		bar_xp.visible = false
		lbl_lives.visible = false
		bar_hp.visible = false
		hp_panel.visible = false
		sub_box.visible = false
		return
	radar.visible = mode == "world"
	lbl_level.text = "%s Level %d" % [WORLD_LOOK.get(W.key, WORLD_LOOK.forest)[0], lvl + 1]
	var lo := LEVELS[lvl] if lvl > 0 else 0.6
	var hi := LEVELS[mini(lvl + 1, MAXLVL - 1)]
	bar_xp.value = 100.0 if lvl >= MAXLVL - 1 else clampf((psize - lo) / maxf(0.0001, hi - lo), 0.0, 1.0) * 100.0
	lbl_sub.text = "%s  ·  SIZE %.1f%s" % [TITLES[mini(11, lvl * 12 / MAXLVL)].to_upper(), psize, "  ·  TITAN MODE" if titan() else ""]
	lbl_lives.text = "❤️".repeat(maxi(0, lives)) + "🤍".repeat(maxi(0, 3 - lives))

# =====================================================================
# Graphics quality
func apply_quality() -> void:
	var vp := get_viewport()
	var q := q_level
	vp.scaling_3d_mode = Viewport.SCALING_3D_MODE_BILINEAR
	vp.scaling_3d_scale = [0.85, 0.67, 0.58][q]
	vp.msaa_3d = Viewport.MSAA_DISABLED
	# real shadows only on High: they were the biggest cost on phones
	sun.shadow_enabled = q == 0
	nature.set_shadows(q == 0)
	nature.set_vis_mul([1.0, 0.9, 0.65][q])
	if grass:
		grass.set_count(roundi(grass_n * [1.0, 0.7, 0.45][q]))
	RenderingServer.directional_shadow_atlas_set_size(2048, true)
	if player:
		player.blob.visible = q >= 1
	for m in mobs:
		m.blob.visible = q >= 1
	if btn_quality:
		btn_quality.text = "Graphics: %s" % ("Auto (%s)" % ["High", "Medium", "Low"][q] if quality_mode == "auto" else quality_mode.capitalize())
	_save_settings()

func _cycle_quality() -> void:
	var order := ["auto", "high", "medium", "low"]
	quality_mode = order[(order.find(quality_mode) + 1) % order.size()]
	q_level = {"auto": 1, "high": 0, "medium": 1, "low": 2}[quality_mode]
	fps_n = 0
	fps_acc = 0.0
	fps_wait = 4.0
	apply_quality()

func _load_settings() -> void:
	var cf := ConfigFile.new()
	if cf.load("user://settings.cfg") == OK:
		quality_mode = cf.get_value("gfx", "mode", "auto")
		q_level = cf.get_value("gfx", "level", 1)
		show_stats = cf.get_value("gfx", "stats", false)
		if cf.get_value("gfx", "v", 1) < 2:
			# shadows moved to High only: everyone starts again on Medium
			quality_mode = "auto"
			q_level = 1

func _save_settings() -> void:
	var cf := ConfigFile.new()
	cf.load("user://settings.cfg")
	cf.set_value("gfx", "v", 2)
	cf.set_value("gfx", "mode", quality_mode)
	cf.set_value("gfx", "level", q_level)
	cf.set_value("gfx", "stats", show_stats)
	cf.save("user://settings.cfg")

# =====================================================================
# Touch joystick (left half of the screen)
func _input(e: InputEvent) -> void:
	if state == "menu":
		# home and Lab: drag the creature to spin it, tap it to say hi
		if (e is InputEventScreenTouch or (e is InputEventMouseButton and e.button_index == MOUSE_BUTTON_LEFT)):
			var vw0 := get_viewport().get_visible_rect().size
			# only the open space around the creature spins it, never the lists or panels beside it
			var px: float = e.position.x / vw0.x
			var py: float = e.position.y / vw0.y
			var over := false
			if panels.home.visible:
				over = px > 0.52 and px < 0.9 and py > 0.12 and py < 0.56
			elif panels.edit.visible or panels.creatures.visible:
				over = e.position.x > 350 * LAB_ZOOM and e.position.x < vw0.x - 420 * LAB_ZOOM and py > 0.12 and py < 0.75
			if e.pressed and over:
				dragging = true
				drag_moved = 0.0
			elif not e.pressed and dragging:
				dragging = false
				if drag_moved < 12.0:
					player.act("happy" if randf() < 0.6 else "react")
					Sfx.play("eat", -4.0)
		elif dragging and (e is InputEventScreenDrag or e is InputEventMouseMotion):
			player.rotation.y += e.relative.x * 0.012
			drag_moved += absf(e.relative.x) + absf(e.relative.y)
		return
	# a finger lifted while a card or menu was up must still let go of the stick
	if e is InputEventScreenTouch and not e.pressed and e.index == joy_index:
		_joy_reset()
		return
	if state != "play":
		if joy_index != -1:
			_joy_reset()
		return
	var vw := get_viewport().get_visible_rect().size
	if e is InputEventScreenTouch:
		# both thumbs at once: the buttons are checked by position so a second finger always works
		if e.pressed and btn_jump.get_global_rect().grow(16).has_point(e.position):
			want_jump = true
			_press_fx(btn_jump)
			return
		if e.pressed and btn_bite.get_global_rect().grow(16).has_point(e.position):
			want_bite = true
			_press_fx(btn_bite)
			return
		for i in skill_btns.size():
			if e.pressed and skill_btns[i].visible and skill_btns[i].get_global_rect().grow(8).has_point(e.position):
				use_skill(i)
				_press_fx(skill_btns[i])
				return
		if mode == "runner":
			for i in lane_btns.size():
				if e.pressed and lane_btns[i].get_global_rect().grow(10).has_point(e.position):
					_run_lane(-1 if i == 0 else 1)
					return
			if e.pressed:
				swipe_idx = e.index
				swipe_from = e.position
			elif e.index == swipe_idx:
				var dv: Vector2 = e.position - swipe_from
				swipe_idx = -1
				if absf(dv.x) > 50.0 and absf(dv.x) > absf(dv.y):
					_run_lane(-1 if dv.x < 0 else 1)
				elif dv.y < -50.0:
					want_jump = true
			return
		if e.pressed and joy_index == -1 and e.position.x < vw.x * 0.5 and e.position.y > 120:
			joy_index = e.index
			joy_origin = e.position
			joy_vec = Vector2.ZERO
			joy_base.position = joy_origin - joy_base.size / 2
			joy_knob.position = joy_origin - joy_knob.size / 2
			joy_base.visible = true
			joy_knob.visible = true
		elif not e.pressed and e.index == joy_index:
			joy_index = -1
			joy_vec = Vector2.ZERO
			joy_base.visible = false
			joy_knob.visible = false
	elif e is InputEventScreenDrag and e.index == joy_index:
		var dv: Vector2 = e.position - joy_origin
		var mx := 70.0
		joy_vec = dv.limit_length(mx) / mx
		joy_knob.position = joy_origin + dv.limit_length(mx) - joy_knob.size / 2
	elif e is InputEventKey and e.pressed and not e.echo:
		if mode == "runner" and (e.keycode == KEY_A or e.keycode == KEY_LEFT):
			_run_lane(-1)
		elif mode == "runner" and (e.keycode == KEY_D or e.keycode == KEY_RIGHT):
			_run_lane(1)
		elif e.keycode == KEY_SPACE:
			want_jump = true
		elif e.keycode >= KEY_1 and e.keycode <= KEY_3:
			use_skill(e.keycode - KEY_1)
		elif e.keycode == KEY_F or e.keycode == KEY_J:
			want_bite = true

func _press_fx(b: Control) -> void:
	b.scale = Vector2.ONE * 0.92
	b.modulate = Color(1.25, 1.35, 1.1)
	var tw := create_tween()
	tw.tween_property(b, "scale", Vector2.ONE, 0.14)
	tw.parallel().tween_property(b, "modulate", Color.WHITE, 0.14)

func _joy_reset() -> void:
	joy_index = -1
	joy_vec = Vector2.ZERO
	if joy_base:
		joy_base.visible = false
		joy_knob.visible = false

func _unhandled_input(e: InputEvent) -> void:
	if state == "cards" and e is InputEventKey and e.pressed:
		if e.keycode >= KEY_1 and e.keycode <= KEY_3:
			pick_card(e.keycode - KEY_1)

# =====================================================================
# Automated check used during development (run with -- --autotest)
func _autotest() -> void:
	var shot := func(nm: String):
		await RenderingServer.frame_post_draw
		get_viewport().get_texture().get_image().save_png("/tmp/tt_%s.png" % nm)
		print("shot ", nm, " fps=", Engine.get_frames_per_second(), " mobs=", mobs.size(), " lvl=", lvl + 1, " draws=", RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME), " ktris=", RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_PRIMITIVES_IN_FRAME) / 1000)
	show_stats = true
	lbl_stats.visible = true
	if mode == "runner" or mode == "battle":
		Save.test_all = true
		Save.set_loadout(player.species, ["fire", "dash", "groundpound"], "")
		start_game(1)
		await get_tree().create_timer(4.0).timeout
		await shot.call(mode + "1")
		if mode == "runner":
			_run_lane(-1)
			want_jump = true
		else:
			use_skill(0)
		await get_tree().create_timer(3.0).timeout
		await shot.call(mode + "2")
		if mode == "runner":
			_run_log(player.position.z - 7.0)
			await get_tree().create_timer(0.15).timeout
			await shot.call("runner_log")
			run.hearts = 1
			inv = 0.0
			_run_over()
		else:
			bat.wins = [1, 0]
			_bat_round_end(true)
			await get_tree().create_timer(2.2).timeout
		await get_tree().create_timer(0.5).timeout
		await shot.call(mode + "3")
		get_tree().quit()
		return
	if mode == "hunt":
		Save.test_all = true
		Save.set_loadout(player.species, ["tongue", "pounce", "groundpound"], "")
		start_game(1)
		await get_tree().create_timer(3.0).timeout
		await shot.call("hunt1")
		_hunt_next(false)
		_hunt_next(false)
		_hunt_next(false)
		hunt.bird_t = 0.0
		use_skill(0)
		await get_tree().create_timer(1.0).timeout
		await shot.call("hunt2")
		hunt.time = 0.01
		await get_tree().create_timer(0.5).timeout
		await shot.call("hunt3")
		get_tree().quit()
		return
	if not Save.has_starter():
		Save.set_starter("toonCobra")
		_make_player()
	_show_home()
	await get_tree().create_timer(2.0).timeout
	await shot.call("home")
	_open_lab_tab("creatures")
	await get_tree().create_timer(0.5).timeout
	await shot.call("creatures")
	test_tools = true
	_refresh_worlds()
	_show("worlds")
	await get_tree().create_timer(0.5).timeout
	await shot.call("worlds")
	Save.test_all = true
	Save.p.art.own["sun_stone"] = 1
	Save.p.art.own["lucky_clover"] = 7
	Save.add_chest("rare")
	Save.add_chest("epic")
	Save.set_loadout(player.species, ["fire", "sandtornado", "groundpound"], "sun_stone")
	_show_home()
	await get_tree().create_timer(1.0).timeout
	await shot.call("home2")
	_open_lab_tab("edit")
	lab_sub = "skills"
	_refresh_edit()
	await get_tree().create_timer(0.5).timeout
	await shot.call("lab")
	var lockd := ""
	for spx in Data.ORDER:
		if not Save.is_unlocked(spx):
			lockd = spx
			break
	_open_lab_tab("creatures")
	await get_tree().create_timer(0.4).timeout
	await shot.call("crit_open")
	if lockd == "":
		lockd = "panda"
	if lockd != "":
		preview_sp = lockd
		_make_player()
		_place_on_podium()
		_open_lab_tab("creatures")
		await get_tree().create_timer(0.8).timeout
		await shot.call("crit_locked")
		_end_preview()
	var sp0 := player.species
	for spx in [sp0, "fox", "gecko"]:
		Save.set_active(spx, "")
		Save.set_look(spx, "addons", ["spikes", "horns", "wings", "crest"])
		Save.set_look(spx, "pattern", ["spots", "tiger", "patches"][["fox", "gecko"].find(spx) + 1])
		Save.set_colors(spx, {"pattern": "#2a1a10", "accent": "#e0403a"})
		_make_player()
		_place_on_podium()
		lab_sub = "extras" if spx == sp0 else "pattern"
		_open_lab_tab("edit")
		await get_tree().create_timer(0.8).timeout
		await shot.call("extras_" + spx)
	_open_lab_tab("collect")
	await get_tree().create_timer(0.8).timeout
	await shot.call("collect0")
	Save.p.stats.boss = 1
	Save.p.stats.hunt = 500
	Save.egg().since = true
	Save.egg().games = 3
	_open_lab_tab("collect")
	await get_tree().create_timer(0.8).timeout
	await shot.call("collect1")
	_trophy_pop("hunter", "Hunter Feather!", "4 of 5 Celestial Feathers")
	await get_tree().create_timer(2.0).timeout
	await shot.call("featherpop")

	await get_tree().create_timer(5.0).timeout
	for spx in [sp0, "fox", "gecko"]:
		Save.set_look(spx, "addons", [])
		Save.set_look(spx, "pattern", "none")
		Save.set_colors(spx, {})
	Save.set_active(sp0, "")
	_make_player()
	_place_on_podium()
	_open_lab_tab("bag")
	await get_tree().create_timer(0.5).timeout
	await shot.call("bag")
	_open_chest(0)
	await get_tree().create_timer(1.0).timeout
	await shot.call("chest1")
	await get_tree().create_timer(4.6).timeout
	await shot.call("chest2")
	await get_tree().create_timer(8.0).timeout
	await shot.call("bag2")
	start_game(1)
	await get_tree().create_timer(3.0).timeout
	await shot.call("play1")
	start_game(20)
	await get_tree().create_timer(2.0).timeout
	use_skill(1)
	await get_tree().create_timer(0.4).timeout
	use_skill(0)
	await get_tree().create_timer(0.5).timeout
	await shot.call("skills")
	use_skill(2)
	await get_tree().create_timer(1.2).timeout
	chest_t = 0.0
	await get_tree().create_timer(0.5).timeout
	await shot.call("skills2")
	start_game(45)
	swarm_t = 0.0
	await get_tree().create_timer(5.0).timeout
	await shot.call("titan")
	pending_cards = 3
	open_cards()
	await get_tree().create_timer(0.4).timeout
	await shot.call("cards")
	pick_card(0)
	pw["fire"] = 3
	render_pw()
	for i in 30:
		player.position += Vector3(0.25, 0, 0.1) * psize
		await get_tree().process_frame
	await get_tree().create_timer(0.3).timeout
	await shot.call("fire")
	state = "paused"
	_show("pause")
	await get_tree().create_timer(0.3).timeout
	await shot.call("pause")
	_show("")
	state = "play"
	start_game(MAXLVL)
	await get_tree().create_timer(9.0).timeout
	await shot.call("boss")
	print("autotest done")
	get_tree().quit()
