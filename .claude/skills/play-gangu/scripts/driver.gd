extends SceneTree
## Scratch-only human-input driver. Plays main.tscn with real input actions and
## a warped mouse; between steps it freezes (blocks) and waits for cmd.json.
var DIR: String = (OS.get_environment("GANGU_PLAY_DIR") if OS.get_environment("GANGU_PLAY_DIR") != "" else "/tmp/gangu-play").path_join("")
var scene: Node
var seq := 0
var frames_left := 0
var cmd: Dictionary = {}
var held: Array = []
var boot_frames := 90

func _initialize() -> void:
	scene = load("res://game/core/main.tscn").instantiate()
	root.add_child(scene)
	current_scene = scene

func _player() -> Node2D:
	if not is_instance_valid(scene) or scene.is_queued_for_deletion():
		scene = current_scene
	if not is_instance_valid(scene):
		return null
	return scene.get_node_or_null("Player")

func _release_all() -> void:
	for a in [&"move_up", &"move_down", &"move_left", &"move_right"]:
		Input.action_release(a)
	for a in held:
		Input.action_release(StringName(a))
	held.clear()

func _aim(world: Vector2) -> void:
	var vp := root
	var screen: Vector2 = vp.get_canvas_transform() * world
	vp.warp_mouse(screen)
	var ev := InputEventMouseMotion.new()
	ev.position = screen
	ev.global_position = screen
	Input.parse_input_event(ev)

func _arena() -> Node:
	if not is_instance_valid(scene):
		return null
	return scene.find_child("DesertStatueArena", true, false)

func _danger_lanes() -> Array:
	var a = _arena()
	var out := []
	if a == null or not a.get("visiting"):
		return out
	var t: float = a.get("_attack_time")
	for v in a.get("_pending_volleys"):
		for lane in v.lanes:
			var dt: float = lane.fires_at - t
			if dt < 0.95 and dt > -0.8:
				out.append([a.to_global(lane.start), a.to_global(lane.end), dt])
	return out

func _dodge_dir(p: Node2D) -> Vector2:
	var push := Vector2.ZERO
	for l in _danger_lanes():
		var q := Geometry2D.get_closest_point_to_segment(p.global_position, l[0], l[1])
		var off: Vector2 = p.global_position - q
		var d := off.length()
		if d < 34.0:
			var n: Vector2 = off.normalized() if d > 0.5 else (l[1] - l[0]).orthogonal().normalized()
			push += n * (34.0 - d)
	return push

func _steer(p: Node2D) -> void:
	if cmd.get("dodge", false):
		var push := _dodge_dir(p)
		if push.length() > 0.1:
			var pd := push.normalized()
			for pair in [[&"move_right", pd.x], [&"move_left", -pd.x], [&"move_down", pd.y], [&"move_up", -pd.y]]:
				if pair[1] > 0.15:
					Input.action_press(pair[0], 1.0)
				else:
					Input.action_release(pair[0])
			return
	var dir := Vector2.ZERO
	if cmd.has("goto"):
		var t := Vector2(cmd.goto[0], cmd.goto[1])
		var to := t - p.global_position
		if to.length() > 12.0:
			dir = to.normalized()
	elif cmd.has("move"):
		dir = Vector2(cmd.move[0], cmd.move[1]).normalized()
	for pair in [[&"move_right", dir.x], [&"move_left", -dir.x], [&"move_down", dir.y], [&"move_up", -dir.y]]:
		if pair[1] > 0.15:
			Input.action_press(pair[0], 1.0)
		else:
			Input.action_release(pair[0])

func _nearest_enemy(p: Node2D) -> Node2D:
	var best: Node2D = null
	for e in get_nodes_in_group("enemies"):
		if is_instance_valid(e) and e.get("broken") == true:
			continue
		if is_instance_valid(e) and e.get("hp") != null and int(e.get("hp")) <= 0:
			continue
		if is_instance_valid(e) and cmd.has("aim_max_hp") and e.get("hp") != null and int(e.get("hp")) > int(cmd.aim_max_hp):
			continue
		if is_instance_valid(e) and e.is_inside_tree() and e.visible and (best == null or p.global_position.distance_to(e.global_position) < p.global_position.distance_to(best.global_position)):
			best = e
	return best

func _process(_delta: float) -> bool:
	if boot_frames > 0:
		boot_frames -= 1
		if boot_frames == 0:
			_checkpoint()
		return false
	var p := _player()
	if p == null:
		if frames_left > 0:
			frames_left -= 1
			if frames_left == 0:
				_release_all()
				_checkpoint()
		return false
	if frames_left > 0:
		_steer(p)
		if cmd.has("aim"):
			_aim(Vector2(cmd.aim[0], cmd.aim[1]))
		elif cmd.get("aim_star", false) and _arena() != null and is_instance_valid(_arena().get("star")):
			_aim(_arena().get("star").global_position)
		elif cmd.get("aim_possessed", false) and _arena() != null and is_instance_valid(_arena().get("possessed")):
			_aim(_arena().get("possessed").global_position + Vector2(0, -20))
		elif cmd.get("aim_nearest", false):
			var e := _nearest_enemy(p)
			if e != null:
				_aim(e.global_position)
		frames_left -= 1
		if frames_left == 0:
			_release_all()
			_checkpoint()
	return false

func _checkpoint() -> void:
	# Let this frame finish drawing first, then snapshot on the next idle.
	await process_frame
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png(DIR + "shot.png")
	_write_state()
	_wait_for_cmd()

func _write_state() -> void:
	var p := _player()
	var st := {"seq": seq, "frame": Engine.get_process_frames(), "video_s": snappedf(Engine.get_process_frames() / 60.0, 0.01)}
	if p != null:
		st["player"] = [roundi(p.global_position.x), roundi(p.global_position.y)]
		st["hp"] = [p.get("hp"), p.get("max_hp")]
		var caster := p.get_node_or_null("SpellCaster")
		if caster != null and caster.has_method("get_slots"):
			var names := []
			for sp in caster.get_slots():
				names.append(sp.spell_name if sp != null else "")
			st["spells"] = names
	var al = scene.get("area_loader") if is_instance_valid(scene) else null
	if al != null and al.current_area != null:
		st["area"] = str(al.current_area.name)
	var en := []
	for e in get_nodes_in_group("enemies"):
		if is_instance_valid(e) and str(e.name).begins_with("Statue"):
			continue
		if is_instance_valid(e) and e.is_inside_tree() and e.visible and p != null:
			var d := p.global_position.distance_to(e.global_position)
			if d < 1400:
				en.append({"n": str(e.name), "pos": [roundi(e.global_position.x), roundi(e.global_position.y)], "hp": e.get("hp"), "d": roundi(d), "boss": e.is_in_group("boss")})
	en.sort_custom(func(a, b): return a.d < b.d)
	st["enemies"] = en.slice(0, 12)
	var gates := []
	for g in get_nodes_in_group("gates"):
		if is_instance_valid(g) and g.is_inside_tree() and g.is_visible_in_tree():
			gates.append({"n": str(g.name), "pos": [roundi(g.global_position.x), roundi(g.global_position.y)], "label": str(g.get("label_text")), "to": str(g.get("target_path"))})
	st["gates"] = gates
	var ar = _arena()
	if ar != null and ar.get("visiting"):
		var sts := []
		for stt in ar.get("statues"):
			sts.append({"n": str(stt.name), "pos": [roundi(stt.global_position.x), roundi(stt.global_position.y)], "hp": stt.hp, "broken": stt.broken, "possessed": stt.possessed})
		var star = ar.get("star")
		st["star"] = [roundi(star.global_position.x), roundi(star.global_position.y)] if is_instance_valid(star) else null
		if str(ar.get("state")) == "5":
			var idx: int = ar.get("_phase_two_attack_index")
			var at: float = ar.get("_phase_two_attack_time")
			var cue: float = ar.MOVE_WINDUP[idx] + ar.MOVE_CUE[idx]
			st["p2"] = {"move": idx, "t": snappedf(at, 0.01), "cue": snappedf(cue, 0.01), "locked": ar.get("_phase_two_locked")}
		st["arena"] = {"state": str(ar.get("state")), "boss_hp": ar.get("hp"), "statues": sts, "lanes_soon": _danger_lanes().size()}
	var f := FileAccess.open(DIR + "state.json", FileAccess.WRITE)
	f.store_string(JSON.stringify(st))
	f.close()
	# Timeline for clip cutting: one line per step, video time = recorded frames / 60.
	var tl := FileAccess.open(DIR + "timeline.jsonl", FileAccess.READ_WRITE if FileAccess.file_exists(DIR + "timeline.jsonl") else FileAccess.WRITE)
	tl.seek_end()
	var a = st.get("arena")
	tl.store_line(JSON.stringify({"seq": seq, "video_s": st["video_s"], "hp": st.get("hp", [0])[0], "pos": st.get("player"), "boss_hp": a.get("boss_hp") if a else null, "arena_state": a.get("state") if a else null}))
	tl.close()

func _wait_for_cmd() -> void:
	var waited := 0
	while true:
		if FileAccess.file_exists(DIR + "cmd.json"):
			var txt := FileAccess.get_file_as_string(DIR + "cmd.json")
			var c = JSON.parse_string(txt)
			if c is Dictionary and int(c.get("seq", -1)) == seq + 1:
				seq += 1
				cmd = c
				break
		OS.delay_msec(150)
		waited += 150
		if waited > 1800000:
			quit()
			return
	if cmd.get("quit", false):
		quit()
		return
	frames_left = maxi(1, int(float(cmd.get("secs", 1.0)) * 60.0))
	for a in cmd.get("hold", []):
		Input.action_press(StringName(a))
		held.append(a)
	for ev in cmd.get("events", []):
		_send_event(ev)
	for a in cmd.get("tap", []):
		Input.action_press(StringName(a))
		held.append(a) # released at end of step; just_pressed fires on first frame

func _send_event(ev: Dictionary) -> void:
	if ev.has("keydown") or ev.has("keyup"):
		var kc := OS.find_keycode_from_string(str(ev.get("keydown", ev.get("keyup"))))
		var kd := InputEventKey.new()
		kd.physical_keycode = kc
		kd.keycode = kc
		kd.pressed = ev.has("keydown")
		Input.parse_input_event(kd)
		Input.flush_buffered_events()
	elif ev.has("key"):
		var code := OS.find_keycode_from_string(str(ev.key))
		for pressed in [true, false]:
			var k := InputEventKey.new()
			k.physical_keycode = code
			k.keycode = code
			k.pressed = pressed
			Input.parse_input_event(k)
			Input.flush_buffered_events()
	elif ev.has("click"):
		var pos := Vector2(ev.click[0], ev.click[1])
		root.warp_mouse(pos)
		var mm := InputEventMouseMotion.new()
		mm.position = pos
		mm.global_position = pos
		Input.parse_input_event(mm)
		for pressed in [true, false]:
			var b := InputEventMouseButton.new()
			b.button_index = int(ev.get("button", 1))
			b.position = pos
			b.global_position = pos
			b.pressed = pressed
			Input.parse_input_event(b)
			Input.flush_buffered_events()
