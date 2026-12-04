extends RefCounted

const SCENE = preload("res://rooms/communal_forge.tscn")
static var data: Dictionary = read_layout()

static func read_layout() -> Dictionary:
 var room = SCENE.instantiate()
 var furnishings: Array = []
 for marker in room.get_node("Furnishings").get_children():
  furnishings.append([marker.get_meta("furnishing"), marker.position.x, marker.position.y])
 var result = {
  "furnishings": furnishings,
  "anvil_access": room.get_node("Furnishings/Anvil/Interact").position,
  "borin": room.get_node("Borin").position,
  "talk": room.get_node("Borin/Talk").global_position,
  "furnace": room.get_node("Furnace").position,
  "furnace_access": room.get_node("Furnace/Interact").position,
  "furnace_base": room.get_node("Furnace/Footprint").get_rect(),
  "bellows": room.get_node("Furnace/Bellows").position,
  "bellows_smith": room.get_node("Furnace/Bellows/Smith").position,
  "bellows_grip": room.get_node("Furnace/Bellows/Grip").position,
  "bellows_base": room.get_node("Furnace/Bellows/Footprint").get_rect(),
 }
 room.free()
 return result
