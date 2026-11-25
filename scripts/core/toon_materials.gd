extends RefCounted
## Fábrica (com cache) de materiais Cel Shading com contorno de quadrinho.

const TOON: Shader = preload("res://shaders/toon.gdshader")
const OUTLINE: Shader = preload("res://shaders/outline.gdshader")
const UNLIT_VC: Shader = preload("res://shaders/unlit_vc.gdshader")
const TOON_V2: Shader = preload("res://shaders/toon_v2.gdshader")
const OUTLINE_V2: Shader = preload("res://shaders/outline_v2.gdshader")

enum Outline { NONE, SMOOTH, BOX, CUSTOM }

static var _cache: Dictionary = {}
## Protótipo visual v2 (retícula, hachura, contorno variável, brilho). Definir antes de montar a cena.
static var style_v2: bool = false
static var sun_dir: Vector3 = Vector3(0.3, 0.55, 0.78)


static func set_style(v2: bool, sun_direction: Vector3) -> void:
	if v2 != style_v2:
		_cache.clear()
	style_v2 = v2
	sun_dir = sun_direction.normalized()


## SMOOTH: expande pela normal (cilindros, esferas). BOX: caixas centradas.
## CUSTOM: direção em CUSTOM0 (malhas agrupadas pelo MeshBatcher).
static func make(color: Color, outline: Outline = Outline.SMOOTH, width: float = 0.02,
		vertex_color: bool = false) -> ShaderMaterial:
	var key := "%s|%d|%.3f|%s|%s" % [color.to_html(), outline, width, vertex_color, style_v2]
	if _cache.has(key):
		return _cache[key]
	var mat := ShaderMaterial.new()
	mat.shader = TOON_V2 if style_v2 else TOON
	if style_v2:
		mat.set_shader_parameter("sun_dir", sun_dir)
	mat.set_shader_parameter("albedo", color)
	mat.set_shader_parameter("use_vertex_color", vertex_color)
	if outline != Outline.NONE:
		var o := ShaderMaterial.new()
		o.shader = OUTLINE_V2 if style_v2 else OUTLINE
		o.set_shader_parameter("width", width)
		o.set_shader_parameter("mode", outline - 1)
		mat.next_pass = o
	_cache[key] = mat
	return mat


static func unlit_vertex_color() -> ShaderMaterial:
	if _cache.has("unlit_vc"):
		return _cache["unlit_vc"]
	var mat := ShaderMaterial.new()
	mat.shader = UNLIT_VC
	if style_v2:
		mat.set_shader_parameter("energy", 2.6) # janelas e faróis "estouram" no brilho
	_cache["unlit_vc"] = mat
	return mat
