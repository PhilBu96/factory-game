extends CharacterBody3D

# TODO: ChatGPT Chat Jump Mechanik Verbesserung (Umstellung des Ghosts auf Area3D)

var block_rotation_y := 0
var occupied := {}

#Grid
@export var grid_size := 1.0

# Movement
var speed := 5.0
var mouse_sens := 0.002
@export var jump_force: float = 4.5

# Camera
@onready var camera: Camera3D = $Camera3D
@onready var raycast: RayCast3D = $Camera3D/RayCast3D
@onready var block_prefab: PackedScene = preload("res://prefabs/test_cube_w_collision.tscn")
@onready var ghost_block: PackedScene = preload("res://prefabs/test_cube_ghost.tscn")
var ghost

# Rotation (Mouse Look)
var rotation_x := 0.0

func _ready():
	Input.set_mouse_mode(Input.MOUSE_MODE_CAPTURED)
	ghost = ghost_block.instantiate()
	get_tree().current_scene.add_child.call_deferred(ghost)

func _input(event):
	if event.is_action_pressed("rotate_block"):
		block_rotation_y += 90
		if block_rotation_y >= 360:
			block_rotation_y = 0
			
	if event.is_action_pressed("rotate_block_left"):
		block_rotation_y -= 90
		if block_rotation_y >= 360:
			block_rotation_y = 0
			
	if event.is_action_pressed("rotate_block_right"):
			block_rotation_y += 90
			if block_rotation_y >= 360:
				block_rotation_y = 0
	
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
	var direction: Vector3 = Vector3.ZERO

	# Eingaben
	if Input.is_action_pressed("move_forward"):
		direction -= transform.basis.z
	if Input.is_action_pressed("move_backward"):
		direction += transform.basis.z
	if Input.is_action_pressed("move_left"):
		direction -= transform.basis.x
	if Input.is_action_pressed("move_right"):
		direction += transform.basis.x
	if Input.is_action_just_pressed("jump") and is_on_floor():
			velocity.y = jump_force

	direction = direction.normalized()

	# Movement
	velocity.x = direction.x * speed
	velocity.z = direction.z * speed

	# Gravity (einfach erstmal optional)
	if not is_on_floor():
		velocity.y -= 9.81 * delta
		

	move_and_slide()
	update_ghost()
	
func place_block() -> void:
	if raycast.is_colliding():
		var hit_point: Vector3 = raycast.get_collision_point()
		
		var snapped_position: Vector3 = Vector3(
			snap_to_grid(hit_point.x),
			snap_to_grid(hit_point.y),
			snap_to_grid(hit_point.z)
		)
		
#		var world_pos := snapped_position + Vector3(0, 0.5, 0)
#		var size := get_rotated_size(block_rotation_y)
#		
#		var cells := get_occupied_cells(world_pos, size)

		var origin := get_grid_key(snapped_position)
		var size := get_rotated_size(block_rotation_y)
		
		var cells := get_occupied_cells(origin, size)
		
		for c in cells:
			if occupied.has(c):
				return
		
		var block: Node = block_prefab.instantiate()
		get_tree().current_scene.add_child(block)
		
		block.global_position = snapped_position + Vector3(0, 0.5, 0)
		block.rotation_degrees.y = block_rotation_y
		
		for c in cells:
			occupied[c] = block
		
func snap_to_grid(value: float) -> float:
	return round(value / grid_size) * grid_size
	
func update_ghost():
	if raycast.is_colliding():
		var hit_point: Vector3 = raycast.get_collision_point()
		
		var snapped_position: Vector3 = Vector3(
			snap_to_grid(hit_point.x),
			snap_to_grid(hit_point.y),
			snap_to_grid(hit_point.z)
		)
		
		ghost.global_position = snapped_position + Vector3(0, 0.5, 0)
		ghost.rotation_degrees.y = block_rotation_y
		
func get_grid_key(pos: Vector3) -> Vector3i:
	return Vector3i(
	round(pos.x / grid_size),
	round(pos.y / grid_size),
	round(pos.z / grid_size)
	)
	
func get_block_half_extents(block: Node3D) -> Vector3:
	var mesh := block.get_node("MeshInstance3D") as MeshInstance3D
	var aabb := mesh.get_aabb()
	return aabb.size * 0.5
	
#func get_occupied_cells(world_pos: Vector3, size: Vector3) -> Array[Vector3i]:
#	var cells: Array[Vector3i] = []
#	
#	var min_pos: Vector3 = world_pos - size * 0.5
#	var max_pos: Vector3 = world_pos + size * 0.5
#	
#	max_pos -= Vector3.ONE * 0.001
#	
#	var min_cell := Vector3i(
#		floor(min_pos.x / grid_size),
#		floor(min_pos.y / grid_size),
#		floor(min_pos.z / grid_size)
#	)
#	
#	var max_cell := Vector3i(
#		floor(max_pos.x / grid_size),
#		floor(max_pos.y / grid_size),
#		floor(max_pos.z / grid_size)
#	)
#	
#	for x in range(min_cell.x, max_cell.x + 1):
#		for y in range(min_cell.y, max_cell.y + 1):
#			for z in range(min_cell.z, max_cell.z + 1):
#				cells.append(Vector3i(x, y, z))
#				
#	return cells

func get_occupied_cells(origin: Vector3i, size: Vector3i) -> Array[Vector3i]:
	var cells: Array[Vector3i] = []

	for x in range(size.x):
		for y in range(size.y):
			for z in range(size.z):
				cells.append(origin + Vector3i(x, y, z))

	return cells
	
#func get_rotated_size(rotation_y: int) -> Vector3:
#	rotation_y = rotation_y % 360
#
#	if rotation_y == 0 or rotation_y == 180:
#		return Vector3(2, 1, 1)
#
#	return Vector3(1, 1, 2)

func get_rotated_size(rotation_y: int) -> Vector3i:
	rotation_y = rotation_y % 360

	if rotation_y == 0 or rotation_y == 180:
		return Vector3i(2, 1, 1)

	return Vector3i(1, 1, 2)
	
