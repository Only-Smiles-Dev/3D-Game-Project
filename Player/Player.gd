extends CharacterBody3D

@export var camera_smooth_speed = 0.15
@export var velocity_smooth_speed = 0.08

@export var h_sensitivity = 3
@export var v_sensitivity = 3.5

@export var clamp_max = -80
@export var clamp_min = 25

@export var walk_speed = 3.0
@export var run_speed = 6.0
const JUMP_VELOCITY = 4.5

var is_running = false

var move_speed = 3.0

var intended_velocity = Vector2.ZERO

var free_move = true

var velocity_smooth_amount = 0.0
var smoothed_velocity = Vector2.ZERO

var camera_smooth_amount = Vector2.ZERO
var camera_stop_threshold = 0.01
var movement_error_threshold = 0.01

# Get the gravity from the project settings to be synced with RigidBody nodes.
var gravity = ProjectSettings.get_setting("physics/3d/default_gravity")

@onready var camera_anchor = $"Camera Anchor"
#@onready var animation_player = $Model/Player/AnimationPlayer
@onready var model = $Model

func _ready():
	#Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	pass

func _physics_process(delta):
	# Add the gravity.
	if not is_on_floor():
		velocity.y -= gravity * delta

	# Handle jump.
	if Input.is_action_just_pressed("Jump") and is_on_floor():
		velocity.y = JUMP_VELOCITY

	# Get the input direction and handle the movement/deceleration.
	# As good practice, you should replace UI actions with custom gameplay actions.
	var input_dir = Input.get_vector("Left", "Right", "Forwards", "Back")
	var camera_input_dir = Input.get_vector("Camera Left", "Camera Right", "Camera Up", "Camera Down")
	var direction = (transform.basis * Vector3(input_dir.x, 0, input_dir.y)).normalized()
	print(direction)
	
	#Speed determination
	if Input.is_action_pressed("Run"):
		is_running = true
		move_speed = run_speed
	else:
		is_running = false
		if direction:
			move_speed = walk_speed
	if input_dir == Vector2.ZERO:
		move_speed = 0.0
	
	if abs(smoothed_velocity.x) <= movement_error_threshold && abs(smoothed_velocity.y) <= movement_error_threshold:
		smoothed_velocity = Vector2.ZERO
	
	#Velocity smoothing
	intended_velocity = Vector2(direction.x, direction.z) * move_speed
	var velocity_tween = get_tree().create_tween()
	velocity_tween.tween_property(self,"smoothed_velocity",intended_velocity, velocity_smooth_speed)
	
	if direction:
		if ! is_running:
			#if animation_player.current_animation != "Walk":
				#_play_animation("Walk")
				GlobalSignalHandler.emit_signal("player_running", false)
		else:
			#if animation_player.current_animation != "Run":
				#_play_animation("Run")
				GlobalSignalHandler.emit_signal("player_running", true)
	
		model.look_at(global_position + -direction)
		velocity.x = smoothed_velocity.x
		velocity.z = smoothed_velocity.y

	else:
		#if animation_player.current_animation != "Idle":
			#_play_animation("Idle")
			#GlobalSignalHandler.emit_signal("player_running", false)
		velocity.x = move_toward(smoothed_velocity.x, 0, move_speed)
		velocity.z = move_toward(smoothed_velocity.y, 0, move_speed)
	
	GlobalSignalHandler.emit_signal("player_position_sent", camera_anchor)
	
	#Smooths camera rotation
	var camera_tween = get_tree().create_tween()
	camera_tween.tween_property(self,"camera_smooth_amount",camera_input_dir, camera_smooth_speed)
	if abs(camera_smooth_amount.x) <= camera_stop_threshold:
		camera_smooth_amount.x = 0
	#Horizontal camera motion
	rotate_y(deg_to_rad(h_sensitivity * camera_smooth_amount.x))
	#Rotates model in the opposite direction of the camera so it looks like it's always standing still
	model.rotate_y(deg_to_rad(h_sensitivity * -camera_smooth_amount.x))
	
	move_and_slide()

func _play_animation(animation):
	pass
	#animation_player.play(animation)
