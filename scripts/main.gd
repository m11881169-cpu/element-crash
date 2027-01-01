extends Node3D
# Builds the arena, the two fighters, the camera and the on-screen controls.

const Fighter := preload("res://scripts/fighter.gd")
const Joystick := preload("res://scripts/joystick.gd")

var player: CharacterBody3D
var bot: CharacterBody3D
var hud: Label
var stick: Control
var camera: Camera3D
var heading := Vector3.FORWARD   # from the player towards the enemy
var shake := 0.0

func _ready() -> void:
	_add_action("left", [KEY_A, KEY_LEFT])
	_add_action("right", [KEY_D, KEY_RIGHT])
	_add_action("forward", [KEY_W, KEY_UP])
	_add_action("back", [KEY_S, KEY_DOWN])
	_add_action("jump", [KEY_SPACE])
	_add_action("attack", [KEY_J, KEY_F])
	_add_action("power", [KEY_K, KEY_G])
	_add_action("restart", [KEY_R])
	_build_world()
	player = _fighter("Ryder", Color(0.9, 0.15, 0.08), Vector3(0, 2, 4), false)
	bot = _fighter("Nova", Color(0.45, 0.22, 0.85), Vector3(0, 2, -3), true)
	bot.element = "water"
	player.target = bot
	bot.target = player
	add_child(player)
	add_child(bot)
	_build_ui()
	_update_camera(1.0)

func _add_action(action: String, keys: Array) -> void:
	if InputMap.has_action(action):
		return
	InputMap.add_action(action)
	for key in keys:
		var event := InputEventKey.new()
		event.physical_keycode = key
		InputMap.action_add_event(action, event)

func _fighter(n: String, c: Color, at: Vector3, is_bot: bool) -> CharacterBody3D:
	var f := Fighter.new()
	f.display_name = n
	f.colour = c
	f.spawn = at
	f.is_bot = is_bot
	return f

func _build_world() -> void:
	var island := StaticBody3D.new()
	island.position = Vector3(0, -0.5, 0)
	var shape := CollisionShape3D.new()
	var disc := CylinderShape3D.new()
	disc.radius = 10.0
	disc.height = 1.0
	shape.shape = disc
	island.add_child(shape)
	island.add_child(_cylinder(10.0, 10.0, 1.0, Color(0.33, 0.68, 0.3)))
	add_child(island)
	var rock := _cylinder(9.6, 1.5, 7.0, Color(0.42, 0.3, 0.23))
	rock.position.y = -4.5
	add_child(rock)
	# A ring and some stones so you can see yourself moving.
	var ring := _cylinder(4.0, 4.0, 0.02, Color(0.75, 0.7, 0.55))
	ring.position.y = 0.01
	add_child(ring)
	var inner := _cylinder(3.7, 3.7, 0.02, Color(0.38, 0.73, 0.33))
	inner.position.y = 0.02
	add_child(inner)
	for i in 14:
		var angle := TAU * i / 14.0
		var stone := _box(Vector3(0.6, 0.45, 0.6), Color(0.6, 0.6, 0.65))
		stone.position = Vector3(cos(angle) * 9.2, 0.2, sin(angle) * 9.2)
		stone.rotation.y = -angle
		add_child(stone)
	# Faraway floating islands.
	for spot in [Vector3(-26, -3, -30), Vector3(24, 2, -38), Vector3(34, -6, 8), Vector3(-32, 3, 16), Vector3(4, -2, 40)]:
		var far := _cylinder(5.0, 0.5, 6.0, Color(0.45, 0.45, 0.5))
		far.position = spot
		add_child(far)
		var grass := _cylinder(5.2, 5.2, 0.6, Color(0.35, 0.62, 0.35))
		grass.position = spot + Vector3(0, 3.2, 0)
		add_child(grass)

	camera = Camera3D.new()
	camera.fov = 65
	add_child(camera)

	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-50, -30, 0)
	sun.light_energy = 0.75
	sun.shadow_enabled = true
	sun.directional_shadow_max_distance = 40.0
	add_child(sun)

	var sky_material := ProceduralSkyMaterial.new()
	sky_material.sky_top_color = Color(0.2, 0.35, 0.75)
	sky_material.sky_horizon_color = Color(0.95, 0.7, 0.55)
	sky_material.ground_horizon_color = Color(0.95, 0.7, 0.55)
	sky_material.ground_bottom_color = Color(0.25, 0.2, 0.4)
	var sky := Sky.new()
	sky.sky_material = sky_material
	var env := Environment.new()
	env.background_mode = Environment.BG_SKY
	env.sky = sky
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(0.7, 0.7, 0.8)
	env.ambient_light_energy = 0.45
	var world := WorldEnvironment.new()
	world.environment = env
	add_child(world)

func _cylinder(top: float, bottom: float, height: float, c: Color) -> MeshInstance3D:
	var mesh := CylinderMesh.new()
	mesh.top_radius = top
	mesh.bottom_radius = bottom
	mesh.height = height
	var mat := StandardMaterial3D.new()
	mat.albedo_color = c
	var node := MeshInstance3D.new()
	node.mesh = mesh
	node.material_override = mat
	return node

func _box(size: Vector3, c: Color) -> MeshInstance3D:
	var mesh := BoxMesh.new()
	mesh.size = size
	var mat := StandardMaterial3D.new()
	mat.albedo_color = c
	var node := MeshInstance3D.new()
	node.mesh = mesh
	node.material_override = mat
	return node

func _build_ui() -> void:
	var layer := CanvasLayer.new()
	add_child(layer)
	hud = Label.new()
	hud.set_anchors_and_offsets_preset(Control.PRESET_TOP_WIDE)
	hud.offset_top = 20
	hud.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	hud.add_theme_font_size_override("font_size", 32)
	layer.add_child(hud)
	stick = Joystick.new()
	layer.add_child(stick)
	_button(layer, "HIT", "attack", Control.PRESET_BOTTOM_RIGHT, Vector2(-330, -170))
	_button(layer, "JUMP", "jump", Control.PRESET_BOTTOM_RIGHT, Vector2(-170, -170))
	_button(layer, "POWER", "power", Control.PRESET_BOTTOM_RIGHT, Vector2(-170, -330))
	_button(layer, "AGAIN", "restart", Control.PRESET_TOP_RIGHT, Vector2(-170, 80))

# TouchScreenButton supports several fingers at once (move and jump together).
func _button(layer: CanvasLayer, text: String, action: String, corner: int, offset: Vector2) -> void:
	var anchor := Control.new()
	anchor.mouse_filter = Control.MOUSE_FILTER_IGNORE
	layer.add_child(anchor)
	anchor.set_anchors_and_offsets_preset(corner)
	var button := TouchScreenButton.new()
	var shape := RectangleShape2D.new()
	shape.size = Vector2(140, 140)
	button.shape = shape
	button.action = action
	button.position = offset + Vector2(70, 70)
	anchor.add_child(button)
	var label := Label.new()
	label.text = text
	label.size = Vector2(140, 140)
	label.position = offset
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	label.add_theme_font_size_override("font_size", 36)
	var style := StyleBoxFlat.new()
	style.bg_color = Color(0, 0, 0, 0.35)
	style.set_corner_radius_all(30)
	label.add_theme_stylebox_override("normal", style)
	anchor.add_child(label)

# Keeps the camera behind the player, looking towards the enemy.
func _update_camera(weight: float) -> void:
	var gap := bot.position - player.position
	gap.y = 0
	# Do not swing round wildly when the fighters are on top of each other.
	if gap.length() > 1.5 and bot.lives > 0 and bot.position.y > -2.0:
		heading = heading.slerp(gap.normalized(), weight).normalized()
	var base := player.position
	base.y = max(base.y, 0.0)
	var side := heading.cross(Vector3.UP)
	var wanted := base - heading * 5.5 + side * 1.5 + Vector3(0, 3.0, 0)   # over the shoulder
	camera.position = camera.position.lerp(wanted, min(weight * 3.0, 1.0))
	camera.look_at(base + heading * 3.0 + side * 0.4 + Vector3(0, 0.6, 0))

func _physics_process(delta: float) -> void:
	var move: Vector2 = stick.value
	if move == Vector2.ZERO:
		move = Input.get_vector("left", "right", "forward", "back")
	var side := heading.cross(Vector3.UP)
	player.wish = (side * move.x - heading * move.y).limit_length(1.0)
	_update_camera(min(delta * 3.0, 1.0))
	# Camera shake after a hit.
	shake = max(shake - delta, 0.0)
	camera.h_offset = randf_range(-shake, shake) * 0.5
	camera.v_offset = randf_range(-shake, shake) * 0.5

func _process(_delta: float) -> void:
	if Input.is_action_just_pressed("restart"):
		get_tree().reload_current_scene()
		return
	var text := "%s  %d%%  lives %d          %s  %d%%  lives %d" % [
		player.display_name, player.damage, player.lives,
		bot.display_name, bot.damage, bot.lives]
	if player.lives <= 0:
		text += "\nNova wins!"
		bot.set_physics_process(false)
	elif bot.lives <= 0:
		text += "\nRyder wins!"
		player.set_physics_process(false)
	hud.text = text
