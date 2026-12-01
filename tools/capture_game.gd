extends SceneTree
## Captura de verificação do jogo de verdade: carrega a cena principal, pedala sozinho e salva
## quadros em momentos fixos (largada, meio da reta, curva). Mesmo princípio do pipeline do jogo
## de tanques: toda mudança visual é conferida em imagens tiradas do próprio motor.
## Uso: godot --rendering-driver opengl3 -s res://tools/capture_game.gd -- pasta_saida [estilo]

const Toon := preload("res://scripts/core/toon_materials.gd")


## Chama o estilo só se a versão do jogo tiver estilos (versões antigas não têm).
static func _apply_style(style: String) -> void:
	var sc: Script = load("res://scripts/core/toon_materials.gd")
	for m in sc.get_script_method_list():
		if m["name"] == "set_visual_style":
			sc.call("set_visual_style", style)
			return

## Quadros (a 60 qps) em que a imagem é salva.
const SHOTS := {60: "jogo_largada", 420: "jogo_corrida", 720: "jogo_corrida2"}
const LAST := 720

var _frame := 0
var _out := "user://capturas"


func _initialize() -> void:
	var args := OS.get_cmdline_user_args()
	if args.size() > 0:
		_out = args[0]
	if args.size() > 1:
		_apply_style(args[1])
	DirAccess.make_dir_recursive_absolute(_out)
	root.size = Vector2i(1600, 900)
	var main: Node = load("res://scenes/main.tscn").instantiate()
	main.set("show_menu", false)
	root.add_child(main)


func _process(_dt: float) -> bool:
	_frame += 1
	if _frame == 240:
		Input.action_press("pedalar")
	if _frame == 520:
		Input.action_press("direita")
	if _frame == 560:
		Input.action_release("direita")
	if SHOTS.has(_frame):
		root.get_texture().get_image().save_png("%s/%s.png" % [_out, SHOTS[_frame]])
	return _frame >= LAST
