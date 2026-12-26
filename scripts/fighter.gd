extends CharacterBody3D
# One fighter. Moves freely around the island and always faces the opponent.

const SPEED := 6.0
const JUMP := 10.0
const GRAVITY := 28.0
const REACH := 2.0
const HEIGHT := 2.3

var display_name := "Fighter"
var picture: Texture2D
var is_bot := false
var target: CharacterBody3D
var spawn := Vector3.ZERO
var wish := Vector3.ZERO   # direction the player wants to move (set by main.gd)

var lives := 3
var damage := 0.0          # higher damage = bigger knockback
var cooldown := 0.0
var stun := 0.0
var jumps := 0
var walk_time := 0.0
var sprite: Sprite3D

func _ready() -> void:
	var shape := CollisionShape3D.new()
	var capsule := CapsuleShape3D.new()
	capsule.radius = 0.4
	capsule.height = HEIGHT
	shape.shape = capsule
	add_child(shape)
	collision_layer = 2    # fighters pass through each other
	collision_mask = 1
	sprite = Sprite3D.new()
	sprite.texture = picture
	sprite.pixel_size = HEIGHT / picture.get_height()
	sprite.billboard = BaseMaterial3D.BILLBOARD_FIXED_Y
	sprite.alpha_cut = SpriteBase3D.ALPHA_CUT_DISCARD
	add_child(sprite)
	position = spawn

func _physics_process(delta: float) -> void:
	if lives <= 0:
		return
	cooldown = max(cooldown - delta, 0.0)
	stun = max(stun - delta, 0.0)
	velocity.y -= GRAVITY * delta
	if is_on_floor():
		jumps = 0

	var move := Vector3.ZERO
	var jump := false
	var hit := false
	if stun <= 0.0:
		if is_bot:
			var gap := target.position - position
			var flat := Vector3(gap.x, 0, gap.z)
			if flat.length() > 1.5:
				move = flat.normalized() * 0.65
			hit = flat.length() <= REACH and absf(gap.y) < 1.3 and randf() < 0.025
			jump = is_on_floor() and gap.y > 1.2
			# Head back to the middle instead of walking off.
			if Vector2(position.x, position.z).length() > 8.5:
				move = Vector3(-position.x, 0, -position.z).normalized()
				jump = velocity.y < -3.0
		else:
			move = wish
			jump = Input.is_action_just_pressed("jump")
			hit = Input.is_action_just_pressed("attack")
		velocity.x = move.x * SPEED
		velocity.z = move.z * SPEED

	if jump and jumps < 2:
		velocity.y = JUMP
		jumps += 1
	if hit and cooldown <= 0.0:
		attack()

	move_and_slide()

	# Small bounce so a flat picture looks alive while walking.
	if move.length() > 0.1 and is_on_floor():
		walk_time += delta * 12.0
		sprite.position.y = absf(sin(walk_time)) * 0.12
	else:
		sprite.position.y = 0.0

	if position.y < -8.0:
		lose_life()

func attack() -> void:
	cooldown = 0.45
	var tween := create_tween()
	tween.tween_property(sprite, "scale", Vector3(1.2, 0.92, 1.0), 0.07)
	tween.tween_property(sprite, "scale", Vector3.ONE, 0.1)
	var gap := target.position - position
	var flat := Vector3(gap.x, 0, gap.z)
	if flat.length() <= REACH and absf(gap.y) < 1.3:
		target.take_hit(flat.normalized())

func take_hit(direction: Vector3) -> void:
	damage += 12.0
	var power := 6.0 + damage * 0.12
	velocity = direction * power + Vector3.UP * power * 0.7
	stun = 0.15 + damage * 0.002
	sprite.modulate = Color(1, 0.5, 0.5)
	create_tween().tween_property(sprite, "modulate", Color.WHITE, 0.25)

func lose_life() -> void:
	lives -= 1
	damage = 0.0
	velocity = Vector3.ZERO
	position = Vector3(spawn.x, 5.0, spawn.z)
	if lives <= 0:
		visible = false
