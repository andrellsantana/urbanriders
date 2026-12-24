extends Node3D
## Formas compartilhadas. Agrupa por trecho para descartar lotes fora da câmera.
const SkyShader := preload("res://scripts/demo/storm.gdshader")
const RoadShader := preload("res://scripts/demo/asphalt.gdshader")
const TRIM := Color("ded3b7")
const WOOD := Color("603e35")
const IRON := Color("342e38")
const GOLD := Color("ffca76")
const WALLS := [Color("b96249"), Color("66868a"), Color("d3b083"), Color("a6a698")]
var rng := RandomNumberGenerator.new()
var groups: Dictionary[Vector2i, Array] = {}
var meshes: Array[Mesh] = []
enum Kind { BLOCK, LIGHT, ROUND, LEAF }


func build(length: int) -> void:
	rng.seed = 1986
	var noise := FastNoiseLite.new()
	noise.frequency = .038
	noise.fractal_octaves = 6
	var texture := NoiseTexture2D.new()
	texture.noise = noise
	texture.seamless = true
	_weather(texture)
	_materials(texture)
	var span := length + 64.0
	var center := Vector3(0, -.1, -length * .5)
	var road := MeshInstance3D.new()
	var surface := BoxMesh.new()
	surface.size = Vector3(8, .2, span)
	road.mesh = surface
	var shader := ShaderMaterial.new()
	shader.shader = RoadShader
	shader.set_shader_parameter("grit", texture)
	road.material_override = shader
	road.position = center
	add_child(road)
	_wall(center, surface.size)
	_wall(Vector3(0, 1, 14), Vector3(9, 3, .3))
	_wall(Vector3(0, 1, -length - 22), Vector3(9, 3, .3))
	for side: int in [-1, 1]:
		var x := side * 4.0
		_wall(center + Vector3(x + side*.1, 1, 0), Vector3(.2, 2.5, span))
		_piece(Vector3(side*16, -.03, center.z), Vector3(24, .3, span), Color("55573a"))
		_piece(Vector3(side*3.67, .002, center.z), Vector3(.075, .003, span), TRIM)
		for z in range(-length-30, 30, 2):
			_piece(Vector3(side*4.98, .082, z), Vector3(1.96, .164, 1.98), Color("9d938d") * rng.randf_range(.76, 1.0))
			_piece(Vector3(side*4.08, .105, z), Vector3(.16, .21, 1.975), Color("c6b7a8"))
		for z in range(-length-20, 16, 16):
			var lot := z + (6 if side == 1 else 0)
			_house(side, lot)
			_tree(side * rng.randf_range(7.1, 9.6), lot + 5.6)
			_tree(side * 18, lot - 6.0)
		for z in range(-length-16, 22, 24):
			_pole(side, z + (12 if side == 1 else 0))
	for z in range(-length+4, 20, 6):
		_piece(Vector3(0, .002, z), Vector3(.12, .003, 2.8), Color("d99d4a"))
	# Silhueta de fundo além da faixa de frenagem.
	for i in range(-9, 10):
		var high := rng.randf_range(7.0, 23.0)
		var depth := -length-rng.randf_range(51, 78)
		_piece(Vector3(i*9, high*.5-1, depth), Vector3(10, high+2, 13), IRON)
		_piece(Vector3(i*9, high, depth), Vector3(4, 3, 4), IRON)
	_finish(length)
	_bake()


func _weather(texture: NoiseTexture2D) -> void:
	var world := WorldEnvironment.new()
	var env := Environment.new()
	env.background_mode = Environment.BG_SKY
	env.sky = Sky.new()
	var sky_material := ShaderMaterial.new()
	sky_material.shader = SkyShader
	sky_material.set_shader_parameter("clouds", texture)
	env.sky.sky_material = sky_material
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color("bec3e0")
	env.ambient_light_energy = .75
	env.ambient_light_sky_contribution = 0
	env.tonemap_mode = Environment.TONE_MAPPER_ACES
	env.fog_enabled = true
	env.fog_light_color = Color("db7867")
	env.fog_density = .008
	env.fog_sky_affect = .12
	env.glow_enabled = true
	env.glow_intensity = .5
	world.environment = env
	add_child(world)
	var sun := DirectionalLight3D.new()
	sun.light_color = Color("ffb478")
	sun.light_energy = 2.15
	sun.shadow_enabled = true
	sun.directional_shadow_max_distance = 62
	sun.rotation_degrees = Vector3(-17, 160, 0)
	add_child(sun)


func _materials(texture: NoiseTexture2D) -> void:
	# Conservar a luminosidade das fachadas sem alterar o ruído do asfalto.
	var stucco := NoiseTexture2D.new()
	stucco.noise = texture.noise
	stucco.seamless = true
	stucco.color_ramp = Gradient.new()
	stucco.color_ramp.colors = PackedColorArray([Color("98938e"), Color.WHITE])
	var trunk := CylinderMesh.new()
	trunk.radial_segments = 9
	trunk.rings = 1
	trunk.height = 1
	var leaf := SphereMesh.new()
	leaf.radial_segments = 10
	leaf.rings = 5
	meshes = [BoxMesh.new(), BoxMesh.new(), trunk, leaf]
	for index in meshes.size():
		var mat := StandardMaterial3D.new()
		mat.vertex_color_use_as_albedo = true
		mat.roughness = .84
		if index == Kind.LIGHT:
			mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
			mat.emission_enabled = true
			mat.emission = GOLD
			mat.emission_energy_multiplier = 1.4
		else:
			mat.uv1_triplanar = true
			mat.uv1_world_triplanar = true
			mat.uv1_scale = Vector3.ONE * (.38 if index == Kind.LEAF else .18)
			mat.albedo_texture = stucco
		meshes[index].material = mat


func _wall(at: Vector3, size: Vector3) -> void:
	var body := StaticBody3D.new()
	body.position = at
	var hit := CollisionShape3D.new()
	var shape := BoxShape3D.new()
	shape.size = size
	hit.shape = shape
	body.add_child(hit)
	add_child(body)


func _piece(at: Vector3, size: Vector3, tint: Color, kind := Kind.BLOCK, frame := Basis.IDENTITY) -> void:
	var key := Vector2i(kind, floori(at.z / 32))
	if not groups.has(key):
		groups[key] = []
	groups[key].append([Transform3D(frame.scaled_local(size), at), tint])


func _bake() -> void:
	for key: Vector2i in groups:
		var items := groups[key]
		var batch := MultiMesh.new()
		batch.transform_format = MultiMesh.TRANSFORM_3D
		batch.use_colors = true
		batch.mesh = meshes[key.x]
		batch.instance_count = items.size()
		for i in items.size():
			batch.set_instance_transform(i, items[i][0])
			batch.set_instance_color(i, items[i][1])
		var node := MultiMeshInstance3D.new()
		node.multimesh = batch
		add_child(node)
	groups.clear()


func _house(side: int, z: float) -> void:
	var wall: Color = WALLS[rng.randi_range(0, WALLS.size()-1)]
	var x := side * rng.randf_range(10.5, 12.5)
	var h := rng.randf_range(3.3, 4.4)
	_piece(Vector3(x + side*4, h*.5, z), Vector3(8, h, 9), wall)
	_piece(Vector3(x + side*4, h-.1, z), Vector3(8.9, .22, 9.6), TRIM)
	# A metade superior do prisma fecha as empenas sob as duas águas.
	var gable := Basis(Vector3.RIGHT, PI / 4).scaled(Vector3(1, .362, 1))
	_piece(Vector3(x + side*4, h, z), Vector3(7.99, 6.36, 6.36), wall, Kind.BLOCK, gable)
	for sign_z: int in [-1, 1]:
		_piece(Vector3(x + side*4, h+.84, z+sign_z*2.4), Vector3(9, .24, 5.16), IRON, Kind.BLOCK, Basis(Vector3.RIGHT, .34*sign_z))
		var window := Vector3(x-side*.07, 1.73, z+sign_z*2.65)
		_piece(window, Vector3(.2, 1.66, 1.98), TRIM)
		_piece(window - Vector3(side*.1, 0, 0), Vector3(.06, 1.47, 1.78), GOLD if sign_z == 1 else IRON,
			Kind.LIGHT if sign_z == 1 else Kind.BLOCK)
		_piece(window - Vector3(side*.15, 0, 0), Vector3(.08, .065, 1.8), WOOD)
		_piece(window - Vector3(side*.15, 0, 0), Vector3(.08, 1.53, .065), WOOD)
		_piece(Vector3(x-side*1.32, 1.4, z+sign_z*1.12), Vector3(.15, 2.7, .15), TRIM)
	_piece(Vector3(x+side*5, h+1, z+2.9), Vector3(.87, 3.1, .88), WOOD)
	_piece(Vector3(x, 1.27, z), Vector3(.24, 2.5, 1.19), WOOD)
	_piece(Vector3(x-side*.69, 2.75, z), Vector3(1.83, .21, 2.8), IRON)
	_piece(Vector3((x+side*5.9)*.5, .13, z), Vector3(absf(x)-5.9, .066, 1.74), TRIM)
	var fence := TRIM if rng.randf()>.5 else WOOD
	for i in range(-19,20):
		if absi(i) >= 3:
			_piece(Vector3(side*6.3, .61, z+i*.4), Vector3(.09, .99, .25), fence)
	for offset: int in [-4, 4]:
		_piece(Vector3(side*6.39, .74, z+offset), Vector3(.12, .13, 6), fence)
	_piece(Vector3(side*6.07, .61, z-1.42), Vector3(.1, 1.2, .1), WOOD)
	_piece(Vector3(side*6.07, 1.22, z-1.42), Vector3(.51, .31, .31), IRON)
	_piece(Vector3(side*5.82, 1.22, z-1.42), Vector3(.04, .26, .26), Color("bc4832"))


func _tree(x: float, z: float) -> void:
	var h := rng.randf_range(4.4, 7.4)
	var leaves := Color("546341").lerp(Color("ad5025"), rng.randf())
	_piece(Vector3(x, h*.5, z), Vector3(.38, h, .38), WOOD, Kind.ROUND)
	for i in 8:
		var angle := TAU * i / 8.0
		var branch := Vector3(cos(angle)*1.6, rng.randf_range(1.2, 3.6), sin(angle)*1.6)
		var foot := Vector3(x, h*.57, z)
		_piece(foot + branch*.5, Vector3(.14, branch.length(), .14), WOOD, Kind.ROUND,
			Basis(Quaternion(Vector3.UP, branch.normalized())))
		_piece(foot + branch, Vector3(3.15, rng.randf_range(2.5, 4.9), 3.05), leaves*rng.randf_range(.67, 1.18), Kind.LEAF)


func _pole(side: int, z: float) -> void:
	var x := side*4.5
	_piece(Vector3(x, 3.8, z), Vector3(.21, 7.6, .21), WOOD, Kind.ROUND)
	_piece(Vector3(x, 7.18, z), Vector3(2.1, .14, .14), WOOD)
	_piece(Vector3(x-side*.82, 5.6, z), Vector3(1.85, .09, .09), IRON)
	_piece(Vector3(x-side*1.72, 5.55, z), Vector3(.74, .18, .46), IRON)
	_piece(Vector3(x-side*1.72, 5.43, z), Vector3(.6, .09, .38), GOLD, Kind.LIGHT)
	var light := OmniLight3D.new()
	light.position = Vector3(x-side*1.72, 5.28, z)
	light.light_color = GOLD
	light.light_energy = 4.0
	light.omni_range = 8.0
	light.distance_fade_enabled = true
	light.distance_fade_begin = 24
	light.distance_fade_length = 10
	add_child(light)
	for offset: float in [-.85, .85]:
		for i in 8:
			var sag := .55*cos(PI*(i+.5)/4)
			var pitch := .07*sin(PI*(i+.5)/4)
			_piece(Vector3(x+offset, 6.71+sag, z+3*i+1.5), Vector3(.034, .034, 3.03), IRON, Kind.BLOCK, Basis(Vector3.RIGHT, pitch))


func _finish(length: int) -> void:
	for stripe in 3:
		for i in 20:
			_piece(Vector3(i*.4-3.8, .006, -length+.4*(stripe-1)), Vector3(.4, .01, .4),
				Color.WHITE if (stripe+i)%2 else IRON)
	for side: int in [-1, 1]:
		_piece(Vector3(side*4.2, 2.5, -length), Vector3(.16, 5, .16), IRON)
	_piece(Vector3(0, 4.42, -length), Vector3(8.4, 1.1, .13), Color("ad2628"))
	var signpost := Label3D.new()
	signpost.text = "C H E G A D A"
	signpost.font_size = 110
	signpost.pixel_size = .0075
	signpost.position = Vector3(0, 4.42, -length+.08)
	add_child(signpost)
