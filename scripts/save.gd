## Player progress, kept on the phone (user://progress.json). Same rules as the web game.
extends Node

const PATH := "user://progress.json"

var p := {}
# what to do when the game scene (re)loads: {"mode": "world", "world": "forest", "stage": 0, "start_level": 1}
var pending := {}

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
