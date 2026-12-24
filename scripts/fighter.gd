extends CharacterBody3D
# One fighter. Movement stays on the X (left/right) and Y (up/down) axes.

const SPEED := 6.0
const JUMP := 11.0
const GRAVITY := 28.0
const REACH := 1.7

var display_name := "Fighter"
var colour := Color.WHITE
var is_bot := false
var target: CharacterBody3D
var spawn := Vector3.ZERO

var lives := 3
var damage := 0.0        # higher damage = bigger knockback
var facing := 1.0
var cooldown := 0.0
var stun := 0.0
var jumps := 0
var body: Node3D

func _ready() -> void:
	var shape := CollisionShape3D.new()
	var capsule := CapsuleShape3D.new()
	capsule.radius = 0.45
	capsule.height = 1.8
	shape.shape = capsule
	add_child(shape)
	# Fighters pass through each other but stand on the platform (layer 1).
	collision_layer = 2
	collision_mask = 1
	body = Node3D.new()
	add_child(body)
	var mesh := CapsuleMesh.new()
	mesh.radius = 0.45
	mesh.height = 1.8
	_part(mesh, Vector3.ZERO, colour)
	var visor := BoxMesh.new()
	visor.size = Vector3(0.3, 0.18, 0.7)
	_part(visor, Vector3(0.35, 0.45, 0), Color.BLACK)
	position = spawn

func _part(mesh: Mesh, offset: Vector3, c: Color) -> void:
	var node := MeshInstance3D.new()
	var mat := StandardMaterial3D.new()
	mat.albedo_color = c
	node.mesh = mesh
	node.material_override = mat
	node.position = offset
	body.add_child(node)

func _physics_process(delta: float) -> void:
	if lives <= 0:
		return
	cooldown = max(cooldown - delta, 0.0)
	stun = max(stun - delta, 0.0)
	velocity.y -= GRAVITY * delta
	if is_on_floor():
		jumps = 0

	var move := 0.0
	var jump := false
	var hit := false
	if stun <= 0.0:
		if is_bot:
			var gap := target.position.x - position.x
			if absf(gap) > 1.3:
				move = signf(gap)
			hit = absf(gap) <= REACH and absf(target.position.y - position.y) < 1.2 and randf() < 0.04
			jump = is_on_floor() and target.position.y > position.y + 1.0
			# Recover instead of chasing off the edge.
			if absf(position.x) > 7.0:
				move = -signf(position.x)
				jump = velocity.y < -3.0
		else:
			move = Input.get_axis("left", "right")
			jump = Input.is_action_just_pressed("jump")
			hit = Input.is_action_just_pressed("attack")
		velocity.x = move * SPEED
		if move != 0.0:
			facing = signf(move)

	if jump and jumps < 2:
		velocity.y = JUMP
		jumps += 1
	if hit and cooldown <= 0.0:
		attack()

	velocity.z = 0.0
	move_and_slide()
	position.z = 0.0
	body.rotation.y = 0.0 if facing > 0 else PI

	if position.y < -8.0 or absf(position.x) > 18.0:
		lose_life()

func attack() -> void:
	cooldown = 0.45
	var tween := create_tween()
	tween.tween_property(body, "scale", Vector3(1.35, 0.9, 1.0), 0.07)
	tween.tween_property(body, "scale", Vector3.ONE, 0.1)
	var gap := target.position - position
	if gap.x * facing >= -0.2 and absf(gap.x) <= REACH and absf(gap.y) < 1.2:
		target.take_hit(facing)

func take_hit(direction: float) -> void:
	damage += 12.0
	var power := 6.0 + damage * 0.12
	velocity = Vector3(direction * power, power * 0.7, 0)
	stun = 0.15 + damage * 0.002

func lose_life() -> void:
	lives -= 1
	damage = 0.0
	velocity = Vector3.ZERO
	position = Vector3(spawn.x, 5.0, 0)
	if lives <= 0:
		visible = false
