class_name ProgramData

static func starting_deck() -> Array[Dictionary]:
	return [by_id("ricochet"), by_id("drill"), by_id("fork")]

static func all() -> Array[Dictionary]:
	return [
		by_id("ricochet"), by_id("drill"), by_id("fork"),
		by_id("sniper"), by_id("pulse"), by_id("hammer"),
	]

static func by_id(id: String) -> Dictionary:
	for p: Dictionary in _pool():
		if p["id"] == id:
			return p
	return {}

static func _pool() -> Array[Dictionary]:
	return [
		{
			"id": "ricochet", "name": "RICOCHET.exe",
			"desc": "High bounce\nno cooldown",
			"color": Color(0.0, 1.0, 0.78),
			"bounce": 0.85, "gravity_scale": 0.3, "speed": 750.0,
			"damage": 10, "on_hit": "ricochet", "cooldown": 0,
			"upgrades": [
				[{"type": "dmg", "amount": 5}, {"type": "bounce", "amount": 0.07}],
				[{"type": "dmg", "amount": 5}, {"type": "speed", "amount": 100.0}],
			],
		},
		{
			"id": "drill", "name": "DRILL.exe",
			"desc": "Low bounce\n2x dmg  CD:1",
			"color": Color(1.0, 0.4, 0.1),
			"bounce": 0.1, "gravity_scale": 0.5, "speed": 950.0,
			"damage": 20, "on_hit": "drill", "cooldown": 1,
			"upgrades": [
				[{"type": "dmg", "amount": 10}, {"type": "cd"}],
				[{"type": "dmg", "amount": 10}, {"type": "speed", "amount": 100.0}],
			],
		},
		{
			"id": "fork", "name": "FORK.exe",
			"desc": "Splits on hit\nCD:1",
			"color": Color(1.0, 0.9, 0.0),
			"bounce": 0.8, "gravity_scale": 0.3, "speed": 700.0,
			"damage": 8, "on_hit": "fork", "cooldown": 1,
			"upgrades": [
				[{"type": "dmg", "amount": 4}, {"type": "cd"}],
				[{"type": "dmg", "amount": 4}, {"type": "bounce", "amount": 0.08}],
			],
		},
		{
			"id": "sniper", "name": "SNIPER.exe",
			"desc": "30 dmg/hit\nCD:2",
			"color": Color(0.85, 0.1, 1.0),
			"bounce": 0.22, "gravity_scale": 0.08, "speed": 1150.0,
			"damage": 30, "on_hit": "ricochet", "cooldown": 2,
			"upgrades": [
				[{"type": "dmg", "amount": 15}, {"type": "cd"}],
				[{"type": "dmg", "amount": 20}, {"type": "speed", "amount": 150.0}],
			],
		},
		{
			"id": "pulse", "name": "PULSE.exe",
			"desc": "Ultra bouncy\nno cooldown",
			"color": Color(0.1, 0.75, 1.0),
			"bounce": 0.97, "gravity_scale": 0.12, "speed": 580.0,
			"damage": 6, "on_hit": "ricochet", "cooldown": 0,
			"upgrades": [
				[{"type": "dmg", "amount": 3}, {"type": "speed", "amount": 80.0}],
				[{"type": "dmg", "amount": 3}, {"type": "bounce", "amount": 0.02}],
			],
		},
		{
			"id": "hammer", "name": "HAMMER.exe",
			"desc": "45 dmg/hit\nCD:2",
			"color": Color(1.0, 0.55, 0.05),
			"bounce": 0.08, "gravity_scale": 1.4, "speed": 880.0,
			"damage": 45, "on_hit": "drill", "cooldown": 2,
			"upgrades": [
				[{"type": "dmg", "amount": 20}, {"type": "cd"}],
				[{"type": "dmg", "amount": 20}, {"type": "gravity", "amount": -0.6}],
			],
		},
	]
