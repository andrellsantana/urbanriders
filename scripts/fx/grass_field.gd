extends MultiMeshInstance3D
## Protótipo v3: campo de grama com dezenas de milhares de folhas instanciadas, que acompanha a câmera.
## O arranjo se repete a cada ladrilho de TILE metros, e o campo anda em passos de TILE: nada "pula".

const SHADER: Shader = preload("res://shaders/grass_blade.gdshader")
const TILE := 2.0
const RADIUS := 26.0
const PER_TILE := 60 ## folhas por ladrilho (~15 por m²)

var target: Node3D
var _mat: ShaderMaterial


func setup(follow: Node3D) -> void:
	target = follow
	var blade := _blade_mesh()
	var tiles := int(ceil(RADIUS * 2.0 / TILE))
	var rng := RandomNumberGenerator.new()
	rng.seed = 77
	var local: Array[Vector2] = []
	for i in PER_TILE:
		local.append(Vector2(rng.randf(), rng.randf()) * TILE)
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.instance_count = tiles * tiles * PER_TILE
	mm.mesh = blade
	var k := 0
	for tx in tiles:
		for tz in tiles:
			for i in PER_TILE:
				var lp := local[i]
				var pos := Vector3((tx - tiles / 2) * TILE + lp.x, 0.0, (tz - tiles / 2) * TILE + lp.y)
				var rot := Basis(Vector3.UP, fposmod(lp.x * 13.7 + lp.y * 7.3, TAU))
				mm.set_instance_transform(k, Transform3D(rot, pos))
				k += 1
	multimesh = mm
	_mat = ShaderMaterial.new()
	_mat.shader = SHADER
	_mat.set_shader_parameter("radius", RADIUS)
	material_override = _mat
	cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	custom_aabb = AABB(Vector3(-RADIUS - 4, -1, -RADIUS - 4), Vector3(RADIUS * 2 + 8, 3, RADIUS * 2 + 8))


## Folha: tira afinando até a ponta, levemente curva (y vai de 0 a 1; a altura real vem do shader).
static func _blade_mesh() -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var w := 0.05
	var pts := [Vector3(-w, 0, 0), Vector3(w, 0, 0), Vector3(-w * 0.7, 0.45, 0.02), Vector3(w * 0.7, 0.45, 0.02),
		Vector3(-w * 0.35, 0.8, 0.06), Vector3(w * 0.35, 0.8, 0.06), Vector3(0, 1.0, 0.11)]
	var tris := [[0, 2, 1], [1, 2, 3], [2, 4, 3], [3, 4, 5], [4, 6, 5]]
	for t: Array in tris:
		for idx: int in t:
			st.set_normal(Vector3(0, 0.3, -1).normalized())
			st.add_vertex(pts[idx])
	return st.commit()


func _process(_dt: float) -> void:
	if target == null:
		return
	var p := target.global_position
	global_position = Vector3(snappedf(p.x, TILE), 0.0, snappedf(p.z, TILE))
	_mat.set_shader_parameter("field_center", p)
