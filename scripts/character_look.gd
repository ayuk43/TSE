class_name CharacterLook
extends Node
## Colours the fighter's outfit by element (Earth brown, Water blue,
## Fire red-orange, Air white). Select Player/Model/Look and pick an
## Element in the Inspector; the shirt and shorts take that element's colours
## when the game runs. (In the editor the model shows the default Fire colours.)
## Skin, hair and shoe colours can be set separately.
##
## When the game starts, this fighter gets its own copy of each outfit
## material, so recolouring one fighter never changes another.

enum Element { EARTH, WATER, FIRE, AIR }

## Shirt colour and shorts colour for each element.
const ELEMENT_COLORS: Dictionary = {
	Element.EARTH: [Color(0.58, 0.42, 0.24), Color(0.3, 0.22, 0.14)],
	Element.WATER: [Color(0.16, 0.45, 0.78), Color(0.1, 0.18, 0.36)],
	Element.FIRE: [Color(0.8, 0.2, 0.13), Color(0.32, 0.1, 0.08)],
	Element.AIR: [Color(0.93, 0.93, 0.95), Color(0.55, 0.58, 0.64)],
}

@export var element: Element = Element.FIRE:
	set(value):
		element = value
		_apply()
@export var skin_color: Color = Color(0.87, 0.67, 0.52):
	set(value):
		skin_color = value
		_apply()
@export var hair_color: Color = Color(0.17, 0.11, 0.08):
	set(value):
		hair_color = value
		_apply()
@export var shoe_color: Color = Color(0.16, 0.16, 0.18):
	set(value):
		shoe_color = value
		_apply()

@export_group("Materials (set in player.tscn)")
@export var shirt_material: StandardMaterial3D
@export var shorts_material: StandardMaterial3D
@export var skin_material: StandardMaterial3D
@export var hair_material: StandardMaterial3D
@export var shoe_material: StandardMaterial3D

# This fighter's own copies, keyed by the shared original material.
var _own: Dictionary = {}


func _ready() -> void:
	for original: StandardMaterial3D in [shirt_material, shorts_material, skin_material, hair_material, shoe_material]:
		if original:
			_own[original] = original.duplicate()
	# Every body part that uses one of the shared materials switches to our copy.
	for mesh_instance: MeshInstance3D in get_parent().find_children("*", "MeshInstance3D", true, false):
		var used: Material = mesh_instance.mesh.surface_get_material(0) if mesh_instance.mesh else null
		if _own.has(used):
			mesh_instance.material_override = _own[used]
	_apply()


func _apply() -> void:
	if _own.is_empty():
		return  # Not ready yet; _ready() calls this again.
	var colors: Array = ELEMENT_COLORS[element]
	_set_color(shirt_material, colors[0])
	_set_color(shorts_material, colors[1])
	_set_color(skin_material, skin_color)
	_set_color(hair_material, hair_color)
	_set_color(shoe_material, shoe_color)


func _set_color(original: StandardMaterial3D, color: Color) -> void:
	if original and _own.has(original):
		(_own[original] as StandardMaterial3D).albedo_color = color
