class_name RelicData

static func all() -> Array[Dictionary]:
	return [
		{
			"id": "overclock", "name": "OVERCLOCK.dat",
			"desc": "+1 shot per turn",
			"effect": "extra_shots", "value": 1,
			"color": Color(1.0, 0.85, 0.0),
		},
		{
			"id": "firewall", "name": "FIREWALL.dat",
			"desc": "Survive lethal hit once",
			"effect": "firewall", "value": 1,
			"color": Color(0.1, 0.8, 1.0),
		},
		{
			"id": "hardened", "name": "HARDENED.dat",
			"desc": "Incoming damage -4",
			"effect": "dmg_reduction", "value": 4,
			"color": Color(0.5, 0.5, 0.75),
		},
		{
			"id": "cache", "name": "CACHE.dat",
			"desc": "CD:0 programs +5 DMG/hit",
			"effect": "cd0_bonus", "value": 5,
			"color": Color(0.0, 1.0, 0.6),
		},
		{
			"id": "defrag", "name": "DEFRAG.dat",
			"desc": "Heal 8 HP each battle",
			"effect": "heal_per_battle", "value": 8,
			"color": Color(0.2, 0.9, 0.3),
		},
		{
			"id": "amplifier", "name": "AMPLIFIER.dat",
			"desc": "First shot/turn +10 DMG",
			"effect": "first_shot_bonus", "value": 10,
			"color": Color(1.0, 0.45, 0.05),
		},
		{
			"id": "exploit", "name": "EXPLOIT.dat",
			"desc": "Enemy <30% HP: x1.5 DMG",
			"effect": "low_hp_mult", "value": 1.5,
			"color": Color(0.85, 0.1, 0.9),
		},
		{
			"id": "buffer", "name": "BUFFER.dat",
			"desc": "+25 max HP",
			"effect": "max_hp_up", "value": 25,
			"color": Color(1.0, 0.4, 0.55),
		},
		{
			"id": "scavenger", "name": "SCAVENGER.dat",
			"desc": "+2 HP per peg hit",
			"effect": "heal_on_hit", "value": 2,
			"color": Color(0.25, 0.95, 0.45),
		},
		{
			"id": "nullifier", "name": "NULLIFIER.dat",
			"desc": "Start battle: 20 HP shield",
			"effect": "start_shield", "value": 20,
			"color": Color(0.2, 0.6, 1.0),
		},
		{
			"id": "resonance", "name": "RESONANCE.dat",
			"desc": "Fork/Scatter splits +8 DMG",
			"effect": "fork_bonus", "value": 8,
			"color": Color(0.55, 1.0, 0.2),
		},
		{
			"id": "chip", "name": "CHIP.dat",
			"desc": "+1 DMG per peg hit this turn",
			"effect": "chain_bonus", "value": 1,
			"color": Color(1.0, 0.75, 0.1),
		},
		{
			"id": "aegis", "name": "AEGIS.dat",
			"desc": "First enemy attack/battle: 0 DMG",
			"effect": "first_block", "value": 1,
			"color": Color(0.7, 0.85, 1.0),
		},
		{
			"id": "momentum", "name": "MOMENTUM.dat",
			"desc": "Dealt DMG last turn: +8 DMG",
			"effect": "momentum_bonus", "value": 8,
			"color": Color(1.0, 0.5, 0.15),
		},
	]

static func random_relic(exclude_ids: Array) -> Dictionary:
	var pool: Array[Dictionary] = []
	for r: Dictionary in all():
		if not exclude_ids.has(r["id"]):
			pool.append(r)
	if pool.is_empty():
		return {}
	pool.shuffle()
	return pool[0]
