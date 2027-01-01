extends CharacterBody3D
# One fighter. Moves freely around the island and always faces the opponent.

const Power := preload("res://scripts/power.gd")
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
var model: Node3D          # the whole hero; turns to face the enemy
var torso: Node3D
var arms: Array[Node3D] = []
var legs: Array[Node3D] = []
var elbows: Array[Node3D] = []
var knees: Array[Node3D] = []
var paints: Array = []      # [material, real colour], used for the hit flash
var element := "fire"
var power_wait := 0.0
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
	_build_hero()
	position = spawn

# Heights are measured from the middle of the body (feet are at -1.15).
# Arms and legs are built from tapered tubes with round joints, so they look smooth.
func _build_hero() -> void:
	var water := element == "water"
	var jacket := _paint(colour)
	var trim := _paint(Color(0.15, 0.8, 0.95) if water else Color(1.0, 0.65, 0.1))
	var pants := _paint(Color(0.09, 0.09, 0.12))
	var skin := _paint(Color(0.72, 0.48, 0.34))
	var hair := _paint(Color(0.75, 0.9, 1.0) if water else Color(0.12, 0.07, 0.05))
	var boots := _paint(Color(0.22, 0.16, 0.13))
	var glow := _paint(power_colour(), true)
	model = Node3D.new()
	add_child(model)
	torso = _joint(model, Vector3(0, -0.15, 0))   # hips
	_ball(torso, Vector3(0, 0.02, 0), 0.2, pants, Vector3(1.05, 0.8, 0.8))
	_tube(torso, Vector3(0, 0.0, 0), 0.7, 0.18, 0.28, jacket, 0.72)
	_ball(torso, Vector3(0, 0.68, 0), 0.28, jacket, Vector3(1.1, 0.6, 0.75))   # shoulders
	_tube(torso, Vector3(0, 0.06, 0), 0.08, 0.2, 0.2, trim, 0.76)              # belt
	_tube(torso, Vector3(0, 0.12, 0.185), 0.5, 0.012, 0.012, trim)               # zip
	_tube(torso, Vector3(0, 0.74, 0), 0.14, 0.085, 0.08, skin)                 # neck
	_ball(torso, Vector3(0, 1.03, 0), 0.22, skin, Vector3(0.95, 1.08, 0.95))
	_ball(torso, Vector3(0, 1.1, -0.04), 0.235, hair, Vector3(1.04, 0.95, 1.02))
	for x in [-0.075, 0.075]:
		_ball(torso, Vector3(x, 1.04, 0.2), 0.028, pants)                       # eyes
	if water:
		_tube(torso, Vector3(0, 0.62, -0.23), 0.5, 0.05, 0.12, hair)            # ponytail
	else:
		for i in 5:
			var spike := _tube(torso, Vector3((i - 2) * 0.08, 1.23, 0.05), 0.17, 0.065, 0.0, hair)
			spike.rotation = Vector3(0.35, 0, -(i - 2) * 0.25)
	for side in [-1.0, 1.0]:
		var shoulder := _joint(torso, Vector3(side * 0.31, 0.66, 0))
		_ball(shoulder, Vector3.ZERO, 0.115, jacket)
		_tube(shoulder, Vector3(0, -0.4, 0), 0.4, 0.075, 0.1, jacket)
		var elbow := _joint(shoulder, Vector3(0, -0.4, 0))
		_ball(elbow, Vector3.ZERO, 0.076, jacket)
		_tube(elbow, Vector3(0, -0.34, 0), 0.34, 0.058, 0.075, skin)
		_tube(elbow, Vector3(0, -0.37, 0), 0.09, 0.075, 0.075, trim)            # wristband
		_ball(elbow, Vector3(0, -0.43, 0), 0.09, glow)                          # powered fist
		arms.append(shoulder)
		elbows.append(elbow)
		var hip := _joint(model, Vector3(side * 0.13, -0.15, 0))
		_ball(hip, Vector3.ZERO, 0.125, pants)
		_tube(hip, Vector3(0, -0.5, 0), 0.5, 0.095, 0.13, pants)
		var knee := _joint(hip, Vector3(0, -0.5, 0))
		_ball(knee, Vector3.ZERO, 0.097, pants)
		_tube(knee, Vector3(0, -0.34, 0), 0.34, 0.085, 0.095, pants)
		_tube(knee, Vector3(0, -0.46, 0), 0.18, 0.11, 0.095, boots)
		_ball(knee, Vector3(0, -0.43, 0.07), 0.11, boots, Vector3(1.0, 0.7, 1.5))
		legs.append(hip)
		knees.append(knee)

func power_colour() -> Color:
	return Color(0.15, 0.7, 1.0) if element == "water" else Color(1.0, 0.4, 0.05)

# A paint with a thin black cartoon outline.
func _paint(c: Color, shine := false) -> StandardMaterial3D:
	var mat := StandardMaterial3D.new()
	mat.albedo_color = c
	mat.roughness = 0.65
	mat.rim_enabled = true
	mat.rim = 0.4
	if shine:
		mat.emission_enabled = true
		mat.emission = c
	var line := StandardMaterial3D.new()
	line.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	line.albedo_color = Color(0.05, 0.03, 0.08)
	line.cull_mode = BaseMaterial3D.CULL_FRONT
	line.grow = true
	line.grow_amount = 0.014
	mat.next_pass = line
	paints.append([mat, c])
	return mat

func _joint(parent: Node3D, at: Vector3) -> Node3D:
	var node := Node3D.new()
	node.position = at
	parent.add_child(node)
	return node

# A tapered tube standing on "base". "depth" flattens it front to back.
func _tube(joint: Node3D, base: Vector3, height: float, bottom: float, top: float, mat: Material, depth := 1.0) -> MeshInstance3D:
	var mesh := CylinderMesh.new()
	mesh.bottom_radius = bottom
	mesh.top_radius = top
	mesh.height = height
	mesh.radial_segments = 20
	mesh.rings = 1
	var node := _mesh(joint, mesh, base + Vector3(0, height / 2.0, 0), mat)
	node.scale.z = depth
	return node

func _ball(joint: Node3D, at: Vector3, radius: float, mat: Material, stretch := Vector3.ONE) -> void:
	var mesh := SphereMesh.new()
	mesh.radius = radius
	mesh.height = radius * 2.0
	mesh.radial_segments = 20
	mesh.rings = 10
	_mesh(joint, mesh, at, mat).scale = stretch

func _mesh(joint: Node3D, mesh: Mesh, at: Vector3, mat: Material) -> MeshInstance3D:
	var node := MeshInstance3D.new()
	node.mesh = mesh
	node.material_override = mat
	node.position = at
	joint.add_child(node)
	return node

# The hero's front is +Z. A negative X angle swings a limb forwards.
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
	power_wait = max(power_wait - delta, 0.0)
	stun = max(stun - delta, 0.0)
	velocity.y -= GRAVITY * delta
	if is_on_floor():
		jumps = 0

	var move := Vector3.ZERO
	var jump := false
	var hit := false
	var power_move := false
	if stun <= 0.0:
		if is_bot:
			var gap := target.position - position
			var flat := Vector3(gap.x, 0, gap.z)
			if flat.length() > 1.5:
				move = flat.normalized() * 0.65
			hit = flat.length() <= REACH and absf(gap.y) < 1.3 and randf() < 0.025
			jump = is_on_floor() and gap.y > 1.2
			power_move = flat.length() > 3.5 and randf() < 0.008
			# Head back to the middle instead of walking off.
			if Vector2(position.x, position.z).length() > 8.5:
				move = Vector3(-position.x, 0, -position.z).normalized()
				jump = velocity.y < -3.0
		else:
			move = wish
			jump = Input.is_action_just_pressed("jump")
			hit = Input.is_action_just_pressed("attack")
			power_move = Input.is_action_just_pressed("power")
		velocity.x = move.x * SPEED
		velocity.z = move.z * SPEED

	if jump and jumps < 2:
		velocity.y = JUMP
		jumps += 1
	if hit and cooldown <= 0.0:
		attack()
	if power_move and power_wait <= 0.0:
		use_power()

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

# Fire: a fireball. Water: a water orb. It flies at the enemy.
func use_power() -> void:
	power_wait = 2.5
	punch_time = 0.35
	punch_arm = 1 - punch_arm
	var gap := target.position - position
	var shot := Power.new()
	shot.colour = power_colour()
	shot.target = target
	shot.direction = gap.normalized()
	shot.position = position + Vector3(0, 0.35, 0) + shot.direction * 0.8
	get_parent().add_child(shot)

func take_hit(direction: Vector3, strength := 1.0) -> void:
	damage += 12.0 * strength
	var power := (6.0 + damage * 0.12) * strength
	velocity = direction * power + Vector3.UP * power * 0.7
	stun = 0.15 + damage * 0.002
	for paint in paints:    # flash when hit
		paint[0].albedo_color = Color.WHITE
		create_tween().tween_property(paint[0], "albedo_color", paint[1], 0.25)
	var other: Color = Color.WHITE if target == null else target.power_colour()
	Power.burst(get_parent(), position + Vector3(0, 0.3, 0), other)
	get_parent().shake = 0.25 * strength

func lose_life() -> void:
	lives -= 1
	damage = 0.0
	velocity = Vector3.ZERO
	position = Vector3(spawn.x, 5.0, spawn.z)
	if lives <= 0:
		visible = false
