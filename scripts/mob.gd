## A wild creature: prey to eat, a danger that bites back, or a Titan-Mode swarm bug.
class_name Mob
extends Creature

var kind := "hopper"
var hp := 10.0
var max_hp := 10.0
var speed := 2.0
var alive := true
var swarm := false
var danger := false
var atk := 0.0
var stun := 0.0
var wander := 0.0
var radius := 0.5
var knock := Vector3.ZERO
var spike_t := 0.0
var flash := 0.0
var fly := false

func reset() -> void:
	alive = true
	swarm = false
	danger = false
	atk = 0.0
	stun = 0.0
	knock = Vector3.ZERO
	spike_t = 0.0
	flash = 0.0
	action_left = 0.0
	cur_anim = ""
	visible = true
	set_anim(true)
	play("idle")

func hit(dmg: float) -> bool:
	if not alive:
		return false
	hp -= dmg
	flash = 0.15
	if hp <= 0.0:
		alive = false
		return true
	act("hurt")
	return false

# boss state (only used when this creature is a boss)
var is_boss := false
var cd := 1.5
var bark_t := 5.0
var charge_t := 12.0
var charge := 0.0
var wind := 0.0
var charge_dir := Vector3.ZERO
var phase := 1
var warn_t := 0.0
var warn_r := 0.0
var warn_at := Vector3.ZERO
var dizzy := 0.0
var leap: Dictionary = {}
var leap_t := -1.0
var sum_t := -1.0
var busy := 0.0
var name_txt := ""
