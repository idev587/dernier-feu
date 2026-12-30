class_name Fluidite
extends Node
## Garde le jeu fluide : si l'image descend sous 48 par seconde pendant quelques secondes, on allège un peu le rendu.
## On ne remonte pas tout seul (sinon ça clignoterait) ; chaque nouvelle version du jeu repart au plus beau.
## user://fluidite.txt garde les mesures, pour savoir comment le jeu tourne vraiment sur ce PC.

const DUREE := 2.5                      # une mesure toutes les 2,5 secondes
const TROP_LENT := 48.0

static var actif := true                # les essais sans carte graphique le coupent

var niveau := 0
var _images := 0
var _debut := 0
var _lentes := 0
var _mesures := 0


func _ready() -> void:
	name = "Fluidite"
	process_mode = Node.PROCESS_MODE_ALWAYS
	var c := ConfigFile.new()
	if c.load("user://fluidite.cfg") == OK and c.get_value("jeu", "version", "") == version():
		niveau = c.get_value("jeu", "niveau", 0)
	applique()
	RenderingServer.viewport_set_measure_render_time(get_viewport().get_viewport_rid(), true)
	# les premières secondes ne comptent pas : tout s'installe
	await get_tree().create_timer(5.0).timeout
	_debut = Time.get_ticks_usec()
	_images = 0


func _process(_delta: float) -> void:
	if not actif or _debut == 0:
		return
	if get_tree().paused or not get_window().has_focus():
		_debut = Time.get_ticks_usec()
		_images = 0
		return
	_images += 1
	var t := (Time.get_ticks_usec() - _debut) / 1e6
	if t < DUREE:
		return
	var par_seconde := _images / t
	_debut = Time.get_ticks_usec()
	_images = 0
	note(par_seconde)
	_lentes = _lentes + 1 if par_seconde < TROP_LENT else 0
	if _lentes >= 2 and niveau < 3:
		_lentes = 0
		niveau += 1
		applique()
		var c := ConfigFile.new()
		c.set_value("jeu", "version", version())
		c.set_value("jeu", "niveau", niveau)
		c.save("user://fluidite.cfg")


func applique() -> void:
	var ecran := get_viewport()
	ecran.scaling_3d_mode = Viewport.SCALING_3D_MODE_BILINEAR if niveau == 0 else Viewport.SCALING_3D_MODE_FSR
	ecran.scaling_3d_scale = [1.0, 0.90, 0.80, 0.70][niveau]
	if niveau >= 1:
		ecran.msaa_3d = Viewport.MSAA_2X
	if niveau >= 2:
		var air := get_parent().get_node_or_null("Ciel") as WorldEnvironment
		if air:
			air.environment.volumetric_fog_enabled = false        # plus de rayons de soleil dans la forêt
		var soleil := get_parent().get_node_or_null("Soleil") as DirectionalLight3D
		if soleil:
			soleil.directional_shadow_max_distance = 65.0


func version() -> String:
	return str(ProjectSettings.get_setting("application/config/version", ""))


## Une ligne toutes les 12 mesures (30 secondes), au plus 200 lignes par partie.
func note(par_seconde: float) -> void:
	_mesures += 1
	if _mesures % 12 != 1 or _mesures > 2400:
		return
	var nouveau := not FileAccess.file_exists("user://fluidite.txt") or _mesures == 1
	var f := FileAccess.open("user://fluidite.txt", FileAccess.WRITE if nouveau else FileAccess.READ_WRITE)
	if f == null:
		return
	f.seek_end()
	if nouveau:
		f.store_line("version %s, %s, écran %s" % [version(), RenderingServer.get_video_adapter_name(), get_window().size])
	var ecran := get_viewport().get_viewport_rid()
	var ici := get_viewport().get_camera_3d().global_position
	f.store_line("%s  %d images par seconde, niveau %d, carte graphique %.1f ms, processeur %.1f ms, %d dessins, %.1f M triangles, place %d %d" % [Time.get_time_string_from_system(), par_seconde, niveau,
		RenderingServer.viewport_get_measured_render_time_gpu(ecran), RenderingServer.viewport_get_measured_render_time_cpu(ecran) + RenderingServer.get_frame_setup_time_cpu(),
		Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME), Performance.get_monitor(Performance.RENDER_TOTAL_PRIMITIVES_IN_FRAME) / 1e6, ici.x, ici.z])
	f.close()
