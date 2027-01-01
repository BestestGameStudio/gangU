extends Node
const View := preload("res://game/coop/world_view.gd")
const LOCAL := "ws://127.0.0.1:8787"
const WATER := preload("res://data/spells/water_shot.tres")
@onready var player: Player = $"../Player"
@onready var loader: AreaLoader = $"../AreaLoader"
var socket: WebSocketPeer
var hosting := false
var guest: Player
var caster: SpellCaster
var view: View
var old_material: Material
var last_control := 0
var last_packet := 0
var last_ping := 0
var next_send := 0
var dash := false
var slots := 0
var paused_for_menu := false
var panel := PanelContainer.new()
var status := Label.new()
var nickname := LineEdit.new()
var code := LineEdit.new()
var endpoint := LineEdit.new()
var start := HBoxContainer.new()
var leave := Button.new()
var message := Label.new()

func _ready() -> void:
	process_mode = PROCESS_MODE_ALWAYS
	var layer := CanvasLayer.new()
	layer.layer = 30
	add_child(layer)
	layer.add_child(status)
	status.set_anchors_and_offsets_preset(Control.PRESET_CENTER_TOP)
	status.grow_horizontal = Control.GROW_DIRECTION_BOTH
	status.position.y = 12
	status.mouse_filter = Control.MOUSE_FILTER_IGNORE
	status.add_theme_constant_override("outline_size", 5)
	status.add_theme_font_size_override("font_size", 22)
	layer.add_child(panel)
	panel.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
	panel.grow_horizontal = Control.GROW_DIRECTION_BOTH
	panel.grow_vertical = Control.GROW_DIRECTION_BOTH
	panel.add_theme_stylebox_override("panel", UiStyle.panel())
	var box := VBoxContainer.new()
	box.custom_minimum_size.x = 400
	box.add_theme_constant_override("separation", 10)
	panel.add_child(box)
	var title := Label.new()
	title.text = "OVERWORLD CO-OP"
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.add_theme_font_size_override("font_size", 32)
	box.add_child(title)
	nickname.placeholder_text = "Your name"
	nickname.max_length = 16
	code.placeholder_text = "Room code to join"
	code.max_length = 8
	endpoint.placeholder_text = "Relay address (wss://…)"
	endpoint.text = ProjectSettings.get_setting("coop/relay_url", "")
	if endpoint.text == "" and (not OS.has_feature("web") or JavaScriptBridge.eval("location.protocol === 'http:'")):
		endpoint.text = LOCAL
	for field in [nickname, code, endpoint]:
		box.add_child(field)
	box.add_child(start)
	for host in [true, false]:
		var button := Button.new()
		button.text = "Create room" if host else "Join room"
		button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		button.pressed.connect(connect_room.bind(host))
		start.add_child(button)
	box.add_child(message)
	message.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	leave.text = "Leave room"
	leave.pressed.connect(stop.bind("Disconnected"))
	box.add_child(leave)
	var back := Button.new()
	back.text = "Back to game"
	back.pressed.connect(close)
	box.add_child(back)
	close()
	set_process(false)

func open() -> void:
	if not guest and not view and not get_tree().paused:
		get_tree().paused = true
		paused_for_menu = true
	panel.show()
	add_to_group("modal_ui")
	for field in [start, nickname, code, endpoint]:
		field.visible = socket == null
	if ProjectSettings.has_setting("coop/relay_url"):
		endpoint.hide()
	leave.visible = socket != null
	if socket == null:
		message.text = "Join a friend's overworld with starter spells. Your own game waits while you visit."

func close() -> void:
	if paused_for_menu:
		get_tree().paused = false
		paused_for_menu = false
	panel.hide()
	remove_from_group("modal_ui")

func _input(event: InputEvent) -> void:
	if event.is_action_pressed("ui_cancel") and (panel.visible or (socket and not get_tree().get_first_node_in_group("modal_ui"))):
		get_viewport().set_input_as_handled()
		if panel.visible:
			close()
		else:
			open()

func connect_room(host: bool) -> void:
	if socket:
		return
	if loader.current_area.scene_file_path != AreaLoader.OVERWORLD_SCENE or player.hp <= 0 or (get_tree().paused and not paused_for_menu):
		message.text = "Return to the overworld to connect."
		return
	var address := endpoint.text.strip_edges().trim_suffix("/")
	if not address.begins_with("wss://") and address != LOCAL:
		message.text = "Enter the secure relay address."
		return
	var room := code.text.strip_edges().to_upper()
	if not host and room.length() != 8:
		message.text = "Enter the eight-character room code."
		return
	var display := nickname.text.strip_edges()
	var valid := RegEx.create_from_string("^[\\p{L}\\p{N} _-]*$")
	if not valid.search(display):
		message.text = "Use letters, numbers, spaces, - or _."
		return
	hosting = host
	socket = WebSocketPeer.new()
	var route := "/v1/create" if host else "/v1/join/" + room.uri_encode()
	if socket.connect_to_url(address + route + "?name=" + display.uri_encode()) != OK:
		stop("Cannot connect to relay")
		return
	last_packet = Time.get_ticks_msec()
	last_ping = last_packet
	message.text = "Connecting…"
	open()
	set_process(true)

func _pair(names: Array) -> void:
	close()
	message.text = "Connected   |   %s + %s" % names
	if not hosting:
		view = View.new()
		add_child(view)
		view.begin(player, loader.current_area, names)
		return
	guest = preload("res://game/player/player.tscn").instantiate()
	guest.name = "Guest"
	guest.remote_controlled = true
	guest.terrain = player.terrain
	guest.position = player.position
	for offset in [Vector2.RIGHT, Vector2.LEFT, Vector2.DOWN, Vector2.UP]:
		var at: Vector2 = player.position + offset * 54
		if TerrainMotion.can_enter(player.terrain, at, false):
			guest.position = at
			break
	guest.remote_aim = guest.position + Vector2.DOWN
	var sprite := AnimatedSprite2D.new()
	sprite.name = "WizardSprite"
	sprite.sprite_frames = player.sprite.sprite_frames
	sprite.texture_filter = player.sprite.texture_filter
	guest.add_child(sprite)
	guest.get_node("SpiritMeter").process_mode = PROCESS_MODE_DISABLED
	caster = guest.get_node("SpellCaster")
	caster.remote_slots = 0
	get_parent().add_child(guest)
	player.companion = guest
	for i in caster.starting_spells.size():
		caster.assign_slot(i, caster.starting_spells[i])
	caster.unlock_spell(WATER)
	caster.assign_slot(2, WATER)
	old_material = player.sprite.material
	View.decorate(player.sprite, 0, names[0])
	View.decorate(sprite, 1, names[1])

func _receive(packet: Variant) -> void:
	if packet is String:
		if packet != "pong":
			status.text = "Room  %s   |   Waiting for friend   |   Esc" % packet
			message.text = status.text
	elif packet is Dictionary and not guest and not view:
		_pair(packet.names)
	elif packet is Array and guest:
		last_control = Time.get_ticks_msec()
		guest.remote_motion = Vector2(packet[0], packet[1]).limit_length()
		guest.remote_aim = Vector2(packet[2], packet[3])
		caster.aim_override = guest.remote_aim
		caster.remote_slots = int(packet[4])
		if packet[5]:
			guest.try_dash(guest.remote_motion)
	elif packet is Array and view:
		view.apply(packet)

func _process(_delta: float) -> void:
	var now := Time.get_ticks_msec()
	if loader.current_area.scene_file_path != AreaLoader.OVERWORLD_SCENE or player.hp <= 0 or (guest and guest.hp <= 0):
		stop("Co-op ended")
		return
	socket.poll()
	if socket.get_ready_state() == WebSocketPeer.STATE_CLOSED or now - last_packet > 12000:
		stop("Room unavailable or connection lost")
		return
	if socket.get_ready_state() != WebSocketPeer.STATE_OPEN:
		return
	while socket.get_available_packet_count():
		var packet: Variant = JSON.parse_string(socket.get_packet().get_string_from_utf8())
		_receive(packet)
		last_packet = now
	if now - last_ping > 3000:
		socket.send_text("ping")
		last_ping = now
	if guest:
		status.text = "Guest  %d HP   |   Esc to manage room" % guest.hp
		View.position_tags(player.sprite, guest.sprite)
		if now - last_control > 300:
			guest.remote_motion = Vector2.ZERO
			caster.remote_slots = 0
	if view:
		status.text = "You  %d HP   |   Host  %d HP   |   Fire Ball / Mana Shot / Water Shot   |   Esc" % [view.guest_hp, view.host_hp]
		if not panel.visible:
			dash = dash or Input.is_action_just_pressed("dash")
			for i in 3:
				var action := "spell_slot_%d" % (i + 1)
				if Input.is_action_pressed(action) or Input.is_action_just_pressed(action):
					slots |= 1 << i
			if Input.is_action_pressed("cast"):
				slots |= 1
	if now < next_send or socket.get_current_outbound_buffered_amount() > 16384:
		return
	if guest:
		socket.send_text(JSON.stringify(View.snapshot(player, guest)))
		next_send = now + 65
	elif view:
		var motion := Vector2.ZERO if panel.visible else Input.get_vector("move_left", "move_right", "move_up", "move_down")
		var aim := view.get_global_mouse_position()
		socket.send_text(JSON.stringify([motion.x, motion.y, aim.x, aim.y, 0 if panel.visible else slots, int(dash and not panel.visible)]))
		dash = false
		slots = 0
		next_send = now + 32

func stop(reason: String) -> void:
	set_process(false)
	if socket:
		socket.close()
		socket = null
	if guest:
		player.companion = null
		player.sprite.material = old_material
		player.sprite.get_node("CoopName").queue_free()
		guest.queue_free()
		guest = null
		caster = null
	if view:
		view.finish()
		view = null
	status.text = ""
	dash = false
	slots = 0
	open()
	message.text = reason

func _exit_tree() -> void:
	if socket:
		socket.close()
	if view or paused_for_menu:
		get_tree().paused = false
