extends Move
## Homura's passive: while below 40% health, all her damage is 20% higher.
## Always on; it has no key. Moves apply it through Move.scaled().

@export var health_threshold: float = 0.4  ## Fraction of max health.
@export var damage_bonus: float = 0.2      ## 0.2 = +20%.


func use() -> bool:
	return false  # Passives can't be pressed.


func is_active() -> bool:
	var health: Health = fighter.health
	return not health.is_dead and health.current < health.max_health * health_threshold


## The Player multiplies all outgoing damage by this.
func damage_multiplier() -> float:
	return 1.0 + damage_bonus if is_active() else 1.0


func hud_status() -> String:
	return "ACTIVE +%d%%" % roundi(damage_bonus * 100.0) if is_active() else "Below %d%% HP" % roundi(health_threshold * 100.0)


## Shown on the HUD status line while it matters.
func status_text() -> String:
	return "%s: damage +%d%%" % [move_name, roundi(damage_bonus * 100.0)] if is_active() else ""
