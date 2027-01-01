extends Node2D
## A guest draws the host's actors over its own paused overworld. Never load
## resources by a path supplied by a peer.
const COLORS := [Color("#4ceaff"), Color("#ffce52")]
const OUTLINE := preload("res://game/coop/outline.gdshader")
var actors := {}
var targets := {}
var frames := {}
var hidden_nodes: Array[Node] = []
var camera := Camera2D.new()
var names: Array
var guest_hp := 0
var host_hp := 0
var ground: Node
var old_mode: ProcessMode
var old_camera: Camera2D

static func decorate(sprite: AnimatedSprite2D, seat: int, nickname: String) -> void:
	var shader := ShaderMaterial.new()
	shader.shader = OUTLINE
	shader.set_shader_parameter("outline_color", COLORS[seat])
	sprite.material = shader
	var tag := Label.new()
	tag.name = "CoopName"
	tag.text = nickname
	tag.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	tag.mouse_filter = Control.MOUSE_FILTER_IGNORE
	tag.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	tag.add_theme_font_size_override("font_size", 23)
	tag.add_theme_color_override("font_color", COLORS[seat])
	tag.add_theme_color_override("font_outline_color", Color("#131323"))
	tag.add_theme_constant_override("outline_size", 5)
	tag.size = Vector2(300, 28)
	tag.position = Vector2(-150, -56)
	tag.z_index = 12
	sprite.add_child(tag)

static func position_tags(host: AnimatedSprite2D, guest: AnimatedSprite2D) -> void:
	var first := host.get_node("CoopName") as Label
	var second := guest.get_node("CoopName") as Label
	var separation := host.global_position - guest.global_position
	var width := (first.get_minimum_size().x + second.get_minimum_size().x) / 2 + 8
	first.position.y = -56
	second.position.y = -56
	if absf(separation.x) < width and absf(separation.y) < 26:
		var upper := first if separation.y <= 0 else second
		upper.position.y -= 26

static func _actor(id: int, kind: String, body: Node2D, sprite: AnimatedSprite2D, hp: int, maximum: int) -> Array:
	var at := sprite.global_position if sprite else body.global_position
	return [id, kind, roundi(at.x), roundi(at.y), String(sprite.animation) if sprite else "",
		sprite.frame if sprite else 0, sprite.flip_h if sprite else false, hp, maximum, body.rotation]

static func snapshot(host: Player, guest: Player) -> Array:
	var rows := [_actor(0, "wizard", host, host.sprite, host.hp, host.max_hp),
		_actor(1, "wizard", guest, guest.sprite, guest.hp, guest.max_hp)]
	for group in [&"projectiles", &"enemies"]:
		for node in host.get_tree().get_nodes_in_group(group):
			var body := node as Node2D
			if not body or not body.is_visible_in_tree() or body.global_position.distance_squared_to(guest.global_position) > 1250.0 ** 2:
				continue
			var id := body.get_instance_id() & 0xffffffff
			if body is Enemy:
				rows.append(_actor(id, body.scene_file_path, body, body.get_node_or_null("Sprite"), body.hp, body.max_hp))
			elif body is Projectile and body.spell:
				rows.append(_actor(id, "shot", body, body.get_node_or_null("Sprite"), body.spell.projectile_color.to_rgba32(), roundi(body.spell.radius)))
			if rows.size() >= 150:
				return rows
	return rows

func begin(player: Player, area: Node, nicknames: Array) -> void:
	names = nicknames
	frames["wizard"] = player.sprite.sprite_frames
	old_camera = get_viewport().get_camera_2d()
	ground = area.get_node("Ground")
	old_mode = ground.process_mode
	ground.process_mode = PROCESS_MODE_ALWAYS
	get_tree().paused = true
	for group in [&"enemies", &"projectiles", &"summons", &"reward_drops", &"combat_fx"]:
		for node in get_tree().get_nodes_in_group(group):
			if node is Enemy:
				var sprite := node.get_node_or_null("Sprite") as AnimatedSprite2D
				if sprite:
					frames[node.scene_file_path] = sprite.sprite_frames
			if node is CanvasItem and node.visible:
				node.hide()
				hidden_nodes.append(node)
	for node in player.get_parent().get_children():
		if (node is HUD or node == player) and node.visible:
			node.hide()
			hidden_nodes.append(node)
	camera.position = player.global_position
	add_child(camera)
	camera.make_current()

func finish() -> void:
	for node in hidden_nodes:
		if is_instance_valid(node):
			node.show()
	if is_instance_valid(ground):
		ground.process_mode = old_mode
	if is_instance_valid(old_camera):
		old_camera.make_current()
	get_tree().paused = false
	queue_free()

func apply(rows: Array) -> void:
	host_hp = int(rows[0][7])
	guest_hp = int(rows[1][7])
	targets.clear()
	for row: Array in rows:
		var id := int(row[0])
		var kind: String = row[1]
		var at := Vector2(row[2], row[3])
		targets[id] = at
		if not actors.has(id):
			var actor := AnimatedSprite2D.new()
			actor.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
			actor.position = at
			add_child(actor)
			actors[id] = actor
			if kind == "shot" and Projectile.PROJECTILE_SPRITES.has_animation(row[4]):
				actor.sprite_frames = Projectile.PROJECTILE_SPRITES
				actor.offset = Projectile.SPRITE_HEAD_OFFSET
				actor.scale = Vector2.ONE * clampf(row[8] / Projectile.SPRITE_RADIUS_DIVISOR, Projectile.SPRITE_SCALE_MIN, Projectile.SPRITE_SCALE_MAX)
			elif frames.has(kind):
				actor.sprite_frames = frames[kind]
			else:
				var dot := Polygon2D.new()
				var radius := clampf(row[8], 3, 22) if kind == "shot" else 12.0
				dot.color = Color.hex(int(row[7])) if kind == "shot" else Color.INDIAN_RED
				for i in 12:
					dot.polygon = dot.polygon + PackedVector2Array([Vector2.RIGHT.rotated(i * TAU / 12) * radius])
				actor.add_child(dot)
			if id == 0 or id == 1:
				decorate(actor, id, names[id])
				var arrow := Polygon2D.new()
				arrow.name = "Aim"
				arrow.polygon = PackedVector2Array([Vector2(22,-6), Vector2(34,0), Vector2(22,6), Vector2(27,0)])
				arrow.color = COLORS[id]
				actor.add_child(arrow)
		var actor: AnimatedSprite2D = actors[id]
		if id == 0 or id == 1:
			actor.get_node("Aim").rotation = row[9]
		if kind == "shot":
			actor.rotation = row[9]
		if actor.sprite_frames and actor.sprite_frames.has_animation(row[4]):
			actor.animation = row[4]
			actor.frame = int(row[5])
			actor.flip_h = row[6]
	for id in actors.keys():
		if not targets.has(id):
			actors[id].queue_free()
			actors.erase(id)

func _process(delta: float) -> void:
	for id in actors:
		var actor: Node2D = actors[id]
		actor.position = actor.position.lerp(targets[id], 1.0 - exp(-30.0 * delta))
	if actors.has(1) and actors.has(0):
		position_tags(actors[0], actors[1])
		camera.position = actors[1].position
		actors[1].get_node("Aim").rotation = (get_global_mouse_position() - camera.position).angle()
