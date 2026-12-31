class_name Unique
extends Node
## Un seul lanceur et un seul jeu à la fois, même si on double-clique plusieurs fois sur l'icône.
## Celui qui est ouvert garde une petite porte sur ce PC (127.0.0.1) et répond « dernier-feu » à qui frappe.
## Le même fichier est dans lanceur/ et dans jeu/interface/.

const LANCEUR := 47613
const JEU := 47614
const MOT := "dernier-feu"

var _porte := TCPServer.new()


## Prend la place. Rend faux si un autre l'a déjà ; vrai si on est seul (ou si on ne peut pas savoir).
func prend(porte: int) -> bool:
	if _porte.listen(porte, "127.0.0.1") == OK:
		return true
	return not await repond(porte)


func _process(_delta: float) -> void:
	while _porte.is_listening() and _porte.is_connection_available():
		var qui := _porte.take_connection()
		if qui:
			qui.put_data(MOT.to_utf8_buffer())
			_partis.append([qui, Time.get_ticks_msec()])
	_partis = _partis.filter(func(q: Array) -> bool: return Time.get_ticks_msec() - q[1] < 3000)

var _partis := []                       # on garde la ligne ouverte un instant, le temps que le mot arrive


## Quelqu'un de chez nous est-il derrière cette porte ?
func repond(porte: int) -> bool:
	var essai := TCPServer.new()             # si on peut l'ouvrir nous-mêmes, elle est libre (bien plus rapide que de frapper)
	if essai.listen(porte, "127.0.0.1") == OK:
		essai.stop()
		return false
	var c := StreamPeerTCP.new()
	if c.connect_to_host("127.0.0.1", porte) != OK:
		return false
	var debut := Time.get_ticks_msec()
	while Time.get_ticks_msec() - debut < 1500:
		c.poll()
		if c.get_status() == StreamPeerTCP.STATUS_ERROR:
			return false
		if c.get_status() == StreamPeerTCP.STATUS_CONNECTED and c.get_available_bytes() >= MOT.length():
			var lu: Array = c.get_data(MOT.length())
			return lu[0] == OK and (lu[1] as PackedByteArray).get_string_from_utf8() == MOT
		await get_tree().process_frame
	return false
