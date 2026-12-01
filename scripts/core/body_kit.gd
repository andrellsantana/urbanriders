extends RefCounted
## Kit de peças do corpo, geradas em código (mesma técnica do jogo de tanques: um "kit" compartilhado
## de peças procedurais que todos os modelos reutilizam). Usado pelos ciclistas e, no futuro,
## por figurantes e pela garagem. Nada aqui depende da bicicleta.
##
## Convenções: frente = -Z, direita = +X, cima = +Y. Tamanhos em metros.

const Toon := preload("res://scripts/core/toon_materials.gd")
const MeshMerge := preload("res://scripts/core/mesh_merge.gd")

## Segmentos ao redor de cada peça. Alto = superfícies lisas (estilo cartoon).
static var detail: int = 22


# ------------------------------------------------------------------ primitivas

static func mesh(m: Mesh, mat: Material, parent: Node3D, pos: Vector3 = Vector3.ZERO) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.mesh = m
	mi.material_override = mat
	mi.position = pos
	parent.add_child(mi)
	return mi


static func _no_small_shadow(mi: MeshInstance3D, size: float) -> void:
	if size < 0.1:
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF


static func sphere(parent: Node3D, r: float, mat: Material, pos: Vector3) -> MeshInstance3D:
	return ellipsoid(parent, Vector3(r, r, r), mat, pos)


## Esfera achatada/alongada (raios por eixo), opcionalmente inclinada no eixo X.
static func ellipsoid(parent: Node3D, r: Vector3, mat: Material, pos: Vector3, tilt_x: float = 0.0) -> MeshInstance3D:
	var m := SphereMesh.new()
	m.radius = 1.0
	m.height = 2.0
	m.radial_segments = detail
	m.rings = maxi(5, detail / 2)
	var mi := mesh(m, mat, parent, pos)
	mi.basis = Basis(Vector3.RIGHT, tilt_x) * Basis.from_scale(r)
	_no_small_shadow(mi, maxf(r.x, maxf(r.y, r.z)))
	return mi


## Segmento afunilado: raio r_a na ponta a, r_b na ponta b.
static func limb(parent: Node3D, a: Vector3, b: Vector3, r_a: float, r_b: float, mat: Material) -> MeshInstance3D:
	var m := CylinderMesh.new()
	m.bottom_radius = r_a
	m.top_radius = r_b
	m.height = 1.0
	m.radial_segments = maxi(8, detail - 1)
	m.rings = 1
	var mi := mesh(m, mat, parent)
	place_tube(mi, a, b)
	_no_small_shadow(mi, maxf(r_a, r_b) * 1.6)
	return mi


## Posiciona uma peça de altura 1 (eixo Y de -0,5 a 0,5) entre os pontos a e b.
static func place_tube(mi: Node3D, a: Vector3, b: Vector3) -> void:
	var d := b - a
	var l := d.length()
	if l < 0.0001:
		return
	var y := d / l
	var ref := Vector3.FORWARD if absf(y.dot(Vector3.FORWARD)) < 0.95 else Vector3.RIGHT
	var x := y.cross(ref).normalized()
	var z := x.cross(y)
	mi.transform = Transform3D(Basis(x, y * l, z), (a + b) * 0.5)


## Malha contínua ("pele") ao longo de um caminho: cada ponto tem seção elíptica (rx, rz).
## As pontas fecham em calota arredondada. Eixo X da seção = lado do corpo.
static func loft_mesh(path: Array, radii: Array, segs: int = 0) -> ArrayMesh:
	if segs <= 0:
		segs = detail
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var n := path.size()
	var rings: Array = []
	for i in n:
		var p: Vector3 = path[i]
		var dir: Vector3
		if i == 0:
			dir = (path[1] as Vector3) - p
		elif i == n - 1:
			dir = p - (path[n - 2] as Vector3)
		else:
			dir = (path[i + 1] as Vector3) - (path[i - 1] as Vector3)
		dir = dir.normalized()
		var x := Vector3.RIGHT - dir * Vector3.RIGHT.dot(dir)
		if x.length() < 0.01:
			x = Vector3.FORWARD
		x = x.normalized()
		var z := x.cross(dir).normalized()
		var r: Vector2 = radii[i]
		var ring: Array = []
		for k in segs:
			var a := TAU * k / segs
			ring.append(p + x * cos(a) * r.x + z * sin(a) * r.y)
		rings.append(ring)
	for i in n - 1:
		for k in segs:
			var k2 := (k + 1) % segs
			var a: Vector3 = rings[i][k]
			var b: Vector3 = rings[i][k2]
			var c: Vector3 = rings[i + 1][k]
			var d: Vector3 = rings[i + 1][k2]
			st.add_vertex(a); st.add_vertex(b); st.add_vertex(c)
			st.add_vertex(b); st.add_vertex(d); st.add_vertex(c)
	for end in [0, n - 1]:
		var p: Vector3 = path[end]
		var other: Vector3 = path[1] if end == 0 else path[n - 2]
		var out := (p - other).normalized()
		var r: Vector2 = radii[end]
		var tip := p + out * minf(r.x, r.y) * 0.55
		var ring: Array = rings[end]
		for k in segs:
			var k2 := (k + 1) % segs
			var a: Vector3 = ring[k]
			var b: Vector3 = ring[k2]
			var ma := p + (a - p) * 0.75 + out * minf(r.x, r.y) * 0.35
			var mb := p + (b - p) * 0.75 + out * minf(r.x, r.y) * 0.35
			if end == 0:
				st.add_vertex(a); st.add_vertex(ma); st.add_vertex(b)
				st.add_vertex(b); st.add_vertex(ma); st.add_vertex(mb)
				st.add_vertex(ma); st.add_vertex(tip); st.add_vertex(mb)
			else:
				st.add_vertex(a); st.add_vertex(b); st.add_vertex(ma)
				st.add_vertex(b); st.add_vertex(mb); st.add_vertex(ma)
				st.add_vertex(ma); st.add_vertex(mb); st.add_vertex(tip)
	st.index()
	st.generate_normals()
	return st.commit()


static func loft(parent: Node3D, path: Array, radii: Array, mat: Material) -> MeshInstance3D:
	return mesh(loft_mesh(path, radii), mat, parent)


## Membro animado: perfil [t (0..1), rx, rz] ao longo de Y de -0,5 a 0,5, esticado por place_tube.
static func profile_limb(parent: Node3D, profile: Array, mat: Material) -> MeshInstance3D:
	var path: Array = []
	var radii: Array = []
	for p: Array in profile:
		path.append(Vector3(0.0, float(p[0]) - 0.5, 0.0))
		radii.append(Vector2(p[1], p[2]))
	return mesh(loft_mesh(path, radii), mat, parent)


# ------------------------------------------------------------------ peças do corpo

## Tronco contínuo (quadril → cintura → peito → ombros). w = largura relativa (ombros), h = quadril.
static func torso(parent: Node3D, hip: Vector3, shoulder: Vector3, body: Dictionary, top_mat: Material, pants_mat: Material) -> void:
	var up := (shoulder - hip).normalized()
	var w: float = body["shoulders"]
	var hw: float = body["hips"]
	var belly: float = body["belly"]
	loft(parent, [hip + up * -0.05, hip + up * 0.02, hip + up * 0.09],
			[Vector2(0.135, 0.11) * hw, Vector2(0.15, 0.12) * hw, Vector2(0.135, 0.105) * hw], pants_mat)
	loft(parent, [hip + up * 0.06, hip + up * 0.14, hip + up * 0.24, shoulder - up * 0.12, shoulder - up * 0.05, shoulder + up * 0.01],
			[Vector2(0.14 * hw, 0.11), Vector2(0.128 * belly, 0.1 * belly), Vector2(0.145 * w, 0.11), Vector2(0.165 * w, 0.116),
			Vector2(0.168 * w, 0.1), Vector2(0.115 * w, 0.065)], top_mat)


## Braço inteiro numa malha só (ombro, bíceps, cotovelo, antebraço, punho).
static func arm(parent: Node3D, s: Vector3, elbow: Vector3, wrist: Vector3, side: float, mat: Material, thick: float = 1.0) -> void:
	var upper := elbow - s
	var fore := wrist - elbow
	var r := func(x: float, z: float) -> Vector2: return Vector2(x, z) * thick
	loft(parent, [s + Vector3(-0.03 * side, 0.03, 0), s + upper * 0.12, s + upper * 0.45, elbow, elbow + fore * 0.3, elbow + fore * 0.7, wrist],
			[r.call(0.06, 0.06), r.call(0.062, 0.06), r.call(0.055, 0.053), r.call(0.047, 0.045),
			r.call(0.05, 0.047), r.call(0.041, 0.039), r.call(0.035, 0.033)], mat)


## Mão fechada numa barra horizontal (manopla): palma, dedos e polegar.
static func gripping_hand(parent: Node3D, grip: Vector3, side: float, skin: Material) -> void:
	ellipsoid(parent, Vector3(0.04, 0.036, 0.045), skin, grip + Vector3(0.0, 0.012, 0.015))
	limb(parent, grip + Vector3(-0.035, 0.0, -0.03), grip + Vector3(0.035, 0.0, -0.03), 0.022, 0.02, skin)
	sphere(parent, 0.017, skin, grip + Vector3(-0.045 * side, 0.03, -0.01))


## Tênis (uma malha só): cabedal, bico, sola e lingueta colorida.
static func sneaker(parent: Node3D, upper_col: Color, accent: Color) -> Node3D:
	var shoe := Node3D.new()
	shoe.name = "Tenis"
	parent.add_child(shoe)
	var m := Toon.make(upper_col)
	ellipsoid(shoe, Vector3(0.048, 0.042, 0.1), m, Vector3(0.0, 0.012, -0.005))
	ellipsoid(shoe, Vector3(0.044, 0.03, 0.05), m, Vector3(0.0, 0.0, -0.075))
	ellipsoid(shoe, Vector3(0.052, 0.016, 0.125), Toon.make(Color(0.18, 0.16, 0.15)), Vector3(0.0, -0.03, -0.015))
	ellipsoid(shoe, Vector3(0.04, 0.012, 0.06), Toon.make(accent), Vector3(0.0, 0.05, -0.04))
	MeshMerge.merge_children(shoe, [], 0.012)
	return shoe


## Cabeça completa com rosto, num nó próprio (origem = centro do crânio). Escala pela proporção do estilo.
static func head(parent: Node3D, look: Dictionary, pos: Vector3, scale: float) -> Node3D:
	var h := Node3D.new()
	h.name = "Cabeca"
	h.position = pos
	h.scale = Vector3.ONE * scale
	parent.add_child(h)
	var skin_col: Color = look["skin"]
	var skin := Toon.make(skin_col)
	var flat := func(c: Color) -> Material: return Toon.make(c, Toon.Outline.NONE)
	var eye_col: Color = look.get("eyes", Color(0.25, 0.15, 0.08))
	var face: Dictionary = look.get("face", {})
	var eye_size: float = face.get("eye_size", 1.0)
	# Crânio, bochechas/queixo, nariz e orelhas.
	ellipsoid(h, Vector3(0.118, 0.13, 0.12), skin, Vector3.ZERO)
	ellipsoid(h, Vector3(0.08, 0.072, 0.088), skin, Vector3(0.0, -0.058, -0.03))
	ellipsoid(h, Vector3(0.013, 0.01, 0.011) * float(face.get("nose", 1.0)), flat.call(skin_col.lerp(Color(1, 0.8, 0.75), 0.08)), Vector3(0.0, -0.02, -0.121), -0.35)
	var cheek: Material = flat.call(skin_col.lerp(Color(0.95, 0.45, 0.45), 0.12))
	for s: float in [-1.0, 1.0]:
		ellipsoid(h, Vector3(0.018, 0.032, 0.022), skin, Vector3(0.117 * s, -0.008, 0.0))
		# Olho grande de animação: branco, íris, pupila, dois brilhos e pálpebra.
		var e := Vector3(0.043 * s, 0.012, -0.108)
		ellipsoid(h, Vector3(0.022, 0.026, 0.012) * eye_size, flat.call(Color(0.98, 0.97, 0.95)), e)
		ellipsoid(h, Vector3(0.0162, 0.0192, 0.006) * eye_size, flat.call(eye_col), e + Vector3(-0.002 * s, -0.002, -0.009))
		ellipsoid(h, Vector3(0.0085, 0.0102, 0.004) * eye_size, flat.call(Color(0.04, 0.03, 0.03)), e + Vector3(-0.002 * s, -0.002, -0.0135))
		sphere(h, 0.0062 * eye_size, flat.call(Color(1, 1, 1)), e + Vector3(0.005 * s, 0.008, -0.016))
		sphere(h, 0.002 * eye_size, flat.call(Color(1, 1, 1)), e + Vector3(-0.006 * s, -0.008, -0.015))
		ellipsoid(h, Vector3(0.025, 0.009, 0.014) * eye_size, flat.call(skin_col), e + Vector3(0, 0.029 * eye_size, 0.001))
		# Sobrancelha arqueada (dois segmentos) na cor do cabelo.
		var brow: Material = flat.call((look["hair"] as Color).darkened(0.2))
		var b0 := Vector3(0.022 * s, 0.05, -0.116)
		var b1 := Vector3(0.045 * s, 0.058, -0.112)
		var b2 := Vector3(0.068 * s, 0.05, -0.1)
		loft(h, [b0, b1, b2], [Vector2(0.007, 0.005), Vector2(0.0065, 0.005), Vector2(0.004, 0.003)], brow)
		ellipsoid(h, Vector3(0.017, 0.01, 0.004), cheek, Vector3(0.06 * s, -0.03, -0.1))
	# Boca: sorriso em crescente (interior escuro) com lábio de baixo, perto do nariz.
	var mouth_in: Material = flat.call(Color(0.35, 0.08, 0.1))
	var lip: Material = flat.call(skin_col.darkened(0.25).lerp(Color(0.85, 0.35, 0.35), 0.35))
	ellipsoid(h, Vector3(0.026, 0.011, 0.006), mouth_in, Vector3(0.0, -0.052, -0.118))
	ellipsoid(h, Vector3(0.028, 0.008, 0.008), flat.call(skin_col), Vector3(0.0, -0.046, -0.119))
	ellipsoid(h, Vector3(0.016, 0.005, 0.005), lip, Vector3(0.0, -0.064, -0.116))
	hair(h, look)
	return h


## Cabelo por estilo (coordenadas locais da cabeça).
static func hair(h: Node3D, look: Dictionary) -> void:
	var hm := Toon.make(look["hair"])
	var accent := Toon.make(look["accent"])
	match String(look["hair_style"]):
		"pigtails":
			ellipsoid(h, Vector3(0.139, 0.125, 0.139), hm, Vector3(0, 0.045, 0.03))
			# Franja.
			ellipsoid(h, Vector3(0.1, 0.035, 0.05), hm, Vector3(0, 0.085, -0.075), 0.4)
			for s: float in [-1.0, 1.0]:
				sphere(h, 0.035, accent, Vector3(s * 0.15, 0.0, 0.06))
				loft(h, [Vector3(s * 0.165, 0.0, 0.07), Vector3(s * 0.2, -0.08, 0.08), Vector3(s * 0.195, -0.17, 0.07)],
						[Vector2(0.045, 0.045), Vector2(0.055, 0.05), Vector2(0.03, 0.03)], hm)
		"spiky":
			ellipsoid(h, Vector3(0.133, 0.117, 0.133), hm, Vector3(0, 0.045, 0.03))
			for i in 9:
				var a := i * TAU / 9.0
				var base := Vector3(cos(a) * 0.075, 0.12, 0.03 + sin(a) * 0.075)
				var out := Vector3(cos(a), 0, sin(a))
				loft(h, [base - out * 0.01, base + out * 0.015 + Vector3(0, 0.045, 0.01), base + out * 0.05 + Vector3(0, 0.08, 0.035)],
						[Vector2(0.05, 0.05), Vector2(0.032, 0.032), Vector2(0.005, 0.005)], hm)
		"puff":
			ellipsoid(h, Vector3(0.134, 0.12, 0.134), hm, Vector3(0, 0.04, 0.03))
			ellipsoid(h, Vector3(0.156, 0.124, 0.156), hm, Vector3(0, 0.17, 0.03))
			loft(h, [Vector3(-0.135, 0.06, 0.0), Vector3(0.0, 0.085, -0.115), Vector3(0.135, 0.06, 0.0)],
					[Vector2(0.025, 0.012), Vector2(0.03, 0.014), Vector2(0.025, 0.012)], accent)
		_:
			ellipsoid(h, Vector3(0.145, 0.127, 0.141), hm, Vector3(0, 0.05, 0.035))
			for i in 8:
				var a := i * TAU / 8.0
				sphere(h, 0.06, hm, Vector3(cos(a) * 0.13, 0.07 + sin(i * 1.7) * 0.03, 0.04 + sin(a) * 0.1))
			# Mecha ondulada caindo na testa.
			loft(h, [Vector3(-0.02, 0.12, -0.08), Vector3(0.02, 0.08, -0.115), Vector3(0.05, 0.05, -0.115)],
					[Vector2(0.03, 0.02), Vector2(0.03, 0.018), Vector2(0.012, 0.01)], hm)
