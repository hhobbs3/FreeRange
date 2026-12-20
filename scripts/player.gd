extends CharacterBody2D
class_name Player

signal health_changed

# DASH
var can_dash : bool = true
const BASE_SPEED : float = 300.0
const MAX_SPEED : float = 500.0
const ACCELERATION : float = 50.0
const DECELERATION : float = 50.0
const SPEED_INCREMENT : float = 100.0
var speed : float = BASE_SPEED


# Get the gravity from the project settings to be synced with RigidBody nodes.
var gravity : float = ProjectSettings.get_setting("physics/2d/default_gravity")
var fall_gravity : float = gravity * 1.5

# SPRITE
@onready var animation_player_custom: AnimationPlayer = get_node_or_null("AnimationPlayerCustom") as AnimationPlayer
@onready var sprite_torso: Sprite2D = get_node_or_null("Sprites/PointTorso/SpriteTorso") as Sprite2D
@onready var point_arm_far: Node2D = get_node_or_null("Sprites/PointArmFar") as Node2D
@onready var point_head: Node2D = get_node_or_null("Sprites/PointHead") as Node2D
@onready var point_arm_near: Node2D = get_node_or_null("Sprites/PointArmNear") as Node2D
@onready var point_legs: Node2D = get_node_or_null("Sprites/PointLegs") as Node2D
@onready var sprite_heads: Sprite2D = get_node_or_null("Sprites/PointHead/SpriteHeads") as Sprite2D

const sprite_head_pos: Array[int] = [2, -100]

@onready var sprites: Node2D = get_node_or_null("Sprites") as Node2D
@export var sprite_player: Sprite2D


# collision
@onready var collision_shape : CollisionShape2D = get_node_or_null("CollisionShape") as CollisionShape2D
@onready var collision_shape_hitbox : CollisionShape2D = get_node_or_null("Hitbox/CollisionShapeHitbox") as CollisionShape2D


@onready var player_sprite_attack_box : Sprite2D = get_node_or_null("PlayerHorizontalAttack/PlayerCollisionHorizontalAttack/PlayerSpriteAttackBox") as Sprite2D
@onready var state_machine : StateMachine = get_node_or_null("StateMachine") as StateMachine

# APENDAGES
@onready var hand_main : Arm2D = get_node_or_null("HandMain") as Arm2D
@onready var hand_off : Arm2D = get_node_or_null("HandOff") as Arm2D


@export var knockback_power: int = 400



# JUMP
@export var jump_velocity : float = -400.0
var max_jumps: int = 10
var extra_jumps_velocity: float = jump_velocity / 2
var extra_jumps_count: int = 0
var on_ground : bool = true
var dive_velocity : float = 400
var wall_jump_velocity : float = 10000

# HEALTH
@onready var hurt_timer: Timer = get_node_or_null("Timer") as Timer
@export var max_health : int = 3
@onready var current_health: int = max_health
var is_hurt: bool = false

# ATTACK
@onready var player_collision_horizontal_attack : CollisionShape2D = get_node_or_null("PlayerHorizontalAttack/PlayerCollisionHorizontalAttack") as CollisionShape2D
var is_attacking: bool = false


signal facing_direction_changed(facing_right : bool)

# animation player stuff
@onready var animation_tree : AnimationTree = get_node_or_null("AnimationTree") as AnimationTree

func _ready() -> void:
	if sprite_player == null:
		sprite_player = _find_body_sprite()
	if animation_tree:
		animation_tree.active = true
	

func _physics_process(_delta : float) -> void:

	# Get the input direction
	var direction : Vector2 = Input.get_vector("move_left", "move_right", "move_up", "move_down")
	# Play animations
	update_animation(direction)
	# Flip the Sprite
	update_facing_direction(direction)

	# emit_signal("facing_direction_changed", !sprite_player.flip_h)

func update_animation(direction : Vector2) -> void:
	if animation_tree:
		animation_tree.set('parameters/Move/blend_position', direction.x)

func update_facing_direction(_direction : Vector2) -> void:
	var relative_position : Vector2 = global_position - get_global_mouse_position()
	# Flip the Sprite
	if relative_position.x > 0: # alt direction.x
		_apply_facing(-1)
		if hand_main:
			hand_main.z_index  = 2
			if hand_off:
				hand_off.z_index = -1

		if player_collision_horizontal_attack:
			player_collision_horizontal_attack.position.x = 15
	elif relative_position.x < 0:
		_apply_facing(1)
		if hand_main:
			hand_main.z_index  = -1
			if hand_off:
				hand_off.z_index = 2
		
		if player_collision_horizontal_attack:
			player_collision_horizontal_attack.position.x = -15

func _apply_facing(facing_sign: int) -> void:
	if sprites:
		sprites.scale.x = facing_sign
	elif sprite_player:
		sprite_player.flip_h = facing_sign < 0

func _find_body_sprite() -> Sprite2D:
	for node_name in ["SpriteCowboy", "SpriteChicken", "SpriteCapsule"]:
		var candidate := get_node_or_null(node_name)
		if candidate is Sprite2D:
			return candidate
	return null
	
# don't remember if needed...
func hurtByEnemy(area) -> void:
	current_health -= 10
	if current_health < 0:
		current_health = max_health
		
	is_hurt = true
	health_changed.emit()
	
	knockback(area.get_parent().velocity)
	# sprite_player.play("hurt")
	# sprite_player.play('reset')
	is_hurt = false
	
func knockback(enemy_velocity: Vector2) -> void:
	var knockback_direction = (enemy_velocity - velocity).normalized() * knockback_power
	velocity = knockback_direction
	move_and_slide()


func _on_area_2d_body_entered(body) -> void:
	if body.is_in_group('Hit'):
		body.take_damage()
	else:
		pass
		
func _on_area_2d_chicken_hitbox_area_entered(area) -> void:
	if area.is_in_group('enemy_attack'):
		take_damage(1)
		
func take_damage(damage) -> void:
	current_health -= damage
	velocity.y -= 100
	if current_health <= 0:
		print('health = ' + str(current_health))
		print('switch to die')
		print('die')
		# Transitioned.emit(self, "Die")


func update_collision_shape(r: float, h: float, r_deg: float, pos_y: int) -> void:
	# rotation, height, rotation degrees
	# standing = 7, 40, 0, -20
	# crouching = 9, 20, 0, -10
	# prone = 7, 38, 90, -7
	if collision_shape == null or collision_shape_hitbox == null:
		return
	collision_shape.shape.radius = r
	collision_shape_hitbox.shape.radius = r
	collision_shape.shape.height = h
	collision_shape_hitbox.shape.height = h
	collision_shape.rotation_degrees = r_deg
	collision_shape_hitbox.rotation_degrees = r_deg
	collision_shape.position = Vector2(0, pos_y)
	collision_shape_hitbox.position = Vector2(0, pos_y)
