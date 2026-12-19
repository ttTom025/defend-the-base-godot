extends Node2D

# Defense types the user can choose (stationary, set before game)
const DEFENSE_TYPES = [
	{"name": "AA Turret", "damage": 12, "rate": 0.8, "color": Color.YELLOW, "desc": "Fast anti-air gun"},
	{"name": "SAM Launcher", "damage": 25, "rate": 1.8, "color": Color.ORANGE, "desc": "Missile, high damage slow fire"},
	{"name": "Laser Tower", "damage": 8, "rate": 0.3, "color": Color.CYAN, "desc": "Continuous laser beam"},
	{"name": "Machine Gun Nest", "damage": 6, "rate": 0.4, "color": Color.GREEN, "desc": "Rapid fire low damage"},
	{"name": "Heavy Cannon", "damage": 40, "rate": 2.5, "color": Color.RED, "desc": "Slow powerful shot"}
]

var home_hp = 150
var home_max_hp = 150
var boss_hp = 800
var boss_max_hp = 800
var score = 0
var survival_time = 0.0
var game_running = false
var plane_charges = 4
var plane_charge_timer = 0.0
var atomic_cooldown = 0.0

var selected_defenses = []  # list of {type_index, position}
var active_turrets = []
var planes = []
var bullets = []
var bombs = []

var scroll_offset = 0.0
var boss_pos = Vector2(240, -100)
var boss_entered = false
var boss_vx = 80.0

@onready var home_hp_bar = $UI/HomeHP
@onready var boss_hp_bar = $UI/BossHP
@onready var status_label = $UI/Status
@onready var call_button = $UI/CallPlane
@onready var atomic_button = $UI/Atomic

func _ready():
	home_hp_bar.max_value = home_max_hp
	boss_hp_bar.max_value = boss_max_hp
	call_button.pressed.connect(_on_call_plane)
	atomic_button.pressed.connect(_on_atomic)
	# Simple pre-select some defenses for demo; in full version use a selection UI
	_setup_default_defenses()
	status_label.text = "Defenses ready. Press Call Plane or start playing"
	game_running = true

func _setup_default_defenses():
	# User would choose these in a menu; here we place a few example ones
	selected_defenses = [
		{"type": 0, "pos": Vector2(120, 620)},  # AA Turret
		{"type": 1, "pos": Vector2(240, 640)},  # SAM
		{"type": 2, "pos": Vector2(360, 620)},  # Laser
		{"type": 3, "pos": Vector2(180, 650)},  # MG
	]
	for d in selected_defenses:
		var t = DEFENSE_TYPES[d.type]
		active_turrets.append({
			"type": d.type,
			"pos": d.pos,
			"cooldown": 0.0,
			"damage": t.damage,
			"rate": t.rate,
			"color": t.color,
			"name": t.name
		})

func _process(delta):
	if not game_running:
		return
	survival_time += delta
	scroll_offset += 40.0 * delta
	_update_charges(delta)
	_update_boss(delta)
	_update_turrets(delta)
	_update_planes(delta)
	_update_bullets(delta)
	_update_bombs(delta)
	_update_ui()
	queue_redraw()

func _update_charges(delta):
	plane_charge_timer += delta
	if plane_charge_timer > 2.0 and plane_charges < 8:
		plane_charges += 1
		plane_charge_timer = 0.0
	if atomic_cooldown > 0:
		atomic_cooldown -= delta

func _update_boss(delta):
	if not boss_entered:
		boss_pos.y += 60 * delta
		if boss_pos.y > 80:
			boss_entered = true
	else:
		boss_pos.x += boss_vx * delta
		if boss_pos.x < 80 or boss_pos.x > 400:
			boss_vx *= -1
		boss_pos.y = 70 + sin(Time.get_ticks_msec() / 800.0) * 25
		# Drop bombs
		if randf() < 0.4 * delta:
			bombs.append({"pos": boss_pos + Vector2(randf_range(-30,30), 40), "vy": 120.0})

func _update_turrets(delta):
	for t in active_turrets:
		t.cooldown -= delta
		if t.cooldown <= 0 and boss_entered:
			var dist = boss_pos.distance_to(t.pos)
			if dist < 500:
				bullets.append({
					"pos": t.pos,
					"vel": (boss_pos - t.pos).normalized() * 280,
					"damage": t.damage,
					"from": "turret",
					"color": t.color
				})
				t.cooldown = t.rate

func _update_planes(delta):
	for i in range(planes.size()-1, -1, -1):
		var p = planes[i]
		p.pos += p.vel * delta
		p.life -= delta
		# Auto aim shoot
		p.shoot_cd -= delta
		if p.shoot_cd <= 0 and boss_entered:
			bullets.append({
				"pos": p.pos,
				"vel": (boss_pos - p.pos).normalized() * 320,
				"damage": 7,
				"from": "plane",
				"color": Color.GOLD
			})
			p.shoot_cd = 0.45
		if p.pos.y < -50 or p.life <= 0:
			planes.remove_at(i)

func _update_bullets(delta):
	for i in range(bullets.size()-1, -1, -1):
		var b = bullets[i]
		b.pos += b.vel * delta
		if b.pos.distance_to(boss_pos) < 40:
			boss_hp -= b.damage
			score += int(b.damage)
			bullets.remove_at(i)
			if boss_hp <= 0:
				_end_game(true)
				return
		elif b.pos.y < -100 or b.pos.y > 800:
			bullets.remove_at(i)

func _update_bombs(delta):
	for i in range(bombs.size()-1, -1, -1):
		var b = bombs[i]
		b.pos.y += b.vy * delta
		if b.pos.distance_to(Vector2(240, 650)) < 80:
			home_hp -= 10
			bombs.remove_at(i)
			if home_hp <= 0:
				_end_game(false)
				return
		elif b.pos.y > 750:
			bombs.remove_at(i)

func _on_call_plane():
	if plane_charges <= 0:
		return
	plane_charges -= 1
	planes.append({
		"pos": Vector2(240 + randf_range(-80,80), 600),
		"vel": Vector2(randf_range(-30,30), -180),
		"life": 12.0,
		"shoot_cd": 0.3
	})
	score += 15

func _on_atomic():
	if atomic_cooldown > 0:
		return
	boss_hp -= 150
	score += 200
	atomic_cooldown = 8.0
	if boss_hp <= 0:
		_end_game(true)

func _update_ui():
	home_hp_bar.value = home_hp
	boss_hp_bar.value = boss_hp
	status_label.text = "Score: %d | Time: %.0fs | Charges: %d | Turrets: %d" % [score, survival_time, plane_charges, active_turrets.size()]
	call_button.text = "Call Plane (%d)" % plane_charges
	atomic_button.disabled = atomic_cooldown > 0
	atomic_button.text = "Atomic (%.0fs)" % atomic_cooldown if atomic_cooldown > 0 else "Atomic Boom"

func _draw():
	# Scrolling ground
	draw_rect(Rect2(0, 680, 480, 40), Color(0.15, 0.4, 0.15))
	for i in range(10):
		var x = fmod(i * 50 - scroll_offset, 530) - 25
		draw_rect(Rect2(x, 685, 30, 8), Color(0.2, 0.5, 0.2))
	
	# Home
	draw_rect(Rect2(160, 600, 160, 70), Color(0.5, 0.3, 0.1))
	draw_polygon(PackedVector2Array([Vector2(150,600), Vector2(240,540), Vector2(330,600)]), PackedColorArray([Color(0.6,0.2,0.1)]))
	
	# Turrets
	for t in active_turrets:
		draw_circle(t.pos, 12, t.color)
		draw_line(t.pos, t.pos + Vector2(0, -18), Color.WHITE, 3)
	
	# Planes
	for p in planes:
		draw_circle(p.pos, 8, Color.LIGHT_BLUE)
		draw_line(p.pos, p.pos + Vector2(0, 12), Color.WHITE, 2)
	
	# Boss
	if boss_pos.y > -50:
		draw_rect(Rect2(boss_pos - Vector2(60, 25), Vector2(120, 50)), Color(0.3, 0.3, 0.3))
		draw_polygon(PackedVector2Array([
			boss_pos + Vector2(-70, 0), boss_pos + Vector2(0, -35), boss_pos + Vector2(70, 0)
		]), PackedColorArray([Color(0.4,0.4,0.4)]))
	
	# Bullets
	for b in bullets:
		draw_circle(b.pos, 4, b.color)
	
	# Bombs
	for b in bombs:
		draw_circle(b.pos, 6, Color.DARK_GRAY)
		draw_circle(b.pos + Vector2(0,-4), 3, Color.ORANGE)

func _end_game(won: bool):
	game_running = false
	if won:
		status_label.text = "VICTORY! Boss destroyed. Score: %d" % score
	else:
		status_label.text = "DEFEAT. Home destroyed. Score: %d" % score
	call_button.disabled = true
	atomic_button.disabled = true
