## Tiny Titans: the open world. Grow from a hatchling to a Titan, then beat the world's boss.
## One scene per world: picking a world saves the choice and reloads the scene with that world's look.
extends Node3D

const MAXLVL := 80
const MAXSIZE := 39.9
const TITAN_XP := 0.06
const WORLD_R := 360.0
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
var mobs: Array = []
var pending_cards := 0
var pw := {}      # auto-powers: spikes, bolt, shock, venom
var bo := {}      # boosts: speed, hp, magnet, power, jump
var swarm_t := 3.0
var titan_said := false
var eaten := 0
var start_level := 1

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
	"spikes": {"pw": true, "icon": "SPIKES", "name": "Spike Orbit", "max": 5},
	"bolt": {"pw": true, "icon": "ZAP", "name": "Chain Lightning", "max": 5},
	"shock": {"pw": true, "icon": "BOOM", "name": "Shockwave", "max": 5},
	"venom": {"pw": true, "icon": "VENOM", "name": "Venom Shots", "max": 5},
	"speed": {"pw": false, "icon": "SPEED", "name": "Swift Feet", "max": 5},
	"hp": {"pw": false, "icon": "HEART", "name": "Big Heart", "max": 5},
	"magnet": {"pw": false, "icon": "MAGNET", "name": "Magnet", "max": 5},
	"power": {"pw": false, "icon": "POWER", "name": "Power", "max": 5},
	"jump": {"pw": false, "icon": "JUMP", "name": "Extra Jump", "max": 2},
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
	var pend: Dictionary = Save.pending
	Save.pending = {}
	for a in OS.get_cmdline_user_args():
		if a.begins_with("world="):
			pend = {"world": a.substr(6)} if a.substr(6) != "throne" else {"mode": "throne", "stage": 3}
	if pend.get("mode", "") == "throne":
		W = Data.MAIN_STAGES[clampi(int(pend.get("stage", 1)) - 1, 0, 2)]
	else:
		W = Data.world(pend.get("world", "forest"))
	look = Data.LOOKS.get(W.get("look", W.key), Data.LOOKS.forest)
	_build_world()
	_build_ui()
	apply_quality()
	if "--autotest" in OS.get_cmdline_user_args():
		_autotest()
		return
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
	env.tonemap_exposure = 0.92
	env.tonemap_mode = Environment.TONE_MAPPER_ACES
	env.fog_enabled = true
	env.fog_mode = Environment.FOG_MODE_DEPTH
	env.fog_light_color = look.fog
	env.fog_depth_begin = 60.0
	env.fog_depth_end = 220.0
	env.fog_sky_affect = 0.0
	we.environment = env
	add_child(we)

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

	terrain = Terrain.new(WORLD_R)
	terrain.build(load(look.ground), look.tint)
	add_child(terrain)
	nature = Nature.new()
	add_child(nature)
	var r2 := RandomNumberGenerator.new()
	r2.seed = 42
	var pack_key: String = "amazon" if W.key == "throne" else W.key
	if pack_key == "forest":
		nature.scatter(terrain, r2)
	else:
		nature.scatter(terrain, r2, "res://assets/nature/%s/" % pack_key, Data.PACKS[pack_key], 1.0, Data.EDGES[pack_key])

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
	player.build(Save.active_species(), Save.active_skin())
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
	bo = {}
	pending_cards = 0
	titan_said = false
	eaten = 0
	time_played = 0.0
	swarm_t = 3.0
	lives = 3
	boss_dead = false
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
	player.position = Vector3(0, terrain.height(0, 0), 0)
	player.dead = false
	vel_y = 0.0
	cam_yaw = 0.0
	apply_size()
	hp = max_hp
	state = "play"
	_show("")
	hud.visible = true
	render_pw()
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
	return 4.2 * (0.55 + 0.45 * pow(psize, 0.88)) * 1.3 * (1.0 + 0.08 * bo.get("speed", 0))

func dmg_base() -> float:
	return 9.0 * pow(psize, 1.25) * (1.0 + 0.12 * bo.get("power", 0))

func grow(gain: float) -> void:
	var before := lvl
	psize = minf(MAXSIZE, psize + gain)
	while lvl + 1 < MAXLVL and LEVELS[lvl + 1] <= psize:
		lvl += 1
	apply_size()
	if lvl > before:
		ring(player.position, Color(1, 0.85, 0.3), psize * 2.5)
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
			say("Level %d!" % (lvl + 1), 1.2)
			player.act("happy")

# =====================================================================
func _process(dt: float) -> void:
	dt = minf(dt, 0.05)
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
	var moving := dir.length() > 0.08
	var sp := player_speed()
	if moving:
		player.position += dir.limit_length(1.0) * sp * dt
		player.face_towards(dir, dt, 12.0)
		cam_yaw = lerp_angle(cam_yaw, player.heading, dt * 1.6)
	_collide_player()
	# ---- jump & gravity ----
	var g := 26.0 * pow(maxf(s, 0.5), 0.5)
	if want_jump:
		if on_ground or jumps < 1 + bo.get("jump", 0):
			if not on_ground:
				ring(player.position, Color(0.7, 0.95, 1.0), s * 1.2)
			vel_y = sqrt(2.0 * g * 1.3 * s * BODY) * (1.0 if on_ground else 0.9)
			on_ground = false
			jumps += 1
			player.act("jump")
	vel_y -= g * dt
	player.position.y += vel_y * dt
	var gy := terrain.height(player.position.x, player.position.z)
	if player.position.y <= gy:
		player.position.y = gy
		vel_y = 0.0
		on_ground = true
		jumps = 0
	player.anim_tick(dt, moving)
	if player.blob.visible:
		player.blob.position.y = (gy - player.position.y) / player.scale.y + 0.01 * player.base_len
	# ---- bite ----
	bite_cd -= dt
	inv -= dt
	if want_bite and bite_cd <= 0.0:
		bite_cd = 0.4
		player.act("attack")
		var reach := s * BODY * 0.6
		for m in mobs.duplicate():
			if not m.alive:
				continue
			var d: Vector3 = m.position - player.position
			d.y = 0
			if d.length() < reach + m.radius and (d.length() < m.radius or d.normalized().dot(player.facing) > 0.3):
				hit_mob(m, dmg_base())
	hp = minf(max_hp, hp + dt * max_hp * 0.012)
	# ---- world ----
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
	_mobs_tick(dt)
	if boss:
		_boss_tick(dt)
	_blades_tick(dt)
	if hp <= 0.0:
		_die()
	_hud()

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
	var lim := WORLD_R - 10.0
	if l > lim:
		player.position.x *= lim / l
		player.position.z *= lim / l

func _update_camera(dt: float) -> void:
	var s := psize
	var z := cam_zoom()
	var dist := (3.0 + s * 2.6) * z
	var h := (1.3 + s * 1.7) * z
	var focus := player.position + Vector3(0, s * 0.6, 0)
	if boss and boss.alive and state == "play":
		focus = focus.lerp(boss.position + Vector3(0, boss_len * 0.2, 0), 0.3)
		dist *= 1.15
	var back := Vector3(sin(cam_yaw), 0, cos(cam_yaw))
	var target := focus - back * dist + Vector3(0, h, 0)
	if state == "menu":
		# the home screen: a slow turn around your creature, framed on the right of the screen
		var a := Time.get_ticks_msec() * 0.00012
		var f := player.footprint()
		var side := Vector3(cos(a), 0, -sin(a)) * f * 0.75
		focus = player.position + Vector3(0, f * 0.3, 0) - side
		target = player.position + Vector3(sin(a) * f * 2.6, f * 0.9, cos(a) * f * 2.6) - side
		cam.global_position = target
		cam.look_at(focus, Vector3.UP)
		cam.far = 300.0
		return
	target = _keep_out_of_trees(focus, target)
	var tl := Vector2(target.x, target.z).length()
	if tl > WORLD_R + 20.0:
		var k := (WORLD_R + 20.0) / tl
		target.x *= k
		target.z *= k
	var gmin := terrain.height(target.x, target.z) + 1.0
	target.y = maxf(target.y, gmin)
	cam.global_position = cam.global_position.lerp(target, clampf(dt * 5.0, 0.0, 1.0))
	cam.look_at(focus, Vector3.UP)
	cam.far = 260.0 + s * 26.0
	env.fog_depth_begin = (40.0 + s * 4.0) * z
	env.fog_depth_end = (170.0 + s * 12.0) * z
	sun.directional_shadow_max_distance = 30.0 + s * 9.0

## Slide the camera in front of any tree, rock or mushroom it would otherwise sit inside.
func _keep_out_of_trees(focus: Vector3, target: Vector3) -> Vector3:
	var t := 1.0
	var span := target - focus
	for c in nature.canopies:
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
			if ex * ex + ez * ez < c.z * c.z and p.y < c.w:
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
		m.setup_model("res://assets/bugs/%s.glb" % kind, ["idle", "move", "fly"])
	m.reset()
	m.blob.visible = q_level >= 1
	m.kind = kind
	m.swarm = swarm
	m.fly = kind == "fly"
	m.set_size(size * BODY)
	m.size = size
	m.radius = size * BODY * 0.32
	m.max_hp = 14.0 * pow(size, 1.6) + 6.0
	if swarm:
		m.max_hp = dmg_base() / (1.0 + 0.12 * bo.get("power", 0)) * (1.1 + (lvl - 29) * 0.03) * rng.randf_range(0.85, 1.15)
	m.hp = m.max_hp
	m.speed = (2.4 if kind == "spider" or kind == "beetle" else 2.6 if m.fly else 1.8) * (0.6 + 0.4 * sqrt(size))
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
	if m == boss:
		_boss_hurt(dmg)
		return
	if m.hit(dmg):
		eat(m)

func eat(m: Mob) -> void:
	m.alive = false
	var gain := pow(m.size, 1.5) * 0.16 / sqrt(psize) * (0.3 if m.swarm else 1.0)
	hp = minf(max_hp, hp + max_hp * (0.02 if m.swarm else 0.08))
	burst(m.position + Vector3(0, m.size * 0.5, 0), Color(0.72, 0.95, 0.3), 10, m.size)
	eaten += 1
	drop_mob(m)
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
			var r := rng.randf()
			var kind := "hopper" if r < 0.4 else "fly" if r < 0.6 else "beetle" if r < 0.85 else "spider"
			var sz := s * (rng.randf_range(1.0, 1.5) if kind == "spider" and rng.randf() < 0.6 else rng.randf_range(0.2, 0.75))
			spawn_mob(kind, sz, p)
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
			if m.swarm or (m.danger and dist < 9.0 * s + 6.0):
				v = d.normalized() * m.speed
			elif m.size < s * 0.8 and dist < 6.0 * s + 3.0:
				v = -d.normalized() * m.speed * 1.1
			else:
				m.wander += dt * rng.randf_range(-1.0, 1.0)
				v = Vector3(cos(m.wander), 0, sin(m.wander)) * m.speed * 0.45
		if m.knock.length_squared() > 0.01:
			v += m.knock
			m.knock *= pow(0.02, dt)
		m.position += v * dt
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
	if inv > 0.0:
		return
	hp -= max_hp * frac
	inv = 0.35
	player.act("hurt")

## Out of health: lose a life and come back, or the run ends.
func _die() -> void:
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
	var mag: float = s * BODY * 0.3 * 3.0 + s * (1.5 + 1.2 * bo.get("magnet", 0))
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
	card_opts = card_options(3)
	if card_opts.is_empty():
		pending_cards = 0
		return
	state = "cards"
	lbl_say.visible = false
	cards_title.text = "LEVEL %d!  Pick a power%s" % [lvl + 1, "" if pending_cards <= 1 else "  (%d to pick)" % pending_cards]
	for c in cards_row.get_children():
		c.queue_free()
	for i in card_opts.size():
		var k: String = card_opts[i][0]
		var l: int = card_opts[i][1]
		var C: Dictionary = CARDS[k]
		var b := Button.new()
		b.custom_minimum_size = Vector2(250, 150)
		b.text = "%s  %s\n%s" % [C.name, "NEW" if l == 1 else "Lv %d" % l, card_desc(k, l)]
		b.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		b.add_theme_font_size_override("font_size", 18)
		for cn in ["font_color", "font_hover_color", "font_pressed_color"]:
			b.add_theme_color_override(cn, Color.WHITE)
		var col := Color(1.0, 0.62, 0.25) if C.pw else Color(0.3, 0.72, 1.0)
		b.add_theme_stylebox_override("normal", _box(Color(0.08, 0.16, 0.11, 0.97), col, 4, 20))
		b.add_theme_stylebox_override("hover", _box(Color(0.14, 0.24, 0.16, 0.97), col, 5, 20))
		b.add_theme_stylebox_override("pressed", _box(Color(0.2, 0.3, 0.2, 0.97), col, 5, 20))
		b.pressed.connect(pick_card.bind(i))
		cards_row.add_child(b)
	_show("cards")

func pick_card(i: int) -> void:
	if state != "cards" or i >= card_opts.size():
		return
	var k: String = card_opts[i][0]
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
	var s := psize
	var B := dmg_base()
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
			bolt_t = 3.1 - 0.2 * pw.bolt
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
			shock_t = 4.4 - 0.4 * pw.shock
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
			venom_t = 2.1 - 0.2 * pw.venom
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
				hit_mob(t, sh[2])
				burst(sh[0].global_position, Color(0.6, 1, 0.35), 8, s * 0.5)
				sh[3] = 0.0
			else:
				sh[0].global_position += to.normalized() * step
		if sh[3] <= 0.0:
			sh[0].queue_free()
		else:
			keep.append(sh)
	shots = keep

# =====================================================================
# Bosses: the same moves as the web game (bite up close, a bark shockwave you jump over,
# a charge from phase 2 that leaves them dizzy), plus the Mantis King's own moves.
func start_boss() -> void:
	if boss or state != "play":
		return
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
	boss.max_hp = dmg_base() * 48.0 * W.hp
	boss.hp = boss.max_hp
	var a := cam_yaw + PI * 0.5
	boss.position = player.position + Vector3(sin(a), 0, cos(a)) * (boss_len * 1.2)
	if Vector2(boss.position.x, boss.position.z).length() > WORLD_R - boss_len * 0.6:
		boss.position = player.position - Vector3(sin(a), 0, cos(a)) * (boss_len * 1.2)
	boss.position.y = terrain.height(boss.position.x, boss.position.z)
	boss.face_towards(player.position - boss.position, 1.0, 100.0)
	boss.blob.visible = q_level >= 1
	boss.speed = player_speed() * 0.8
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
			m.cd = 1.1 if ph == 3 else 1.5
			m.warn_t = 0.5
			m.warn_r = reach * 1.15
			m.warn_at = m.position
			m.act("attack")
			get_tree().create_timer(0.45).timeout.connect(_boss_bite.bind(m, reach))
		if m.bark_t <= 0.0:
			m.bark_t = 4.5 if ph == 3 else 6.0 if ph == 2 else 8.0
			m.warn_t = 0.45
			m.warn_r = L * 1.5
			m.warn_at = m.position
			m.act("react")
			say("%s Jump!" % W.shout, 0.8)
			get_tree().create_timer(0.3).timeout.connect(_boss_bark.bind(m))
		if ph >= 2 and m.charge_t <= 0.0 and dist > reach * 1.5:
			m.charge_t = 7.0 if ph == 3 else 10.0
			m.wind = 0.7
			m.charge_dir = d.normalized()
			m.warn_t = 0.7
			m.warn_r = m.radius * 1.6
			m.warn_at = m.position
			m.act("react")
			say("%s is charging! Jump aside!" % m.name_txt, 1.2)
	if v.length_squared() > 0.01:
		m.position += v * dt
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
	hurt_player(frac)

func _boss_hurt(dmg: float) -> void:
	if boss.dizzy > 0.0:
		dmg *= 2.0
	boss.hp -= dmg
	boss.flash = 0.15
	if boss.hp <= 0.0 and boss.alive and not boss_dead:
		boss.alive = false
		boss_dead = true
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
# Effects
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
	var sb := StyleBoxFlat.new()
	sb.bg_color = bg
	sb.border_color = border
	sb.set_border_width_all(bw)
	sb.set_corner_radius_all(radius)
	sb.content_margin_left = 12
	sb.content_margin_right = 12
	sb.content_margin_top = 8
	sb.content_margin_bottom = 8
	return sb

func _label(t: String, size := 20, col := Color.WHITE) -> Label:
	var l := Label.new()
	l.text = t
	l.add_theme_font_size_override("font_size", size)
	l.add_theme_color_override("font_color", col)
	l.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.7))
	l.add_theme_constant_override("outline_size", 6)
	return l

func _button(t: String, size := 26, col := Color(0.56, 0.88, 0.29)) -> Button:
	var b := Button.new()
	b.text = t
	b.add_theme_font_size_override("font_size", size)
	b.add_theme_color_override("font_color", Color(0.07, 0.15, 0.05))
	b.add_theme_color_override("font_hover_color", Color(0.07, 0.15, 0.05))
	b.add_theme_color_override("font_pressed_color", Color(0.07, 0.15, 0.05))
	b.add_theme_color_override("font_disabled_color", Color(0.07, 0.15, 0.05, 0.55))
	b.add_theme_stylebox_override("normal", _box(col, Color(1, 1, 1, 0.3), 2, 18))
	b.add_theme_stylebox_override("hover", _box(col.lightened(0.15), Color(1, 1, 1, 0.5), 2, 18))
	b.add_theme_stylebox_override("pressed", _box(col.darkened(0.15), Color(1, 1, 1, 0.5), 2, 18))
	b.add_theme_stylebox_override("disabled", _box(col.darkened(0.45), Color(1, 1, 1, 0.15), 2, 18))
	b.focus_mode = Control.FOCUS_NONE
	return b

func _panel(nm: String, w: float, h: float) -> VBoxContainer:
	var pc := PanelContainer.new()
	pc.set_anchors_preset(Control.PRESET_CENTER)
	pc.offset_left = -w / 2
	pc.offset_right = w / 2
	pc.offset_top = -h / 2
	pc.offset_bottom = h / 2
	pc.add_theme_stylebox_override("panel", _box(Color(0.04, 0.1, 0.06, 0.92), Color(1, 0.81, 0.25, 0.6), 3, 26))
	pc.visible = false
	uroot.add_child(pc)
	panels[nm] = pc
	var v := VBoxContainer.new()
	v.alignment = BoxContainer.ALIGNMENT_CENTER
	v.add_theme_constant_override("separation", 12)
	pc.add_child(v)
	return v

func _show(nm: String) -> void:
	for k in panels:
		panels[k].visible = k == nm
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
	ui.add_child(uroot)

	# ---- HUD ----
	hud = Control.new()
	hud.set_anchors_preset(Control.PRESET_FULL_RECT)
	hud.mouse_filter = Control.MOUSE_FILTER_IGNORE
	hud.visible = false
	uroot.add_child(hud)
	var top := HBoxContainer.new()
	top.set_anchors_preset(Control.PRESET_TOP_WIDE)
	top.offset_left = 16
	top.offset_right = -16
	top.offset_top = 12
	top.mouse_filter = Control.MOUSE_FILTER_IGNORE
	hud.add_child(top)
	var hpbox := VBoxContainer.new()
	hpbox.custom_minimum_size = Vector2(260, 0)
	top.add_child(hpbox)
	lbl_name = _label(Data.SPECIES[player.species].name, 16)
	hpbox.add_child(lbl_name)
	bar_hp = ProgressBar.new()
	bar_hp.custom_minimum_size = Vector2(260, 18)
	bar_hp.show_percentage = false
	bar_hp.add_theme_stylebox_override("background", _box(Color(0, 0, 0, 0.5), Color(0, 0, 0, 0), 0, 9))
	bar_hp.add_theme_stylebox_override("fill", _box(Color(0.5, 0.9, 0.3), Color(0, 0, 0, 0), 0, 9))
	hpbox.add_child(bar_hp)
	lbl_lives = _label("", 18, Color(1, 0.45, 0.45))
	hpbox.add_child(lbl_lives)
	var sp := Control.new()
	sp.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	sp.mouse_filter = Control.MOUSE_FILTER_IGNORE
	top.add_child(sp)
	var mid := VBoxContainer.new()
	mid.alignment = BoxContainer.ALIGNMENT_CENTER
	top.add_child(mid)
	lbl_level = _label("Level 1", 30, Color(1, 0.84, 0.28))
	lbl_level.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	mid.add_child(lbl_level)
	bar_xp = ProgressBar.new()
	bar_xp.custom_minimum_size = Vector2(260, 12)
	bar_xp.show_percentage = false
	bar_xp.add_theme_stylebox_override("background", _box(Color(0, 0, 0, 0.5), Color(0, 0, 0, 0), 0, 6))
	bar_xp.add_theme_stylebox_override("fill", _box(Color(0.35, 1.0, 0.82), Color(0, 0, 0, 0), 0, 6))
	mid.add_child(bar_xp)
	lbl_sub = _label("", 15, Color(0.85, 0.95, 0.85))
	lbl_sub.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	mid.add_child(lbl_sub)
	pw_bar = _label("", 18)
	pw_bar.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	mid.add_child(pw_bar)
	var sp2 := Control.new()
	sp2.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	sp2.mouse_filter = Control.MOUSE_FILTER_IGNORE
	top.add_child(sp2)
	var rbox := VBoxContainer.new()
	rbox.custom_minimum_size = Vector2(260, 0)
	rbox.alignment = BoxContainer.ALIGNMENT_BEGIN
	top.add_child(rbox)
	lbl_fps = _label("", 16, Color(0.8, 1, 0.8))
	lbl_fps.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	rbox.add_child(lbl_fps)
	var menu_btn := _button("Menu", 18, Color(0.85, 0.85, 0.8))
	menu_btn.size_flags_horizontal = Control.SIZE_SHRINK_END
	menu_btn.pressed.connect(func():
		if state == "play":
			state = "paused"
			_show("pause"))
	rbox.add_child(menu_btn)

	lbl_stats = _label("", 13, Color(0.85, 1, 0.85))
	lbl_stats.set_anchors_preset(Control.PRESET_BOTTOM_LEFT)
	lbl_stats.offset_left = 16
	lbl_stats.offset_top = -52
	lbl_stats.offset_right = 600
	lbl_stats.offset_bottom = -8
	lbl_stats.visible = show_stats
	uroot.add_child(lbl_stats)

	lbl_say = _label("", 26)
	lbl_say.set_anchors_preset(Control.PRESET_CENTER_TOP)
	lbl_say.offset_top = 196
	lbl_say.offset_left = -420
	lbl_say.offset_right = 420
	lbl_say.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	lbl_say.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	lbl_say.visible = false
	uroot.add_child(lbl_say)

	# boss bar
	boss_panel = VBoxContainer.new()
	boss_panel.set_anchors_preset(Control.PRESET_CENTER_TOP)
	boss_panel.offset_top = 132
	boss_panel.offset_left = -300
	boss_panel.offset_right = 300
	boss_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	boss_panel.visible = false
	hud.add_child(boss_panel)
	boss_name_lbl = _label("", 22, Color(1, 0.84, 0.28))
	boss_name_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	boss_panel.add_child(boss_name_lbl)
	boss_bar = ProgressBar.new()
	boss_bar.custom_minimum_size = Vector2(600, 20)
	boss_bar.show_percentage = false
	boss_bar.value = 100
	boss_bar.add_theme_stylebox_override("background", _box(Color(0, 0, 0, 0.6), Color(1, 0.84, 0.28), 2, 10))
	boss_bar.add_theme_stylebox_override("fill", _box(Color(1, 0.35, 0.2), Color(0, 0, 0, 0), 0, 10))
	boss_panel.add_child(boss_bar)

	# touch controls
	joy_base = Panel.new()
	joy_base.add_theme_stylebox_override("panel", _box(Color(1, 1, 1, 0.12), Color(1, 1, 1, 0.35), 3, 80))
	joy_base.size = Vector2(160, 160)
	joy_base.visible = false
	joy_base.mouse_filter = Control.MOUSE_FILTER_IGNORE
	hud.add_child(joy_base)
	joy_knob = Panel.new()
	joy_knob.add_theme_stylebox_override("panel", _box(Color(1, 1, 1, 0.5), Color(1, 1, 1, 0.8), 2, 40))
	joy_knob.size = Vector2(70, 70)
	joy_knob.visible = false
	joy_knob.mouse_filter = Control.MOUSE_FILTER_IGNORE
	hud.add_child(joy_knob)
	var jb := _button("JUMP", 22, Color(0.45, 0.75, 1.0))
	jb.set_anchors_preset(Control.PRESET_BOTTOM_RIGHT)
	jb.offset_left = -150
	jb.offset_top = -150
	jb.offset_right = -30
	jb.offset_bottom = -30
	jb.mouse_filter = Control.MOUSE_FILTER_IGNORE
	btn_jump = jb
	hud.add_child(jb)
	var bb := _button("BITE", 22, Color(1.0, 0.6, 0.3))
	bb.set_anchors_preset(Control.PRESET_BOTTOM_RIGHT)
	bb.offset_left = -290
	bb.offset_top = -120
	bb.offset_right = -170
	bb.offset_bottom = -20
	bb.mouse_filter = Control.MOUSE_FILTER_IGNORE
	btn_bite = bb
	hud.add_child(bb)

	_build_home()
	_build_starter()
	_build_worlds()
	_build_creatures()
	_build_pause()
	_build_end()

	# ---- cards ----
	var cp := VBoxContainer.new()
	cp.set_anchors_preset(Control.PRESET_FULL_RECT)
	cp.offset_bottom = -26
	cp.alignment = BoxContainer.ALIGNMENT_END
	cp.add_theme_constant_override("separation", 10)
	cp.visible = false
	uroot.add_child(cp)
	panels["cards"] = cp
	cards_title = _label("", 28, Color(1, 0.84, 0.28))
	cards_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	cp.add_child(cards_title)
	cards_row = HBoxContainer.new()
	cards_row.alignment = BoxContainer.ALIGNMENT_CENTER
	cards_row.add_theme_constant_override("separation", 18)
	cp.add_child(cards_row)

# ---- home: the title, your creature turning on the spot, and where to go
func _build_home() -> void:
	var pc := PanelContainer.new()
	pc.set_anchors_preset(Control.PRESET_LEFT_WIDE)
	pc.offset_left = 24
	pc.offset_right = 470
	pc.offset_top = 24
	pc.offset_bottom = -24
	pc.add_theme_stylebox_override("panel", _box(Color(0.04, 0.1, 0.06, 0.86), Color(1, 0.81, 0.25, 0.6), 3, 26))
	pc.visible = false
	uroot.add_child(pc)
	panels["home"] = pc
	var v := VBoxContainer.new()
	v.alignment = BoxContainer.ALIGNMENT_CENTER
	v.add_theme_constant_override("separation", 12)
	pc.add_child(v)
	var t1 := _label("TINY", 26, Color(0.75, 0.95, 0.42))
	t1.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	v.add_child(t1)
	var t2 := _label("TITANS", 58, Color(1, 0.81, 0.25))
	t2.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	v.add_child(t2)
	home_name = _label("", 22, Color(0.95, 1, 0.9))
	home_name.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	v.add_child(home_name)
	home_blurb = _label("", 15, Color(0.8, 0.9, 0.8))
	home_blurb.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	home_blurb.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	v.add_child(home_blurb)
	var b1 := _button("Play", 30)
	b1.pressed.connect(func():
		_refresh_worlds()
		_show("worlds"))
	v.add_child(b1)
	var b2 := _button("Creatures", 24, Color(0.45, 0.75, 1.0))
	b2.pressed.connect(func():
		_refresh_creatures()
		_show("creatures"))
	v.add_child(b2)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 10)
	v.add_child(row)
	btn_quality = _button("", 16, Color(0.75, 0.82, 0.95))
	btn_quality.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	btn_quality.pressed.connect(_cycle_quality)
	row.add_child(btn_quality)
	var bs := _button("Show stats" if not show_stats else "Hide stats", 16, Color(0.75, 0.82, 0.95))
	bs.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	bs.pressed.connect(func():
		show_stats = not show_stats
		lbl_stats.visible = show_stats
		bs.text = "Hide stats" if show_stats else "Show stats"
		_save_settings())
	row.add_child(bs)
	var bt := _button("Test tools: off", 14, Color(0.7, 0.7, 0.7))
	bt.pressed.connect(func():
		test_tools = not test_tools
		bt.text = "Test tools: on (skip levels, all worlds open)" if test_tools else "Test tools: off")
	v.add_child(bt)

func _show_home() -> void:
	state = "menu"
	_clear_boss()
	for m in mobs.duplicate():
		drop_mob(m)
	orbs.clear()
	orb_mm.visible_instance_count = 0
	psize = 0.6
	player.position = Vector3(0, terrain.height(0, 0), 0)
	player.set_game_size(psize)
	player.dead = false
	player.play("idle")
	var S: Dictionary = Data.SPECIES[player.species]
	home_name.text = S.name
	home_blurb.text = S.blurb
	hud.visible = false
	_show("home")

# ---- first launch: pick a starter
func _build_starter() -> void:
	var v := _panel("starter", 760, 420)
	var t := _label("Pick your first creature!", 34, Color(1, 0.84, 0.28))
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
func _build_worlds() -> void:
	var v := _panel("worlds", 900, 600)
	var t := _label("Choose a world", 32, Color(1, 0.84, 0.28))
	t.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	v.add_child(t)
	var sc := ScrollContainer.new()
	sc.custom_minimum_size = Vector2(860, 450)
	sc.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	v.add_child(sc)
	world_list = VBoxContainer.new()
	world_list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	world_list.add_theme_constant_override("separation", 10)
	sc.add_child(world_list)
	var back := _button("Back", 20, Color(0.85, 0.85, 0.8))
	back.pressed.connect(_show_home)
	v.add_child(back)

func _refresh_worlds() -> void:
	for c in world_list.get_children():
		c.queue_free()
	var sp := player.species
	for i in Data.WORLDS.size():
		var w: Dictionary = Data.WORLDS[i]
		var open := Save.world_open(i) or test_tools
		var st := Save.world_stars(sp, w.key)
		var stars := ""
		for b in st:
			stars += "*" if b else "-"
		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 8)
		world_list.add_child(row)
		var b := _button("", 20, Color(0.56, 0.88, 0.29) if open else Color(0.45, 0.45, 0.45))
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		b.custom_minimum_size = Vector2(0, 74)
		b.alignment = HORIZONTAL_ALIGNMENT_LEFT
		var beaten := Save.world_beaten(w.key)
		if open:
			b.text = "%s   [%s]%s\n%s  Boss: %s" % [w.name, stars, "   Beaten" if beaten else "", w.desc, w.boss_name]
		else:
			b.text = "%s   (locked)\nBeat %s to unlock" % [w.name, Data.WORLDS[i - 1].boss_name]
		b.disabled = not open
		b.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		b.pressed.connect(_go.bind({"mode": "world", "world": w.key, "start_level": 1}))
		row.add_child(b)
		if test_tools and open:
			for L in [30, 60, 80]:
				var tb := _button("L%d" % L, 16, Color(1.0, 0.6, 0.35))
				tb.custom_minimum_size = Vector2(64, 74)
				tb.pressed.connect(_go.bind({"mode": "world", "world": w.key, "start_level": L}))
				row.add_child(tb)
	# the final boss: open once every world is beaten
	if Save.all_worlds_beaten() or test_tools:
		var done := Save.mantis_stage()
		var nxt := mini(3, done + 1)
		var S: Dictionary = Data.MAIN_STAGES[nxt - 1]
		var b := _button("MAIN BOSS: %s\n%s%s" % [S.boss_name, S.boss_title, "   (all 3 stages beaten)" if done >= 3 else "   Stage %d of 3" % nxt], 22, Color(1.0, 0.45, 0.4))
		b.custom_minimum_size = Vector2(0, 80)
		b.pressed.connect(_go.bind({"mode": "throne", "stage": nxt}))
		world_list.add_child(b)
		if done >= 3 or test_tools:
			var row := HBoxContainer.new()
			row.alignment = BoxContainer.ALIGNMENT_CENTER
			row.add_theme_constant_override("separation", 10)
			world_list.add_child(row)
			for k in 3:
				var rb := _button("Replay stage %d" % (k + 1), 16, Color(1.0, 0.6, 0.5))
				rb.pressed.connect(_go.bind({"mode": "throne", "stage": k + 1}))
				row.add_child(rb)
	else:
		var n := _label("Beat every world's boss to face the Main Boss.", 16, Color(0.8, 0.9, 0.8))
		n.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		world_list.add_child(n)

## Load the chosen world fresh (each world has its own look and plants).
func _go(pend: Dictionary) -> void:
	Save.pending = pend
	get_tree().reload_current_scene()

# ---- creatures
func _build_creatures() -> void:
	var v := _panel("creatures", 1180, 660)
	var t := _label("Creatures", 30, Color(1, 0.84, 0.28))
	t.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	v.add_child(t)
	var sc := ScrollContainer.new()
	sc.custom_minimum_size = Vector2(1140, 400)
	sc.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	v.add_child(sc)
	crit_grid = GridContainer.new()
	crit_grid.columns = 7
	crit_grid.add_theme_constant_override("h_separation", 10)
	crit_grid.add_theme_constant_override("v_separation", 10)
	sc.add_child(crit_grid)
	crit_info = _label("", 17, Color(0.9, 1, 0.9))
	crit_info.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	crit_info.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	v.add_child(crit_info)
	skin_row = HBoxContainer.new()
	skin_row.alignment = BoxContainer.ALIGNMENT_CENTER
	skin_row.add_theme_constant_override("separation", 8)
	v.add_child(skin_row)
	var back := _button("Done", 20, Color(0.85, 0.85, 0.8))
	back.pressed.connect(_show_home)
	v.add_child(back)

func _refresh_creatures() -> void:
	for c in crit_grid.get_children():
		c.queue_free()
	for sp in Data.ORDER:
		var open := Save.is_unlocked(sp)
		var b := _crit_button(sp, open)
		b.custom_minimum_size = Vector2(150, 170)
		b.pressed.connect(_pick_creature.bind(sp))
		crit_grid.add_child(b)
	_pick_creature(player.species)

func _pick_creature(sp: String) -> void:
	pick_sp = sp
	for c in skin_row.get_children():
		c.queue_free()
	var S: Dictionary = Data.SPECIES[sp]
	if not Save.is_unlocked(sp):
		crit_info.text = "%s  (locked)\nHow to unlock: %s" % [S.name, Data.goal_text(sp)]
		return
	crit_info.text = "%s: %s" % [S.name, S.blurb]
	if sp != player.species:
		Save.set_active(sp, "")
		_make_player()
		lbl_name.text = S.name
	if S.has("skins"):
		var cur := player.skin if player.skin != "" else String(S.skins.keys()[0])
		for sk in S.skins:
			var ok := Save.skin_unlocked(sk)
			var b := _button(S.skins[sk] if ok else "%s (locked)" % S.skins[sk], 15, Color(1, 0.84, 0.28) if sk == cur else Color(0.75, 0.82, 0.95))
			b.disabled = not ok
			if not ok:
				b.tooltip_text = "Unlock: %s" % _skin_goal(sk)
			b.pressed.connect(_pick_skin.bind(sp, sk))
			skin_row.add_child(b)

func _pick_skin(sp: String, sk: String) -> void:
	Save.set_active(sp, sk)
	_make_player()
	_pick_creature(sp)

func _skin_goal(sk: String) -> String:
	var g: Array = Data.SKIN_GOALS.get(sk, [])
	if g.is_empty():
		return ""
	match g[0]:
		"world": return "reach level %d in Open World" % g[1]
		"hunt": return "score %d in Bug Hunt" % g[1]
		"runner": return "score %d in Endless Runner" % g[1]
		"wins": return "win %d battles" % g[1]
		"mantisStage": return "beat the Angry Mantis King"
	return ""

# ---- pause
func _build_pause() -> void:
	var v := _panel("pause", 460, 330)
	var t := _label("Paused", 34, Color(1, 0.84, 0.28))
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
	return {"mode": "throne" if W.get("main", false) else "world", "world": W.key, "stage": W.get("stage", 1), "start_level": from_level}

# ---- results
func _build_end() -> void:
	var v := _panel("end", 620, 420)
	end_title = _label("", 38, Color(1, 0.84, 0.28))
	end_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	v.add_child(end_title)
	end_body = _label("", 19)
	end_body.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	end_body.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	v.add_child(end_body)
	var row := HBoxContainer.new()
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_theme_constant_override("separation", 12)
	v.add_child(row)
	var again := _button("Play again", 22)
	again.pressed.connect(func(): _go(_replay(1)))
	row.add_child(again)
	var home := _button("Home", 22, Color(0.85, 0.85, 0.8))
	home.pressed.connect(func(): _go({}))
	row.add_child(home)

func _end(win: bool) -> void:
	if state == "win" or state == "dead":
		return
	state = "win" if win else "dead"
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
	else:
		end_title.text = "Oh no!"
	lines.append("Level %d  -  ate %d bugs  -  %s played" % [lvl + 1, eaten, mins])
	end_body.text = "\n".join(lines)
	_show("end")

func _hud() -> void:
	bar_hp.value = hp / max_hp * 100.0
	lbl_level.text = "Level %d" % (lvl + 1)
	var lo := LEVELS[lvl] if lvl > 0 else 0.6
	var hi := LEVELS[mini(lvl + 1, MAXLVL - 1)]
	bar_xp.value = 100.0 if lvl >= MAXLVL - 1 else clampf((psize - lo) / maxf(0.0001, hi - lo), 0.0, 1.0) * 100.0
	lbl_sub.text = "%s  -  size %.1f%s" % [W.name, psize, "  -  TITAN MODE" if titan() else ""]
	lbl_lives.text = "Lives: %d" % lives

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
	cf.set_value("gfx", "v", 2)
	cf.set_value("gfx", "mode", quality_mode)
	cf.set_value("gfx", "level", q_level)
	cf.set_value("gfx", "stats", show_stats)
	cf.save("user://settings.cfg")

# =====================================================================
# Touch joystick (left half of the screen)
func _input(e: InputEvent) -> void:
	if state != "play":
		return
	var vw := get_viewport().get_visible_rect().size
	if e is InputEventScreenTouch:
		# both thumbs at once: the buttons are checked by position so a second finger always works
		if e.pressed and btn_jump.get_global_rect().grow(16).has_point(e.position):
			want_jump = true
			btn_jump.modulate = Color(1.3, 1.3, 1.3)
			get_tree().create_timer(0.12).timeout.connect(func(): btn_jump.modulate = Color.WHITE)
			return
		if e.pressed and btn_bite.get_global_rect().grow(16).has_point(e.position):
			want_bite = true
			btn_bite.modulate = Color(1.3, 1.3, 1.3)
			get_tree().create_timer(0.12).timeout.connect(func(): btn_bite.modulate = Color.WHITE)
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
		if e.keycode == KEY_SPACE:
			want_jump = true
		elif e.keycode == KEY_F or e.keycode == KEY_J:
			want_bite = true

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
	if not Save.has_starter():
		Save.set_starter("toonCobra")
		_make_player()
	_show_home()
	await get_tree().create_timer(2.0).timeout
	await shot.call("home")
	_refresh_creatures()
	_show("creatures")
	await get_tree().create_timer(0.5).timeout
	await shot.call("creatures")
	test_tools = true
	_refresh_worlds()
	_show("worlds")
	await get_tree().create_timer(0.5).timeout
	await shot.call("worlds")
	start_game(1)
	await get_tree().create_timer(3.0).timeout
	await shot.call("play1")
	start_game(45)
	swarm_t = 0.0
	await get_tree().create_timer(5.0).timeout
	await shot.call("titan")
	start_game(MAXLVL)
	await get_tree().create_timer(9.0).timeout
	await shot.call("boss")
	print("autotest done")
	get_tree().quit()
