extends Node
## Guarda y recupera el progreso en `user://progreso.json`, con copia en `progreso.bak`.

signal options_changed

const FILE: String = "progreso.json"
const SPARE: String = "progreso.bak"

var data := Progress.new()
var folder: String = "user://"    ## Las pruebas usan otra carpeta para no tocar tu partida.


func _ready() -> void:
	recover()


## Lee el archivo principal y, si falta o está roto, la copia.
func recover() -> void:
	data = Progress.new()
	for path: String in [folder.path_join(FILE), folder.path_join(SPARE)]:
		var found: Dictionary = _read(path)
		if not found.is_empty():
			data = Progress.from_dict(found)
			return


## Escribe primero en otro archivo: si se corta la luz, el anterior sigue entero.
func store() -> void:
	var path: String = folder.path_join(FILE)
	var temp: String = path + ".tmp"
	var file: FileAccess = FileAccess.open(temp, FileAccess.WRITE)
	if not file:
		Log.warn("No se pudo guardar: %s" % error_string(FileAccess.get_open_error()))
		return
	file.store_string(JSON.stringify(data.to_dict(), "\t"))
	file.close()
	if FileAccess.file_exists(path):
		DirAccess.rename_absolute(path, folder.path_join(SPARE))
	DirAccess.rename_absolute(temp, path)


func store_options() -> void:
	store()
	options_changed.emit()


func _read(path: String) -> Dictionary:
	if not FileAccess.file_exists(path):
		return {}
	var json := JSON.new()
	if json.parse(FileAccess.get_file_as_string(path)) == OK and json.data is Dictionary:
		return json.data
	Log.warn("El archivo %s no se puede leer; se ignora." % path)
	return {}
