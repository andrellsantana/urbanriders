extends Node3D
## Sprint independente. A distância é medida ao longo do eixo -Z.
const Bike := preload("res://scripts/player/bike_controller.gd")
const CameraRig := preload("res://scripts/core/camera_rig.gd")
const InputSetup := preload("res://scripts/core/input_setup.gd")
const Street := preload("res://scripts/demo/street.gd")
const LENGTH := 160

signal finished(seconds: float)

var bike: Bike
var rig: CameraRig
var elapsed := 0.0
var complete := false
var running := false
var clock := Label.new()
var distance := Label.new()
var message := Label.new()
var meter := ColorRect.new()


func _ready() -> void:
	InputSetup.ensure()
	var street := Street.new()
	add_child(street)
	street.build(LENGTH)
	rig = CameraRig.new()
	rig.height = 1.13
	rig.distance = 2.9
	rig.pitch_deg = -7.0
	rig.base_fov = 53.0
	rig.max_fov = 61.0
	rig.follow_sharpness = 21.0
	add_child(rig)
	_hud()
	_restart()
	# Ler a posição depois da simulação da bicicleta.
	process_physics_priority = 10


func _restart() -> void:
	if bike:
		rig.arm.remove_excluded_object(bike.get_rid())
		remove_child(bike)
		bike.queue_free()
	bike = Bike.new()
	bike.set_meta(&"pilot_visual", true)
	bike.position = Vector3(0.95, 0.03, 0)
	add_child(bike)
	rig.setup(bike)
	rig.camera.fov = rig.base_fov
	complete = false
	running = false
	elapsed = 0.0
	message.text = "W   Pedalar      S   Acelerar      ↓   Frear      A / D   Virar      R   Reiniciar"
	_refresh(0.0)


func _physics_process(dt: float) -> void:
	if Input.is_action_just_pressed("reiniciar"):
		_restart()
		return
	if complete:
		return
	if not running and bike.pedaling:
		running = true
		message.text = ""
	if not running:
		return
	elapsed += dt
	var meters := clampf(-bike.position.z, 0.0, LENGTH)
	_refresh(meters)
	if meters >= LENGTH or bike.state == Bike.State.OUT:
		complete = true
		bike.controls_enabled = false
		if meters >= LENGTH:
			message.text = "CHEGADA    /    %s       •       R   Correr de novo" % clock.text
			finished.emit(elapsed)
		else:
			message.text = "Sem vidas       •       R   Reiniciar"


func _refresh(meters: float) -> void:
	meter.size.x = 420.0 * meters / LENGTH
	distance.text = "%d / %d m" % [floori(meters), LENGTH]
	clock.text = "%02d:%05.2f" % [floori(elapsed / 60.0), fmod(elapsed, 60.0)]


func _hud() -> void:
	var layer := CanvasLayer.new()
	add_child(layer)
	var root := Control.new()
	layer.add_child(root)
	root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var title := Label.new()
	title.text = "RED CITY   /   SPRINT"
	_label(root, title, Vector2(50, 32), 28)
	title.modulate = Color("ffca91")
	_label(root, distance, Vector2(346, 34), 25)
	_label(root, clock, Vector2(-238, 28), 41)
	clock.anchor_left = 1.0
	clock.anchor_right = 1.0
	var rail := ColorRect.new()
	rail.color = Color("231827bb")
	rail.position = Vector2(50, 83)
	rail.size = Vector2(420, 6)
	root.add_child(rail)
	meter.color = Color("ff7445")
	meter.size.y = 6
	rail.add_child(meter)
	_label(root, message, Vector2.ZERO, 28)
	message.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	message.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_WIDE)
	message.offset_top = -96
	message.offset_bottom = -42


func _label(parent: Control, label: Label, at: Vector2, font_size: int) -> void:
	parent.add_child(label)
	label.position = at
	label.add_theme_font_size_override("font_size", font_size)
	label.add_theme_color_override("font_outline_color", Color("191221ce"))
	label.add_theme_constant_override("outline_size", 8)
