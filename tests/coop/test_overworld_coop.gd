extends SceneTree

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
	var rows := preload("res://game/coop/world_view.gd").snapshot(host, guest)
	check(rows.any(func(row: Array) -> bool: return row[1] == "shot"), "Projectile replicated")
	coop.stop("Done")
	coop.close()
	await process_frame
	check(not host.companion and not host.sprite.has_node("CoopName"), "Host restored")
	coop.hosting = false
	coop._pair(["Host", "Guest"])
	coop._receive(rows)
	check(paused and not host.visible and coop.view.actors.has(1), "Guest sees mirrored actors")
	coop.stop("Done")
	coop.close()
	await process_frame
	check(not paused and host.visible and host.position == origin and world == coop.loader.current_area, "Guest returned to solo")
	quit(1 if failed else 0)
