class_name Platform
extends StaticBody3D

## Seconds of flashing before the platform vanishes.
const WARN_TIME := 1.6

const BASE_COLOR := Color(0.62, 0.58, 0.52)
const WARN_COLOR := Color(0.95, 0.30, 0.12)

var lifetime := 7.0
var time_left := 7.0

var _material: StandardMaterial3D

@onready var mesh: MeshInstance3D = $MeshInstance3D


func _ready() -> void:
	add_to_group("platforms")
	time_left = lifetime
	# Each platform flashes on its own schedule, so it cannot share a material.
	_material = StandardMaterial3D.new()
	_material.albedo_color = BASE_COLOR
	_material.roughness = 0.75
	mesh.set_surface_override_material(0, _material)


func _process(delta: float) -> void:
	time_left -= delta
	if time_left <= 0.0:
		queue_free()
		return
	if time_left < WARN_TIME:
		# Flash accelerates as the platform runs out, so panic scales with danger.
		var urgency := 1.0 - time_left / WARN_TIME
		var flash := absf(sin(time_left * (10.0 + urgency * 26.0)))
		_material.albedo_color = BASE_COLOR.lerp(WARN_COLOR, flash)
		_material.emission_enabled = true
		_material.emission = WARN_COLOR
		_material.emission_energy_multiplier = flash * urgency * 1.5


## True when this platform will still be here long enough to be worth jumping to.
func is_viable(min_life: float) -> bool:
	return not is_queued_for_deletion() and time_left >= min_life
