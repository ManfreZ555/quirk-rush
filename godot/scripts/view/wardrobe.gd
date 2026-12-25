class_name Wardrobe
extends RefCounted
## Quién lleva qué: cabeza, traje y tela de cada personaje con brazos y piernas.

class Look:
	var head: StringName
	var suit: StringName
	var bulk: float = 1.0
	var has_tail: bool = false
	var tail_back: float = 0.0      ## De dónde cuelga la tela, medido desde el centro.
	var tail_up: float = 0.0
	var tail_len: float = 1.0
	var tail_wide: float = 1.0
	var tail_colors := PackedColorArray()

	func _init(p_head: StringName, p_suit: StringName, p_bulk: float = 1.0) -> void:
		head = p_head
		suit = p_suit
		bulk = p_bulk

	func tail(back: float, up: float, length: float, wide: float, colors: String = "") -> Look:
		has_tail = true
		tail_back = back
		tail_up = up
		tail_len = length
		tail_wide = wide
		if colors:
			tail_colors = Palette.hexes(colors)
			tail_colors.append(tail_colors[2])
		return self

const RIGGED: Array[StringName] = [&"hero", &"rival", &"sombra", &"escudo", &"ally"]

## Cuatro tonos de tela para brazos y piernas.
static var _cloth: Dictionary[StringName, PackedColorArray] = {
	&"cenit": Palette.hexes("191934 222544 333965 576099"), &"brasa": Palette.hexes("1e1420 33202c 4e3040 7d5460"),
	&"neon": Palette.hexes("121032 1d1c52 2f2f7c 5358b8"), &"nieve": Palette.hexes("4a5a80 7488b4 a3b6da cddaf2"),
	&"oro": Palette.hexes("1c1630 2f2648 483a68 75619a"), &"prisma": Palette.hexes("4b4a78 7674a8 a5a4d2 d2d1f0"),
	&"sombra": Palette.hexes("120e22 1e1836 2c2148 463468"), &"escudo": Palette.hexes("20283a 33405a 4c5f80 7d92b4"),
	&"tinta": Palette.hexes("8f7a58 b59d74 d8c193 f0e2c2"), &"farol": Palette.hexes("0e2c28 184a3e 1f5a48 2f8a66"),
	&"cometa": Palette.hexes("1c3f6e 2a5f9c 3d82c4 6fb4e6"), &"tictac": Palette.hexes("2e0d20 4f1630 6f1d3c a33656"),
	&"_elite": Palette.hexes("2b1420 4d2230 8a4a2c c9812f"), &"_ice": Palette.hexes("1f4f8f 2b6cb3 3d8fd6 64b6f0"),
}
## Bufanda de cada traje de Rush: oscuro, medio, claro y brillo.
static var _scarves: Dictionary[StringName, PackedColorArray] = {
	&"cenit": Palette.hexes("00758e 00bdbb 23f7d4 cefff3"), &"brasa": Palette.hexes("a8321f e2542a ff8a3d ff8a3d"),
	&"neon": Palette.hexes("8a1f8f d13bc4 ff6fe0 ff6fe0"), &"nieve": Palette.hexes("3d8fd6 6fc0f2 a9e6ff a9e6ff"),
	&"oro": Palette.hexes("a86f1a e0a92c ffd34c ffd34c"),
}
static var _skins: Dictionary[StringName, Look] = {
	&"rush": Look.new(&"head_rush", &"").tail(3, 23, 1.0, 1.0),
	&"prisma": Look.new(&"head_prisma", &"prisma").tail(11, 32, 0.92, 0.9, "3b1f66 7a45c9 c58bff"),
	&"sombra": Look.new(&"head_sombra", &"sombra").tail(3, 23, 0.8, 1.1, "581e49 98274e e23355"),
	&"escudo": Look.new(&"head_escudo", &"escudo", 1.1),
	&"tinta": Look.new(&"head_tinta", &"tinta").tail(5, 15, 0.7, 0.8, "7a1c18 c23a26 f0552f"),
	&"farol": Look.new(&"head_farol", &"farol", 1.12),
	&"cometa": Look.new(&"head_cometa", &"cometa").tail(3, 23, 1.1, 0.8, "b98a5a e6c79a fff6e2"),
	&"tictac": Look.new(&"head_tictac", &"tictac"),
}


static func skin(id: StringName) -> Look:
	return _skins[id]


static func cloth(suit: StringName, variant: String) -> PackedColorArray:
	return _cloth[StringName(variant) if variant else suit]


## Traje que lleva un personaje: el héroe usa el elegido en la base.
static func suit_for(skin_id: StringName, costume: StringName) -> StringName:
	if costume != &"" and costume != &"cenit":
		return costume
	return _skins[skin_id].suit if _skins[skin_id].suit else &"cenit"


static func make_scarf(skin_id: StringName, costume: StringName) -> Scarf:
	var s: Look = _skins[skin_id]
	var colors: PackedColorArray = s.tail_colors if not s.tail_colors.is_empty() else _scarves.get(costume, _scarves[&"cenit"])
	return Scarf.new(s.tail_len, s.tail_wide, colors)


## Color con el que brilla quien lleva ese traje.
static func tone(suit: StringName) -> Color:
	match suit:
		&"prisma": return Color("ff8be0")
		&"brasa": return Color("ff8a3d")
		&"neon": return Color("ff6fe0")
		&"nieve": return Color("a9e6ff")
		&"oro": return Color("ffd34c")
	return Palette.MINT
