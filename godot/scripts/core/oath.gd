class_name Oath
extends RefCounted
## Juramento de Héroe: condiciones que eliges para complicar la patrulla.
## Se guarda como un diccionario de condición a rango; las apagadas no aparecen.

const CORES_PER_POINT: float = 0.08
const FANS_PER_POINT: float = 0.06
const RECORD_CORES: int = 8          ## Núcleos por cada punto en que superas tu récord.


static func points(ranks: Dictionary[StringName, int]) -> int:
	var sum: int = 0
	for id: StringName in ranks:
		sum += GameData.catalog.vow(id).points(ranks[id])
	return sum


static func max_points() -> int:
	var sum: int = 0
	for v: VowData in GameData.catalog.vows:
		sum += v.points(v.max_rank())
	return sum


## Sube un rango; después del último, se apaga.
static func cycle(ranks: Dictionary[StringName, int], id: StringName) -> void:
	var next: int = ranks.get(id, 0) + 1
	if next > GameData.catalog.vow(id).max_rank():
		ranks.erase(id)
	else:
		ranks[id] = next


## Lee un juramento guardado y descarta lo que no exista o se pase de rango.
static func read(data: Variant) -> Dictionary[StringName, int]:
	var out: Dictionary[StringName, int] = {}
	if not data is Dictionary:
		return out
	for v: VowData in GameData.catalog.vows:
		var rank: Variant = (data as Dictionary).get(String(v.id), 0)
		if (rank is int or rank is float) and int(rank) > 0:
			out[v.id] = mini(int(rank), v.max_rank())
	return out


static func write(ranks: Dictionary[StringName, int]) -> Dictionary:
	var out: Dictionary = {}
	for id: StringName in ranks:
		out[String(id)] = ranks[id]
	return out


## Hasta la v0.6.0 había un nivel de amenaza de 0 a 5: se convierte en vida y daño de los rivales.
static func from_threat(level: int) -> Dictionary[StringName, int]:
	var out: Dictionary[StringName, int] = {}
	if level > 0:
		var rank: int = clampi(ceili(level * 0.6), 1, 3)
		out[&"dureza"] = rank
		out[&"golpes"] = rank
	return out
