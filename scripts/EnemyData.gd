class_name EnemyData

static func for_node_type(node_type: String, row: int = 0) -> Dictionary:
	match node_type:
		"elite": return _scale(([_daemon(), _sentinel()] as Array).pick_random(), _elite_f(row))
		"boss":  return _overclock()
		_:       return _scale(([_grunt(), _scanner()] as Array).pick_random(), _combat_f(row))

static func _combat_f(row: int) -> float:
	return 0.65 + row * 0.18

static func _elite_f(row: int) -> float:
	return 0.80 + row * 0.14

static func _scale(data: Dictionary, f: float) -> Dictionary:
	var d := data.duplicate()
	d["hp"]  = maxi(1, int(float(d["hp"])  * f))
	d["atk"] = maxi(1, int(float(d["atk"]) * f))
	return d

static func _grunt() -> Dictionary:
	return {
		"id": "grunt", "name": "GRUNT.exe",
		"hp": 280, "atk": 12,
		"color": Color(0.35, 0.08, 0.5), "shape": "hex", "pattern": "basic"
	}

static func _scanner() -> Dictionary:
	return {
		"id": "scanner", "name": "SCANNER.exe",
		"hp": 220, "atk": 14,
		"color": Color(0.05, 0.55, 0.9), "shape": "diamond", "pattern": "double"
	}

static func _daemon() -> Dictionary:
	return {
		"id": "daemon", "name": "DAEMON.exe",
		"hp": 480, "atk": 22,
		"color": Color(0.85, 0.08, 0.08), "shape": "hex", "pattern": "charge"
	}

static func _sentinel() -> Dictionary:
	return {
		"id": "sentinel", "name": "SENTINEL.exe",
		"hp": 540, "atk": 14,
		"color": Color(0.08, 0.75, 0.35), "shape": "ring", "pattern": "regen"
	}

static func _overclock() -> Dictionary:
	return {
		"id": "overclock", "name": "OVERCLOCK.sys",
		"hp": 650, "atk": 26,
		"color": Color(1.0, 0.05, 0.4), "shape": "star", "pattern": "boss"
	}
