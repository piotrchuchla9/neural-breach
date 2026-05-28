class_name ProgramData

static func starting_deck() -> Array[Dictionary]:
	return [by_id("ricochet"), by_id("drill"), by_id("fork")]

static func all() -> Array[Dictionary]:
	return [
		by_id("ricochet"), by_id("drill"),   by_id("fork"),
		by_id("sniper"),   by_id("pulse"),   by_id("hammer"),
		by_id("volt"),     by_id("nova"),    by_id("chain"),  by_id("scatter"),
		by_id("virus"),    by_id("cryo"),    by_id("static"),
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
		{
			"id": "volt", "name": "VOLT.exe",
			"desc": "Balanced\nno cooldown",
			"color": Color(0.3, 0.9, 1.0),
			"bounce": 0.72, "gravity_scale": 0.18, "speed": 860.0,
			"damage": 15, "on_hit": "ricochet", "cooldown": 0,
			"upgrades": [
				[{"type": "dmg", "amount": 8}, {"type": "speed", "amount": 80.0}],
				[{"type": "dmg", "amount": 8}, {"type": "bounce", "amount": 0.06}],
			],
		},
		{
			"id": "nova", "name": "NOVA.exe",
			"desc": "70 dmg/hit\nCD:3",
			"color": Color(1.0, 0.2, 0.6),
			"bounce": 0.04, "gravity_scale": 2.2, "speed": 1200.0,
			"damage": 70, "on_hit": "drill", "cooldown": 3,
			"upgrades": [
				[{"type": "dmg", "amount": 35}, {"type": "cd"}],
				[{"type": "dmg", "amount": 35}, {"type": "speed", "amount": 150.0}],
			],
		},
		{
			"id": "chain", "name": "CHAIN.exe",
			"desc": "Ultra fast\nmany hits  CD:0",
			"color": Color(0.9, 0.85, 0.0),
			"bounce": 0.93, "gravity_scale": 0.08, "speed": 1050.0,
			"damage": 4, "on_hit": "ricochet", "cooldown": 0,
			"upgrades": [
				[{"type": "dmg", "amount": 2}, {"type": "speed", "amount": 100.0}],
				[{"type": "dmg", "amount": 2}, {"type": "bounce", "amount": 0.03}],
			],
		},
		{
			"id": "scatter", "name": "SCATTER.exe",
			"desc": "Splits into 3\nCD:1",
			"color": Color(0.4, 1.0, 0.3),
			"bounce": 0.80, "gravity_scale": 0.25, "speed": 720.0,
			"damage": 8, "on_hit": "scatter", "cooldown": 1,
			"upgrades": [
				[{"type": "dmg", "amount": 4}, {"type": "cd"}],
				[{"type": "dmg", "amount": 4}, {"type": "bounce", "amount": 0.07}],
			],
		},
		{
			"id": "virus", "name": "VIRUS.exe",
			"desc": "Applies BURN\n+1 stack/hit  CD:0",
			"color": Color(1.0, 0.45, 0.0),
			"bounce": 0.76, "gravity_scale": 0.22, "speed": 820.0,
			"damage": 10, "on_hit": "burn", "cooldown": 0,
			"upgrades": [
				[{"type": "dmg", "amount": 5}, {"type": "speed", "amount": 80.0}],
				[{"type": "dmg", "amount": 5}, {"type": "bounce", "amount": 0.06}],
			],
		},
		{
			"id": "cryo", "name": "CRYO.exe",
			"desc": "Applies FREEZE\nskips enemy turn  CD:1",
			"color": Color(0.25, 0.75, 1.0),
			"bounce": 0.82, "gravity_scale": 0.14, "speed": 740.0,
			"damage": 8, "on_hit": "freeze", "cooldown": 1,
			"upgrades": [
				[{"type": "dmg", "amount": 5}, {"type": "cd"}],
				[{"type": "dmg", "amount": 5}, {"type": "bounce", "amount": 0.07}],
			],
		},
		{
			"id": "static", "name": "STATIC.exe",
			"desc": "Applies SLOW\n½ ATK for 2 turns  CD:1",
			"color": Color(0.6, 0.5, 1.0),
			"bounce": 0.62, "gravity_scale": 0.28, "speed": 860.0,
			"damage": 18, "on_hit": "slow", "cooldown": 1,
			"upgrades": [
				[{"type": "dmg", "amount": 9}, {"type": "cd"}],
				[{"type": "dmg", "amount": 9}, {"type": "speed", "amount": 90.0}],
			],
		},
	]
