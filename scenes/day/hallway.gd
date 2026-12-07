@tool
extends GridRoom
## Corredor da casa: comprido e estreito. As pontas seguem no escuro para
## outras partes da casa (ainda não existem). Lógica comum em GridRoom.

const MAP: Array[String] = [
	"XTTTTTTTTTTTTTTTTTTTTTTTTTTTTTTTTTTTTTTX",
	"XWWWWWWWWWWWWWWWWWWWWWWWWWWWWWWWWWWWWWWX",
	"XBBBBBBBBBBBBBBBBBBBBBBBBBBBBBBBBBBBBBBX",
	"........................................",
	"RRRRRRRRRRRRRRRRRRRRRRRRRRRRRRRRRRRRRRRR",
	"........................................",
	"XXXXXXXXXXXXXXXXXXXXXXXXXXXXXXXXXXXXXXXX",
]


func get_map() -> Array[String]:
	return MAP
