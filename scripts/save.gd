## Player progress, kept on the phone (user://progress.json). Same rules as the web game.
extends Node

const PATH := "user://progress.json"

var p := {}
# what to do when the game scene (re)loads: {"mode": "world", "world": "forest", "stage": 0, "start_level": 1}
var pending := {}
# Test tools: treat everything as unlocked (not saved)
var test_all := false

func _ready() -> void:
	load_now()

func load_now() -> void:
	p = {}
	if FileAccess.file_exists(PATH):
		var t := FileAccess.get_file_as_string(PATH)
		var v = JSON.parse_string(t)
		if v is Dictionary:
			p = v
	_defaults()

func _defaults() -> void:
	if not p.has("v"):
		p.v = 1
	if not p.has("starter"):
		p.starter = ""
	if not p.has("stats") or not (p.stats is Dictionary):
		p.stats = {}
	for k in ["world", "runner", "hunt", "wins", "boss", "iceboss", "mantisStage", "hatched"]:
		if not p.stats.has(k):
			p.stats[k] = 0
	if not p.has("worlds"):
		p.worlds = {"beaten": {}, "stars": {}}
	if not p.has("active"):
		p.active = {"species": "", "skin": ""}
	if not p.has("art"):
		p.art = {"own": {}, "dust": 0, "chests": []}
	if not p.has("loadout"):
		p.loadout = {}
	if not p.has("best"):
		p.best = {}

func save() -> void:
	var f := FileAccess.open(PATH, FileAccess.WRITE)
	if f:
		f.store_string(JSON.stringify(p))

func reset() -> void:
	p = {}
	_defaults()
	save()

# ---------------------------------------------------------------- creatures
func has_starter() -> bool:
	return p.starter != ""

func set_starter(sp: String) -> void:
	if p.starter == "":
		p.starter = sp
		p.active = {"species": sp, "skin": ""}
		save()

func stat(k: String) -> int:
	return int(p.stats.get(k, 0))

func is_unlocked(sp: String) -> bool:
	if test_all:
		return true
	if sp == p.starter:
		return true
	for w in Data.WORLDS:
		if w.boss == sp and w.key != "forest" and world_beaten(w.key):
			return true
	if not Data.GOALS.has(sp):
		return true
	var g: Array = Data.GOALS[sp]
	return stat(g[0]) >= int(g[1])

func skin_unlocked(sk: String) -> bool:
	if test_all:
		return true
	if not Data.SKIN_GOALS.has(sk):
		return true
	var g: Array = Data.SKIN_GOALS[sk]
	return stat(g[0]) >= int(g[1])

func active_species() -> String:
	var sp: String = p.active.get("species", "")
	if sp == "" or not Data.SPECIES.has(sp) or not is_unlocked(sp):
		sp = p.starter if p.starter != "" else "toonCobra"
	return sp

func active_skin() -> String:
	var sk: String = p.active.get("skin", "")
	var sp := active_species()
	var S: Dictionary = Data.SPECIES[sp]
	if sk == "" or not S.has("skins") or not S.skins.has(sk) or not skin_unlocked(sk):
		return ""
	return sk

func set_active(sp: String, sk: String = "") -> void:
	p.active = {"species": sp, "skin": sk}
	save()

## Record a result. Returns the creatures that just became unlocked.
func record_stat(k: String, v: int, add := false) -> Array:
	var before := {}
	for sp in Data.ORDER:
		before[sp] = is_unlocked(sp)
	p.stats[k] = stat(k) + v if add else maxi(stat(k), v)
	save()
	var fresh: Array = []
	for sp in Data.ORDER:
		if not before[sp] and is_unlocked(sp):
			fresh.append(sp)
	return fresh

# ---------------------------------------------------------------- worlds
func world_beaten(k: String) -> bool:
	if k == "forest" and stat("boss") >= 1:
		return true
	return p.worlds.beaten.get(k, false)

func world_open(i: int) -> bool:
	if i <= 0:
		return true
	return world_beaten(Data.WORLDS[i - 1].key)

func all_worlds_beaten() -> bool:
	for w in Data.WORLDS:
		if not world_beaten(w.key):
			return false
	return true

func world_stars(sp: String, k: String) -> Array:
	var st = p.worlds.stars.get(sp, {}).get(k, [false, false, false])
	return st.duplicate()

func total_stars() -> int:
	var n := 0
	for sp in p.worlds.stars:
		for k in p.worlds.stars[sp]:
			for b in p.worlds.stars[sp][k]:
				if b:
					n += 1
	return n

## A boss was beaten. Returns what's new for the results screen.
func record_world_win(k: String, sp: String, flawless: bool, fast: bool) -> Dictionary:
	var was := world_beaten(k)
	var i := -1
	for j in Data.WORLDS.size():
		if Data.WORLDS[j].key == k:
			i = j
	var boss_open := is_unlocked(Data.WORLDS[i].boss) if i >= 0 else true
	p.worlds.beaten[k] = true
	if k == "forest":
		p.stats.boss = maxi(stat("boss"), 1)
	if k == "ice":
		p.stats.iceboss = maxi(stat("iceboss"), 1)
	if not p.worlds.stars.has(sp):
		p.worlds.stars[sp] = {}
	var st: Array = p.worlds.stars[sp].get(k, [false, false, false])
	var got := [true, flawless, fast]
	var new_stars := 0
	for j in 3:
		if got[j] and not st[j]:
			st[j] = true
			new_stars += 1
	p.worlds.stars[sp][k] = st
	save()
	var nxt: Dictionary = Data.WORLDS[i + 1] if i >= 0 and i + 1 < Data.WORLDS.size() else {}
	return {"new_stars": new_stars, "stars": st.duplicate(), "first": not was, "opened": nxt if not was else {},
		"joined": Data.WORLDS[i].boss if i >= 0 and not boss_open and is_unlocked(Data.WORLDS[i].boss) else ""}

func mantis_stage() -> int:
	return stat("mantisStage")

func record_mantis(stage: int) -> void:
	p.stats.mantisStage = maxi(stat("mantisStage"), stage)
	save()

# ---------------------------------------------------------------- skills and artifact for each creature (set in the Lab)
func skill_unlocked(k: String) -> bool:
	if test_all:
		return true
	if not Data.SKILL_GOALS.has(k):
		return true
	var g: Array = Data.SKILL_GOALS[k]
	return stat(g[0]) >= int(g[1])

func goal_met(goals: Dictionary, k: String) -> bool:
	if test_all or not goals.has(k):
		return true
	var g: Array = goals[k]
	return stat(g[0]) >= int(g[1])

func set_look(sp: String, key: String, v) -> void:
	var L: Dictionary = p.loadout.get(sp, {})
	L[key] = v
	p.loadout[sp] = L
	save()

func loadout(sp: String) -> Dictionary:
	var L: Dictionary = p.loadout.get(sp, {})
	var sk: Array = []
	for k in L.get("skills", Data.START_SKILLS):
		if Data.SKILLS.has(k) and skill_unlocked(k) and not k in sk:
			sk.append(k)
	var art: String = L.get("artifact", "")
	if art != "" and not owns(art):
		art = ""
	var pat: String = L.get("pattern", "none")
	if not Data.PATTERNS.has(pat) or not goal_met(Data.PATTERN_GOALS, pat):
		pat = "none"
	var adds: Array = []
	for a in L.get("addons", []):
		if Data.ADDONS.has(a) and goal_met(Data.ADDON_GOALS, a):
			adds.append(a)
	return {"skills": sk.slice(0, 3), "artifact": art, "colors": L.get("colors", {}), "nick": L.get("nick", ""),
		"pattern": pat, "pattern_size": float(L.get("pattern_size", 1.0)), "seed": int(L.get("seed", 1)), "addons": adds}

func set_loadout(sp: String, skills: Array, art: String) -> void:
	var L: Dictionary = p.loadout.get(sp, {})
	L.skills = skills.slice(0, 3)
	L.artifact = art
	p.loadout[sp] = L
	save()

func set_colors(sp: String, cols: Dictionary) -> void:
	var L: Dictionary = p.loadout.get(sp, {})
	L.colors = cols
	p.loadout[sp] = L
	save()

func set_nick(sp: String, nick: String) -> void:
	var L: Dictionary = p.loadout.get(sp, {})
	L.nick = nick.strip_edges().substr(0, 18)
	p.loadout[sp] = L
	save()

## The name shown in game: the nickname if there is one.
func display_name(sp: String) -> String:
	var n: String = p.loadout.get(sp, {}).get("nick", "")
	return n if n != "" else Data.SPECIES[sp].name

# ---------------------------------------------------------------- artifacts, chests and dust
func owns(k: String) -> bool:
	return int(p.art.own.get(k, 0)) > 0

func dust() -> int:
	return int(p.art.dust)

func chests() -> Array:
	return p.art.chests

func art_max(k: String) -> int:
	if k == "mantis_crown":
		return 3
	return 1 if Data.ARTIFACTS[k].rarity == "mythic" else 5

func art_level(k: String) -> int:
	var n := int(p.art.own.get(k, 0))
	if n <= 0:
		return 0
	if k == "mantis_crown":
		return clampi(mantis_stage(), 1, 3)
	var lv := 0
	for i in Data.ART_LEVELS.size():
		if n >= Data.ART_LEVELS[i]:
			lv = i + 1
	return mini(lv, art_max(k))

## Copies towards the next level: [have, need] or [] when maxed.
func art_next(k: String) -> Array:
	var lv := art_level(k)
	if k == "mantis_crown" or lv <= 0 or lv >= art_max(k):
		return []
	var n := int(p.art.own.get(k, 0))
	return [n - Data.ART_LEVELS[lv - 1], Data.ART_LEVELS[lv] - Data.ART_LEVELS[lv - 1]]

func copy_cost(k: String) -> int:
	return roundi(Data.RARITY[Data.ARTIFACTS[k].rarity].cost * 0.5)

func _add_copy(k: String) -> Dictionary:
	var before := art_level(k)
	if before >= art_max(k):
		var d: int = Data.RARITY[Data.ARTIFACTS[k].rarity].dust
		p.art.dust = dust() + d
		return {"dust": d, "level": before, "up": false}
	p.art.own[k] = int(p.art.own.get(k, 0)) + 1
	var after := art_level(k)
	return {"dust": 0, "level": after, "up": after > before}

func buy_copy(k: String) -> Dictionary:
	if k == "mantis_crown" or not owns(k) or art_level(k) >= art_max(k) or dust() < copy_cost(k):
		return {}
	p.art.dust = dust() - copy_cost(k)
	var r := _add_copy(k)
	save()
	return r

func buy_artifact(k: String) -> bool:
	var A: Dictionary = Data.ARTIFACTS[k]
	if A.has("goal") or owns(k) or dust() < Data.RARITY[A.rarity].cost:
		return false
	p.art.dust = dust() - Data.RARITY[A.rarity].cost
	p.art.own[k] = 1
	save()
	return true

## Beating a boss again gives another copy of its artifact.
func boss_copy(k: String) -> Dictionary:
	if not owns(k):
		return {}
	var r := _add_copy(k)
	save()
	return r

func add_chest(rarity: String) -> void:
	p.art.chests.append(rarity)
	if p.art.chests.size() > 30:
		p.art.chests.pop_front()
	save()

func open_chest(i: int) -> Dictionary:
	if i < 0 or i >= p.art.chests.size():
		return {}
	var chest: String = p.art.chests[i]
	p.art.chests.remove_at(i)
	var tbl: Array = Data.DROPS[chest]
	var tot := 0.0
	for e in tbl:
		tot += e[1]
	var r := randf() * tot
	var rar: String = tbl[0][0]
	for e in tbl:
		r -= e[1]
		if r <= 0.0:
			rar = e[0]
			break
	var list: Array = []
	for k in Data.ARTIFACTS:
		if Data.ARTIFACTS[k].rarity == rar and not Data.ARTIFACTS[k].has("goal"):
			list.append(k)
	var fresh := list.filter(func(k): return not owns(k))
	var pool := fresh if fresh.size() > 0 and randf() < 0.7 else list
	var key: String = pool[randi() % pool.size()]
	var dup := owns(key)
	var res := {"dust": 0, "level": 1, "up": false}
	if dup:
		res = _add_copy(key)
	else:
		p.art.own[key] = 1
	save()
	return {"chest": chest, "key": key, "dup": dup, "dust": res.dust, "level": res.level, "up": res.up}

## Artifacts earned by goals (beating bosses, battles). Returns the new ones.
func check_art_goals() -> Array:
	var fresh: Array = []
	for k in Data.ARTIFACTS:
		var A: Dictionary = Data.ARTIFACTS[k]
		if not A.has("goal") or owns(k):
			continue
		var g: Array = A.goal
		var ok := false
		if String(g[0]).begins_with("world:"):
			ok = world_beaten(String(g[0]).substr(6))
		else:
			ok = stat(g[0]) >= int(g[1])
		if ok:
			p.art.own[k] = 1
			fresh.append(k)
	if fresh.size() > 0:
		save()
	return fresh

func best(k: String) -> int:
	return int(p.best.get(k, 0))

func set_best(k: String, v: int) -> bool:
	if v > best(k):
		p.best[k] = v
		save()
		return true
	return false

# ---------------------------------------------------------------- feathers and the golden egg
func feather_have(k: String) -> bool:
	match k:
		"forest": return stat("boss") >= 1
		"wind": return stat("runner") >= 3000
		"hunter": return stat("hunt") >= 400
		"champion": return stat("streak") >= 2
		"collector":
			var n := 0
			for sp in Data.ORDER:
				if sp != "gryff" and _unlocked_real(sp):
					n += 1
			return n >= 5
	return false

func _unlocked_real(sp: String) -> bool:
	var t := test_all
	test_all = false
	var r := is_unlocked(sp)
	test_all = t
	return r

func feathers() -> Array:
	return Data.FEATHERS.keys().filter(func(k): return feather_have(k))

func egg() -> Dictionary:
	if not p.has("egg"):
		p.egg = {"since": false, "games": 0, "seen": []}
	return p.egg

func battle_result(won: bool) -> void:
	p.stats.streakNow = stat("streakNow") + 1 if won else 0
	p.stats.streak = maxi(stat("streak"), stat("streakNow"))
	save()

## Call when any game ends: counts towards hatching and reports feathers earned since last time.
func after_game() -> Dictionary:
	var e := egg()
	var cracked := false
	if e.since and stat("hatched") == 0 and int(e.games) < Data.EGG_GAMES:
		e.games = int(e.games) + 1
		cracked = true
	var have := feathers()
	var fresh: Array = have.filter(func(k): return not k in e.seen)
	e.seen = have
	var egg_new := false
	if have.size() == Data.FEATHERS.size() and not e.since:
		e.since = true
		e.games = 0
		egg_new = true
	save()
	return {"fresh": fresh, "count": have.size(), "egg_new": egg_new, "cracked": cracked, "ready": can_hatch()}

func can_hatch() -> bool:
	var e := egg()
	return e.since and int(e.games) >= Data.EGG_GAMES and stat("hatched") == 0

func hatch() -> bool:
	if not can_hatch():
		return false
	p.stats.hatched = 1
	save()
	return true
