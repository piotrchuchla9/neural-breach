class_name EnemyData

static func for_node_type(node_type: String, row: int = 0) -> Dictionary:
	match node_type:
		"elite": return _scale(_pick_elite(row), _elite_f(row))
		"boss":  return _boss()
		_:       return _scale(_pick_combat(row), _combat_f(row))

static func _pick_combat(row: int) -> Dictionary:
	if row <= 3:
		return ([_grunt(), _scanner()] as Array).pick_random()
	elif row <= 6:
		return ([_worm(), _proxy()] as Array).pick_random()
	else:
		return ([_phantom(), _rootkit()] as Array).pick_random()

static func _pick_elite(row: int) -> Dictionary:
	if row <= 5:
		return ([_daemon(), _sentinel()] as Array).pick_random()
	else:
		return ([_bastion(), _specter()] as Array).pick_random()

static func _combat_f(row: int) -> float:
	return 0.70 + row * 0.14

static func _elite_f(row: int) -> float:
	return 0.88 + row * 0.11

static func _scale(data: Dictionary, f: float) -> Dictionary:
	var d := data.duplicate()
	d["hp"]  = maxi(1, int(float(d["hp"])  * f))
	d["atk"] = maxi(1, int(float(d["atk"]) * f))
	return d

# ── Combat ────────────────────────────────────────────────
static func _grunt() -> Dictionary:
	return {
		"id": "grunt", "name": "GRUNT.exe",
		"hp": 280, "atk": 12,
		"color": Color(0.35, 0.08, 0.5), "shape": "hex", "pattern": "basic",
	}

static func _scanner() -> Dictionary:
	return {
		"id": "scanner", "name": "SCANNER.exe",
		"hp": 200, "atk": 10,
		"color": Color(0.05, 0.55, 0.9), "shape": "diamond", "pattern": "double",
	}

static func _worm() -> Dictionary:
	return {
		"id": "worm", "name": "WORM.exe",
		"hp": 190, "atk": 16,
		"color": Color(0.8, 0.55, 0.05), "shape": "diamond", "pattern": "charge",
	}

static func _proxy() -> Dictionary:
	return {
		"id": "proxy", "name": "PROXY.exe",
		"hp": 380, "atk": 13, "armor": 4,
		"color": Color(0.1, 0.65, 0.55), "shape": "hex", "pattern": "basic",
	}

static func _phantom() -> Dictionary:
	return {
		"id": "phantom", "name": "PHANTOM.exe",
		"hp": 500, "atk": 16, "regen": 20,
		"color": Color(0.45, 0.1, 0.75), "shape": "ring", "pattern": "regen",
	}

static func _rootkit() -> Dictionary:
	return {
		"id": "rootkit", "name": "ROOTKIT.exe",
		"hp": 360, "atk": 20,
		"color": Color(0.85, 0.1, 0.15), "shape": "hex", "pattern": "charge",
	}

# ── Elite ─────────────────────────────────────────────────
static func _daemon() -> Dictionary:
	return {
		"id": "daemon", "name": "DAEMON.exe",
		"hp": 480, "atk": 22,
		"color": Color(0.85, 0.08, 0.08), "shape": "hex", "pattern": "charge",
	}

static func _sentinel() -> Dictionary:
	return {
		"id": "sentinel", "name": "SENTINEL.exe",
		"hp": 540, "atk": 14, "regen": 18,
		"color": Color(0.08, 0.75, 0.35), "shape": "ring", "pattern": "regen",
	}

static func _bastion() -> Dictionary:
	return {
		"id": "bastion", "name": "BASTION.exe",
		"hp": 640, "atk": 18, "armor": 6,
		"color": Color(0.2, 0.4, 0.75), "shape": "hex", "pattern": "basic",
	}

static func _specter() -> Dictionary:
	return {
		"id": "specter", "name": "SPECTER.exe",
		"hp": 320, "atk": 16,
		"color": Color(0.9, 0.3, 0.7), "shape": "diamond", "pattern": "burst",
	}

# ── Boss ──────────────────────────────────────────────────
static func _boss() -> Dictionary:
	return {
		"id": "core", "name": "CORE.sys",
		"hp": 1100, "atk": 26,
		"color": Color(1.0, 0.05, 0.35), "shape": "star", "pattern": "phase_boss",
	}
