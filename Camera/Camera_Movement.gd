extends Camera3D

@export var camera_smooth_speed = 0.15

@export var h_sensitivity = 3
@export var v_sensitivity = 3.5

@export var clamp_max = -80
@export var clamp_min = 15

@export var normal_camera_distance = 3.0
@export var running_camera_distance = 3.5
@export var camera_distance_smooth_time = 0.3

@export var normal_FOV = 75.0
@export var running_FOV = 85.0
@export var FOV_smooth_time = 0.15

var player_collision_mask = 2
var collision_mask_value

var ideal_camera_distance
var smoothed_camera_distance

var ideal_FOV
var smoothed_FOV

var camera_anchor : Node3D

var camera_smooth_amount = Vector2.ZERO
var camera_stop_threshold = 0.01

var camera_position = Vector3.ZERO

var player_running = false

# Called when the node enters the scene tree for the first time.
func _ready() -> void:
	GlobalSignalHandler.player_position_sent.connect(_on_player_position_registered)
	GlobalSignalHandler.player_running.connect(_on_running_state_sent)
	
	ideal_camera_distance = normal_camera_distance
	smoothed_camera_distance = ideal_camera_distance
	
	ideal_FOV = normal_FOV
	smoothed_FOV = ideal_FOV
	
	collision_mask_value = pow(2, player_collision_mask - 1)

# Called every frame. 'delta' is the elapsed time since the previous frame.
func _physics_process(delta: float) -> void:
	var camera_input_dir = Input.get_vector("Camera Left", "Camera Right", "Camera Up", "Camera Down")
	#Smooths camera rotation
	var camera_tween = get_tree().create_tween()
	camera_tween.tween_property(self,"camera_smooth_amount",camera_input_dir, camera_smooth_speed)
	if abs(camera_smooth_amount.y) <= camera_stop_threshold:
		camera_smooth_amount.y = 0
		#Vertical rotation
	#for some reason, the game doesn't like me putting both horizontal and vertical rotation here at the same time
	camera_anchor.rotate_x(deg_to_rad(v_sensitivity * camera_smooth_amount.y))
	#clamps camera rotation
	camera_anchor.rotation.x = clamp(camera_anchor.rotation.x, deg_to_rad(clamp_max), deg_to_rad(clamp_min))
	
	var camera_direction_vector = (global_position - camera_anchor.global_position).normalized()
	
	#Collision raycasting
	var space_state = get_world_3d().direct_space_state
	var ray_origin = camera_anchor.global_position
	var ray_end = ray_origin + (camera_direction_vector * smoothed_camera_distance)
	var query = PhysicsRayQueryParameters3D.create(ray_origin, ray_end, collision_mask_value, [self])
	query.collision_mask
	var result = space_state.intersect_ray(query)
	
	var wall_camera_distance
	if result:
		wall_camera_distance = (result.position - camera_anchor.global_position).length()
	
	ideal_camera_distance = wall_camera_distance if result else running_camera_distance if player_running == true else normal_camera_distance
	ideal_FOV = normal_FOV if player_running == false else running_FOV
	
	#Camera position
	var camera_distance_tween = get_tree().create_tween()
	camera_distance_tween.tween_property(self, "smoothed_camera_distance", ideal_camera_distance, camera_smooth_speed).set_trans(Tween.TRANS_CUBIC)
	var intended_camera_position = camera_anchor.global_position + (camera_direction_vector * smoothed_camera_distance)
	global_position = intended_camera_position
	
	#Camera FOV
	var camera_FOV_tween = get_tree().create_tween()
	camera_FOV_tween.tween_property(self, "smoothed_FOV", ideal_FOV, FOV_smooth_time).set_trans(Tween.TRANS_CUBIC)
	fov = smoothed_FOV

func _on_player_position_registered(player_position):
	camera_anchor = player_position

func _on_running_state_sent(is_running):
	player_running = is_running
