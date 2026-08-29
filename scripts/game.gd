extends Node3D

const SAVE_PATH := "user://highscore.save"
## Below this the player is in the lava and the run is over.
const DEATH_Y := 0.9

@onready var player: CharacterBody3D = $Player
@onready var spawner: Node3D = $Platforms
@onready var score_label: Label = $HUD/ScoreLabel
@onready var best_label: Label = $HUD/BestLabel
@onready var speed_label: Label = $HUD/SpeedLabel
@onready var streak_label: Label = $HUD/StreakLabel
@onready var death_panel: CenterContainer = $HUD/DeathPanel
@onready var result_label: Label = $HUD/DeathPanel/VBox/Result
@onready var lava: MeshInstance3D = $Lava

var _lava_material: BaseMaterial3D

var elapsed := 0.0
var best := 0.0
var alive := true


func _ready() -> void:
	_lava_material = lava.get_surface_override_material(0)
	best = _load_best()
	best_label.text = "Best  %.1fs" % best
	death_panel.hide()


func _process(delta: float) -> void:
	if _lava_material != null:
		# Drift the crust so the lava reads as molten rather than painted on.
		_lava_material.uv1_offset += Vector3(delta * 0.006, delta * 0.004, 0.0)
	if alive:
		elapsed += delta
		score_label.text = "%.1fs" % elapsed
		_update_momentum_hud()
		if player.global_position.y < DEATH_Y:
			_die()
	elif Input.is_action_just_pressed("ui_accept"):
		get_tree().reload_current_scene()


func _update_momentum_hud() -> void:
	speed_label.text = "%.1f m/s" % player.planar_speed()
	var streak: int = player.bhop_streak
	if streak <= 0:
		streak_label.text = ""
		return
	streak_label.text = "x%d  BHOP" % streak
	# Runs hotter as the chain grows, so the payoff is legible at a glance.
	var heat := clampf(float(streak) / float(player.max_bhop_streak), 0.0, 1.0)
	streak_label.modulate = Color(1.0, lerpf(0.92, 0.30, heat), lerpf(0.55, 0.12, heat))


func _die() -> void:
	alive = false
	player.set_physics_process(false)
	player.set_process_unhandled_input(false)
	spawner.set_physics_process(false)
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	if elapsed > best:
		best = elapsed
		_save_best(best)
	result_label.text = "%.1fs        best  %.1fs" % [elapsed, best]
	best_label.text = "Best  %.1fs" % best
	streak_label.text = ""
	death_panel.show()


func _load_best() -> float:
	if not FileAccess.file_exists(SAVE_PATH):
		return 0.0
	var f := FileAccess.open(SAVE_PATH, FileAccess.READ)
	if f == null:
		return 0.0
	return f.get_double()


func _save_best(value: float) -> void:
	var f := FileAccess.open(SAVE_PATH, FileAccess.WRITE)
	if f == null:
		return
	f.store_double(value)
