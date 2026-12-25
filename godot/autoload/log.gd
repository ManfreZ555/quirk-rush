extends Node
## Único sitio que escribe en la consola. En la versión exportada solo salen avisos y errores.


func info(text: String) -> void:
	if OS.is_debug_build():
		print("[juego] ", text)


func warn(text: String) -> void:
	push_warning(text)


func fail(text: String) -> void:
	push_error(text)
