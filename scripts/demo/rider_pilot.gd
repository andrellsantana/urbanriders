extends RefCounted
## Modelo procedural para a câmera traseira do piloto. Sem dependências de física.

const NAVY := Color("192d50")
const IVORY := Color("fff0cf")
const DENIM := Color("385476")
const SKIN := Color("d68e62")
const LEATHER := Color("69381d")
const CANVAS := Color("a05e32")
const BRASS := Color("dbab64")

var paint := _material(Color("d31d16"), 0.28, 0.36)
var chrome := _material(Color("cad3da"), 0.26, 0.82)
var rubber := _material(Color("22222a"), 0.84)
var _fabric := _material(Color.WHITE, 0.81)
var _leather := _material(Color.WHITE, 0.58)
var _hair := _material(Color.WHITE, 0.47)
var _vertices := PackedVector3Array()
var _colors := PackedColorArray()
var _indices := PackedInt32Array()


func _material(color: Color, roughness: float, metal: float = 0.0) -> StandardMaterial3D:
	var mat := StandardMaterial3D.new()
	mat.albedo_color = color
	mat.roughness = roughness
	mat.metallic = metal
	return mat


## Cada seção contém altura, dois raios e o recuo no eixo Z.
## O expoente controla a transição entre seção elíptica e retangular arredondada.
func _loft(xf: Transform3D, tint: Color, sections: Array[Vector4], exponent: float = 1.0, count: int = 16) -> void:
	var first := _vertices.size()
	for j in sections.size():
		var section := sections[j]
		for i in count:
			var a := TAU * i / count
			var x := signf(cos(a)) * pow(absf(cos(a)), exponent) * section.y
			var z := signf(sin(a)) * pow(absf(sin(a)), exponent) * section.z
			_vertices.append(xf * Vector3(x, section.x, z + section.w))
			_colors.append(tint)
			if j > 0:
				var p := first + (j - 1) * count + i
				var q := first + (j - 1) * count + (i + 1) % count
				_indices.append_array([p, q, p + count, q, q + count, p + count])
	# Tampas independentes para não arredondar a borda de cada barra.
	for end in [false, true]:
		var start := first + ((sections.size() - 1) * count if end else 0)
		var cap := _vertices.size()
		for i in count:
			_vertices.append(_vertices[start + i])
			_colors.append(tint)
		for i in range(1, count - 1):
			if end:
				_indices.append_array([cap, cap + i, cap + i + 1])
			else:
				_indices.append_array([cap, cap + i + 1, cap + i])


func _piece(xf: Transform3D, size: Vector3, color: Color, exponent: float = 0.4) -> void:
	var r := size * 0.5
	_loft(xf, color, [
		Vector4(-r.y, r.x * 0.85, r.z * 0.85, 0),
		Vector4(-r.y * 0.78, r.x, r.z, 0),
		Vector4(r.y * 0.78, r.x, r.z, 0),
		Vector4(r.y, r.x * 0.85, r.z * 0.85, 0)], exponent)


## Uma malha por material e por grupo de movimento. Normais calculadas uma só vez.
func _finish(parent: Node3D, label: String, mat: StandardMaterial3D) -> MeshInstance3D:
	var normals := PackedVector3Array()
	normals.resize(_vertices.size())
	for i in range(0, _indices.size(), 3):
		var a := _indices[i]
		var b := _indices[i + 1]
		var c := _indices[i + 2]
		var n := (_vertices[c] - _vertices[a]).cross(_vertices[b] - _vertices[a]).normalized()
		normals[a] += n
		normals[b] += n
		normals[c] += n
	for i in normals.size():
		normals[i] = normals[i].normalized()
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = _vertices
	arrays[Mesh.ARRAY_COLOR] = _colors
	arrays[Mesh.ARRAY_NORMAL] = normals
	arrays[Mesh.ARRAY_INDEX] = _indices
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	mat.vertex_color_use_as_albedo = true
	mat.vertex_color_is_srgb = true
	mesh.surface_set_material(0, mat)
	_vertices = PackedVector3Array()
	_indices = PackedInt32Array()
	_colors = PackedColorArray()
	var instance := MeshInstance3D.new()
	instance.name = label
	instance.mesh = mesh
	parent.add_child(instance)
	return instance


func finish_bike(rear: Node3D, front: Node3D, fork: Node3D, crank: Node3D) -> void:
	var frame := rear.get_parent() as Node3D
	for group: Node3D in [rear, front, fork, crank, frame]:
		for material: Material in [paint, chrome, rubber]:
			var batch := SurfaceTool.new()
			batch.begin(Mesh.PRIMITIVE_TRIANGLES)
			var count := 0
			for part in group.get_children():
				if part is MeshInstance3D and part.material_override == material:
					batch.append_from(part.mesh, 0, part.transform)
					part.free()
					count += 1
			if count:
				var merged := MeshInstance3D.new()
				merged.mesh = batch.commit()
				merged.material_override = material
				merged.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF if material == chrome else GeometryInstance3D.SHADOW_CASTING_SETTING_ON
				group.add_child(merged)
	var saddle := Transform3D(Basis.IDENTITY, Vector3(0, 0.8, 0.33))
	_piece(saddle, Vector3(0.145, 0.058, 0.26), Color("251d1d"), 0.79)
	_piece(saddle.translated_local(Vector3(0, -0.011, 0.13)), Vector3(0.078, 0.027, 0.012), Color("f13326"))
	for side: float in [-1.0, 1.0]:
		var peg := Transform3D(Basis(Vector3.BACK, PI / 2), rear.position + Vector3(side * 0.099, 0, 0))
		_piece(peg, Vector3(0.041, 0.093, 0.041), Color("303239"), 1.0)
		_piece(peg.translated_local(Vector3(0, -side * 0.038, 0)), Vector3(0.043, 0.007, 0.043), Color("bd3527"), 1.0)
	_finish(frame, "SelimEPedaleiras", _leather)


func build_rider(parent: Node3D, legs: Array[Dictionary], hip: Vector3) -> void:
	var shoulder := Vector3(0, 1.28, -0.06)
	var up := (shoulder - hip).normalized()
	var back := Vector3.RIGHT.cross(up)
	var trunk := Transform3D(Basis(Vector3.RIGHT, up, back), hip)
	_piece(Transform3D(Basis.IDENTITY, hip), Vector3(0.34, 0.16, 0.245), DENIM, 0.9)
	_loft(trunk, NAVY, [
		Vector4(0.018, 0.15, 0.124, 0), Vector4(0.06, 0.16, 0.125, 0),
		Vector4(0.087, 0.177, 0.141, 0), Vector4(0.11, 0.166, 0.127, 0),
		Vector4(0.13, 0.172, 0.13, 0), Vector4(0.22, 0.154, 0.11, 0),
		Vector4(0.4, 0.177, 0.12, 0), Vector4(0.49, 0.188, 0.118, 0),
		Vector4(0.545, 0.168, 0.101, 0), Vector4(0.58, 0.095, 0.079, 0)], 0.81)
	_piece(trunk.translated_local(Vector3(0, 0.584, 0.031)), Vector3(0.226, 0.082, 0.2), NAVY, 1.0)
	for side: float in [-1.0, 1.0]:
		_sleeve(side, shoulder)
	_finish(parent, "Jaqueta", _fabric)
	_backpack(trunk.translated_local(Vector3(0, 0.312, 0.17)))
	_finish(parent, "Mochila", _leather)
	_head(parent)
	_legs(parent, legs)


func _sleeve(side: float, shoulder: Vector3) -> void:
	var grip := Vector3(side * 0.27, 0.96, -0.41)
	var start := shoulder + Vector3(side * 0.164, -0.042, 0)
	var down := (grip - start).normalized()
	var outer := down.cross(Vector3.FORWARD).normalized()
	var arm := Transform3D(Basis(outer, down, outer.cross(down)), start)
	var length := grip.distance_to(start)
	var profile: Array[Vector4] = [
		Vector4(-0.053, 0.032, 0.034, 0), Vector4(-0.024, 0.069, 0.069, 0),
		Vector4(0.04, 0.079, 0.08, 0), Vector4(0.148, 0.068, 0.064, 0),
		Vector4(0.182, 0.071, 0.07, 0), Vector4(0.2, 0.064, 0.062, 0),
		Vector4(0.228, 0.073, 0.068, 0), Vector4(0.257, 0.065, 0.062, 0),
		Vector4(length - 0.1, 0.055, 0.055, 0), Vector4(length - 0.073, 0.061, 0.06, 0),
		Vector4(length - 0.058, 0.044, 0.045, 0), Vector4(length - 0.016, 0.041, 0.042, 0)]
	_loft(arm, NAVY, profile)
	for offset: float in [0.25, 0.68]:
		var stripe: Array[Vector4] = []
		for j in profile.size() - 2:
			var p := profile[j]
			stripe.append(Vector4(p.x, 0.011, 0.011, p.y - 0.004))
		_loft(arm.rotated_local(Vector3.UP, side * (PI / 2.0 - offset)), IVORY, stripe, 1.0, 8)
	_piece(Transform3D(Basis.IDENTITY, grip), Vector3(0.086, 0.078, 0.09), SKIN, 0.89)


func _backpack(bag: Transform3D) -> void:
	_loft(bag, CANVAS, [
		Vector4(-0.195, 0.122, 0.058, 0), Vector4(-0.18, 0.149, 0.081, 0),
		Vector4(-0.126, 0.155, 0.086, 0), Vector4(0.097, 0.144, 0.074, 0),
		Vector4(0.148, 0.136, 0.072, 0), Vector4(0.182, 0.11, 0.059, 0),
		Vector4(0.196, 0.069, 0.037, 0)], 0.49)
	_piece(bag.translated_local(Vector3(0, -0.16, 0)), Vector3(0.316, 0.076, 0.177), LEATHER)
	_piece(bag.translated_local(Vector3(0, -0.069, 0.081)), Vector3(0.252, 0.146, 0.063), Color("8d4a24"))
	_piece(bag.translated_local(Vector3(0, -0.021, 0.107)), Vector3(0.237, 0.013, 0.016), LEATHER)
	_loft(bag, Color("ba7541"), [
		Vector4(0.015, 0.113, 0.023, 0.073), Vector4(0.038, 0.149, 0.034, 0.059),
		Vector4(0.137, 0.145, 0.064, 0.025), Vector4(0.171, 0.126, 0.054, 0.018),
		Vector4(0.194, 0.089, 0.042, 0.01)], 0.4)
	for side: float in [-1.0, 1.0]:
		var strap := bag.translated_local(Vector3(side * 0.084, 0, 0))
		_loft(strap, LEATHER, [
			Vector4(-0.066, 0.013, 0.005, 0.113), Vector4(0.043, 0.014, 0.007, 0.097),
			Vector4(0.144, 0.014, 0.006, 0.089), Vector4(0.18, 0.014, 0.006, 0.063),
			Vector4(0.195, 0.014, 0.007, 0.028)], 0.33)
		_piece(strap.translated_local(Vector3(0, 0, 0.109)), Vector3(0.039, 0.032, 0.009), BRASS)
		_piece(strap.translated_local(Vector3(0, 0, 0.115)), Vector3(0.026, 0.019, 0.007), LEATHER)
		_piece(bag.translated_local(Vector3(side * 0.128, 0.195, -0.122)).rotated_local(Vector3.RIGHT, -0.38), Vector3(0.041, 0.142, 0.047), LEATHER)


func _head(parent: Node3D) -> void:
	var head := Transform3D(Basis.IDENTITY, Vector3(0, 1.454, -0.132))
	_piece(head.translated_local(Vector3(0, -0.108, 0.038)), Vector3(0.113, 0.167, 0.128), SKIN, 1.0)
	_loft(head, SKIN, [
		Vector4(-0.126, 0.04, 0.058, -0.044), Vector4(-0.107, 0.078, 0.09, -0.021),
		Vector4(-0.046, 0.111, 0.114, 0), Vector4(0.062, 0.112, 0.113, 0),
		Vector4(0.105, 0.082, 0.088, 0)])
	for side: float in [-1.0, 1.0]:
		_piece(head.translated_local(Vector3(side * 0.112, -0.034, 0)), Vector3(0.036, 0.059, 0.045), SKIN, 1.0)
	_finish(parent, "Cabeca", _leather)
	_loft(head, Color("321c16"), [
		Vector4(-0.095, 0.102, 0.067, 0.067), Vector4(-0.03, 0.13, 0.105, 0.048),
		Vector4(0.047, 0.14, 0.142, 0.022), Vector4(0.105, 0.115, 0.122, 0.019),
		Vector4(0.141, 0.07, 0.083, 0.021), Vector4(0.157, 0.025, 0.029, 0.021)])
	for i in 22:
		var angle := i * TAU / 22.0
		var curl := head.rotated_local(Vector3.UP, angle).rotated_local(Vector3.BACK, 0.105 * sin(i * 1.83))
		var tip := -0.124 + 0.18 * smoothstep(0.1, 0.99, -cos(angle)) + 0.014 * sin(i * 4.21)
		var tint := Color("301910").lerp(Color("57301c"), (sin(i * 2.3) + 1.0) * 0.42)
		_loft(curl, tint, [
			Vector4(tip, 0.003, 0.003, 0.157), Vector4(tip + 0.018, 0.022, 0.011, 0.133),
			Vector4(lerpf(tip, 0.118, 0.43), 0.032, 0.022, 0.129),
			Vector4(lerpf(tip, 0.118, 0.7), 0.031, 0.027, 0.137),
			Vector4(0.118, 0.029, 0.025, 0.103), Vector4(0.147, 0.021, 0.017, 0.068),
			Vector4(0.158, 0.008, 0.01, 0.018)], 1.0, 9)
	_finish(parent, "Ondas", _hair)


## A haste de cada osso mede 1 no eixo Y, como espera RiderVisual.place_tube.
func _legs(parent: Node3D, legs: Array[Dictionary]) -> void:
	var xf := Transform3D.IDENTITY
	for side: float in [1.0, -1.0]:
		_loft(xf, DENIM, [
			Vector4(-0.61, 0.045, 0.052, 0), Vector4(-0.5, 0.082, 0.096, 0),
			Vector4(-0.22, 0.084, 0.088, 0), Vector4(0.32, 0.064, 0.066, 0),
			Vector4(0.49, 0.066, 0.067, 0), Vector4(0.605, 0.04, 0.042, 0)])
		var thigh := _finish(parent, "Coxa", _fabric)
		_loft(xf, DENIM, [
			Vector4(-0.58, 0.046, 0.048, 0), Vector4(-0.45, 0.063, 0.064, 0),
			Vector4(-0.37, 0.057, 0.06, 0), Vector4(-0.3, 0.065, 0.066, 0),
			Vector4(-0.1, 0.066, 0.07, 0), Vector4(0.206, 0.055, 0.054, 0),
			Vector4(0.27, 0.061, 0.061, 0), Vector4(0.31, 0.052, 0.057, 0),
			Vector4(0.47, 0.046, 0.046, 0)])
		var shin := _finish(parent, "Canela", _fabric)
		_piece(xf, Vector3(0.132, 1, 0.134), Color("7791a8"), 0.9)
		var cuff := _finish(parent, "Barra", _fabric)
		_piece(xf.translated_local(Vector3(0, -0.036, 0)), Vector3(0.106, 0.025, 0.233), Color("c9bcaa"), 0.73)
		_loft(xf, IVORY, [
			Vector4(-0.03, 0.052, 0.114, 0), Vector4(0.005, 0.052, 0.111, 0),
			Vector4(0.022, 0.048, 0.087, 0.02), Vector4(0.059, 0.046, 0.055, 0.046)], 0.74)
		_piece(xf.translated_local(Vector3(0, 0.022, 0.105)), Vector3(0.054, 0.026, 0.012), NAVY)
		var shoe := _finish(parent, "Tenis", _leather)
		legs.append({"side": side, "thigh": thigh, "shin": shin, "cuff": cuff, "shoe": shoe})
