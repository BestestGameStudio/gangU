class_name SeismicSense
extends Node2D
## One finite cast-origin pulse at every tier. Reveals never
## enter AI sight/aggro or map exploration. Enemy membership is live per frame.
var spell: Spell
var caster: SpellCaster
var _age := 0.0
var _contacted: Dictionary = {}
var _field: ColorRect
const RIPPLE: Texture2D = preload("res://assets/sprites/seismic/ripple.png")
const FIELD_SHADER := preload("res://game/spells/seismic/seismic_field.gdshader")
const FIELD_FADE_SECONDS := 0.3
static var _inner_wave: ImageTexture
const INNER_WAVE_SECONDS := 2.4
const INNER_WAVE_INTERVAL := 0.6
const INNER_WAVE_SOURCE_RADIUS := 55.0

static func inner_wave() -> ImageTexture:
	if _inner_wave == null:
		# Isolate the outermost teal wave of approved SpriteU frame 11.
		# Reuse its original pixels and softness, not new ring artwork.
		var image := RIPPLE.get_image().get_region(Rect2i(11 * 128, 0, 128, 128))
		for y in image.get_height():
			for x in image.get_width():
				var pixel := image.get_pixel(x, y)
				var distance := Vector2(x - 64, y - 64).length()
				if pixel.r > 0.9 or distance < 52.0:
					image.set_pixel(x, y, Color.TRANSPARENT)
		_inner_wave = ImageTexture.create_from_image(image)
	return _inner_wave

func inner_wave_radii() -> Array[float]:
	var radii: Array[float] = []
	var wave_seconds := INNER_WAVE_SECONDS * spell.seismic_duration / 4.2
	var interval := INNER_WAVE_INTERVAL * spell.seismic_duration / 4.2
	for index in 4:
		var wave_age := _age - index * interval
		if wave_age <= 0.0 or wave_age >= wave_seconds: continue
		radii.append(minf(spell.seismic_radius * wave_age / wave_seconds, current_radius()))
	return radii

func pulse_duration() -> float:
	return spell.seismic_duration

func current_radius() -> float:
	var progress := clampf(_age / maxf(spell.seismic_expand_seconds, 0.001), 0.0, 1.0)
	# Quadratic ease-out: fast initial sweep, gently settling at max radius.
	return spell.seismic_radius * (1.0 - (1.0 - progress) * (1.0 - progress))

static func spawn(owner_caster: SpellCaster, data: Spell) -> SeismicSense:
	var effect := SeismicSense.new()
	effect.spell = data; effect.caster = owner_caster
	effect.z_index = 1500
	var unlit := CanvasItemMaterial.new()
	unlit.light_mode = CanvasItemMaterial.LIGHT_MODE_UNSHADED
	effect.material = unlit
	effect.visibility_layer = owner_caster.visibility_layer
	owner_caster.get_tree().current_scene.add_child(effect)
	effect.add_to_group("seismic_effects")
	effect.global_position = owner_caster.global_position
	return effect

func _ready() -> void:
	var field_material := ShaderMaterial.new()
	field_material.shader = FIELD_SHADER
	_field = ColorRect.new()
	_field.material = field_material
	_field.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_field.z_index = -1
	_field.visibility_layer = visibility_layer
	_field.hide()
	# Copy the composed world after earlier screen effects and before the ripples.
	var screen_copy := BackBufferCopy.new()
	screen_copy.copy_mode = BackBufferCopy.COPY_MODE_VIEWPORT
	screen_copy.show_behind_parent = true
	screen_copy.visibility_layer = visibility_layer
	_field.add_child(screen_copy)
	add_child(_field, false, Node.INTERNAL_MODE_BACK)

func _process(delta: float) -> void:
	if not is_instance_valid(caster) or not caster._owner_alive():
		stop(); return
	var previous_age := _age
	_age += delta
	var radius := current_radius()
	_field.position = Vector2.ONE * -radius
	_field.size = Vector2.ONE * (2.0 * radius)
	_field.self_modulate.a = clampf((pulse_duration() - _age) / FIELD_FADE_SECONDS, 0.0, 1.0)
	_field.visible = radius > 0.0 and _age < pulse_duration()
	if previous_age < spell.seismic_expand_seconds:
		for node in get_tree().get_nodes_in_group("enemies"):
			var enemy := node as Enemy
			if enemy == null or enemy.hp <= 0 or not enemy.can_process(): continue
			if enemy.global_position.distance_squared_to(global_position) > radius * radius: continue
			if not _contacted.has(enemy.get_instance_id()):
				enemy.seismic_pulse(maxf(0.0, pulse_duration() - _age), spell.seismic_crit_bonus, spell.seismic_unalerted_crit_bonus)
				_contacted[enemy.get_instance_id()] = true
				caster.seismic_detected.emit(spell, enemy)
	queue_redraw()
	if _age >= pulse_duration(): queue_free()

func stop() -> void:
	queue_free()

func _draw() -> void:
	if spell == null: return
	var radius := current_radius()
	if radius <= 0: return
	for wave_radius in inner_wave_radii():
		var extent := wave_radius * 64.0 / INNER_WAVE_SOURCE_RADIUS
		draw_texture_rect(inner_wave(), Rect2(Vector2.ONE * -extent, Vector2.ONE * extent * 2.0), false, Color(1, 1, 1, 0.32))
	draw_arc(Vector2.ZERO, radius, 0, TAU, maxi(160, int(TAU * radius / 4.0)), Color(1, 1, 1, 0.65), 1.5, true)
