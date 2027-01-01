extends SceneTree

const Party := preload("res://game/coop/party.gd")
const View := preload("res://game/coop/world_view.gd")
var failed := false

func _initialize() -> void:
	run.call_deferred()

func check(condition: bool, description: String) -> void:
	print(description, " ", condition)
	if not condition:
		failed = true

func run() -> void:
	var main := preload("res://game/core/main.tscn").instantiate()
	root.add_child(main)
	current_scene = main
	await process_frame
	var coop: Variant = main.get_node("Coop")
	var host := main.get_node("Player") as Player
	var world: Node = coop.loader.current_area
	coop.open()
	check(paused, "Lobby protects the solo run while typing")
	coop.hosting = true
	coop._pair(["Host", "Guest"])
	var guest: Player = coop.guest
	check(not paused and guest.terrain == host.terrain and world == coop.loader.current_area, "Existing overworld shared")
	check(host.sprite.get_node("CoopName").text == "Host" and guest.sprite.get_node("CoopName").text == "Guest", "Name tags")
	check(host.sprite.material != guest.sprite.material, "Separate outline materials")
	var enemy: Enemy = preload("res://game/enemies/enemy.tscn").instantiate()
	enemy.position = guest.position
	main.add_child(enemy)
	check(enemy._resolve_target() == guest, "Closest wizard targeted")
	enemy.queue_free()
	var origin := host.position
	var spawn := guest.position
	coop._receive([1, 0, 1250, 1632, 1, 0])
	for i in 6:
		await physics_frame
	check(guest.position.x > spawn.x and host.position == origin, "Independent movement")
	check(coop.caster.cooldown_remaining(coop.caster.get_slots()[0]) > 0, "Guest cast")
	var primary := host.get_node("SpellCaster") as SpellCaster
	var progress := main.get_node("SpellProgress") as SpellProgress
	var spell := primary.get_slots()[0]
	check(progress.cast_count(spell) > 0 and primary.cooldown_remaining(spell) == 0, "Shared cast progress, independent cooldown")
	var reward := RewardEntry.new()
	reward.spell = preload("res://data/spells/frost_shard.tres")
	var drop := preload("res://game/economy/reward_drop.tscn").instantiate() as RewardDrop
	drop.setup(reward)
	world.add_child(drop)
	drop._on_body_entered(guest)
	check(primary.get_unlocked().has(reward.spell), "Guest pickup shared with host")
	progress.set_upgrade_tokens(1)
	var state := View.capture(host, guest, world)
	state.party = Party.capture(main, guest)
	var rows: Array = state.actors
	check(rows.any(func(row: Array) -> bool: return row[1] == "shot"), "Projectile replicated")
	var layout: Array = state.party.slots.duplicate()
	layout.reverse()
	Party.command(main, guest, ["slots", layout])
	check(primary.get_slots()[0] == spell and coop.caster.get_slots()[4] == spell, "Guest layout independent")
	var request := ["token", spell.resource_path]
	Party.command(main, guest, request)
	var upgraded := primary.get_slots()[0]
	check(upgraded != spell and coop.caster.get_slots()[4] == upgraded and progress.upgrade_tokens() == 0, "Token upgrades both inventories in place")
	var updated := Party.capture(main, guest)
	var wallet := main.get_node("CurrencyWallet") as CurrencyWallet
	wallet.set_balance(50)
	var vendor := main.get_node("Shop") as Shop
	var item := vendor.stock_entries()[0]
	var buy := ["buy", Party.CATALOG.entries.find(item)]
	Party.command(main, guest, buy)
	check(wallet.balance() == 50, "No shopping away from vendor")
	guest.remote_station = &"shop_panel"
	var shopping := Party.capture(main, guest)
	Party.command(main, guest, buy)
	Party.command(main, guest, buy)
	check(wallet.balance() == 50 - item.price and coop.caster.get_unlocked().has(item.good), "Shared purchase charged once")
	var arena := world.get_node("DesertStatueArena") as DesertStatueArena
	guest.global_position = arena.global_position
	arena._physics_process(0.01)
	check(arena.is_active() and host.global_position.distance_to(arena.global_position) <= arena.player_limit_radius, "Guest starts Sanctum and brings host inside")
	arena.begin_transfer()
	arena._launch_star()
	check(arena.possessed == null and arena.star != null, "Star in flight")
	arena.apply_damage(arena.boss_max_hp / 4)
	coop.caster.spell_cast.emit(preload("res://data/spells/summon_ally.tres"))
	await process_frame
	var host_hp := host.hp
	var guest_hp := guest.hp
	arena._phase_two_aim = Vector2.ZERO
	arena._phase_two_execute(3, 0.41, 0.01)
	check(host.hp < host_hp and guest.hp < guest_hp, "Slam damages both wizards")
	var fight := View.capture(host, guest, world)
	var boss_id := arena.possessed.get_instance_id() & 0xffffffff
	var boss_anim := arena.possessed._sprite.animation
	origin = host.position
	coop.stop("Done")
	coop.close()
	await process_frame
	check(get_nodes_in_group("summons").is_empty(), "Guest summons cleaned up on disconnect")
	check(not host.companion and not host.sprite.has_node("CoopName"), "Host restored")
	coop.hosting = false
	coop._pair(["Host", "Guest"])
	coop._receive(JSON.parse_string(JSON.stringify(state)))
	var party: Party = coop.party
	party.equip.show_panel()
	party.equip._on_slot_pressed(0)
	party.equip._upgrade_cards[0].pressed.emit()
	check(party.pending == [request], "Guest upgrade card sends token request")
	party.sync(JSON.parse_string(JSON.stringify(updated)), rows[1])
	check(party.progress.get_tier(upgraded) == 1 and party.caster.get_slots()[4] == upgraded, "Guest sees upgraded spell and tier")
	party.equip.hide_panel()
	party.sync(JSON.parse_string(JSON.stringify(shopping)), rows[1])
	check(party.shop.visible and party.shop.balance == 50, "Guest shop uses host wallet")
	shopping.station = "spell_directory_panel"
	party.sync(shopping, rows[1])
	check(party.directory.visible and party.directory._progress == party.progress and not party.shop.visible, "Guest directory uses party progress")
	coop.view.sync(JSON.parse_string(JSON.stringify(fight)))
	await physics_frame
	var boss := coop.view.actors.get(boss_id) as AnimatedSprite2D
	check(boss != null and boss.sprite_frames == DesertStatue.GENERAL_FRAMES and boss.animation == boss_anim, "General animation replicated")
	check(not coop.view.sanctum.star_view.can_process(), "Guest star has no gameplay physics")
	coop.view.sync({"actors": rows, "forest": [true, 45, 100], "sanctum": {}})
	await process_frame
	check(not world.visible and coop.view.forest.get_node("RaptorEncounter/FightHUD/Panel/Health").value == 45, "Forest boss HUD replaces overworld")
	coop.view.sync(state)
	check(world.visible and coop.view.forest == null, "Forest return restores overworld")
	check(wallet.balance() == 50 - item.price and progress.upgrade_tokens() == 0, "Guest mirror leaves solo wallet and tokens untouched")
	check(paused and not host.visible and coop.view.actors.has(1), "Guest sees mirrored actors")
	coop.stop("Done")
	coop.close()
	await process_frame
	check(not paused and host.visible and host.position == origin and world == coop.loader.current_area, "Guest returned to solo")
	main.queue_free()
	for i in 6:
		await process_frame
	quit(1 if failed else 0)
