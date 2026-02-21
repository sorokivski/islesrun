extends Area3D

@export var water_density := 1.0
@export var drag := 3.0
@export var angular_drag := 1.0
@export var buoyancy_force := 20.0

var bodies := []

func _ready():
	body_entered.connect(_on_body_entered)
	body_exited.connect(_on_body_exited)

func _on_body_entered(body):
	if body is RigidBody3D:
		bodies.append(body)

func _on_body_exited(body):
	bodies.erase(body)

func _physics_process(delta):
	for body in bodies:
		if not is_instance_valid(body):
			continue

		_apply_buoyancy(body, delta)

func _apply_buoyancy(body: RigidBody3D, delta):
	var pos = body.global_transform.origin

	var water_height = global_transform.origin.y  

	var depth = water_height - pos.y

	if depth > 0:
		# upward force proportional to depth
		var force = Vector3.UP * buoyancy_force * depth
		body.apply_central_force(force)

		# Water drag (slows movement)
		body.linear_velocity = body.linear_velocity.lerp(Vector3.ZERO, drag * delta)

		# Spin drag
		body.angular_velocity = body.angular_velocity.lerp(Vector3.ZERO, angular_drag * delta)
