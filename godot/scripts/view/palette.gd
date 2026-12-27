class_name Palette
extends RefCounted
## Colores, texturas e iconos que comparten la arena y la interfaz.

const INK := Color("0d0c22")
const PAPER := Color("fffdf1")
const MINT := Color("19ffdc")
const RED := Color("ff3c60")
const GOLD := Color("ffda54")
const SHADE := Color("06041a99")

## Rampas de color: blanco, claro, base, oscuro y muy oscuro.
static var _ramps: Dictionary[StringName, PackedColorArray] = {
	&"mint": hexes("ffffff b8fff0 19ffdc 00a9b0 0b5673"), &"centella": hexes("ffffff fff7a9 ffdd3c f59a1c 8a3f12"),
	&"fogon": hexes("fffbe0 ffe27a ff9a2e f0482f 7d1c2e"), &"nevada": hexes("ffffff d3f3ff 7fd6ff 3d8fd6 1f3f8f"),
	&"contrapeso": hexes("ffffff ecd4ff c58bff 7a45c9 3b1f66"), &"prisma": hexes("ffffff ffe2f8 ff8be0 b04fc0 4b1f66"),
	&"limite": hexes("ffffff d9fff6 7dffe0 19a9ff 1f3f8f"), &"red": hexes("fffbe8 ffc9b0 ff5b62 c9194e 5c1236"),
	&"gold": hexes("ffffff fff3b0 ffd034 d98a1c 6e3a12"), &"tinta": hexes("8f8bb0 4c4968 312e4a 1c1a30 0d0c22"),
	&"trueque": hexes("ffffff f0ffc2 c6ff5a 6fae1e 2c4f16"), &"viento": hexes("ffffff fff6e2 bfe6ff 6fb4e6 2a5f9c"),
}
static var icons: Texture2D = load("res://assets/sprites/icons.png")
static var portraits: Texture2D = load("res://assets/sprites/portraits.png")
static var blasts: Texture2D = load("res://assets/sprites/blasts.png")
static var foes: Texture2D = load("res://assets/sprites/foes.png")
static var crowd: Texture2D = load("res://assets/sprites/crowd.png")
static var title_font: Font = load("res://assets/fonts/Jersey10-Regular.ttf")
static var tiny_font: Font = load("res://assets/fonts/Silkscreen-Regular.ttf")
static var _suits: Dictionary[String, Texture2D] = {}
static var _icon_cache: Dictionary[StringName, AtlasTexture] = {}


static func hexes(list: String) -> PackedColorArray:
	var out := PackedColorArray()
	for hex: String in list.split(" "):
		out.append(Color(hex))
	return out


static func ramp(id: StringName) -> PackedColorArray:
	return _ramps[id]


## Hoja de piezas de un traje. `variant`: "" normal, "_elite", "_ice" o "_furia".
static func suit_sheet(suit: StringName, variant: String) -> Texture2D:
	var key: String = String(suit) + variant
	if not _suits.has(key):
		_suits[key] = load("res://assets/sprites/parts/%s.png" % key)
	return _suits[key]


static func icon_region(id: StringName) -> Rect2:
	var i: int = maxi(0, Atlas.ICONS.find(id))
	return Rect2(i % 8 * 16, floorf(i / 8.0) * 16.0, 16, 16)


static func icon(id: StringName) -> AtlasTexture:
	if not _icon_cache.has(id):
		var t := AtlasTexture.new()
		t.atlas = icons
		t.region = icon_region(id)
		_icon_cache[id] = t
	return _icon_cache[id]


## Retrato de un personaje. `frame`: 0 quieto, 1 hablando, 2 parpadeando.
static func portrait(face: StringName, frame: int = 0) -> AtlasTexture:
	var t := AtlasTexture.new()
	t.atlas = portraits
	t.region = Rect2(frame * 40, maxi(0, Atlas.FACES.find(face)) * 40, 40, 40)
	return t
