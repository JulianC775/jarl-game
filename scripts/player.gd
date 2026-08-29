extends CharacterBody3D

@export var walk_speed := 5.0
@export var sprint_speed := 8.0
@export var jump_velocity := 4.5
@export var mouse_sensitivity := 0.003
@export var acceleration := 12.0
## How fast the model swings around to face the direction of travel, in rad/s.
@export var turn_speed := 10.0
## jarl.glb is authored facing +Z, so it needs 180 to face its direction of travel.
@export_range(-180.0, 180.0, 90.0) var model_yaw_offset_degrees := 0.0

## Cross-fade lengths between clips, in seconds. Landing gets the longer fade because
## the jump clip is cut off mid-pose, so it has further to travel to reach the walk cycle.
const BLEND_TO_JUMP := 0.12
const BLEND_TO_WALK := 0.20

## Clamp for camera pitch, in radians.
const PITCH_MIN := -1.2
const PITCH_MAX := 0.5
## Planar speed below which the character counts as standing still.
const IDLE_SPEED := 0.15
const WALK_ANIM := "Walk"
const JUMP_ANIM := "Jump"

@onready var camera_pivot: Node3D = $CameraPivot
@onready var spring_arm: SpringArm3D = $CameraPivot/SpringArm3D
@onready var model: Node3D = $Model
@onready var anim: AnimationPlayer = $Model/AnimationPlayer

## Tracks the takeoff edge so the jump clip fires once instead of restarting every
## airborne frame -- a non-looping animation clears current_animation when it ends.
var _was_on_floor := true


func _ready() -> void:
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	# Without this the arm collides with our own capsule and jams the camera at the player.
	spring_arm.add_excluded_object(get_rid())
	# Start facing the offset direction, otherwise the model snaps around on first input.
	model.rotation.y = deg_to_rad(model_yaw_offset_degrees)
	# Cross-fade clip switches instead of snapping between poses.
	anim.set_blend_time(WALK_ANIM, JUMP_ANIM, BLEND_TO_JUMP)
	anim.set_blend_time(JUMP_ANIM, WALK_ANIM, BLEND_TO_WALK)


func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventMouseMotion and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
		# Yaw orbits the pivot; pitch tilts only the arm, so the body stays upright.
		camera_pivot.rotate_y(-event.relative.x * mouse_sensitivity)
		spring_arm.rotation.x = clampf(
			spring_arm.rotation.x - event.relative.y * mouse_sensitivity, PITCH_MIN, PITCH_MAX
		)
	elif event.is_action_pressed("ui_cancel"):
		# Escape releases the mouse; click to recapture.
		Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	elif event is InputEventMouseButton and event.pressed:
		Input.mouse_mode = Input.MOUSE_MODE_CAPTURED


func _physics_process(delta: float) -> void:
	if not is_on_floor():
		velocity += get_gravity() * delta

	if Input.is_action_just_pressed("jump") and is_on_floor():
		velocity.y = jump_velocity

	# Input is camera-relative: "forward" means away from the camera, not a fixed axis.
	# The pivot carries yaw only, so its basis is already flat.
	var input_dir := Input.get_vector("move_left", "move_right", "move_forward", "move_back")
	var direction := (camera_pivot.basis * Vector3(input_dir.x, 0.0, input_dir.y)).normalized()
	var speed := sprint_speed if Input.is_action_pressed("sprint") else walk_speed

	var target := direction * speed
	velocity.x = move_toward(velocity.x, target.x, acceleration * delta * speed)
	velocity.z = move_toward(velocity.z, target.z, acceleration * delta * speed)

	move_and_slide()

	_face_travel_direction(direction, delta)
	_update_animation()


## Turns the mesh toward where it is heading. The body itself never rotates, so
## the capsule and the camera orbit stay independent of which way the model looks.
func _face_travel_direction(direction: Vector3, delta: float) -> void:
	if direction.length_squared() < 0.01:
		return
	# A Node3D looks down its own -Z, hence the negated components.
	var target_yaw := atan2(-direction.x, -direction.z) + deg_to_rad(model_yaw_offset_degrees)
	model.rotation.y = lerp_angle(model.rotation.y, target_yaw, turn_speed * delta)


func _update_animation() -> void:
	if not is_on_floor():
		if _was_on_floor:
			anim.speed_scale = 1.0
			anim.play(JUMP_ANIM)
		_was_on_floor = false
		return
	_was_on_floor = true

	var planar_speed := Vector2(velocity.x, velocity.z).length()
	if planar_speed > IDLE_SPEED:
		# Scale playback with actual speed so sprinting does not look like a slow amble.
		anim.speed_scale = clampf(planar_speed / walk_speed, 0.6, 2.0)
		# assigned_animation survives pause(), which clears current_animation.
		if anim.assigned_animation != WALK_ANIM:
			# Landing from a jump, or first step -- start the walk cycle fresh.
			anim.play(WALK_ANIM)
		elif not anim.is_playing():
			# Resume mid-stride from wherever the legs froze.
			anim.play()
	elif anim.is_playing():
		# pause() holds the current pose; stop() would snap the legs back to the rest pose.
		anim.pause()
