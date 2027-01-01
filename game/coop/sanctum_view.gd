extends DesertStatueArena
## Reuse the solo renderer in a presentation-only arena. No gameplay actors,
## collision, timers or rewards are created on the guest.
var rays: Array = []
var transfer: Array = []
var star_view := DesertPossessionStar.new()

func _ready() -> void:
	set_physics_process(false)
	z_index = -10
	_make_ui()
	_phase_two_bombardment = DesertBombardment.new()
	add_child(_phase_two_bombardment)
	star_view.process_mode = PROCESS_MODE_DISABLED
	star_view.z_index = 14
	add_child(star_view)
	star_view.hide()
	hide()

static func capture(arena: DesertStatueArena) -> Dictionary:
	if not arena:
		return {}
	var lanes := []
	for volley in arena._pending_volleys:
		for lane in volley.lanes:
			if lane.finished or lane.shooter.broken:
				continue
			var tip := lane.start.lerp(lane.end,arena._ray_fraction(lane))
			lanes.append([lane.start.x,lane.start.y,tip.x,tip.y])
	var path := []
	if arena.state == State.PREPARING and arena._transfer_target and arena.possessed:
		var a := arena.possessed.position
		var b := arena._transfer_target.position
		path = [a.x,a.y-20,b.x,b.y-20]
	var spark := []
	if is_instance_valid(arena.star):
		spark = [arena.star.global_position.x,arena.star.global_position.y,arena.star._time]
	var safe := -1.0
	if is_instance_valid(arena._phase_two_bombardment) and arena._phase_two_bombardment.active:
		safe = arena._phase_two_bombardment.safe_radius
	return {
		"arena":[arena.global_position.x,arena.global_position.y,arena.arena_radius,arena.barrier_radius,
			arena.activation_radius,arena.state,arena.hp,arena.boss_max_hp,arena._won],
		"ui":[arena._title.text,arena._details.text],
		"rays":lanes, "transfer":path, "star":spark,
		"attack":[arena._phase_two_attack_index,arena._phase_two_attack_time,
			arena._phase_two_locked,arena._phase_two_attack_done,arena._phase_two_shield_time,safe],
		"geometry":[arena._phase_two_origin.x,arena._phase_two_origin.y,arena._phase_two_direction.x,
			arena._phase_two_direction.y,arena._phase_two_aim.x,arena._phase_two_aim.y,
			arena._phase_two_boss_position.x,arena._phase_two_boss_position.y,
			arena._phase_two_bash_start.x,arena._phase_two_bash_start.y],
		"impact":[arena._phase_two_impact_time,arena._phase_two_impact_duration,
			arena._phase_two_impact_radius,arena._phase_two_impact_position.x,arena._phase_two_impact_position.y]
	}

func sync(data: Dictionary) -> void:
	visible = not data.is_empty()
	_ui.hide()
	if not visible:
		return
	var layout: Array = data.arena
	global_position = Vector2(layout[0],layout[1])
	if not _backdrop:
		arena_radius = clampf(layout[2],1,MAX_LAYOUT_RADIUS)
		statue_radius = arena_radius * 0.75
		for i in 12:
			_ring_points.append(_statue_position(i))
		_ensure_backdrop()
	barrier_radius = layout[3]
	activation_radius = layout[4]
	state = int(layout[5]) as State
	hp = int(layout[6])
	boss_max_hp = int(layout[7])
	_won = layout[8]
	_ui.visible = not _won and state != State.DORMANT
	_title.text = data.ui[0]
	_details.text = data.ui[1]
	_bar.max_value = boss_max_hp
	_bar.value = hp
	rays = data.rays
	transfer = data.transfer
	star_view.visible = not data.star.is_empty()
	if star_view.visible:
		star_view.global_position = Vector2(data.star[0],data.star[1])
		star_view._time = data.star[2]
		star_view._trail.append(star_view.global_position)
		if star_view._trail.size() > 12:
			star_view._trail.pop_front()
		star_view.queue_redraw()
	else:
		star_view._trail.clear()
	var attack: Array = data.attack
	_phase_two_attack_index = clampi(int(attack[0]),0,MOVE_CUE.size()-1)
	_phase_two_attack_time = attack[1]
	_phase_two_locked = attack[2]
	_phase_two_attack_done = attack[3]
	_phase_two_shield_time = attack[4]
	_phase_two_bombardment.active = attack[5] >= 0
	_phase_two_bombardment.arena_radius = arena_radius
	_phase_two_bombardment.safe_radius = attack[5]
	_phase_two_bombardment.progress = 1.0 - attack[5] / maxf(arena_radius,1)
	_phase_two_bombardment.queue_redraw()
	var geo: Array = data.geometry
	_phase_two_origin = Vector2(geo[0],geo[1])
	_phase_two_direction = Vector2(geo[2],geo[3])
	_phase_two_aim = Vector2(geo[4],geo[5])
	_phase_two_boss_position = Vector2(geo[6],geo[7])
	_phase_two_bash_start = Vector2(geo[8],geo[9])
	_phase_two_impact_time = data.impact[0]
	_phase_two_impact_duration = maxf(0.01,data.impact[1])
	_phase_two_impact_radius = data.impact[2]
	_phase_two_impact_position = Vector2(data.impact[3],data.impact[4])
	queue_redraw()

func _draw_volley() -> void:
	for ray in rays:
		var start := Vector2(ray[0],ray[1])
		var end := Vector2(ray[2],ray[3])
		if start.distance_to(end) > 1:
			_arrow(start,end,Color("ff4936"),1.5)
	if not transfer.is_empty():
		_arrow(Vector2(transfer[0],transfer[1]),Vector2(transfer[2],transfer[3]),Color("d9a5ff"),2)
