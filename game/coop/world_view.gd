extends Node2D
## A guest draws the host's actors over its own paused overworld. Never load
## resources by a path supplied by a peer.
const COLORS := [Color("#4ceaff"), Color("#ffce52")]
const OUTLINE := preload("res://game/coop/outline.gdshader")
var actors := {}
var targets := {}
const Sanctum := preload("res://game/coop/sanctum_view.gd")
const ART := [
	preload("res://data/sprites/beast_boss_frames.tres"),
	preload("res://data/sprites/bird_frames.tres"),
	preload("res://data/sprites/desert_mustache_frames.tres"),
	preload("res://data/sprites/fishy_frames.tres"),
	preload("res://data/sprites/head_boss_frames.tres"),
	preload("res://data/sprites/mustache_warrior_frames.tres"),
	preload("res://data/sprites/raptor_frames.tres"),
	preload("res://data/sprites/red_mustache_frames.tres"),
	preload("res://data/sprites/scorpion_frames.tres"),
	preload("res://data/sprites/slime_frames.tres"),
	preload("res://data/sprites/wolf_frames.tres"),
	preload("res://data/sprites/water_shot_frames.tres"),
	preload("res://data/sprites/spell_projectiles_frames.tres"),
	preload("res://data/sprites/spell_upgrades_frames.tres"),
	DesertStatue.STATIONARY_FRAMES, DesertStatue.GENERAL_FRAMES,
	preload("res://assets/sprites/roman_planted_shield_frames.tres")
]
var frames := {}
var sanctum := Sanctum.new()
var overworld: Node2D
var forest: Node2D
var title_visible := false
var local_arena: DesertStatueArena
var arena_visible := false
var arena_ui_visible := false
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
	var scale_factor := sprite.global_scale.x if sprite else 1.0
	var art := sprite.sprite_frames.resource_path.get_file() if sprite and sprite.sprite_frames else ""
	return [id, kind, roundi(at.x), roundi(at.y), String(sprite.animation) if sprite else "",
		sprite.frame if sprite else 0, sprite.flip_h if sprite else false, hp, maximum, body.rotation,
		art, snappedf(scale_factor,0.01), sprite.offset.x if sprite else 0, sprite.offset.y if sprite else 0]

static func _describe(body: Node2D) -> Array:
	var id := body.get_instance_id() & 0xffffffff
	if body is DesertStatue:
		if body.absorbed:
			return []
		var sprite: AnimatedSprite2D = body._sprite if body._phase_two() else body._stationary
		var kind := "possessed" if body.possessed and not body._phase_two() else "statue"
		return _actor(id,kind,body,sprite,body.hp,body.max_hp)
	if body is Enemy:
		var sprite := body.get_node_or_null("Sprite") as AnimatedSprite2D
		if not sprite or not sprite.visible:
			return []
		return _actor(id,"enemy",body,sprite,body.hp,body.max_hp)
	if body is Projectile and body.spell:
		var kind := "shot"
		if body.visual_override is DesertSpearVisual:
			kind = "spear"
		elif body.source is DesertStatue:
			kind = "general_spear"
		return _actor(id,kind,body,body.get_node_or_null("Sprite"),body.spell.projectile_color.to_rgba32(),roundi(body.spell.radius))
	if body is RewardDrop:
		var row := _actor(id,"reward",body,null,body._visual.modulate.to_rgba32(),0)
		row[4] = body._name_label.text
		return row
	if body is Summon:
		return _actor(id,"summon",body,null,body.hp,body.max_hp)
	return []

static func snapshot(host: Player, guest: Player) -> Array:
	var rows := [_actor(0, "wizard", host, host.sprite, host.hp, host.max_hp),
		_actor(1, "wizard", guest, guest.sprite, guest.hp, guest.max_hp)]
	var candidates: Array[Node2D] = []
	for group in [&"enemies", &"projectiles", &"summons", &"reward_drops"]:
		for node in host.get_tree().get_nodes_in_group(group):
			var body := node as Node2D
			if not body or body.is_queued_for_deletion() or body.global_position.distance_squared_to(guest.global_position) > 1250.0 ** 2:
				continue
			if not body.is_visible_in_tree():
				continue
			candidates.append(body)
	if candidates.size() > 148:
		candidates.sort_custom(func(a: Node2D,b: Node2D) -> bool:
			return a.global_position.distance_squared_to(guest.global_position) < b.global_position.distance_squared_to(guest.global_position))
	for body in candidates:
		var row := _describe(body)
		if not row.is_empty():
			rows.append(row)
		if rows.size() == 150:
			break
	return rows

static func capture(host: Player, guest: Player, area: Node) -> Dictionary:
	var rows := snapshot(host,guest)
	var arena := area.get_node_or_null("DesertStatueArena") as DesertStatueArena
	if arena and is_instance_valid(arena._phase_two_shield):
		var shield := arena._phase_two_shield
		rows.append(_actor(shield.get_instance_id() & 0xffffffff,"shield",shield,shield.get_node("RomanPlantedShield"),0,0))
	var fight := area.get_node_or_null("RaptorEncounter/FightHUD") as CanvasLayer
	var raptor := []
	if fight:
		var bar := fight.get_node("Panel/Health") as ProgressBar
		raptor = [fight.visible,bar.value,bar.max_value]
	return {"actors":rows, "sanctum":Sanctum.capture(arena), "forest":raptor}

func sync(packet: Dictionary) -> void:
	var in_forest: bool = not packet.forest.is_empty()
	if in_forest and not forest:
		title_visible = overworld.get_node("TitleLayer").visible
		overworld.get_node("TitleLayer").hide()
		overworld.hide()
		forest = preload("res://game/world/forest_placeholder.tscn").instantiate()
		forest.get_node("RaptorEncounter/Darkness").player_path = ^"../../../Party/Mirror"
		add_child(forest)
		forest.get_node("RaptorEncounter").set_physics_process(false)
	elif not in_forest and forest:
		forest.queue_free()
		forest = null
		overworld.show()
		overworld.get_node("TitleLayer").visible = title_visible
	if forest:
		forest.get_node("RaptorEncounter/FightHUD").visible = packet.forest[0]
		forest.get_node("RaptorEncounter/Darkness").visible = packet.forest[0]
		var bar := forest.get_node("RaptorEncounter/FightHUD/Panel/Health") as ProgressBar
		bar.max_value = packet.forest[2]
		bar.value = packet.forest[1]
	apply(packet.actors)
	sanctum.sync(packet.sanctum)

func begin(player: Player, area: Node, nicknames: Array) -> void:
	names = nicknames
	overworld = area
	for art: SpriteFrames in ART:
		frames[art.resource_path.get_file()] = art
	frames["wizard"] = player.sprite.sprite_frames
	local_arena = area.get_node_or_null("DesertStatueArena")
	if local_arena:
		arena_visible = local_arena.visible
		arena_ui_visible = local_arena._ui.visible
		local_arena.hide()
		local_arena._ui.hide()
	add_child(sanctum)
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
					frames[sprite.sprite_frames.resource_path.get_file()] = sprite.sprite_frames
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
	if forest:
		overworld.get_node("TitleLayer").visible = title_visible
	overworld.show()
	if is_instance_valid(local_arena):
		local_arena.visible = arena_visible
		local_arena._ui.visible = arena_ui_visible
	for node in hidden_nodes:
		if is_instance_valid(node):
			node.show()
	if is_instance_valid(ground):
		ground.process_mode = old_mode
	if is_instance_valid(old_camera):
		old_camera.make_current()
	get_tree().paused = false
	queue_free()

func _make_actor(row: Array) -> AnimatedSprite2D:
	var actor := AnimatedSprite2D.new()
	actor.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	actor.position = Vector2(row[2], row[3])
	add_child(actor)
	var id := int(row[0])
	var kind: String = row[1]
	if id < 2:
		decorate(actor, id, names[id])
		var arrow := Polygon2D.new()
		arrow.name = "Aim"
		arrow.polygon = PackedVector2Array([Vector2(22,-6), Vector2(34,0), Vector2(22,6), Vector2(27,0)])
		arrow.color = COLORS[id]
		actor.add_child(arrow)
	elif kind == "spear":
		actor.add_child(DesertSpearVisual.new())
	elif kind == "general_spear" or kind == "reward":
		var icon := Sprite2D.new()
		if kind == "reward":
			icon.texture = preload("res://assets/sprites/reward_diamond.png")
			icon.scale = Vector2.ONE * 2
			icon.modulate = Color.hex(int(row[7]))
			var label := Label.new()
			label.text = row[4]
			label.size = Vector2(240,24)
			label.position = Vector2(-120,-38)
			label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
			label.add_theme_constant_override("outline_size",4)
			actor.add_child(label)
		else:
			icon.texture = preload("res://assets/sprites/roman_general_spear.png")
			icon.scale = Vector2.ONE * 1.6
		actor.add_child(icon)
	elif kind == "summon":
		var ally := Polygon2D.new()
		ally.color = Color(0.5,0.7,1)
		ally.polygon = PackedVector2Array([Vector2(-10,-10),Vector2(10,-10),Vector2(10,10),Vector2(-10,10)])
		actor.add_child(ally)
	elif kind == "shot" and not frames.has(row[10]):
		var dot := Polygon2D.new()
		dot.color = Color.hex(int(row[7]))
		var points := PackedVector2Array()
		for i in 12:
			points.append(Vector2.RIGHT.rotated(i * TAU / 12) * clampf(row[8],3,22))
		dot.polygon = points
		actor.add_child(dot)
	return actor

func apply(rows: Array) -> void:
	host_hp = int(rows[0][7])
	guest_hp = int(rows[1][7])
	targets.clear()
	for row: Array in rows:
		var id := int(row[0])
		var kind: String = row[1]
		targets[id] = Vector2(row[2], row[3])
		if not actors.has(id):
			actors[id] = _make_actor(row)
		var actor: AnimatedSprite2D = actors[id]
		if id < 2:
			actor.get_node("Aim").rotation = row[9]
		if kind in ["shot","spear","general_spear","shield"]:
			actor.rotation = row[9]
		var art: SpriteFrames = frames.get("wizard" if id < 2 else row[10])
		if art and art.has_animation(row[4]) and kind not in ["spear","general_spear"]:
			if actor.sprite_frames != art:
				actor.sprite_frames = art
			actor.scale = Vector2.ONE * clampf(row[11],0.01,8.0)
			actor.offset = Vector2(row[12],row[13])
			actor.animation = row[4]
			actor.frame = int(row[5])
			actor.flip_h = row[6]
			actor.modulate = Color(1.35,1.1,0.7) if kind == "possessed" else Color.WHITE
	for id in actors.keys():
		if not targets.has(id):
			actors[id].queue_free()
			actors.erase(id)

func _process(delta: float) -> void:
	for id in actors:
		var actor: Node2D = actors[id]
		actor.position = targets[id] if actor.position.distance_to(targets[id]) > 300 else actor.position.lerp(targets[id], 1.0 - exp(-30.0 * delta))
	if actors.has(1) and actors.has(0):
		position_tags(actors[0], actors[1])
		camera.position = actors[1].position
		actors[1].get_node("Aim").rotation = (get_global_mouse_position() - camera.position).angle()
