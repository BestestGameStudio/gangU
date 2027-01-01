extends Node
## The host owns inventory, quest progress, purchases and upgrades. The guest
## uses an isolated presentation model, never its paused run's save objects.
const CATALOG: ShopCatalog = preload("res://data/shop/demo_catalog.tres")
var pending: Array[Array] = []
var coins := 0
var proxy: Player
var caster: SpellCaster
var meter: SpiritMeter
var progress := RemoteProgress.new()
var shop := RemoteShop.new()
var directory := SpellDirectoryPanel.new()
var book := BestiaryPanel.new()
var equip := RemoteEquip.new()
var station := ""
var resources := {}
var updating := false
var previous_slots := []
var previous_inventory: Array[Spell] = []
var previous_progress := []

class RemoteEquip extends EquipPanel:
	var relics: Array[Relic] = []

	func _hook_relics() -> void:
		pass

	func _owned_relics() -> Array[Relic]:
		return relics

class RemoteProgress extends SpellProgress:
	var requests: Array[Array]
	func _ready() -> void:
		pass
	func apply_upgrade(spell: Spell, _id: StringName) -> bool:
		requests.append(["upgrade",spell.resource_path])
		return true
	func apply_upgrade_with_token(spell: Spell, _id: StringName) -> bool:
		requests.append(["token",spell.resource_path])
		return true

class RemoteShop extends ShopPanel:
	var requests: Array[Array]
	var stock := []
	var balance := 0
	func _ready() -> void:
		layer = 3
		_build_skeleton()
		visible = false

	func _render() -> void:
		_balance_label.text = "Wallet: %dc" % balance
		for box in [_rows,_relic_rows]:
			for child in box.get_children():
				box.remove_child(child)
				child.queue_free()
		for index in stock.slice(2):
			if index < 0 or index >= CATALOG.entries.size():
				continue
			var entry: Variant = CATALOG.entries[int(index)]
			var box := _relic_rows if entry.good is Relic else _rows
			box.add_child(_make_row(entry))
		_refresh_button.text = "RE-ROLL STOCK (%dc)" % stock[0]
		_refresh_button.disabled = not stock[1]

	func _on_buy_pressed(entry: ShopEntry) -> void:
		requests.append(["buy",CATALOG.entries.find(entry)])

	func _on_refresh_pressed() -> void:
		requests.append(["reroll",stock[0]])

static func _spell_ids(slots: Array) -> Array:
	return slots.map(func(s: Spell) -> String: return s.resource_path if s else "")

static func capture(main: Node, guest: Player) -> Dictionary:
	var remote := guest.get_node("SpellCaster") as SpellCaster
	var spirit := guest.get_node("SpiritMeter") as SpiritMeter
	var xp := main.get_node("SpellProgress") as SpellProgress
	var vendor := main.get_node("Shop") as Shop
	var inventory := []
	for spell in remote.get_unlocked():
		var next := xp.next_upgrade(spell)
		inventory.append([spell.resource_path,xp.get_tier(spell),xp.cast_count(spell),
			xp.qualification_count(next) if next else 0,remote.cooldown_remaining(spell),remote.cooldown_duration(spell)])
	var stock := [vendor.paid_refresh_price(),vendor.can_paid_refresh()]
	if guest.remote_station == &"shop_panel":
		for entry in vendor.stock_entries():
			stock.append(CATALOG.entries.find(entry))
	var relics := []
	for relic in Run.relics().all():
		relics.append(relic.id)
	return {"relics":relics,"inventory":inventory,"slots":_spell_ids(remote.get_slots()),"tokens":xp.upgrade_tokens(),
		"coins":Run.wallet().balance(),"station":guest.remote_station,"stock":stock,
		"spirit":[spirit.spirit,spirit.max_spirit,spirit._channel_left,guest.shield]}

static func command(main: Node, guest: Player, request: Array) -> void:
	var remote := guest.get_node("SpellCaster") as SpellCaster
	var xp := main.get_node("SpellProgress") as SpellProgress
	var vendor := main.get_node("Shop") as Shop
	match request[0]:
		"cycle":
			remote.next_spell()
		"slots":
			var desired: Array[Spell] = []
			var owned := remote.get_unlocked()
			var ids := _spell_ids(owned)
			for path in request[1]:
				if path == "":
					desired.append(null)
					continue
				var index := ids.find(path)
				if index < 0 or desired.has(owned[index]):
					return
				desired.append(owned[index])
			if desired.size() == SpellCaster.SLOT_COUNT:
				remote.restore_run_state(owned,remote.spells,desired)
		"upgrade","token":
			for spell in remote.get_unlocked():
				if spell.resource_path != request[1]:
					continue
				var next := xp.next_upgrade(spell)
				if next and request[0] == "upgrade" and xp.can_upgrade(spell):
					xp.apply_upgrade(spell,next.id)
				elif next and request[0] == "token" and xp.can_token_upgrade(spell):
					xp.apply_upgrade_with_token(spell,next.id)
				return
		"buy","reroll":
			if guest.remote_station != &"shop_panel":
				return
			var index := int(request[1])
			if request[0] == "reroll":
				if vendor.paid_refresh_price() == index:
					vendor.buy_paid_refresh()
			elif index >= 0 and index < CATALOG.entries.size():
				var entry: Variant = CATALOG.entries[index]
				if vendor.stock_entries().has(entry):
					vendor.buy(entry)

func _ready() -> void:
	# Resolve only bundled spells enumerated by this installation.
	for file in ResourceLoader.list_directory("res://data/spells"):
		if file.ends_with(".tres"):
			var spell := load("res://data/spells/" + file) as Spell
			if spell:
				resources[spell.resource_path] = spell
	for file in ResourceLoader.list_directory("res://data/relics"):
		if file.ends_with(".tres"):
			var relic := load("res://data/relics/" + file) as Relic
			if relic:
				resources[relic.id] = relic
	proxy = preload("res://game/player/player.tscn").instantiate()
	proxy.name = "Mirror"
	proxy.process_mode = PROCESS_MODE_DISABLED
	proxy.collision_mask = 0
	proxy.collision_layer = 0
	proxy.hide()
	add_child(proxy)
	proxy.remove_from_group(PhysicsLayers.PLAYER_GROUP)
	caster = proxy.get_node("SpellCaster")
	meter = proxy.get_node("SpiritMeter")
	progress.name = "GuestProgress"
	progress._caster = caster
	progress.upgrades = UpgradeCatalog.all()
	progress.requests = pending
	add_child(progress)
	var hud: HUD = preload("res://game/ui/hud.tscn").instantiate()
	hud.player_path = ^"../Mirror"
	hud._progress = progress
	add_child(hud)
	equip.player_path = ^"../Mirror"
	equip.upgrader_path = ^"../GuestProgress"
	add_child(equip)
	add_child(directory)
	directory._bind_caster(caster)
	directory._progress = progress
	progress.upgrades_changed.connect(directory._on_upgrades_changed)
	add_child(book)
	shop.requests = pending
	add_child(shop)
	caster.slot_assigned.connect(_slots_changed.unbind(2))
	caster.slot_cleared.connect(_slots_changed.unbind(1))

func _slots_changed() -> void:
	if not updating:
		_queue_slots.call_deferred()

func _queue_slots() -> void:
	var ids := _spell_ids(caster.get_slots())
	if previous_slots != ids:
		previous_slots = ids
		pending.append(["slots",ids])

func sync(data: Dictionary, wizard: Array) -> void:
	proxy.position = Vector2(wizard[2],wizard[3])
	if proxy.hp != wizard[7] or proxy.max_hp != wizard[8]:
		proxy.hp = int(wizard[7])
		proxy.max_hp = int(wizard[8])
		proxy.health_changed.emit(proxy.hp,proxy.max_hp)
	meter.spirit = data.spirit[0]
	meter.max_spirit = data.spirit[1]
	meter._channel_left = data.spirit[2]
	meter._channelling = meter._channel_left > 0
	meter.spirit_changed.emit(meter.spirit,meter.max_spirit)
	if proxy.shield != data.spirit[3]:
		proxy.shield = int(data.spirit[3])
		proxy.shield_changed.emit(proxy.shield)
	var owned: Array[Spell] = []
	var counts := [data.tokens, data.relics]
	equip.relics.clear()
	for id in data.relics:
		var relic := resources.get(id) as Relic
		if relic:
			equip.relics.append(relic)
	for record in data.inventory:
		var spell := resources.get(record[0]) as Spell
		if not spell:
			continue
		owned.append(spell)
		progress._tiers[spell] = int(record[1])
		progress._cast_counts[spell] = int(record[2])
		var next := progress.next_upgrade(spell)
		if next:
			progress._quest_counts[next.id] = int(record[3])
		caster._cooldowns[spell] = record[4]
		caster._cooldown_totals[spell] = record[5]
		counts.append(record.slice(0,4))
	if owned != previous_inventory or previous_slots != data.slots:
		previous_inventory = owned
		var slots: Array[Spell] = []
		for path in data.slots:
			slots.append(resources.get(path) as Spell)
		if equip._selected and not owned.has(equip._selected):
			var index := caster.get_slots().find(equip._selected)
			equip._selected = slots[index] if index >= 0 else null
		if directory._selected and not owned.has(directory._selected):
			directory._selected = null
		updating = true
		caster.restore_run_state(owned,owned,slots)
		updating = false
		previous_slots = data.slots
	if counts != previous_progress:
		progress.set_upgrade_tokens(int(data.tokens))
		progress.upgrades_changed.emit(null)
		previous_progress = counts
	coins = int(data.coins)
	if shop.stock != data.stock or shop.balance != coins:
		shop.stock = data.stock
		shop.balance = coins
		if shop.visible:
			shop._render()
	if station != data.station:
		station = data.station
		shop.close()
		directory.close()
		book.close()
		match station:
			"shop_panel": shop.open()
			"spell_directory_panel": directory.open(caster)
			"bestiary_panel": book.open()
