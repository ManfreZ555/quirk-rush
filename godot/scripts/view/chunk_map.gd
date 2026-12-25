class_name ChunkMap
extends RefCounted
## Qué casillas del dibujo de cada robot tienen píxeles. Se mira una sola vez.

static var _known: Dictionary[int, PackedVector2Array] = {}
static var _sheet: Image = null


static func cells(row: int, cell: int) -> PackedVector2Array:
	var key: int = row * 100 + cell
	if _known.has(key):
		return _known[key]
	if not _sheet:
		_sheet = Palette.foes.get_image()
		if _sheet.is_compressed():
			_sheet.decompress()
	var out := PackedVector2Array()
	for y: int in range(24, 104, cell):
		for x: int in range(16, 112, cell):
			var solid: int = 0
			for j: int in range(0, cell, 2):
				for i: int in range(0, cell, 2):
					if _sheet.get_pixel(x + i, row * 128 + y + j).a > 0.0:
						solid += 1
			if solid >= 5:
				out.append(Vector2(x, y))
	_known[key] = out
	return out
