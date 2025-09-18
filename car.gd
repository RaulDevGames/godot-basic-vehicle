extends Node3D

@onready var ball: RigidBody3D = $Ball
@onready var model: Node3D = $Model
@onready var ray_cast_3d: RayCast3D = $Model/RayCast3D
@onready var pivot: Marker3D = $Pivot
@onready var wheel_front_left: MeshInstance3D = $"Model/wheel-front-left"
@onready var wheel_front_right: MeshInstance3D = $"Model/wheel-front-right"

var speed_input = 0
var turn_input = 0
var acceleration = 30.0
var steering_angle = 20.0
var turn_speed = 3.0

var sphere_offset = Vector3(0, -1, 0)

var current_yaw = 0.0
var camera_smoothness = 2.0

var body_tilt = 15

func _ready() -> void:
	ray_cast_3d.add_exception(ball)

func _process(delta: float) -> void:
	speed_input = (
		Input.get_action_strength("up") -
		Input.get_action_strength("down")
	) * acceleration

	turn_input = (
		Input.get_action_strength("left") -
		Input.get_action_strength("right")
	) * deg_to_rad(steering_angle)
	
	wheel_front_left.rotation.y = turn_input
	wheel_front_right.rotation.y = turn_input

func _physics_process(delta: float) -> void:
	model.global_position = ball.global_position + sphere_offset
	pivot.global_position = ball.global_position
	current_yaw = lerp_angle(current_yaw, model.rotation.y, delta * camera_smoothness)
	pivot.rotation.y = current_yaw
	
	if not ray_cast_3d.is_colliding():
		return
		
	if speed_input > 1.0 or speed_input < 1.0:
		var current_basis = model.global_transform.basis
		var rotated_basis = current_basis.rotated(current_basis.y, turn_input)
		var smoothed_basis = current_basis.slerp(rotated_basis, delta * turn_speed)
		model.global_basis = smoothed_basis.orthonormalized()
		
	var direction = -model.global_transform.basis.z
	ball.apply_central_force(direction * speed_input)
	
	var t = -turn_input * ball.linear_velocity.length() / body_tilt
	model.rotation.z = lerp(model.rotation.z, t, 10 * delta)
	
	var normal = ray_cast_3d.get_collision_normal().normalized()
	var new_transform = align_with_y(model.global_transform, normal).orthonormalized()
	var interp = model.global_transform.interpolate_with(new_transform, delta * 10.0)
	var scale = model.global_transform.basis.get_scale()
	interp.basis = interp.basis.orthonormalized().scaled(scale)
	model.global_transform = interp

func align_with_y(transform: Transform3D, new_y: Vector3) -> Transform3D:
	transform.basis.y = new_y
	transform.basis.x = -transform.basis.z.cross(new_y).normalized()
	transform.basis.z = transform.basis.x.cross(new_y).normalized()
	return transform
