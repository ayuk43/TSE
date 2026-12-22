class_name ComboHit
extends Resource
## One hit of a combo: which part of which animation it plays, when it lands,
## and which hit comes next. Edit these in data/combos.tres (select the file,
## open "Hits" in the Inspector) - every time is in seconds of the ORIGINAL
## Mixamo clip, so you can read them straight off the clip's timeline.

## Short unique name. Used for "Next Hit" and as the trimmed clip's name.
@export var name: StringName = &""
## The Mixamo .fbx the hit is cut from (the file itself is never changed).
@export_file("*.fbx") var animation: String = ""
## Where the trimmed clip starts (skips the slow wind-up before this).
@export var start: float = 0.0
## The moment the blow lands (the hit is checked here).
@export var strike: float = 0.3
## Where the trimmed clip ends (skips the long recovery after this).
@export var end: float = 0.6
## Plays the clip faster (>1) or slower (<1). Times above stay the same.
@export var speed: float = 1.0
## Multiplies the fighter's damage for this hit (1 = normal).
@export var damage_scale: float = 1.0
## The hit that follows if you press again in time. Empty = the combo ends here.
@export var next_hit: StringName = &""


## Seconds the hit lasts in the game (before the fighter's own combo speed).
func length() -> float:
	return (end - start) / maxf(speed, 0.01)


## Seconds from the start of the hit until the blow lands.
func strike_delay() -> float:
	return (strike - start) / maxf(speed, 0.01)
