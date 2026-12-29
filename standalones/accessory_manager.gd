@tool
extends RefCounted
class_name AccessoryManager

enum Accessory {
	ALL_ACCESSORIES,
	ANTENNAE,
	AVIATORS,
	BANDANA,
	BOW_BLUE,
	BOW_GREEN,
	BOW_PINK,
	BOWLHAT_GRAY,
	BOWLHAT_RED,
	CAT_EARS,
	CROWN,
	DAISIES,
	FLOWERS,
	HAT,
	HEADPHONES,
	PARTYHAT_BLUE,
	WIZARD,
}
const BASE_DIRECTORY := "res://assets/characters/master-npc-char/"
const FILES: Dictionary[Accessory, String] = {
	Accessory.ALL_ACCESSORIES: "all accessories.png",
	Accessory.ANTENNAE: "antannae.png",
	Accessory.AVIATORS: "aviators.png",
	Accessory.BANDANA: "bandana.png",
	Accessory.BOW_BLUE: "bow-blue.png",
	Accessory.BOW_GREEN: "bow-green.png",
	Accessory.BOW_PINK: "bow-pink.png",
	Accessory.BOWLHAT_GRAY: "bowlhat-gray.png",
	Accessory.BOWLHAT_RED: "bowlhat-red.png",
	Accessory.CAT_EARS: "cat-ears.png",
	Accessory.CROWN: "crown.png",
	Accessory.DAISIES: "daisies.png",
	Accessory.FLOWERS: "flowers.png",
	Accessory.HAT: "hat.png",
	Accessory.HEADPHONES: "headphones.png",
	Accessory.PARTYHAT_BLUE: "partyhat-blue.png",
	Accessory.WIZARD: "wizard.png",
}
static var _textures: Dictionary[Accessory, Texture2D] = {}


static func get_texture(accessory: Accessory) -> Texture2D:
	if _textures.has(accessory):
		return _textures[accessory]

	if not FILES.has(accessory):
		push_warning(
			(
				"Accessory Manager doesn't have filepath for given accessory: %s"
				% Accessory.keys()[accessory]
			)
		)
		return null

	var path := BASE_DIRECTORY + FILES[accessory]
	var texture := ResourceLoader.load(path, "Texture2D") as Texture2D
	if texture == null:
		push_warning(
			"Could not load NPC accessory %s at path %s" % [Accessory.keys()[accessory], path]
		)
		return null
	_textures[accessory] = texture
	return texture
