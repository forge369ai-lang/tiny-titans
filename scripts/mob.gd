## A wild creature: prey to eat, a danger that bites back, or a Titan-Mode swarm bug.
class_name Mob
extends Actor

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
