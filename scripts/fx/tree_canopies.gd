extends MultiMeshInstance3D
## Protótipo v3: copas de outono feitas de cartões de folhas (uma única malha instanciada para todas as árvores).

const SHADER: Shader = preload("res://shaders/leaf_card.gdshader")
const AUTUMN: Array[Color] = [Color(0.78, 0.26, 0.05), Color(0.86, 0.45, 0.08), Color(0.6, 0.12, 0.06),
	Color(0.72, 0.55, 0.12), Color(0.45, 0.3, 0.08)]


## trees: [{"pos": Vector3 (base do tronco), "scale": float}]
func build(trees: Array[Dictionary]) -> int:
	var rng := RandomNumberGenerator.new()
	rng.seed = 4242
	var cards: Array[Dictionary] = []
	for t in trees:
		var s: float = t["scale"]
		var center: Vector3 = (t["pos"] as Vector3) + Vector3(0, 3.0 * s + 1.4 * s, 0)
		var radius := Vector3(2.4, 1.9, 2.4) * s
		var col: Color = AUTUMN[rng.randi() % AUTUMN.size()]
		var n := int(70 * s * s)
		for i in n:
			var dir := Vector3(rng.randf_range(-1, 1), rng.randf_range(-0.6, 1), rng.randf_range(-1, 1)).normalized()
			var depth := pow(rng.randf(), 0.5)
			var pos := center + dir * radius * depth
			var tint := col.lerp(AUTUMN[rng.randi() % AUTUMN.size()], 0.25 * rng.randf())
			tint.a = 1.0 - depth
			cards.append({"pos": pos, "size": rng.randf_range(0.9, 1.4) * s, "n": dir, "col": tint, "seed": rng.randf()})
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_colors = true
	mm.use_custom_data = true
	var q := QuadMesh.new()
	q.size = Vector2.ONE
	mm.mesh = q
	mm.instance_count = cards.size()
	for i in cards.size():
		var c: Dictionary = cards[i]
		var sz: float = c["size"]
		mm.set_instance_transform(i, Transform3D(Basis.IDENTITY.scaled(Vector3(sz, sz, sz)), c["pos"]))
		mm.set_instance_color(i, c["col"])
		var nn: Vector3 = c["n"]
		mm.set_instance_custom_data(i, Color(nn.x, nn.y, nn.z, c["seed"]))
	multimesh = mm
	var mat := ShaderMaterial.new()
	mat.shader = SHADER
	material_override = mat
	cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
	return cards.size()
