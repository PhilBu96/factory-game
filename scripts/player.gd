extends CharacterBody3D

var rotation_y := 0

#Grid
var grid_size := 1.0

# Movement
var speed := 5.0
var mouse_sens := 0.002

# Camera
@onready var camera = $Camera3D
@onready var raycast = $Camera3D/RayCast3D
@onready var block_prefab = preload("res://prefabs/test_cube_w_collision.tscn")
@onready var ghost_block = preload("res://prefabs/test_cube_ghost.tscn")
var ghost

# Rotation (Mouse Look)
var rotation_x := 0.0

func _ready():
	Input.set_mouse_mode(Input.MOUSE_MODE_CAPTURED)
	ghost = ghost_block.instantiate()
	get_tree().current_scene.add_child.call_deferred(ghost)

func _input(event):
	if event.is_action_pressed("rotate_block"):
		rotation_y += 90
		if rotation_y >= 360:
			rotation_y = 0
	
	if event.is_action_pressed("place_block"):
		place_block()
		
	if event.is_action_pressed("ui_cancel"):
		Input.set_mouse_mode(Input.MOUSE_MODE_VISIBLE)
	
	if event is InputEventMouseMotion:
		# Yaw (links/rechts)
		rotate_y(-event.relative.x * mouse_sens)

		# Pitch (hoch/runter)
		rotation_x -= event.relative.y * mouse_sens
		rotation_x = clamp(rotation_x, deg_to_rad(-80), deg_to_rad(80))

		camera.rotation.x = rotation_x

func _physics_process(delta):
	var direction = Vector3.ZERO

	# Eingaben
	if Input.is_action_pressed("move_forward"):
		direction -= transform.basis.z
	if Input.is_action_pressed("move_backward"):
		direction += transform.basis.z
	if Input.is_action_pressed("move_left"):
		direction -= transform.basis.x
	if Input.is_action_pressed("move_right"):
		direction += transform.basis.x

	direction = direction.normalized()

	# Movement
	velocity.x = direction.x * speed
	velocity.z = direction.z * speed

	# Gravity (einfach erstmal optional)
	if not is_on_floor():
		velocity.y -= 9.81 * delta
		
	#Raycast debug
	#if raycast.is_colliding():
		#var hit = raycast.get_collider()
		#print("Raycast is colliding with ", hit.name)

	move_and_slide()
	update_ghost()
	
func place_block():
	if raycast.is_colliding():
		var hit_point = raycast.get_collision_point()
		
		var snapped_position = Vector3(
			snap_to_grid(hit_point.x),
			snap_to_grid(hit_point.y),
			snap_to_grid(hit_point.z)
		)
		
		var block = block_prefab.instantiate()
		get_tree().current_scene.add_child(block)
		block.global_position = snapped_position
		block.rotation_degrees.y = rotation_y
		
func snap_to_grid(value: float) -> float:
	return round(value / grid_size) * grid_size
	
func update_ghost():
	if raycast.is_colliding():
		var hit_point = raycast.get_collision_point()
		
		var snapped_position = Vector3(
			snap_to_grid(hit_point.x),
			snap_to_grid(hit_point.y),
			snap_to_grid(hit_point.z)
		)
		
		ghost.global_position = snapped_position
		ghost.rotation_degrees.y = rotation_y
