extends Node3D
# Builds the arena, the two fighters, the camera and the on-screen controls.

const Fighter := preload("res://scripts/fighter.gd")

var player: CharacterBody3D
var bot: CharacterBody3D
var hud: Label

func _ready() -> void:
	_add_action("left", [KEY_A, KEY_LEFT])
	_add_action("right", [KEY_D, KEY_RIGHT])
	_add_action("jump", [KEY_W, KEY_UP, KEY_SPACE])
	_add_action("attack", [KEY_J, KEY_F])
	_add_action("restart", [KEY_R])
	_build_world()
	player = _fighter("Ryder", Color(0.9, 0.18, 0.1), Vector3(-4, 2, 0), false)
	bot = _fighter("Nova", Color(0.55, 0.3, 0.85), Vector3(4, 2, 0), true)
	player.target = bot
	bot.target = player
	add_child(player)
	add_child(bot)
	_build_ui()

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
	var platform := StaticBody3D.new()
	platform.position = Vector3(0, -0.5, 0)
	var shape := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = Vector3(16, 1, 4)
	shape.shape = box
	platform.add_child(shape)
	platform.add_child(_box(box.size, Color(0.35, 0.7, 0.3)))
	add_child(platform)
	var rock := _box(Vector3(11, 2.5, 3), Color(0.45, 0.33, 0.25))
	rock.position = Vector3(0, -2.25, 0)
	add_child(rock)

	var camera := Camera3D.new()
	camera.position = Vector3(0, 4, 14)
	camera.rotation_degrees.x = -8
	add_child(camera)

	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-50, -30, 0)
	add_child(sun)

	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color(0.45, 0.7, 0.95)
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(0.7, 0.7, 0.8)
	env.ambient_light_energy = 0.6
	var world := WorldEnvironment.new()
	world.environment = env
	add_child(world)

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
	_button(layer, "<", "left", Control.PRESET_BOTTOM_LEFT, Vector2(30, -170))
	_button(layer, ">", "right", Control.PRESET_BOTTOM_LEFT, Vector2(190, -170))
	_button(layer, "HIT", "attack", Control.PRESET_BOTTOM_RIGHT, Vector2(-330, -170))
	_button(layer, "JUMP", "jump", Control.PRESET_BOTTOM_RIGHT, Vector2(-170, -170))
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
