extends SceneTree
## godot --headless --fixed-fps 60 --script res://scripts/demo/test_sprint.gd
const Sprint := preload("res://scripts/demo/sprint.gd")
const Scene := preload("res://scenes/demo_visual_v2.tscn")
var finishes := 0
var failures := 0


func _initialize() -> void:
	_test.call_deferred()


func _check(condition: bool, description: String) -> void:
	if not condition:
		failures += 1
		push_error(description)


func _on_finish(_time: float) -> void:
	finishes += 1


func _test() -> void:
	var sprint: Sprint = Scene.instantiate()
	root.add_child(sprint)
	sprint.finished.connect(_on_finish)
	for i in 8:
		await physics_frame
	_check(sprint.elapsed == 0 and sprint.bike.is_on_floor(), "Largada parada")
	Input.action_press("pedalar")
	for i in 2400:
		await physics_frame
		if sprint.complete:
			break
	Input.action_release("pedalar")
	_check(finishes == 1 and sprint.bike.position.z <= -Sprint.LENGTH, "Chegada ausente")
	_check(sprint.meter.size.x == 420 and not sprint.bike.controls_enabled, "Progresso e freio")
	var time := sprint.elapsed
	for i in 120:
		await physics_frame
	_check(sprint.elapsed == time and time > 0 and finishes == 1, "Tempo final congelado")
	Input.action_press("reiniciar")
	await physics_frame
	await physics_frame
	Input.action_release("reiniciar")
	_check(sprint.bike.position.z == 0 and sprint.bike.speed == 0 and sprint.bike.controls_enabled, "Posição inicial")
	_check(sprint.elapsed == 0 and not sprint.complete and sprint.meter.size.x == 0, "HUD reiniciado")
	_check(sprint.rig.target == sprint.bike, "Câmera após reinício")
	print("Sprint %d m | %.2f s | %d chegada(s) | %d falha(s)" % [Sprint.LENGTH, time, finishes, failures])
	sprint.queue_free()
	await process_frame
	quit(1 if failures else 0)
