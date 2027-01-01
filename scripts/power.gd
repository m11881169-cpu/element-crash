extends Node3D
# An elemental shot (fireball or water orb) with a trail, plus the hit burst.

var colour := Color.WHITE
var target: CharacterBody3D
var direction := Vector3.FORWARD
var life := 1.6

func _ready() -> void:
	var ball := MeshInstance3D.new()
	var mesh := SphereMesh.new()
	mesh.radius = 0.28
	mesh.height = 0.56
	ball.mesh = mesh
	ball.material_override = _glow(colour.lightened(0.4))
	add_child(ball)
	var trail := _sparks(colour, 40, 0.35, 0.8)
	trail.local_coords = false
	add_child(trail)

func _physics_process(delta: float) -> void:
	life -= delta
	position += direction * 14.0 * delta
	if is_instance_valid(target) and target.lives > 0 and position.distance_to(target.position) < 0.9:
		target.take_hit(Vector3(direction.x, 0, direction.z).normalized(), 1.3)
		queue_free()
	elif life <= 0.0:
		queue_free()

static func _glow(c: Color) -> StandardMaterial3D:
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.albedo_color = c
	return mat

static func _sparks(c: Color, count: int, time: float, speed: float) -> CPUParticles3D:
	var p := CPUParticles3D.new()
	var mesh := SphereMesh.new()
	mesh.radius = 0.13
	mesh.height = 0.26
	mesh.radial_segments = 8
	mesh.rings = 4
	mesh.material = _glow(c)
	p.mesh = mesh
	p.amount = count
	p.lifetime = time
	p.direction = Vector3.UP
	p.spread = 180.0
	p.gravity = Vector3.ZERO
	p.initial_velocity_min = speed * 0.5
	p.initial_velocity_max = speed
	var shrink := Curve.new()
	shrink.add_point(Vector2(0, 1))
	shrink.add_point(Vector2(1, 0))
	p.scale_amount_curve = shrink
	return p

static func burst(parent: Node, at: Vector3, c: Color) -> void:
	var p := _sparks(c, 24, 0.4, 6.0)
	p.one_shot = true
	p.explosiveness = 1.0
	p.position = at
	parent.add_child(p)
	parent.get_tree().create_timer(0.8).timeout.connect(p.queue_free)
