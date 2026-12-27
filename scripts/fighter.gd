extends CharacterBody3D
# One fighter. Moves freely around the island and always faces the opponent.

const SPEED := 6.0
const JUMP := 10.0
const GRAVITY := 28.0
const REACH := 2.0
const HEIGHT := 2.3

var display_name := "Fighter"
var colour := Color.WHITE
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
var model: Node3D          # the whole stickman; turns to face the enemy
var torso: Node3D
var arms: Array[Node3D] = []
var legs: Array[Node3D] = []
var elbows: Array[Node3D] = []
var knees: Array[Node3D] = []
var material: StandardMaterial3D
var punch_time := 0.0
var punch_arm := 0

func _ready() -> void:
	var shape := CollisionShape3D.new()
	var capsule := CapsuleShape3D.new()
	capsule.radius = 0.4
	capsule.height = HEIGHT
	shape.shape = capsule
	add_child(shape)
	collision_layer = 2    # fighters pass through each other
	collision_mask = 1
	_build_stickman()
	position = spawn

# Heights are measured from the middle of the body (feet are at -1.15).
func _build_stickman() -> void:
	material = StandardMaterial3D.new()
	material.albedo_color = colour
	model = Node3D.new()
	add_child(model)
	torso = _joint(model, Vector3(0, -0.15, 0))   # hips
	_bone(torso, 0.75)
	_ball(torso, Vector3(0, 1.02, 0), 0.27)
	for side in [-1.0, 1.0]:
		var shoulder := _joint(torso, Vector3(side * 0.14, 0.7, 0))
		_bone(shoulder, -0.45)
		var elbow := _joint(shoulder, Vector3(0, -0.45, 0))
		_bone(elbow, -0.42)
		_ball(elbow, Vector3(0, -0.45, 0), 0.11)     # fist
		arms.append(shoulder)
		elbows.append(elbow)
		var hip := _joint(model, Vector3(side * 0.13, -0.15, 0))
		_bone(hip, -0.5)
		var knee := _joint(hip, Vector3(0, -0.5, 0))
		_bone(knee, -0.47)
		_ball(knee, Vector3(0, -0.47, 0.08), 0.1)    # foot
		legs.append(hip)
		knees.append(knee)

func _joint(parent: Node3D, at: Vector3) -> Node3D:
	var node := Node3D.new()
	node.position = at
	parent.add_child(node)
	return node

# A rounded stick from the joint, upwards (positive) or downwards (negative).
func _bone(joint: Node3D, length: float) -> void:
	var mesh := CapsuleMesh.new()
	mesh.radius = 0.075
	mesh.height = absf(length) + 0.15
	_mesh(joint, mesh, Vector3(0, length / 2.0, 0))

func _ball(joint: Node3D, at: Vector3, radius: float) -> void:
	var mesh := SphereMesh.new()
	mesh.radius = radius
	mesh.height = radius * 2.0
	_mesh(joint, mesh, at)

func _mesh(joint: Node3D, mesh: Mesh, at: Vector3) -> void:
	var node := MeshInstance3D.new()
	node.mesh = mesh
	node.material_override = material
	node.position = at
	joint.add_child(node)

# The stickman's front is +Z. A negative X angle swings a limb forwards.
func _animate(delta: float, moving: bool) -> void:
	var gap := target.position - position
	if Vector2(gap.x, gap.z).length() > 0.05:
		model.rotation.y = lerp_angle(model.rotation.y, atan2(gap.x, gap.z), min(delta * 12.0, 1.0))
	punch_time = max(punch_time - delta, 0.0)
	var swing := 0.0
	if moving and is_on_floor():
		walk_time += delta * 11.0
		swing = sin(walk_time)
	model.position.y = absf(swing) * 0.08
	for i in 2:
		var way := 1.0 if i == 0 else -1.0
		var side := -way
		var leg_x := swing * way * 0.7
		var knee_x := maxf(-swing * way, 0.0) * 0.9
		var arm_x := -swing * way * 0.6
		var elbow_x := -0.5
		if not is_on_floor():
			leg_x = -0.5 if i == 0 else 0.25
			knee_x = 0.9
			arm_x = -0.6
		if punch_time > 0.0 and i == punch_arm:
			arm_x = -1.55
			elbow_x = 0.0
		legs[i].rotation.x = leg_x
		knees[i].rotation.x = knee_x
		arms[i].rotation = Vector3(arm_x, 0, side * 0.25)
		elbows[i].rotation.x = elbow_x
	torso.rotation.x = -0.35 if stun > 0.0 else (0.2 if punch_time > 0.0 else 0.0)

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

	_animate(delta, move.length() > 0.1)

	if position.y < -8.0:
		lose_life()

func attack() -> void:
	cooldown = 0.45
	punch_time = 0.22
	punch_arm = 1 - punch_arm     # left, right, left...
	var gap := target.position - position
	var flat := Vector3(gap.x, 0, gap.z)
	if flat.length() <= REACH and absf(gap.y) < 1.3:
		target.take_hit(flat.normalized())

func take_hit(direction: Vector3) -> void:
	damage += 12.0
	var power := 6.0 + damage * 0.12
	velocity = direction * power + Vector3.UP * power * 0.7
	stun = 0.15 + damage * 0.002
	material.albedo_color = Color.WHITE    # flash when hit
	create_tween().tween_property(material, "albedo_color", colour, 0.25)

func lose_life() -> void:
	lives -= 1
	damage = 0.0
	velocity = Vector3.ZERO
	position = Vector3(spawn.x, 5.0, spawn.z)
	if lives <= 0:
		visible = false
