extends Node

const ROWS := 10
const COLS := 5

var player_hp := 80
var player_max_hp := 80
var map_nodes: Array[Dictionary] = []
var current_node_id := -1
var run_active := false

var nodes_cleared := 0
var total_damage_dealt := 0
var run_start_time := 0.0
var run_won := false
var player_deck: Array[Dictionary] = []
var pending_battle_damage := 0
var reward_choices: Array[Dictionary] = []
var relics: Array[Dictionary] = []
var pending_relic: Dictionary = {}
var shop_choices: Array[Dictionary] = []
var mystery_event: Dictionary = {}

func start_new_run() -> void:
	player_hp = player_max_hp
	player_max_hp = 80
	current_node_id = -1
	run_active = true
	nodes_cleared = 0
	total_damage_dealt = 0
	run_won = false
	pending_battle_damage = 0
	run_start_time = Time.get_unix_time_from_system()
	player_deck = ProgramData.starting_deck()
	relics = []
	pending_relic = {}
	shop_choices = []
	mystery_event = {}
	_generate_map()

func get_run_duration() -> float:
	return Time.get_unix_time_from_system() - run_start_time

func _generate_map() -> void:
	map_nodes.clear()
	var id := 0
	for row in ROWS:
		for col in COLS:
			# x-jitter small enough to never flip column order (columns 140px apart, max ±22px)
			var jx := randf_range(-22.0, 22.0) * (0.5 if row == 0 else 1.0)
			var jy := randf_range(-34.0, 34.0) * (0.4 if row == 0 else 1.0)
			map_nodes.append({
				"id": id, "row": row, "col": col,
				"type": "combat",
				"connections": [],
				"completed": false,
				"available": row == 0,
				"jx": jx, "jy": jy,
			})
			id += 1
	map_nodes.append({
		"id": id, "row": ROWS, "col": 2,
		"type": "boss", "connections": [],
		"completed": false, "available": false,
		"jx": 0.0, "jy": 0.0,
	})

	# Non-crossing connections:
	# Base: every node connects to same column in next row.
	# Then for each adjacent pair (col, col+1), allow at most ONE cross-connection
	# direction — col→col+1 OR col+1→col, never both (that would cross).
	for row in ROWS - 1:
		var cb := row * COLS
		var nb := (row + 1) * COLS
		for col in COLS:
			map_nodes[cb + col]["connections"].append(nb + col)
		for col in range(COLS - 1):
			var go_right := randf() < 0.55
			var go_left  := randf() < 0.55
			if go_right and go_left:
				if randf() < 0.5: go_right = false
				else: go_left = false
			if go_right:
				var nc := nb + col + 1
				if not (nc in map_nodes[cb + col]["connections"]):
					map_nodes[cb + col]["connections"].append(nc)
			if go_left:
				var nc := nb + col
				if not (nc in map_nodes[cb + col + 1]["connections"]):
					map_nodes[cb + col + 1]["connections"].append(nc)

	# Last row → boss
	var last := (ROWS - 1) * COLS
	for col in COLS:
		map_nodes[last + col]["connections"].append(ROWS * COLS)

	_assign_types()

func _assign_types() -> void:
	for row in ROWS:
		var base := row * COLS
		var pool := _type_pool(row)
		pool.shuffle()
		for col in COLS:
			map_nodes[base + col]["type"] = pool[col]

	# Post-process: no two connected nodes can share a special type
	for i in ROWS * COLS:
		var node: Dictionary = map_nodes[i]
		var nt: String = node["type"]
		if nt not in ["rest", "elite", "shop", "mystery"]:
			continue
		for conn: int in node["connections"]:
			if conn >= map_nodes.size():
				continue
			var nb: Dictionary = map_nodes[conn]
			if nb["type"] == nt:
				nb["type"] = "combat"

func _type_pool(row: int) -> Array[String]:
	var pool: Array[String] = []
	if row == 0:
		for _i in COLS: pool.append("combat")
	elif row <= 4:
		pool = ["combat", "combat", "combat", "rest", "elite"]
	elif row <= 7:
		pool = ["combat", "combat", "rest", "elite", "mystery"]
	else:
		pool = ["combat", "rest", "elite", "shop", "mystery"]
	return pool

func get_current_node() -> Dictionary:
	if current_node_id < 0 or current_node_id >= map_nodes.size():
		return {}
	return map_nodes[current_node_id]

func enter_node(node_id: int) -> void:
	current_node_id = node_id
	var node := map_nodes[node_id]
	match node["type"]:
		"rest":
			Transition.fade_to("res://scenes/RestScreen.tscn")
		"shop":
			_build_shop_choices()
			Transition.fade_to("res://scenes/ShopScreen.tscn")
		"mystery":
			_pick_mystery_event()
			Transition.fade_to("res://scenes/MysteryScreen.tscn")
		_:
			Transition.fade_to("res://scenes/Main.tscn")

func complete_current_node(battle_damage: int) -> void:
	pending_battle_damage = battle_damage
	var node_type: String = map_nodes[current_node_id].get("type", "combat")
	if node_type in ["combat", "elite"]:
		_build_reward_choices()
		Transition.fade_to("res://scenes/RewardScreen.tscn")
	else:
		total_damage_dealt += battle_damage
		_mark_complete_and_go_map()

func _build_reward_choices() -> void:
	var deck_ids: Array = player_deck.map(func(p): return p["id"])
	var pool: Array[Dictionary] = []
	for p: Dictionary in ProgramData.all():
		if not deck_ids.has(p["id"]):
			pool.append(p)
	pool.shuffle()
	reward_choices = pool.slice(0, mini(3, pool.size()))
	if reward_choices.size() < 3:
		var extras := ProgramData.all().duplicate()
		extras.shuffle()
		for p: Dictionary in extras:
			if reward_choices.size() >= 3:
				break
			if not reward_choices.any(func(r): return r["id"] == p["id"]):
				reward_choices.append(p)

	# Elite nodes grant a relic
	var node_type: String = map_nodes[current_node_id].get("type", "combat")
	if node_type == "elite":
		var relic_ids: Array = relics.map(func(r: Dictionary) -> String: return r["id"])
		pending_relic = RelicData.random_relic(relic_ids)

func pick_reward(prog: Dictionary) -> void:
	player_deck.append(prog)
	total_damage_dealt += pending_battle_damage
	_apply_pending_relic()
	_mark_complete_and_go_map()

func skip_reward() -> void:
	total_damage_dealt += pending_battle_damage
	_apply_pending_relic()
	_mark_complete_and_go_map()

func _apply_pending_relic() -> void:
	if pending_relic.is_empty():
		return
	relics.append(pending_relic)
	if pending_relic.get("effect") == "max_hp_up":
		player_max_hp += int(pending_relic.get("value", 0))
		player_hp = mini(player_max_hp, player_hp + int(pending_relic.get("value", 0)))
	SoundManager.relic_obtain()
	pending_relic = {}

func has_relic(effect: String) -> bool:
	for r: Dictionary in relics:
		if r.get("effect") == effect:
			return true
	return false

func relic_value(effect: String) -> float:
	for r: Dictionary in relics:
		if r.get("effect") == effect:
			return float(r.get("value", 0))
	return 0.0

func complete_rest_node() -> void:
	_mark_complete_and_go_map()

func _build_shop_choices() -> void:
	var deck_ids: Array = player_deck.map(func(p): return p["id"])
	var pool: Array[Dictionary] = []
	for p: Dictionary in ProgramData.all():
		if not deck_ids.has(p["id"]):
			pool.append(p)
	pool.shuffle()
	shop_choices = pool.slice(0, mini(3, pool.size()))
	if shop_choices.size() < 3:
		var extras := ProgramData.all().duplicate()
		extras.shuffle()
		for p: Dictionary in extras:
			if shop_choices.size() >= 3:
				break
			if not shop_choices.any(func(r): return r["id"] == p["id"]):
				shop_choices.append(p)

func buy_card(prog: Dictionary, cost: int) -> void:
	player_deck.append(prog)
	player_hp = maxi(1, player_hp - cost)

func complete_shop_node() -> void:
	shop_choices = []
	_mark_complete_and_go_map()

func _pick_mystery_event() -> void:
	var events: Array[Dictionary] = [
		{"id": "cache_hit",  "title": "CACHE HIT",         "flavor": "Recovered data from a compromised sector.",           "effect": "heal",     "value": 22},
		{"id": "sys_restore","title": "SYSTEM RESTORE",    "flavor": "Full neural backup successfully loaded.",              "effect": "heal_full","value": 0},
		{"id": "overclock",  "title": "OVERCLOCK SURGE",   "flavor": "Neural pathways expanded beyond normal parameters.",   "effect": "max_hp",   "value": 15},
		{"id": "rogue_proc", "title": "ROGUE PROCESS",     "flavor": "Hijacked a rogue process. Extracted its payload.",     "effect": "relic",    "value": 0},
		{"id": "fragment",   "title": "DATA FRAGMENT",     "flavor": "Recovered a lost program fragment from the network.",  "effect": "card",     "value": 0},
		{"id": "corrupt",    "title": "CORRUPTED SECTOR",  "flavor": "Malicious code injected. Neural damage sustained.",    "effect": "damage",   "value": 18},
		{"id": "mem_leak",   "title": "MEMORY LEAK",       "flavor": "Critical memory leak detected. Significant damage.",   "effect": "damage",   "value": 26},
		{"id": "breach",     "title": "FIREWALL BREACH",   "flavor": "Security compromised. Extracted relic before sealing.","effect": "trade",   "value": 15},
	]
	events.shuffle()
	mystery_event = events[0]
	var relic_ids: Array = relics.map(func(r: Dictionary) -> String: return r["id"])
	if mystery_event["effect"] == "relic":
		mystery_event["bonus_relic"] = RelicData.random_relic(relic_ids)
	elif mystery_event["effect"] == "card":
		var deck_ids: Array = player_deck.map(func(p): return p["id"])
		var pool: Array[Dictionary] = []
		for p: Dictionary in ProgramData.all():
			if not deck_ids.has(p["id"]):
				pool.append(p)
		if pool.is_empty():
			pool = ProgramData.all().duplicate()
		pool.shuffle()
		mystery_event["bonus_card"] = pool[0]
	elif mystery_event["effect"] == "trade":
		mystery_event["bonus_relic"] = RelicData.random_relic(relic_ids)

func complete_mystery_node() -> void:
	mystery_event = {}
	_mark_complete_and_go_map()

func _mark_complete_and_go_map() -> void:
	if current_node_id >= 0:
		nodes_cleared += 1
		map_nodes[current_node_id]["completed"] = true
		for node: Dictionary in map_nodes:
			if not node["completed"]:
				node["available"] = false
		for conn: int in map_nodes[current_node_id]["connections"]:
			map_nodes[conn]["available"] = true
		if map_nodes[current_node_id]["type"] == "boss":
			run_active = false
			run_won = true
			Transition.fade_to("res://scenes/EndScreen.tscn")
			return
	Transition.fade_to("res://scenes/MapScreen.tscn")

func game_over() -> void:
	run_active = false
	run_won = false
	Transition.fade_to("res://scenes/EndScreen.tscn")
