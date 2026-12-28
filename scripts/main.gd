## Tiny Titans: Forest test build.
## One world, Pip, prey and swarms, XP orbs, Titan Mode cards and Loki as the boss.
extends Node3D

const MAXLVL := 80
const MAXSIZE := 39.9
const TITAN_XP := 0.06
const WORLD_R := 360.0
const BODY := 1.9   # creature length per unit of size (same as the web game)

var LEVELS: Array[float] = []

# ---------- scene ----------
var terrain: Terrain
var nature: Nature
var player: Actor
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
var boss_state := ""
var boss_t := 0.0
var boss_charge_t := 6.0
var boss_target := Vector3.ZERO
var boss_dizzy := 0.0
var boss_ring: MeshInstance3D
var boss_start_t := 0.0

# input
var joy_index := -1
var joy_origin := Vector2.ZERO
var joy_vec := Vector2.ZERO
var want_jump := false
var want_bite := false

# ui
var ui: CanvasLayer
var hud: Control
var lbl_level: Label
var lbl_sub: Label
var bar_hp: ProgressBar
var bar_xp: ProgressBar
var lbl_fps: Label
var lbl_say: Label
var say_t := 0.0
var menu_panel: Control
var cards_panel: Control
var cards_row: HBoxContainer
var cards_title: Label
var end_panel: Control
var end_title: Label
var end_body: Label
var boss_panel: Control
var boss_bar: ProgressBar
var pw_bar: Label
var joy_base: Panel
var joy_knob: Panel
var btn_jump: Button
var btn_bite: Button
var card_opts: Array = []
var lbl_stats: Label
var btn_quality: Button

# graphics quality: 0 high, 1 medium, 2 low. "auto" starts on medium and steps down if the phone struggles
var quality_mode := "auto"
var q_level := 1
var fps_acc := 0.0
var fps_n := 0
var fps_wait := 4.0
var show_stats := false

# reuse creatures instead of building new ones (building them causes hitches)
var mob_pool := {}
var _ring_mesh: TorusMesh
var _burst_mesh: SphereMesh
var _venom_mesh: SphereMesh
var _burst_mats := {}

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
	_build_world()
	_build_ui()
	apply_quality()
	_show_menu()
	if "--autotest" in OS.get_cmdline_user_args():
		_autotest()

func _build_world() -> void:
	var we := WorldEnvironment.new()
	env = Environment.new()
	var sky := Sky.new()
	var skym := PanoramaSkyMaterial.new()
	skym.panorama = load("res://assets/textures/sky.png")
	sky.sky_material = skym
	env.background_mode = Environment.BG_SKY
	env.sky = sky
	env.ambient_light_source = Environment.AMBIENT_SOURCE_SKY
	env.ambient_light_energy = 0.55
	env.tonemap_exposure = 0.92
	env.tonemap_mode = Environment.TONE_MAPPER_ACES
	env.fog_enabled = true
	env.fog_mode = Environment.FOG_MODE_DEPTH
	env.fog_light_color = Color(0.72, 0.84, 0.95)
	env.fog_depth_begin = 60.0
	env.fog_depth_end = 220.0
	env.fog_sky_affect = 0.0
	we.environment = env
	add_child(we)

	sun = DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-52, -35, 0)
	sun.light_energy = 1.05
	sun.light_color = Color(1.0, 0.96, 0.88)
	sun.shadow_enabled = true
	sun.directional_shadow_mode = DirectionalLight3D.SHADOW_ORTHOGONAL
	sun.shadow_blur = 1.5
	sun.directional_shadow_max_distance = 50.0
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
	terrain.build(load("res://assets/textures/forest_grass.png"))
	add_child(terrain)
	nature = Nature.new()
	add_child(nature)
	var r2 := RandomNumberGenerator.new()
	r2.seed = 42
	nature.scatter(terrain, r2)

	player = Actor.new()
	add_child(player)
	player.setup_model("res://assets/creatures/pip/pip.glb", ["idle", "move"], 0.3)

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

# =====================================================================
# Starting and levels
func start_game(start_level := 1) -> void:
	for m in mobs.duplicate():
		drop_mob(m)
	mobs.clear()
	orbs.clear()
	for s in shots:
		s[0].queue_free()
	shots.clear()
	if boss:
		mobs.erase(boss)
		boss.queue_free()
		boss = null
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
	boss_panel.visible = false
	lvl = start_level - 1
	psize = LEVELS[lvl] if lvl > 0 else 0.6
	if start_level > 1:
		# skipping ahead: hand out a random build for the levels skipped in Titan Mode
		var picks := maxi(0, start_level - 30)
		for i in picks:
			var o := card_options(1)
			if o.size() > 0:
				apply_card(o[0][0])
	player.position = Vector3(0, terrain.height(0, 0), 0)
	vel_y = 0.0
	cam_yaw = 0.0
	apply_size()
	hp = max_hp
	state = "play"
	menu_panel.visible = false
	end_panel.visible = false
	hud.visible = true
	render_pw()
	if start_level >= MAXLVL:
		get_tree().create_timer(1.5).timeout.connect(start_boss)
	say("Eat the small bugs to grow! Bite the bigger ones." if start_level == 1 else "Level %d!" % start_level, 3.0)

func titan() -> bool:
	return lvl + 1 >= 30

func cam_zoom() -> float:
	return 1.45 + minf(0.75, maxf(0.0, lvl - 15) * 0.012)

func apply_size() -> void:
	player.set_size(psize * BODY)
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
		if lvl + 1 >= 30 and lvl + 1 < MAXLVL:
			pending_cards += lvl - maxi(before, 28)
		if lvl == MAXLVL - 1 and boss == null:
			say("You are a TITAN! Here comes the boss...", 3.0)
			get_tree().create_timer(3.0).timeout.connect(start_boss)
		elif not titan():
			say("Level %d!" % (lvl + 1), 1.2)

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
		player.blob.position.y = (gy - player.position.y) / player.scale.y + 0.02 * player.base_len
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
			say("TITAN MODE! Pick a new power every level. Collect the glowing orbs to grow!", 3.5)
			var reg: Array = mobs.filter(func(m): return not m.swarm)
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
	if hp <= 0.0:
		_end(false)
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
	if boss and boss.alive:
		focus = focus.lerp(boss.position + Vector3(0, boss.size * 0.3, 0), 0.3)
		dist *= 1.1
	var back := Vector3(sin(cam_yaw), 0, cos(cam_yaw))
	var target := focus - back * dist + Vector3(0, h, 0)
	var gmin := terrain.height(target.x, target.z) + 1.0
	target.y = maxf(target.y, gmin)
	if state == "menu":
		var a := Time.get_ticks_msec() * 0.00008
		target = Vector3(sin(a) * 9.0, 4.0, cos(a) * 9.0) + player.position
		focus = player.position + Vector3(0, 0.6, 0)
		cam.global_position = target
	else:
		cam.global_position = cam.global_position.lerp(target, clampf(dt * 5.0, 0.0, 1.0))
	cam.look_at(focus, Vector3.UP)
	cam.far = 260.0 + s * 26.0
	env.fog_depth_begin = (40.0 + s * 4.0) * z
	env.fog_depth_end = (170.0 + s * 12.0) * z
	sun.directional_shadow_max_distance = 30.0 + s * 9.0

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
	m.blob.visible = q_level >= 2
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

# =====================================================================
# Titan Mode: swarms, orbs, powers, cards
func _swarm_tick(dt: float) -> void:
	swarm_t -= dt
	var cur := 0
	for m in mobs:
		if m.swarm:
			cur += 1
	var cap := 36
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
	if got > 0.0:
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
	cards_panel.visible = true

func pick_card(i: int) -> void:
	if state != "cards" or i >= card_opts.size():
		return
	var k: String = card_opts[i][0]
	apply_card(k)
	render_pw()
	cards_panel.visible = false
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

func _live_targets() -> Array:
	return mobs.filter(func(m): return m.alive)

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
				var tp: Vector3 = t.position + Vector3(0, t.size * 0.5, 0)
				for j in range(1, 4):
					var q := from.lerp(tp, j / 4.0)
					if j < 4:
						q += Vector3(rng.randf_range(-0.4, 0.4), rng.randf_range(-0.3, 0.3), rng.randf_range(-0.4, 0.4)) * s
					pts.append(q)
				pts.append(tp)
				hit_mob(t, B * (0.55 + 0.1 * pw.bolt))
				if t != boss:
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
			var to: Vector3 = (t.position + Vector3(0, t.size * 0.4, 0)) - sh[0].global_position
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
# Boss: Loki
func start_boss() -> void:
	if boss or state != "play":
		return
	for m in mobs.duplicate():
		drop_mob(m)
	boss = Mob.new()
	add_child(boss)
	boss.setup_model("res://assets/bosses/loki.glb")
	# Loki is about one and a half times the footprint of a full-grown Titan (Pip coils up, so his footprint is about half his length)
	var L := maxf(30.0, psize * BODY * 0.8 * 1.6)
	boss.set_size(L)
	boss.size = L
	boss.radius = L * 0.32
	boss.max_hp = dmg_base() * 48.0
	boss.hp = boss.max_hp
	# he walks in from the side so you can see him coming
	var a := cam_yaw + PI * 0.5
	boss.position = player.position + Vector3(sin(a), 0, cos(a)) * (L * 0.9 + psize * 2.0)
	if Vector2(boss.position.x, boss.position.z).length() > WORLD_R - L * 0.5:
		boss.position = player.position - Vector3(sin(a), 0, cos(a)) * (L * 0.9 + psize * 2.0)
	boss.face_towards(player.position - boss.position, 1.0, 100.0)
	boss.blob.visible = q_level >= 2
	boss.position.y = terrain.height(boss.position.x, boss.position.z)
	boss.speed = player_speed() * 0.8
	mobs.append(boss)
	boss_state = "chase"
	boss_charge_t = 6.0
	boss_start_t = time_played
	boss_panel.visible = true
	boss.act("bark")
	say("BOSS: LOKI! Dodge his charge, then hit him while he's dizzy!", 3.5)
	boss_ring = MeshInstance3D.new()
	var tm := TorusMesh.new()
	tm.inner_radius = 0.92
	tm.outer_radius = 1.0
	tm.rings = 48
	var rm := StandardMaterial3D.new()
	rm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	rm.albedo_color = Color(1, 0.2, 0.15, 0.0)
	rm.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	tm.material = rm
	boss_ring.mesh = tm
	boss_ring.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(boss_ring)

func _boss_tick(dt: float) -> void:
	if not boss.alive:
		return
	var L := boss.size
	var d: Vector3 = player.position - boss.position
	d.y = 0
	var dist := d.length()
	var reach := L * 0.55
	boss_t -= dt
	boss_charge_t -= dt
	var rmat: StandardMaterial3D = boss_ring.mesh.material
	rmat.albedo_color.a = maxf(0.0, rmat.albedo_color.a - dt * 0.6)
	var v := Vector3.ZERO
	match boss_state:
		"chase":
			v = d.normalized() * boss.speed
			if dist < reach + psize and boss_t <= 0.0:
				boss_state = "windup"
				boss_t = 0.6
				boss.act("attack")
				_show_ring(boss.position + d.normalized() * reach * 0.8, L * 0.35)
			elif boss_charge_t <= 0.0 and dist > reach:
				boss_state = "aim"
				boss_t = 0.9
				boss_target = player.position
				boss.act("bark")
				_show_ring(boss_target, L * 0.35)
				say("WOOF! He's going to charge. Move!", 1.0)
		"windup":
			if boss_t <= 0.0:
				var at := boss.position + boss.facing * reach * 0.8
				var pd := Vector2(player.position.x - at.x, player.position.z - at.z).length()
				if pd < L * 0.38 and player.position.y - terrain.height(player.position.x, player.position.z) < L * 0.2:
					hurt_player(0.14)
				boss_state = "chase"
				boss_t = 1.4
		"aim":
			boss.face_towards(boss_target - boss.position, dt, 8.0)
			if boss_t <= 0.0:
				boss_state = "charge"
				boss_t = 1.3
		"charge":
			var to := boss_target - boss.position
			to.y = 0
			v = boss.facing * boss.speed * 2.6
			if dist < boss.radius + psize * 0.6 and inv <= 0.0:
				hurt_player(0.2)
			if boss_t <= 0.0 or to.length() < 2.0:
				boss_state = "dizzy"
				boss_dizzy = 2.6
				boss.act("hurt")
				say("Loki is dizzy! Hit him now! (double damage)", 1.6)
				burst(boss.position + Vector3(0, L * 0.6, 0), Color(1, 0.95, 0.4), 18, L * 0.3)
		"dizzy":
			boss_dizzy -= dt
			if boss_dizzy <= 0.0:
				boss_state = "chase"
				boss_charge_t = rng.randf_range(5.5, 8.0)
				boss_t = 0.8
	if v.length() > 0.01:
		boss.position += v * dt
		if boss_state != "charge":
			boss.face_towards(v, dt, 5.0)
	boss.position.y = terrain.height(boss.position.x, boss.position.z)
	if boss_state == "chase" or boss_state == "charge":
		boss.anim_tick(dt, true)
	boss_bar.value = boss.hp / boss.max_hp * 100.0

func _show_ring(at: Vector3, r: float) -> void:
	boss_ring.position = at + Vector3(0, 0.3, 0)
	boss_ring.scale = Vector3(r, r * 0.5, r)
	var rmat: StandardMaterial3D = boss_ring.mesh.material
	rmat.albedo_color.a = 0.9

func _boss_hurt(dmg: float) -> void:
	if boss_state == "dizzy":
		dmg *= 2.0
	boss.hp -= dmg
	boss.flash = 0.15
	if boss.hp <= 0.0 and boss.alive:
		boss.alive = false
		boss.act("death")
		say("You beat LOKI!", 3.0)
		burst(boss.position + Vector3(0, boss.size * 0.5, 0), Color(1, 0.85, 0.3), 40, boss.size * 0.4)
		get_tree().create_timer(2.5).timeout.connect(func(): _end(true))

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
# UI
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
	b.add_theme_stylebox_override("normal", _box(col, Color(1, 1, 1, 0.3), 2, 18))
	b.add_theme_stylebox_override("hover", _box(col.lightened(0.15), Color(1, 1, 1, 0.5), 2, 18))
	b.add_theme_stylebox_override("pressed", _box(col.darkened(0.15), Color(1, 1, 1, 0.5), 2, 18))
	b.focus_mode = Control.FOCUS_NONE
	return b

func _build_ui() -> void:
	ui = CanvasLayer.new()
	add_child(ui)
	var root := Control.new()
	root.set_anchors_preset(Control.PRESET_FULL_RECT)
	root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	ui.add_child(root)

	# ---- HUD ----
	hud = Control.new()
	hud.set_anchors_preset(Control.PRESET_FULL_RECT)
	hud.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(hud)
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
	hpbox.add_child(_label("Pip the Cobra", 16))
	bar_hp = ProgressBar.new()
	bar_hp.custom_minimum_size = Vector2(260, 18)
	bar_hp.show_percentage = false
	bar_hp.add_theme_stylebox_override("background", _box(Color(0, 0, 0, 0.5), Color(0, 0, 0, 0), 0, 9))
	bar_hp.add_theme_stylebox_override("fill", _box(Color(0.5, 0.9, 0.3), Color(0, 0, 0, 0), 0, 9))
	hpbox.add_child(bar_hp)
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
	lbl_stats = _label("", 13, Color(0.85, 1, 0.85))
	lbl_stats.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	lbl_stats.set_anchors_preset(Control.PRESET_BOTTOM_LEFT)
	lbl_stats.offset_left = 16
	lbl_stats.offset_top = -52
	lbl_stats.offset_right = 600
	lbl_stats.offset_bottom = -8
	lbl_stats.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	lbl_stats.visible = false
	root.add_child(lbl_stats)
	var menu_btn := _button("Menu", 18, Color(0.85, 0.85, 0.8))
	menu_btn.size_flags_horizontal = Control.SIZE_SHRINK_END
	menu_btn.pressed.connect(_show_menu)
	rbox.add_child(menu_btn)

	lbl_say = _label("", 26)
	lbl_say.set_anchors_preset(Control.PRESET_CENTER_TOP)
	lbl_say.offset_top = 196
	lbl_say.offset_left = -420
	lbl_say.offset_right = 420
	lbl_say.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	lbl_say.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	lbl_say.visible = false
	hud.add_child(lbl_say)

	# boss bar
	boss_panel = VBoxContainer.new()
	boss_panel.set_anchors_preset(Control.PRESET_CENTER_TOP)
	boss_panel.offset_top = 132
	boss_panel.offset_left = -300
	boss_panel.offset_right = 300
	boss_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	boss_panel.visible = false
	hud.add_child(boss_panel)
	var bl := _label("LOKI - The Boston Terrier", 22, Color(1, 0.84, 0.28))
	bl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	boss_panel.add_child(bl)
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

	# ---- menu ----
	menu_panel = PanelContainer.new()
	menu_panel.set_anchors_preset(Control.PRESET_CENTER)
	menu_panel.offset_left = -300
	menu_panel.offset_right = 300
	menu_panel.offset_top = -260
	menu_panel.offset_bottom = 260
	menu_panel.add_theme_stylebox_override("panel", _box(Color(0.04, 0.1, 0.06, 0.9), Color(1, 0.81, 0.25, 0.6), 3, 26))
	root.add_child(menu_panel)
	var mv := VBoxContainer.new()
	mv.alignment = BoxContainer.ALIGNMENT_CENTER
	mv.add_theme_constant_override("separation", 14)
	menu_panel.add_child(mv)
	var t1 := _label("TINY", 30, Color(0.75, 0.95, 0.42))
	t1.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	mv.add_child(t1)
	var t2 := _label("TITANS", 64, Color(1, 0.81, 0.25))
	t2.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	mv.add_child(t2)
	var t3 := _label("Godot test build: Forest world", 16, Color(0.8, 0.9, 0.8))
	t3.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	mv.add_child(t3)
	var b1 := _button("Play from Level 1", 26)
	b1.pressed.connect(func(): start_game(1))
	mv.add_child(b1)
	var b2 := _button("Skip to Titan Mode (Level 30)", 22, Color(1.0, 0.68, 0.3))
	b2.pressed.connect(func(): start_game(30))
	mv.add_child(b2)
	var b3 := _button("Skip to Level 60 (big swarms)", 22, Color(1.0, 0.55, 0.35))
	b3.pressed.connect(func(): start_game(60))
	mv.add_child(b3)
	var b4 := _button("Skip to the Loki boss", 22, Color(1.0, 0.45, 0.4))
	b4.pressed.connect(func(): start_game(MAXLVL))
	mv.add_child(b4)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 10)
	mv.add_child(row)
	btn_quality = _button("", 18, Color(0.75, 0.82, 0.95))
	btn_quality.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	btn_quality.pressed.connect(_cycle_quality)
	row.add_child(btn_quality)
	var bs := _button("Show stats", 18, Color(0.75, 0.82, 0.95))
	bs.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	bs.pressed.connect(func():
		show_stats = not show_stats
		lbl_stats.visible = show_stats
		bs.text = "Hide stats" if show_stats else "Show stats")
	row.add_child(bs)

	# ---- cards ----
	cards_panel = VBoxContainer.new()
	cards_panel.set_anchors_preset(Control.PRESET_FULL_RECT)
	cards_panel.offset_bottom = -26
	cards_panel.alignment = BoxContainer.ALIGNMENT_END
	cards_panel.add_theme_constant_override("separation", 10)
	cards_panel.visible = false
	root.add_child(cards_panel)
	cards_title = _label("", 28, Color(1, 0.84, 0.28))
	cards_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	cards_panel.add_child(cards_title)
	cards_row = HBoxContainer.new()
	cards_row.alignment = BoxContainer.ALIGNMENT_CENTER
	cards_row.add_theme_constant_override("separation", 18)
	cards_panel.add_child(cards_row)

	# ---- end screen ----
	end_panel = PanelContainer.new()
	end_panel.set_anchors_preset(Control.PRESET_CENTER)
	end_panel.offset_left = -280
	end_panel.offset_right = 280
	end_panel.offset_top = -170
	end_panel.offset_bottom = 170
	end_panel.add_theme_stylebox_override("panel", _box(Color(0.04, 0.1, 0.06, 0.92), Color(1, 0.81, 0.25, 0.6), 3, 26))
	end_panel.visible = false
	root.add_child(end_panel)
	var ev := VBoxContainer.new()
	ev.alignment = BoxContainer.ALIGNMENT_CENTER
	ev.add_theme_constant_override("separation", 14)
	end_panel.add_child(ev)
	end_title = _label("", 40, Color(1, 0.84, 0.28))
	end_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	ev.add_child(end_title)
	end_body = _label("", 20)
	end_body.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	ev.add_child(end_body)
	var again := _button("Back to menu", 24)
	again.pressed.connect(_show_menu)
	ev.add_child(again)

# =====================================================================
# Graphics quality
func apply_quality() -> void:
	var vp := get_viewport()
	var q := q_level
	vp.scaling_3d_mode = Viewport.SCALING_3D_MODE_BILINEAR
	vp.scaling_3d_scale = [0.9, 0.75, 0.6][q]
	vp.msaa_3d = Viewport.MSAA_2X if q == 0 else Viewport.MSAA_DISABLED
	sun.shadow_enabled = q < 2
	nature.set_shadows(q < 2)
	nature.set_vis_mul([1.0, 0.85, 0.6][q])
	RenderingServer.directional_shadow_atlas_set_size(2048 if q == 0 else 1024, true)
	player.blob.visible = q >= 2
	for m in mobs:
		m.blob.visible = q >= 2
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

func _save_settings() -> void:
	var cf := ConfigFile.new()
	cf.set_value("gfx", "mode", quality_mode)
	cf.set_value("gfx", "level", q_level)
	cf.save("user://settings.cfg")

func _show_menu() -> void:
	state = "menu"
	menu_panel.visible = true
	cards_panel.visible = false
	end_panel.visible = false
	hud.visible = false

func _end(win: bool) -> void:
	if state == "win" or state == "dead":
		return
	state = "win" if win else "dead"
	end_title.text = "You beat LOKI!" if win else "Oh no!"
	end_body.text = "Level %d  -  ate %d bugs\n%d:%02d played" % [lvl + 1, eaten, int(time_played) / 60, int(time_played) % 60]
	end_panel.visible = true
	hud.visible = false

func _hud() -> void:
	bar_hp.value = hp / max_hp * 100.0
	lbl_level.text = "Level %d" % (lvl + 1)
	var lo := LEVELS[lvl] if lvl > 0 else 0.6
	var hi := LEVELS[mini(lvl + 1, MAXLVL - 1)]
	bar_xp.value = 100.0 if lvl >= MAXLVL - 1 else clampf((psize - lo) / maxf(0.0001, hi - lo), 0.0, 1.0) * 100.0
	var sw := 0
	for m in mobs:
		if m.swarm:
			sw += 1
	lbl_sub.text = "size %.1f%s" % [psize, "  -  TITAN MODE" if titan() else ""]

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
		print("shot ", nm, " fps=", Engine.get_frames_per_second(), " mobs=", mobs.size(), " orbs=", orbs.size(), " lvl=", lvl + 1, " draws=", RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME), " ktris=", RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_PRIMITIVES_IN_FRAME) / 1000)
	show_stats = true
	lbl_stats.visible = true
	await get_tree().create_timer(2.0).timeout
	await shot.call("menu")
	start_game(1)
	await get_tree().create_timer(4.0).timeout
	await shot.call("play1")
	start_game(45)
	for i in 10:
		var o := card_options(1)
		if o.size() > 0:
			apply_card(o[0][0])
	render_pw()
	swarm_t = 0.0
	await get_tree().create_timer(6.0).timeout
	await shot.call("titan")
	grow(LEVELS[lvl + 1] - psize + 0.01)
	await get_tree().create_timer(0.5).timeout
	await shot.call("cards")
	if state == "cards":
		pick_card(0)
	pending_cards = 0
	start_game(MAXLVL)
	await get_tree().create_timer(5.0).timeout
	await shot.call("boss")
	print("autotest done")
	get_tree().quit()
