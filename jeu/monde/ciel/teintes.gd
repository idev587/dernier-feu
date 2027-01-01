class_name Teintes
extends CanvasLayer
## La touche finale de l'image, réglée sur de vraies captures d'ARK : des noirs profonds, des verts olive,
## des couleurs un peu éteintes, une image nette, et des bords assombris.

const PAS := 33                         # finesse du tableau des couleurs


func _init() -> void:
	name = "Teintes"
	layer = -1                          # sous l'interface
	var r := ColorRect.new()
	r.set_anchors_preset(Control.PRESET_FULL_RECT)
	r.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var m := ShaderMaterial.new()
	m.shader = preload("res://monde/ciel/finition.gdshader")
	r.material = m
	add_child(r)


## Le tableau que le moteur consulte pour chaque point de l'image : couleur d'avant → couleur d'après.
static func table() -> ImageTexture3D:
	var images: Array[Image] = []
	for b in PAS:
		var d := PackedByteArray()
		d.resize(PAS * PAS * 3)
		for v in PAS:
			for r in PAS:
				var c := regle(Vector3(r + 0.5, v + 0.5, b + 0.5) / PAS)
				var k := (v * PAS + r) * 3
				d[k] = int(clampf(c.x, 0, 1) * 255.0 + 0.5)
				d[k + 1] = int(clampf(c.y, 0, 1) * 255.0 + 0.5)
				d[k + 2] = int(clampf(c.z, 0, 1) * 255.0 + 0.5)
		images.append(Image.create_from_data(PAS, PAS, false, Image.FORMAT_RGB8, d))
	var t := ImageTexture3D.new()
	t.create(Image.FORMAT_RGB8, PAS, PAS, PAS, false, images)
	return t


## La même recette que atelier/outils/teintes.py, qui sert à la régler sur des captures.
static func regle(c: Vector3) -> Vector3:
	var l := c.dot(Vector3(0.299, 0.587, 0.114))
	# le vert vif et le turquoise deviennent olive et gris-bleu
	var vert := clampf((c.y - maxf(c.x, c.z)) * 9.0, 0.0, 1.0)
	c.x += vert * (c.y - c.x) * 0.66
	c.z -= vert * maxf(c.z - c.x * 0.45, 0.0) * 0.45
	c.y -= vert * (c.y - l) * 0.20
	var cyan := clampf((minf(c.y, c.z) - c.x) * 4.0, 0.0, 1.0) * clampf(1.0 - absf(c.y - c.z) * 5.0, 0.0, 1.0)
	c = c.lerp(Vector3(l, l * 1.03, l * 1.06), cyan * 0.35)
	# un peu moins de couleur, surtout dans l'ombre
	c = Vector3(l, l, l).lerp(c, lerpf(0.98, 0.94, smoothstep(0.05, 0.55, l)))
	# les feuilles en plein soleil : un vert de feuille, pas un jaune citron
	l = c.dot(Vector3(0.299, 0.587, 0.114))
	var feuille := clampf((c.y - c.z) * 3.0, 0.0, 1.0) * clampf((c.y - c.x) * 9.0 + 0.35, 0.0, 1.0)
	var haut := smoothstep(0.30, 0.65, l)
	c.x -= feuille * (c.x - c.z) * 0.13
	c.y -= feuille * (c.y - l) * 0.10 * (1.0 + haut)
	c = c.lerp(Vector3(l, l, l), feuille * haut * 0.20)
	# une ombre à peine bleutée, une lumière à peine dorée : comme au cinéma
	var sombre := clampf(1.0 - l / 0.35, 0.0, 1.0) * smoothstep(0.0, 0.06, l)
	c += Vector3(-0.010, 0.0, 0.015) * sombre + Vector3(0.012, 0.002, -0.014) * haut
	# contraste : les ombres plongent, les lumières restent
	return Vector3(courbe(c.x), courbe(c.y), courbe(c.z)) * Vector3(1.0, 0.995, 0.975)


static func courbe(x: float) -> float:
	x = clampf(x, 0.0, 1.0)
	return lerpf(pow(x, 1.12), x * x * (3.0 - 2.0 * x), 0.42)
