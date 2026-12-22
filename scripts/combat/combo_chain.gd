class_name ComboChain
extends Resource
## A combo: the button that starts it and its first hit. The rest follows each
## hit's "Next Hit".

@export var name: String = "Combo"
## Input Map action (Project > Project Settings > Input Map) that starts and
## continues this combo.
@export var input_action: StringName = &"basic_attack"
## Name of the first hit (a ComboHit in the same library).
@export var first_hit: StringName = &""
