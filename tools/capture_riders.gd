extends SceneTree
## Captura de verificação visual dos ciclistas (mesma ideia do pipeline do jogo de tanques:
## o modelo procedural é renderizado e a imagem é conferida a cada mudança).
## Uso: godot --rendering-driver opengl3 -s res://tools/capture_riders.gd -- [pasta_saida]

const RiderVisual := preload("res://scripts/player/rider_visual.gd")
const Characters := preload("res://scripts/core/characters.gd")
const Toon := preload("res://scripts/core/toon_materials.gd")


## Chama o estilo só se a versão do jogo tiver estilos (versões antigas não têm).
static func _apply_style(style: String) -> void:
	var sc: Script = load("res://scripts/core/toon_materials.gd")
	for m in sc.get_script_method_list():
		if m["name"] == "set_visual_style":
			sc.call("set_visual_style", style)
			return

var _frame := 0
var _out := "user://capturas"
var _cam: Camera3D
var _shots: Array = []


func _initialize() -> void:
	var args := OS.get_cmdline_user_args()
	if args.size() > 0:
		_out = args[0]
	DirAccess.make_dir_recursive_absolute(_out)
	# Estilo: cartoon (padrão), lowpoly, quadrinhos, realista.
	var style := args[1] if args.size() > 1 else "cartoon"
	# Versões antigas do jogo não têm estilos nem kit: a captura segue sem eles.
	_apply_style(style)
	if style == "quadrinhos":
		Toon.set_style(true, Vector3(0.3, 0.55, 0.78))
	if ResourceLoader.exists("res://scripts/core/body_kit.gd"):
		load("res://scripts/core/body_kit.gd").set("detail", 9 if style == "lowpoly" else 22)
	root.size = Vector2i(1600, 900)
	var world := Node3D.new()
	root.add_child(world)
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color(0.55, 0.2, 0.18)
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(0.6, 0.45, 0.45)
	env.ambient_light_energy = 0.5
	env.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	var we := WorldEnvironment.new()
	we.environment = env
	world.add_child(we)
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-40, -35, 0)
	sun.light_color = Color(1.0, 0.8, 0.7)
	world.add_child(sun)
	var ground := MeshInstance3D.new()
	var pm := PlaneMesh.new()
	pm.size = Vector2(30, 30)
	ground.mesh = pm
	var gm := StandardMaterial3D.new()
	gm.albedo_color = Color(0.3, 0.28, 0.3)
	ground.material_override = gm
	world.add_child(ground)
	var ids := [Characters.ANDREW, Characters.LUCIENNE, Characters.RUSS, Characters.MINT]
	for i in ids.size():
		var r := RiderVisual.new()
		r.look = Characters.look(ids[i])
		r.position = Vector3((i - 1.5) * 1.1, 0, 0)
		world.add_child(r)
		r.crank_angle = 0.8 + i
	_cam = Camera3D.new()
	_cam.fov = 40
	world.add_child(_cam)
	_shots = [
		["frente", Vector3(0.6, 1.5, -4.6), Vector3(0, 0.9, 0)],
		["lado", Vector3(5.2, 1.3, -0.3), Vector3(0, 0.9, 0)],
		["rosto", Vector3(-1.45, 1.5, -1.05), Vector3(-1.65, 1.38, -0.1)],
		["rosto2", Vector3(0.75, 1.5, -1.05), Vector3(0.55, 1.38, -0.1)],
	]


func _process(_dt: float) -> bool:
	_frame += 1
	var idx := (_frame - 3) / 3
	if _frame >= 3 and (_frame - 3) % 3 == 0 and idx < _shots.size():
		var s: Array = _shots[idx]
		_cam.position = s[1]
		_cam.look_at(s[2])
	if _frame >= 5 and (_frame - 5) % 3 == 0:
		var k := (_frame - 5) / 3
		if k < _shots.size():
			root.get_texture().get_image().save_png("%s/%s.png" % [_out, _shots[k][0]])
		else:
			return true
	return false
