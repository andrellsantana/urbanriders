extends Node3D
## Modelo PROVISÓRIO (primitivas) do Andrew-Mike Starr na BMX vermelha.
## Animações procedurais: pedalada com IK das pernas, rodas, guidão, inclinação e queda.

const Toon := preload("res://scripts/core/toon_materials.gd")
const Characters := preload("res://scripts/core/characters.gd")
const MeshMerge := preload("res://scripts/core/mesh_merge.gd")

const WHEEL_R := 0.26
const GEAR_RATIO := 2.75 ## coroa/catraca (44/16)
const CRANK_LEN := 0.16
const BB := Vector3(0.0, 0.3, 0.05) ## movimento central
const THIGH := 0.42
const SHIN := 0.43
const HIP_Y := 0.86
const HIP_Z := 0.3

## Aparência (ver characters.gd). Definir antes de entrar na árvore.
var look: Dictionary = {}
## Cansado: pedalada pesada e corpo curvado.
var tired: bool = false
var lean_root: Node3D
var rider: Node3D
var rear_wheel: Node3D
var front_wheel: Node3D
var fork_pivot: Node3D
var crank: Node3D
var crank_angle: float = 0.0

var _wheel_angle: float = 0.0
var _legs: Array[Dictionary] = []
var _crashing: bool = false
var _crash_t: float = 0.0
var _crash_side: float = 1.0

var _red: Material
var _chrome: Material
var _black: Material
var _navy: Material
var _white: Material
var _jeans: Material
var _skin: Material
var _hair: Material
var _bag: Material
var _shirt: Material


func _ready() -> void:
	if look.is_empty():
		look = Characters.look(Characters.ANDREW)
	_red = Toon.make(look["frame"])
	_chrome = Toon.make(Color(0.7, 0.68, 0.7))
	_black = Toon.make(Color(0.07, 0.06, 0.07))
	_navy = Toon.make(look["jacket"])
	_white = Toon.make(look["stripe"] if look["stripe"] != null else Color.WHITE)
	_jeans = Toon.make(look["pants"])
	_skin = Toon.make(look["skin"])
	_hair = Toon.make(look["hair"])
	_bag = Toon.make(Color(0.4, 0.24, 0.1), Toon.Outline.BOX, 0.015)
	_shirt = Toon.make(look["shirt"])
	scale = Vector3.ONE * float(look["scale"])
	lean_root = Node3D.new()
	lean_root.name = "LeanRoot"
	add_child(lean_root)
	_build_bike()
	_build_rider()
	_merge_static_parts()
	update_pose(0.0, 0.0, 0.0, false, 0.0, 0.0)


func _no_outline(mat: ShaderMaterial) -> ShaderMaterial:
	return Toon.make(mat.get_shader_parameter("albedo"), Toon.Outline.NONE)


## Desempenho: peças que se movem juntas viram uma malha só (quadro, garfo, rodas, pedivela, corpo).
func _merge_static_parts() -> void:
	var leg_parts: Array = []
	for leg: Dictionary in _legs:
		leg_parts.append_array([leg["thigh"], leg["knee"], leg["shin"], leg["cuff"], leg["shoe"]])
	# Corpo: sem fusão (mantém a iluminação); peças pequenas perdem contorno e sombra.
	for c in rider.get_children():
		if c is MeshInstance3D and not leg_parts.has(c):
			var mi := c as MeshInstance3D
			if mi.get_aabb().size.length() * mi.transform.basis.get_scale().length() < 0.45:
				var mat := mi.material_override as ShaderMaterial
				if mat != null and mat.next_pass != null:
					mi.material_override = _no_outline(mat)
				mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	MeshMerge.merge_children(rear_wheel)
	MeshMerge.merge_children(front_wheel)
	MeshMerge.merge_children(fork_pivot)
	MeshMerge.merge_children(crank)
	MeshMerge.merge_children(rear_wheel.get_parent() as Node3D)


# ---------------------------------------------------------------- construção

func _mesh(mesh: Mesh, mat: Material, parent: Node3D, pos: Vector3 = Vector3.ZERO) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.mesh = mesh
	mi.material_override = mat
	mi.position = pos
	parent.add_child(mi)
	return mi


func _sphere(r: float, mat: Material, parent: Node3D, pos: Vector3) -> MeshInstance3D:
	var m := SphereMesh.new()
	m.radius = r
	m.height = r * 2.0
	m.radial_segments = 16
	m.rings = 8
	var mi := _mesh(m, mat, parent, pos)
	if r < 0.1:
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return mi


## Esfera achatada/alongada (raios por eixo), opcionalmente inclinada para frente.
func _ellipsoid(r: Vector3, mat: Material, parent: Node3D, pos: Vector3, tilt_x: float = 0.0) -> MeshInstance3D:
	var m := SphereMesh.new()
	m.radius = 1.0
	m.height = 2.0
	m.radial_segments = 16
	m.rings = 8
	var mi := _mesh(m, mat, parent, pos)
	mi.basis = Basis(Vector3.RIGHT, tilt_x) * Basis.from_scale(r)
	if maxf(r.x, maxf(r.y, r.z)) < 0.1:
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return mi


## Malha contínua ("pele") ao longo de um caminho: cada ponto tem uma seção elíptica (rx, rz).
## As pontas fecham em calota arredondada. Eixo X da seção = lado do corpo.
static func loft_mesh(path: Array, radii: Array, segs: int = 18) -> ArrayMesh:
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
	# Calotas: anel extra encolhido + ponto central, um pouco além da ponta.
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


func _loft(parent: Node3D, path: Array, radii: Array, mat: Material) -> MeshInstance3D:
	var mi := _mesh(loft_mesh(path, radii), mat, parent)
	return mi


## Membro animado (coxa/canela): perfil ao longo de Y de -0,5 a 0,5, esticado por place_tube.
## profile: [t (0..1), rx, rz] com músculos (coxa, panturrilha).
func _profile_limb(parent: Node3D, profile: Array, mat: Material) -> MeshInstance3D:
	var path: Array = []
	var radii: Array = []
	for p: Array in profile:
		path.append(Vector3(0.0, float(p[0]) - 0.5, 0.0))
		radii.append(Vector2(p[1], p[2]))
	var mesh := loft_mesh(path, radii)
	var mi := _mesh(mesh, mat, parent)
	return mi


## Segmento afunilado: raio r_a na ponta a, r_b na ponta b (membros e tronco).
func _limb(parent: Node3D, a: Vector3, b: Vector3, r_a: float, r_b: float, mat: Material) -> MeshInstance3D:
	var m := CylinderMesh.new()
	m.bottom_radius = r_a
	m.top_radius = r_b
	m.height = 1.0
	m.radial_segments = 14
	m.rings = 1
	var mi := _mesh(m, mat, parent)
	place_tube(mi, a, b)
	if maxf(r_a, r_b) < 0.06:
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return mi


func _box(size: Vector3, mat: Material, parent: Node3D, pos: Vector3) -> MeshInstance3D:
	var m := BoxMesh.new()
	m.size = size
	return _mesh(m, mat, parent, pos)


func _tube(parent: Node3D, a: Vector3, b: Vector3, r: float, mat: Material) -> MeshInstance3D:
	var m := CylinderMesh.new()
	m.top_radius = r
	m.bottom_radius = r
	m.height = 1.0
	m.radial_segments = 10
	m.rings = 1
	var mi := _mesh(m, mat, parent)
	place_tube(mi, a, b)
	if r < 0.06:
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF # peças finas: sem sombra (desempenho)
	return mi


## Posiciona um cilindro de altura 1 entre os pontos a e b.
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


func _wheel(z: float, parent: Node3D, offset: Vector3) -> Node3D:
	var pivot := Node3D.new()
	pivot.position = Vector3(0.0, WHEEL_R, z) - offset
	parent.add_child(pivot)
	var tire := TorusMesh.new()
	tire.inner_radius = WHEEL_R - 0.045
	tire.outer_radius = WHEEL_R
	tire.rings = 20
	tire.ring_segments = 8
	var t := _mesh(tire, _black, pivot)
	t.rotation = Vector3(0.0, 0.0, PI / 2.0)
	var rim := TorusMesh.new()
	rim.inner_radius = WHEEL_R - 0.06
	rim.outer_radius = WHEEL_R - 0.04
	rim.rings = 20
	rim.ring_segments = 6
	var rm := _mesh(rim, _chrome, pivot)
	rm.rotation = Vector3(0.0, 0.0, PI / 2.0)
	for i in 3:
		var ang := i * PI / 3.0
		var dir := Vector3(0.0, cos(ang), sin(ang)) * (WHEEL_R - 0.05)
		_tube(pivot, -dir, dir, 0.006, _chrome)
	_tube(pivot, Vector3(-0.05, 0, 0), Vector3(0.05, 0, 0), 0.025, _chrome)
	return pivot


func _build_bike() -> void:
	var bike := Node3D.new()
	bike.name = "Bike"
	lean_root.add_child(bike)
	var rear_axle := Vector3(0.0, WHEEL_R, 0.52)
	var seat_top := Vector3(0.0, 0.72, 0.3)
	var head_top := Vector3(0.0, 0.78, -0.36)
	var head_bottom := Vector3(0.0, 0.6, -0.4)
	_tube(bike, BB, seat_top, 0.024, _red)
	_tube(bike, seat_top, head_top, 0.024, _red)
	_tube(bike, BB, head_bottom, 0.028, _red)
	_tube(bike, head_bottom, head_top, 0.03, _red)
	for side: float in [-0.06, 0.06]:
		_tube(bike, rear_axle + Vector3(side, 0, 0), BB + Vector3(side * 0.5, 0, 0), 0.016, _red)
		_tube(bike, rear_axle + Vector3(side, 0, 0), seat_top + Vector3(side * 0.3, 0, 0), 0.014, _red)
	_tube(bike, seat_top, seat_top + Vector3(0, 0.06, 0.02), 0.015, _chrome)
	_box(Vector3(0.13, 0.05, 0.26), _black, bike, Vector3(0.0, 0.8, 0.33))
	rear_wheel = _wheel(0.52, bike, Vector3.ZERO)

	# Garfo + roda dianteira + guidão giram juntos.
	fork_pivot = Node3D.new()
	fork_pivot.position = head_top
	bike.add_child(fork_pivot)
	var front_axle := Vector3(0.0, WHEEL_R, -0.52) - head_top
	for side: float in [-0.06, 0.06]:
		_tube(fork_pivot, Vector3(side, -0.16, -0.03), front_axle + Vector3(side, 0, 0), 0.016, _chrome)
	_tube(fork_pivot, Vector3.ZERO, Vector3(0, 0.14, 0.03), 0.02, _chrome)
	_tube(fork_pivot, Vector3(-0.28, 0.18, -0.05), Vector3(0.28, 0.18, -0.05), 0.016, _chrome)
	_tube(fork_pivot, Vector3(-0.12, 0.14, 0.02), Vector3(-0.2, 0.18, -0.05), 0.014, _chrome)
	_tube(fork_pivot, Vector3(0.12, 0.14, 0.02), Vector3(0.2, 0.18, -0.05), 0.014, _chrome)
	_tube(fork_pivot, Vector3(-0.32, 0.18, -0.05), Vector3(-0.22, 0.18, -0.05), 0.022, _black)
	_tube(fork_pivot, Vector3(0.22, 0.18, -0.05), Vector3(0.32, 0.18, -0.05), 0.022, _black)
	front_wheel = _wheel(0.0, fork_pivot, Vector3.ZERO)
	front_wheel.position = front_axle

	# Pedivela: braço direito em -Z local, esquerdo em +Z local.
	crank = Node3D.new()
	crank.position = BB
	bike.add_child(crank)
	var ring := CylinderMesh.new()
	ring.top_radius = 0.09
	ring.bottom_radius = 0.09
	ring.height = 0.012
	ring.radial_segments = 16
	var rmi := _mesh(ring, _chrome, crank, Vector3(0.07, 0, 0))
	rmi.rotation = Vector3(0, 0, PI / 2.0)
	_tube(crank, Vector3(0.09, 0, 0), Vector3(0.09, 0, -CRANK_LEN), 0.014, _chrome)
	_tube(crank, Vector3(-0.09, 0, 0), Vector3(-0.09, 0, CRANK_LEN), 0.014, _chrome)
	_box(Vector3(0.08, 0.02, 0.06), _black, crank, Vector3(0.14, 0, -CRANK_LEN))
	_box(Vector3(0.08, 0.02, 0.06), _black, crank, Vector3(-0.14, 0, CRANK_LEN))


func _build_rider() -> void:
	rider = Node3D.new()
	rider.name = "Ciclista"
	lean_root.add_child(rider)
	var hip := Vector3(0.0, HIP_Y, HIP_Z)
	var shoulder := Vector3(0.0, 1.28, -0.06)
	var torso_dir := (shoulder - hip).normalized()
	var back_n := Vector3(0.0, -torso_dir.z, torso_dir.y)
	if back_n.z < 0.0:
		back_n = -back_n
	var torso_tilt := -atan2(-torso_dir.z, torso_dir.y)
	# Tronco contínuo: quadril (jeans) → cintura → peito → ombros, seção elíptica achatada.
	var up := torso_dir
	_loft(rider, [hip + up * -0.05, hip + up * 0.02, hip + up * 0.09],
			[Vector2(0.135, 0.11), Vector2(0.15, 0.12), Vector2(0.135, 0.105)], _jeans)
	_loft(rider, [hip + up * 0.06, hip + up * 0.14, hip + up * 0.24, shoulder - up * 0.12, shoulder - up * 0.05, shoulder + up * 0.01],
			[Vector2(0.14, 0.11), Vector2(0.128, 0.1), Vector2(0.145, 0.11), Vector2(0.175, 0.118),
			Vector2(0.185, 0.105), Vector2(0.13, 0.07)], _navy)
	# Gola da camiseta e pescoço.
	_limb(rider, shoulder - torso_dir * 0.0, shoulder + torso_dir * 0.035, 0.062, 0.056, _shirt)
	var head := Vector3(0.0, 1.45, -0.13)
	_limb(rider, shoulder, head + Vector3(0, -0.07, 0.02), 0.048, 0.042, _skin)
	# Mochila marrom (só Andrew-Mike), com cantos arredondados e alças.
	var mid := (hip + shoulder) * 0.5 + torso_dir * 0.04
	if look["backpack"]:
		var bag := _ellipsoid(Vector3(0.15, 0.18, 0.075), _bag, rider, mid + back_n * 0.16, torso_tilt)
		var flap := _ellipsoid(Vector3(0.15, 0.07, 0.08), Toon.make(Color(0.32, 0.19, 0.08)), rider,
				mid + back_n * 0.17 + torso_dir * 0.12, torso_tilt)
		for side: float in [-1.0, 1.0]:
			_limb(rider, shoulder + Vector3(0.1 * side, -0.01, 0.06), mid + back_n * 0.1 + Vector3(0.1 * side, -0.08, 0), 0.015, 0.015, _bag)
	# Braços: ombro arredondado, braço e antebraço afunilados, cotovelo, punho da jaqueta e mão.
	for side: float in [-1.0, 1.0]:
		var s := shoulder + Vector3(0.175 * side, -0.04, 0.0)
		var grip := Vector3(0.27 * side, 0.96, -0.41)
		var elbow := (s + grip) * 0.5 + Vector3(0.06 * side, 0.03, 0.04)
		var wrist := grip + (elbow - grip).normalized() * 0.06
		var upper := elbow - s
		var fore := wrist - elbow
		_loft(rider, [s + Vector3(-0.03 * side, 0.03, 0), s + upper * 0.12, s + upper * 0.45, elbow, elbow + fore * 0.3, elbow + fore * 0.7, wrist],
				[Vector2(0.07, 0.07), Vector2(0.068, 0.066), Vector2(0.058, 0.056), Vector2(0.05, 0.048),
				Vector2(0.053, 0.05), Vector2(0.044, 0.042), Vector2(0.04, 0.038)], _navy)
		_limb(rider, wrist + (elbow - wrist).normalized() * 0.02, wrist - (elbow - wrist).normalized() * 0.005, 0.047, 0.047,
				_white if look["stripe"] != null else _shirt)
		if look["stripe"] != null:
			_limb(rider, s + Vector3(0.05 * side, 0.02, 0), elbow + Vector3(0.045 * side, 0.015, 0), 0.014, 0.012, _white)
			_limb(rider, elbow + Vector3(0.042 * side, 0.012, 0), wrist + Vector3(0.036 * side, 0.02, 0.01), 0.012, 0.011, _white)
		_build_hand(grip, side)
	# Cabeça com rosto: crânio, queixo, nariz, olhos, sobrancelhas, boca e orelhas.
	_build_head(head)
	_build_hair(head)
	# Pernas: coxa e canela afuniladas, joelho arredondado, barra dobrada e tênis com sola.
	for side: float in [1.0, -1.0]:
		var shoe := Node3D.new()
		shoe.name = "Tenis"
		rider.add_child(shoe)
		var shoe_mat := Toon.make(look["shoes"])
		_ellipsoid(Vector3(0.048, 0.042, 0.1), shoe_mat, shoe, Vector3(0.0, 0.012, -0.005))
		_ellipsoid(Vector3(0.044, 0.03, 0.05), shoe_mat, shoe, Vector3(0.0, 0.0, -0.075))
		_ellipsoid(Vector3(0.052, 0.016, 0.125), Toon.make(Color(0.18, 0.16, 0.15)), shoe, Vector3(0.0, -0.03, -0.015))
		_ellipsoid(Vector3(0.04, 0.012, 0.06), Toon.make(look["accent"]), shoe, Vector3(0.0, 0.05, -0.04))
		MeshMerge.merge_children(shoe, [], 0.012)
		var leg := {
			"side": side,
			"thigh": _profile_limb(rider, [[0.0, 0.09, 0.088], [0.3, 0.092, 0.09], [0.7, 0.075, 0.072], [1.0, 0.064, 0.062]], _jeans),
			"knee": _sphere(0.066, _jeans, rider, Vector3.ZERO),
			"shin": _profile_limb(rider, [[0.0, 0.06, 0.06], [0.3, 0.066, 0.07], [0.65, 0.054, 0.054], [1.0, 0.046, 0.046]], Toon.make(look["shins"])),
			"cuff": _limb(rider, Vector3.ZERO, Vector3.UP, 0.06, 0.066, Toon.make(look["cuff"])),
			"shoe": shoe,
		}
		_legs.append(leg)


func _build_hand(grip: Vector3, side: float) -> void:
	# Mão fechada na manopla: palma, dedos (rolo por cima da manopla) e polegar.
	_ellipsoid(Vector3(0.04, 0.036, 0.045), _skin, rider, grip + Vector3(0.0, 0.012, 0.015))
	_limb(rider, grip + Vector3(-0.035, 0.0, -0.03), grip + Vector3(0.035, 0.0, -0.03), 0.022, 0.02, _skin)
	_sphere(0.017, _skin, rider, grip + Vector3(-0.045 * side, 0.03, -0.01))


func _build_head(head: Vector3) -> void:
	var eye_col: Color = look.get("eyes", Color(0.25, 0.15, 0.08))
	_ellipsoid(Vector3(0.118, 0.132, 0.122), _skin, rider, head)
	_ellipsoid(Vector3(0.09, 0.07, 0.095), _skin, rider, head + Vector3(0.0, -0.065, -0.025))
	_ellipsoid(Vector3(0.016, 0.02, 0.016), Toon.make(look["skin"], Toon.Outline.NONE), rider, head + Vector3(0.0, -0.02, -0.124))
	var white := Toon.make(Color(0.97, 0.96, 0.93), Toon.Outline.NONE)
	var iris := Toon.make(eye_col, Toon.Outline.NONE)
	var dark := Toon.make(Color(0.05, 0.04, 0.04), Toon.Outline.NONE)
	var brow := Toon.make((look["hair"] as Color).darkened(0.25), Toon.Outline.NONE)
	var lid := Toon.make(look["skin"], Toon.Outline.NONE)
	var shine := Toon.make(Color(1, 1, 1) * 1.4, Toon.Outline.NONE)
	var cheek := Toon.make((look["skin"] as Color).lerp(Color(0.9, 0.35, 0.3), 0.18), Toon.Outline.NONE)
	for s: float in [-1.0, 1.0]:
		var e := head + Vector3(0.042 * s, 0.016, -0.11)
		_ellipsoid(Vector3(0.018, 0.016, 0.01), white, rider, e)
		_sphere(0.0105, iris, rider, e + Vector3(-0.001 * s, -0.001, -0.007))
		_sphere(0.0055, dark, rider, e + Vector3(-0.001 * s, -0.001, -0.0145))
		_sphere(0.0025, shine, rider, e + Vector3(0.004 * s, 0.004, -0.017))
		# Pálpebra superior: cobre o topo do olho (olhar mais natural, menos arregalado).
		_ellipsoid(Vector3(0.021, 0.011, 0.013), lid, rider, e + Vector3(0, 0.011, -0.001))
		_limb(rider, head + Vector3(0.022 * s, 0.045, -0.117), head + Vector3(0.066 * s, 0.047, -0.103), 0.0065, 0.0045, brow)
		_ellipsoid(Vector3(0.022, 0.014, 0.01), cheek, rider, head + Vector3(0.058 * s, -0.03, -0.098))
		_ellipsoid(Vector3(0.018, 0.034, 0.024), _skin, rider, head + Vector3(0.118 * s, -0.005, 0.0))
	var mouth := Toon.make((look["skin"] as Color).darkened(0.45), Toon.Outline.NONE)
	_limb(rider, head + Vector3(-0.026, -0.062, -0.121), head + Vector3(0.026, -0.058, -0.121), 0.006, 0.006, mouth)


func _build_hair(head: Vector3) -> void:
	var accent := Toon.make(look["accent"])
	match String(look["hair_style"]):
		"pigtails":
			var cap := _sphere(0.132, _hair, rider, head + Vector3(0, 0.045, 0.03))
			cap.scale = Vector3(1.05, 0.95, 1.05)
			for s: float in [-1.0, 1.0]:
				_sphere(0.035, accent, rider, head + Vector3(s * 0.15, 0.0, 0.06))
				var tail := _sphere(0.06, _hair, rider, head + Vector3(s * 0.19, -0.1, 0.08))
				tail.scale = Vector3(0.8, 1.7, 0.8)
		"spiky":
			var cap := _sphere(0.13, _hair, rider, head + Vector3(0, 0.045, 0.03))
			cap.scale = Vector3(1.02, 0.9, 1.02)
			for i in 9:
				var a := i * TAU / 9.0
				var spike := _sphere(0.045, _hair, rider, head + Vector3(cos(a) * 0.08, 0.13, 0.03 + sin(a) * 0.08))
				spike.scale = Vector3(0.7, 1.6, 0.7)
		"puff":
			var cap := _sphere(0.13, _hair, rider, head + Vector3(0, 0.04, 0.03))
			cap.scale = Vector3(1.03, 0.92, 1.03)
			var puff := _sphere(0.13, _hair, rider, head + Vector3(0, 0.17, 0.03))
			puff.scale = Vector3(1.2, 0.95, 1.2)
			var band := _tube(rider, head + Vector3(-0.14, 0.06, -0.02), head + Vector3(0.14, 0.06, -0.02), 0.03, accent)
			band.scale.z *= 1.0
		_:
			var hair := _sphere(0.134, _hair, rider, head + Vector3(0, 0.05, 0.035))
			hair.scale = Vector3(1.08, 0.95, 1.05)
			for i in 8:
				var a := i * TAU / 8.0
				_sphere(0.06, _hair, rider, head + Vector3(cos(a) * 0.13, 0.07 + sin(i * 1.7) * 0.03, 0.04 + sin(a) * 0.1))


# ------------------------------------------------------------------ animação

## Posição do pedal (no espaço do lean_root). side 1 = direito.
func pedal_position(side: float) -> Vector3:
	var s := CRANK_LEN * sin(crank_angle)
	var c := CRANK_LEN * cos(crank_angle)
	if side > 0.0:
		return BB + Vector3(0.14, s, -c)
	return BB + Vector3(-0.14, -s, c)


## IK de dois ossos no plano sagital; joelho aponta para frente.
static func solve_knee(hip: Vector3, foot: Vector3, l1: float, l2: float) -> Vector3:
	var d := foot - hip
	var dist := clampf(d.length(), 0.05, l1 + l2 - 0.001)
	var dir := d.normalized()
	var cos_a := clampf((l1 * l1 + dist * dist - l2 * l2) / (2.0 * l1 * dist), -1.0, 1.0)
	var sin_a := sqrt(1.0 - cos_a * cos_a)
	var perp := Vector3(0.0, -dir.z, dir.y).normalized()
	if perp.z > 0.0:
		perp = -perp
	return hip + (dir * cos_a + perp * sin_a) * l1


func update_pose(speed: float, lean: float, steer: float, pedaling: bool, boost: float, dt: float) -> void:
	if lean_root == null:
		return
	var wheel_rate := speed / WHEEL_R
	_wheel_angle = wrapf(_wheel_angle - wheel_rate * dt, -TAU, TAU)
	rear_wheel.rotation.x = _wheel_angle
	front_wheel.rotation.x = _wheel_angle
	if pedaling and not _crashing:
		var cadence := maxf(wheel_rate, 4.0) / GEAR_RATIO * (0.75 if tired else 1.0)
		crank_angle = wrapf(crank_angle - cadence * dt, -TAU, TAU)
	crank.rotation.x = crank_angle
	fork_pivot.rotation.y = steer * 0.35

	for leg: Dictionary in _legs:
		var side: float = leg["side"]
		var hip := Vector3(0.1 * side, HIP_Y, HIP_Z)
		var foot := pedal_position(side) + Vector3(0.0, 0.06, 0.0)
		var knee := solve_knee(hip, foot, THIGH, SHIN)
		place_tube(leg["thigh"], hip, knee)
		(leg["knee"] as Node3D).position = knee
		place_tube(leg["shin"], knee, foot - (foot - knee).normalized() * 0.04)
		var ankle_dir := (foot - knee).normalized()
		place_tube(leg["cuff"], foot - ankle_dir * 0.1, foot - ankle_dir * 0.03)
		var shoe: Node3D = leg["shoe"]
		shoe.position = foot + Vector3(0.0, 0.0, -0.04)

	# Turbo: o garoto balança o corpo de um lado ao outro.
	rider.rotation.z = sin(crank_angle) * 0.07 * boost + (sin(crank_angle * 2.0) * 0.04 if tired else 0.0)
	rider.rotation.x = lerpf(rider.rotation.x, -0.12 if tired else 0.0, 1.0 - exp(-4.0 * dt))

	if _crashing:
		_crash_t += dt
		var k := clampf(_crash_t / 0.45, 0.0, 1.0)
		k = 1.0 - pow(1.0 - k, 3.0)
		lean_root.rotation.z = lerpf(lean_root.rotation.z, _crash_side * 1.45, k)
		lean_root.position.y = -0.05 * k
		rider.position = Vector3(0.15 * _crash_side * k, -0.1 * k, -0.25 * k)
	else:
		lean_root.rotation.z = lean


func start_crash(current_lean: float) -> void:
	_crashing = true
	_crash_t = 0.0
	_crash_side = 1.0 if current_lean >= 0.0 else -1.0
	if absf(current_lean) < 0.05:
		_crash_side = 1.0 if randf() < 0.5 else -1.0


func end_crash() -> void:
	_crashing = false
	lean_root.rotation.z = 0.0
	lean_root.position = Vector3.ZERO
	rider.position = Vector3.ZERO
