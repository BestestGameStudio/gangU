extends EnemyBehavior

const CounterCue = preload("res://game/enemies/raptor_counter_cue.gd")
const CombatEffects = preload("res://game/combat/combat_effects.gd")

enum State { ORBIT, CHARGE, BRAWL }

# Placeholder combat tuning.
const FAST_PROJECTILE_SPEED := 650.0
const CHARGE_RUNOUT := 100.0
const COUNTER_DISTANCE := 28.0
const COUNTER_HOLD := 0.22
const SIDESTEP_DURATION := 0.14
const BRAWL_ATTACKS := 2
const BRAWL_BEAT := 0.55
const BRAWL_IMPACT := 0.12

@export var boss := false
@export var orbit_radius := 280.0
@export var charge_speed := 1200.0
@export var perception_radius := 150.0
@export var sidestep_speed := 520.0

var state := State.ORBIT
var _orbit_sign := 0.0
var _orbit_left := 0.0
var _charge_direction := Vector2.ZERO
var _charge_left := 0.0
var _bitten := false
var _counter_opened := false
var _counter_hold_left := 0.0
var _counter_cue: CounterCue
var _brawl_attacks := 0
var _brawl_beat_left := 0.0
var _brawl_hit_pending := false
var _sidestep_left := 0.0
var _sidestep_direction := Vector2.ZERO
var _last_dodged_shot := 0

func physics_step(enemy: Enemy, target: Node2D, delta: float) -> void:
	if _counter_cue == null:
		_counter_cue = enemy.get_node("CounterCue") as CounterCue
	var player := target as Player
	if player == null or player.hp <= 0:
		_end_counter_beat(enemy)
		enemy.velocity = Vector2.ZERO
		return
	if state != State.CHARGE and _sidestep(enemy, player, delta):
		return
	match state:
		State.ORBIT:
			_orbit(enemy, player, delta)
		State.CHARGE:
			_charge(enemy, player, delta)
		State.BRAWL:
			_brawl(enemy, player, delta)

func _orbit(enemy: Enemy, player: Player, delta: float) -> void:
	if _orbit_sign == 0.0:
		_orbit_sign = -1.0 if randf() < 0.5 else 1.0
		_begin_orbit(enemy)
	var center := player.global_position
	var radial := enemy.global_position - center
	var outward := radial.normalized() if not radial.is_zero_approx() else Vector2.RIGHT
	var on_ring := absf(radial.length() - orbit_radius) < 36.0
	if on_ring and _orbit_left <= 0.0:
		var to_player := player.global_position - enemy.global_position
		_charge_direction = to_player.normalized()
		_charge_left = to_player.length() + CHARGE_RUNOUT
		_bitten = false
		_counter_opened = false
		state = State.CHARGE
		enemy.sprite.face_direction(_charge_direction)
		enemy.play_action(&"run", true)
		_charge(enemy, player, delta)
		return
	var waypoint := center + outward.rotated(_orbit_sign * 0.24) * orbit_radius
	enemy.velocity = enemy.global_position.direction_to(waypoint) * enemy.speed
	enemy.terrain_move_and_slide()
	if on_ring:
		_orbit_left -= maxf(0.0, radial.angle_to(enemy.global_position - center) * _orbit_sign)

func _begin_orbit(enemy: Enemy) -> void:
	state = State.ORBIT
	if _counter_cue != null:
		_counter_cue.set_charge_progress(-1.0)
	_orbit_left = randf_range(0.45, 1.25)
	enemy.clear_action()

func _charge(enemy: Enemy, player: Player, delta: float) -> void:
	if _counter_hold_left > 0.0:
		_counter_hold_left = maxf(0.0, _counter_hold_left - delta)
		if _counter_hold_left > 0.0:
			_counter_cue.show_window(_counter_hold_left / COUNTER_HOLD)
			return
		_end_counter_beat(enemy)

	var start := enemy.global_position
	var travel := minf(charge_speed * delta, _charge_left)
	if not _counter_opened:
		var distance := _distance_to_bite(enemy, player)
		if distance <= COUNTER_DISTANCE + 0.01:
			_open_counter_beat(enemy)
			return
		# Stop on the opening even when a physics step would carry us past it.
		travel = minf(travel, distance - COUNTER_DISTANCE)
	enemy.velocity = _charge_direction * (travel / delta)
	enemy.terrain_move_and_slide()
	var end := enemy.global_position
	var traveled := start.distance_to(end)
	_charge_left -= traveled
	var nearest := Geometry2D.get_closest_point_to_segment(player.global_position, start, end) if traveled > 0.001 else start
	if not _bitten and nearest.distance_to(player.global_position) <= enemy.contact_range:
		_bitten = true
		enemy.play_action(&"snap", true)
		enemy.deal_hit(player, enemy.contact_damage, OnHit.DELIVERY_CONTACT)
	if _charge_left <= 0.01 or traveled < 0.01:
		_begin_orbit(enemy)
	elif not _counter_opened:
		var distance := _distance_to_bite(enemy, player)
		if distance <= COUNTER_DISTANCE + 0.01:
			_open_counter_beat(enemy)
		else:
			var approach := maxf(orbit_radius - enemy.contact_range - COUNTER_DISTANCE, 1.0)
			var progress := clampf(1.0 - (distance - COUNTER_DISTANCE) / approach, 0.0, 1.0)
			_counter_cue.set_charge_progress(-1.0 if is_inf(distance) else progress)

func _open_counter_beat(enemy: Enemy) -> void:
	_counter_opened = true
	_counter_hold_left = COUNTER_HOLD
	enemy.velocity = Vector2.ZERO
	enemy.sprite.speed_scale = 0.0
	_counter_cue.show_window(1.0)

func _end_counter_beat(enemy: Enemy) -> void:
	_counter_hold_left = 0.0
	enemy.sprite.speed_scale = 1.0
	_counter_cue.set_charge_progress(-1.0)

func _distance_to_bite(enemy: Enemy, player: Player) -> float:
	if state != State.CHARGE or _bitten or _charge_left <= 0.0:
		return INF
	var offset := player.global_position - enemy.global_position
	var ahead := offset.dot(_charge_direction)
	var sideways := _charge_direction.cross(offset)
	var reach_squared := enemy.contact_range * enemy.contact_range - sideways * sideways
	if ahead <= 0.0 or reach_squared < 0.0:
		return INF
	var distance := maxf(0.0, ahead - sqrt(reach_squared))
	return distance if distance <= _charge_left else INF

func try_spell_counter(enemy: Enemy, player: Player) -> void:
	if state != State.CHARGE or _counter_hold_left <= 0.0:
		return
	_bitten = true
	_end_counter_beat(enemy)
	_counter_cue.confirm()
	CombatEffects.hit_spark(enemy.get_parent(), enemy.global_position.lerp(player.global_position, 0.5))
	if boss:
		state = State.BRAWL
		_brawl_attacks = 0
		_brawl_beat_left = 0.0
		_brawl_hit_pending = false
		enemy.velocity = Vector2.ZERO
		enemy.clear_action()

func _brawl(enemy: Enemy, player: Player, delta: float) -> void:
	_brawl_beat_left -= delta
	if _brawl_attacks == BRAWL_ATTACKS and _brawl_beat_left <= 0.0:
		_begin_orbit(enemy)
		return
	var to_player := player.global_position - enemy.global_position
	var reach := enemy.contact_range + (18.0 if _brawl_attacks > 0 else 0.0)
	if to_player.length() > reach * 0.78:
		enemy.velocity = to_player.normalized() * enemy.speed
		enemy.terrain_move_and_slide()
	else:
		enemy.velocity = Vector2.ZERO
	var in_reach := enemy.global_position.distance_to(player.global_position) <= reach
	if _brawl_hit_pending and _brawl_beat_left <= BRAWL_BEAT - BRAWL_IMPACT:
		_brawl_hit_pending = false
		if in_reach:
			enemy.deal_hit(player, enemy.contact_damage, OnHit.DELIVERY_CONTACT)
		_brawl_attacks += 1
	elif _brawl_beat_left <= 0.0 and in_reach:
		enemy.sprite.face_direction(to_player)
		enemy.play_action(&"bite" if _brawl_attacks == 0 else &"tail")
		_brawl_hit_pending = true
		_brawl_beat_left = BRAWL_BEAT

func _sidestep(enemy: Enemy, player: Player, delta: float) -> bool:
	if _sidestep_left <= 0.0:
		var nearest := perception_radius
		var threat: Projectile
		var side := Vector2.ZERO
		for shot: Projectile in enemy.get_tree().get_nodes_in_group(&"projectiles"):
			if shot.get_instance_id() == _last_dodged_shot or shot.is_queued_for_deletion() or shot.freeze.is_frozen():
				continue
			var source := shot.source
			if not is_instance_valid(source) or (source != player and not source is Summon):
				continue
			if shot.spell.projectile_speed < FAST_PROJECTILE_SPEED:
				continue
			var offset := enemy.global_position - shot.global_position
			var distance := offset.length()
			var ahead := offset.dot(shot.direction)
			var cross := shot.direction.cross(offset)
			if distance < nearest and ahead > 0.0 and absf(cross) < enemy.contact_range * 0.5 + shot.spell.radius:
				nearest = distance
				threat = shot
				side = Vector2(-shot.direction.y, shot.direction.x) * (-1.0 if cross < 0.0 else 1.0)
		if threat == null:
			return false
		_last_dodged_shot = threat.get_instance_id()
		_sidestep_left = SIDESTEP_DURATION
		_sidestep_direction = side
	_sidestep_left -= delta
	enemy.velocity = _sidestep_direction * sidestep_speed
	enemy.terrain_move_and_slide()
	return true
