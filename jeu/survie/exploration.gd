class_name Exploration
extends Node
## Ce qu'on a déjà vu de l'île : la carte (touche M) se dévoile en marchant, et les grands endroits ont un nom.

const CASES := 88                       # la carte est un damier de 88 × 88 cases de 32 m
const PAS := 2.0 * Carte.MOITIE / CASES
const VUE := 125.0                      # jusqu'où on découvre autour de soi

# nom : [x, z, rayon où on est « arrivé »]
const LIEUX := {
	"depart": ["La berge du départ", 96.0, -352.0, 30.0],
	"lac": ["Le grand lac", 281.0, 45.0, 130.0],
	"cascade": ["La cascade", -20.0, 344.0, 62.0],
	"volcan": ["Le volcan", -249.0, 735.0, 210.0],
	"cratere": ["Le cratère", -249.0, 735.0, 78.0],
	"pic_blanc": ["Le pic blanc", 466.0, 735.0, 230.0],
	"pic_rouge": ["Le pic rouge", 840.0, 223.0, 190.0],
	"pic_vert": ["Le pic vert", -938.0, 282.0, 170.0],
	"marais": ["Le marais", 440.0, -768.0, 210.0],
	"sequoias": ["Les séquoias géants", -709.0, -577.0, 170.0],
	"roux": ["Les bois roux", 341.0, 577.0, 120.0],
	"jungle_ouest": ["La jungle de l'ouest", -787.0, 20.0, 170.0],
	"jungle_est": ["La jungle de l'est", 774.0, -433.0, 170.0],
	"plaines": ["Les grandes plaines", -210.0, -197.0, 130.0],
	"embouchure": ["L'embouchure", -14.0, -935.0, 80.0],
	"lagon": ["Le lagon du sud", -62.0, 1098.0, 95.0],
	"aiguilles": ["Les pics de l'est", 960.0, -390.0, 110.0],
	"cap": ["Les pics du nord", -430.0, -790.0, 110.0],
}

static var _tous := {}

## Tous les lieux, avec ceux qu'on peut fouiller (voir sites.gd) : nom → [titre, x, z, rayon].
static func lieux() -> Dictionary:
	if _tous.is_empty():
		_tous = LIEUX.duplicate()
		var l := Sites.liste()
		for i in l.size():
			_tous["site_%d" % i] = [l[i][0], l[i][2], l[i][3], l[i][5] + 14.0]
	return _tous


signal decouvert(lieu: String)

var partie: Partie
var vus := {}                           # les lieux découverts
var repere := Vector3.INF               # l'endroit marqué sur la carte
var texture: ImageTexture

var _cases := PackedByteArray()
var _prochain := 0.0
var _change := false


func _ready() -> void:
	name = "Exploration"
	if _cases.is_empty():
		_cases.resize(CASES * CASES)
	texture = ImageTexture.create_from_image(image())


func image() -> Image:
	return Image.create_from_data(CASES, CASES, false, Image.FORMAT_L8, _cases)


func _process(delta: float) -> void:
	_prochain -= delta
	if _prochain > 0.0:
		return
	_prochain = 0.4
	regarde(partie.joueur.global_position)


func regarde(p: Vector3) -> void:
	# de haut, on voit plus loin
	var portee := VUE + clampf((p.y - Carte.hauteur(p.x, p.z)) * 1.6, 0.0, 170.0) + clampf((p.y - 60.0) * 0.8, 0.0, 110.0)
	var a := floori((p.x + Carte.MOITIE) / PAS)
	var b := floori((p.z + Carte.MOITIE) / PAS)
	var r := ceili(portee / PAS)
	for j in range(maxi(b - r, 0), mini(b + r, CASES - 1) + 1):
		for i in range(maxi(a - r, 0), mini(a + r, CASES - 1) + 1):
			var d := Vector2((i + 0.5) * PAS - Carte.MOITIE - p.x, (j + 0.5) * PAS - Carte.MOITIE - p.z).length()
			var v := int(255.0 * (1.0 - smoothstep(portee - 40.0, portee + 10.0, d)))
			if v > _cases[j * CASES + i]:
				_cases[j * CASES + i] = v
				_change = true
	if partie.vie.vivant:
		for nom: String in lieux():
			var l: Array = lieux()[nom]
			if not vus.has(nom) and Vector2(p.x - l[1], p.z - l[2]).length() < l[3]:
				vus[nom] = true
				decouvert.emit(nom)


func montre() -> void:
	if _change:
		_change = false
		texture.update(image())


## La part de l'île découverte, de 0 à 1 (la mer ne compte pas).
func part() -> float:
	var vu := 0.0
	var total := 0.0
	for j in CASES:
		for i in CASES:
			if Carte.hauteur((i + 0.5) * PAS - Carte.MOITIE, (j + 0.5) * PAS - Carte.MOITIE) > 0.5:
				total += 1.0
				vu += minf(_cases[j * CASES + i] / 200.0, 1.0)
	return vu / maxf(total, 1.0)


func vu_ici(x: float, z: float) -> bool:
	var i := clampi(floori((x + Carte.MOITIE) / PAS), 0, CASES - 1)
	var j := clampi(floori((z + Carte.MOITIE) / PAS), 0, CASES - 1)
	return _cases[j * CASES + i] > 90


func donnees() -> Dictionary:
	return {"cases": _cases.compress(FileAccess.COMPRESSION_ZSTD), "vus": vus.keys(), "repere": repere}


func reprend(d: Dictionary) -> void:
	if d.is_empty():
		return
	var c: PackedByteArray = d.cases.decompress(CASES * CASES, FileAccess.COMPRESSION_ZSTD)
	if c.size() == CASES * CASES:
		_cases = c
	for v: String in d.vus:
		vus[v] = true
	repere = d.repere
	texture.update(image())
