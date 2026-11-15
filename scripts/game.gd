# The first job (rough prototype, simple shapes).
# A house seen from the side, built from small blocks. Alien insects pour in
# from one side and follow simple Lemmings-style rules: walk towards the
# president, fall off edges, climb small steps, chew through what blocks them.
# You pick a tool and click: the shovel digs (and fills your dirt bag), dirt
# piles up blocks (and squashes insects under it). Falling too far kills an
# insect, so pits are a defence. Survive until the timer runs out; your stars
# are the president's body parts still attached.
extends Node2D

# --- World ---
## Size of one block, in pixels.
@export var cell_size := 16
## First row of ground (rows count from the top).
@export var ground_row := 30

# --- Tools ---
## Shovels in the ship's cargo (one is in your hand).
@export var shovels := 5
## Digs before a shovel breaks.
@export var digs_per_shovel := 5
## Blocks of dirt in your bag at the start.
@export var start_dirt := 10
## Size of the square you dig or fill with one click, in blocks.
@export var tool_size := 3

# --- Swarm ---
## Seconds before the first insect arrives.
@export var first_swarm_at := 12.0
## Seconds the radar warns before the swarm switches side.
@export var radar_warning := 8.0
## Seconds between switches of the side the swarm comes from.
@export var side_switch_every := 40.0
## Seconds between insects at the start of the job...
@export var spawn_interval_start := 1.6
## ...and at the end of the job (it speeds up).
@export var spawn_interval_end := 0.6
## How fast insects walk, in pixels per second.
@export var insect_speed := 40.0
## Seconds an insect needs to chew through a block of dirt.
@export var chew_time_dirt := 1.5
## Seconds an insect needs to chew through a block of the house.
@export var chew_time_house := 4.0
## An insect dies if it falls more than this many blocks.
@export var deadly_fall := 5

# --- President and job ---
## How fast the president walks, in pixels per second.
@export var president_speed := 30.0
## The president loses a part if he falls more than this many blocks.
@export var president_hurt_fall := 4
## Length of the job, in seconds.
@export var job_length := 180.0
## Gravity for everything that falls, in pixels per second squared.
@export var gravity := 600.0

# --- Colours ---
@export var sky_color := Color("1b2233")
@export var dirt_color := Color("7a5634")
@export var house_color := Color("e8e4da")
@export var bedrock_color := Color("3a3a40")
@export var insect_color := Color("7be04a")
@export var president_color := Color("f2c9a0")

enum Cell { EMPTY, DIRT, HOUSE, BEDROCK }
enum Tool { NONE, SHOVEL, DIRT }
const PARTS := ["left arm", "right arm", "left leg", "right leg", "body", "head"]

var width := 0
var height := 0
var grid := PackedByteArray()

var tool := Tool.SHOVEL
var digs_left := 0
var dirt := 0

var insects: Array[Dictionary] = []
var president := {}
var parts_left: Array = []

var time := 0.0
var spawn_side := -1    # -1 = from the left, 1 = from the right
var next_side := -1
var spawn_timer := 0.0
var over := false


func _ready() -> void:
	%ShovelButton.pressed.connect(func() -> void: _pick(Tool.SHOVEL))
	%DirtButton.pressed.connect(func() -> void: _pick(Tool.DIRT))
	%MenuButton.pressed.connect(func() -> void:
		get_tree().change_scene_to_file("res://scenes/ui/title_screen.tscn"))
	%AgainButton.pressed.connect(func() -> void: get_tree().reload_current_scene())
	_build_world()
	digs_left = digs_per_shovel
	dirt = start_dirt
	spawn_side = -1 if randf() < 0.5 else 1
	next_side = spawn_side
	_pick(Tool.SHOVEL)


# ---------- World ----------

func _build_world() -> void:
	var screen := get_viewport_rect().size
	width = int(screen.x / cell_size)
	height = int(screen.y / cell_size)
	grid.resize(width * height)
	for y in height:
		for x in width:
			var c := Cell.EMPTY
			if y == height - 1:
				c = Cell.BEDROCK
			elif y >= ground_row:
				c = Cell.DIRT
			set_cell(x, y, c)

	# The house: two floors above ground and a basement, walls all round.
	var left := int(width * 0.3)
	var right := int(width * 0.7)
	var roof := ground_row - 18
	var middle := ground_row - 9
	var basement_floor := ground_row + 9
	for x in range(left, right + 1):
		for y in [roof, middle, ground_row, basement_floor]:
			set_cell(x, y, Cell.HOUSE)
		for y in range(ground_row + 1, basement_floor):
			set_cell(x, y, Cell.EMPTY if x != left and x != right else Cell.HOUSE)
	for y in range(roof, basement_floor + 1):
		set_cell(left, y, Cell.HOUSE)
		set_cell(right, y, Cell.HOUSE)

	president = {
		"pos": Vector2((left + right) / 2.0 * cell_size, ground_row * cell_size),
		"dir": 1.0, "vy": 0.0, "fall_from": -1.0,
	}
	parts_left = PARTS.duplicate()


func cell_at(x: int, y: int) -> int:
	if x < 0 or x >= width or y >= height:
		return Cell.BEDROCK
	if y < 0:
		return Cell.EMPTY
	return grid[y * width + x]


func set_cell(x: int, y: int, c: int) -> void:
	if x >= 0 and x < width and y >= 0 and y < height:
		grid[y * width + x] = c


func _solid_at(p: Vector2) -> bool:
	return cell_at(floori(p.x / cell_size), floori(p.y / cell_size)) != Cell.EMPTY


# ---------- Tools ----------

func _pick(t: int) -> void:
	tool = t
	%ShovelButton.set_pressed_no_signal(t == Tool.SHOVEL)
	%DirtButton.set_pressed_no_signal(t == Tool.DIRT)


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("ui_cancel"):
		get_tree().change_scene_to_file("res://scenes/ui/title_screen.tscn")
	elif event is InputEventKey and event.pressed and event.keycode == KEY_1:
		_pick(Tool.SHOVEL)
	elif event is InputEventKey and event.pressed and event.keycode == KEY_2:
		_pick(Tool.DIRT)
	elif event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		if not over:
			_use_tool(get_global_mouse_position())


func _use_tool(at: Vector2) -> void:
	var cx := floori(at.x / cell_size)
	var cy := floori(at.y / cell_size)
	var half := tool_size / 2
	if tool == Tool.SHOVEL:
		if digs_left <= 0:
			return
		var dug := 0
		for y in range(cy - half, cy + half + 1):
			for x in range(cx - half, cx + half + 1):
				var c := cell_at(x, y)
				if c == Cell.DIRT or c == Cell.HOUSE:
					set_cell(x, y, Cell.EMPTY)
					dug += 1
		if dug > 0:
			dirt += dug
			digs_left -= 1
			if digs_left == 0 and shovels > 1:
				shovels -= 1
				digs_left = digs_per_shovel
			elif digs_left == 0:
				shovels = 0
	elif tool == Tool.DIRT:
		var pres_cell: Vector2i = _cell_of(president.pos - Vector2(0, 1))
		for y in range(cy - half, cy + half + 1):
			for x in range(cx - half, cx + half + 1):
				if dirt <= 0:
					break
				if cell_at(x, y) == Cell.EMPTY and Vector2i(x, y) != pres_cell \
						and Vector2i(x, y) != pres_cell + Vector2i(0, -1):
					set_cell(x, y, Cell.DIRT)
					dirt -= 1
		# Insects buried by the dirt are squashed.
		insects = insects.filter(func(b: Dictionary) -> bool:
			return not _solid_at(b.pos - Vector2(0, 1)))


func _cell_of(p: Vector2) -> Vector2i:
	return Vector2i(floori(p.x / cell_size), floori(p.y / cell_size))


# ---------- The job ----------

func _process(delta: float) -> void:
	if not over:
		time += delta
		_run_swarm(delta)
		_move_president(delta)
		for b in insects:
			_move_insect(b, delta)
		insects = insects.filter(func(b: Dictionary) -> bool: return not b.get("dead", false))
		if time >= job_length:
			_end(true)
	_update_ui()
	queue_redraw()


func _run_swarm(delta: float) -> void:
	# Pick the next side shortly before each switch, so the radar can warn.
	var t := time - first_swarm_at
	if t < 0.0:
		return
	var until_switch := side_switch_every - fmod(t, side_switch_every)
	if until_switch <= radar_warning and next_side == spawn_side:
		next_side = -spawn_side # the swarm moves to the other side
	if t > delta and floori(t / side_switch_every) != floori((t - delta) / side_switch_every):
		spawn_side = next_side
	spawn_timer -= delta
	if spawn_timer <= 0.0:
		spawn_timer = lerpf(spawn_interval_start, spawn_interval_end, clampf(time / job_length, 0.0, 1.0))
		var x := 1.5 if spawn_side < 0 else width - 1.5
		insects.append({
			"pos": Vector2(x * cell_size, ground_row * cell_size), "dir": float(-spawn_side),
			"vy": 0.0, "fall_from": -1.0, "chew": 0.0, "chew_cell": Vector2i(-1, -1),
		})


## Shared Lemmings rules: fall when nothing is underneath, walk, climb one
## block, and report what blocks the way. Returns the blocking cell, or (-1,-1).
func _walk(w: Dictionary, speed: float, delta: float) -> Vector2i:
	var pos: Vector2 = w.pos
	if not _solid_at(pos + Vector2(0, 0.5)):
		if w.fall_from < 0.0:
			w.fall_from = pos.y
		w.vy = minf(w.vy + gravity * delta, 400.0)
		var new_y: float = pos.y + w.vy * delta
		var row := floori(new_y / cell_size)
		if cell_at(floori(pos.x / cell_size), row) != Cell.EMPTY and row * cell_size >= pos.y:
			new_y = row * cell_size
		w.pos = Vector2(pos.x, new_y)
		return Vector2i(-1, -1)
	w.vy = 0.0
	var ahead: Vector2i = _cell_of(pos + Vector2(w.dir * cell_size * 0.4, -1))
	if cell_at(ahead.x, ahead.y) == Cell.EMPTY:
		w.pos = pos + Vector2(w.dir * speed * delta, 0)
		return Vector2i(-1, -1)
	var above_self := _cell_of(pos + Vector2(0, -cell_size - 1))
	if cell_at(ahead.x, ahead.y - 1) == Cell.EMPTY and cell_at(above_self.x, above_self.y) == Cell.EMPTY:
		w.pos = Vector2(pos.x + w.dir * 2.0, pos.y - cell_size)
		return Vector2i(-1, -1)
	return ahead


## How many blocks a walker just fell when it landed (0 if it didn't land).
func _landed_after(w: Dictionary) -> int:
	if w.fall_from >= 0.0 and _solid_at(w.pos + Vector2(0, 0.5)):
		var blocks: int = int((w.pos.y - w.fall_from) / cell_size)
		w.fall_from = -1.0
		return blocks
	return 0


func _move_insect(b: Dictionary, delta: float) -> void:
	var pres: Vector2 = president.pos
	var dx: float = pres.x - b.pos.x
	# Head for the president. If he's right below, chew down towards him.
	if absf(dx) > 4.0:
		b.dir = signf(dx)
	var blocked := Vector2i(-1, -1)
	if absf(dx) < cell_size * 1.5 and pres.y > b.pos.y + cell_size * 1.5 \
			and _solid_at(b.pos + Vector2(0, 0.5)):
		blocked = _cell_of(b.pos + Vector2(0, 0.5))
	else:
		blocked = _walk(b, insect_speed, delta)
	if b.fall_from >= 0.0 and _landed_after(b) > deadly_fall:
		b.dead = true
		return
	if blocked != Vector2i(-1, -1):
		var c := cell_at(blocked.x, blocked.y)
		if c == Cell.BEDROCK:
			b.dir = -b.dir
		else:
			if b.chew_cell != blocked:
				b.chew_cell = blocked
				b.chew = 0.0
			b.chew += delta
			if b.chew >= (chew_time_house if c == Cell.HOUSE else chew_time_dirt):
				set_cell(blocked.x, blocked.y, Cell.EMPTY)
	# Reached the president: take a bite and leave, full.
	if absf(dx) < cell_size and absf(pres.y - b.pos.y) < cell_size * 2:
		b.dead = true
		_lose_part("eaten")


func _move_president(delta: float) -> void:
	var blocked := _walk(president, president_speed, delta)
	if blocked != Vector2i(-1, -1):
		president.dir = -president.dir
	if _landed_after(president) > president_hurt_fall:
		_lose_part("fell")


func _lose_part(_why: String) -> void:
	if parts_left.is_empty():
		return
	parts_left.pop_front()
	if parts_left.is_empty():
		_end(false)


func _end(won: bool) -> void:
	over = true
	%EndPanel.visible = true
	if won:
		%EndLabel.text = "Job done! The president kept %d of 6 parts.\n%d stars." % [
			parts_left.size(), parts_left.size()]
	else:
		%EndLabel.text = "The president was eaten.\n0 stars. The customer won't call again."


func _update_ui() -> void:
	var left := maxf(0.0, job_length - time)
	%InfoLabel.text = "Time left %d:%02d   Stars %d/6   Shovels %d (digs %d)   Dirt %d   Insects %d" % [
		int(left) / 60, int(left) % 60,
		parts_left.size(),
		shovels, digs_left if shovels > 0 else 0, dirt, insects.size()]
	var side_name := "LEFT" if next_side < 0 else "RIGHT"
	var t := time - first_swarm_at
	if t < 0.0:
		%RadarLabel.text = "RADAR: swarm from the %s in %d s" % [side_name, int(ceil(-t))]
	elif next_side != spawn_side:
		var until := side_switch_every - fmod(t, side_switch_every)
		%RadarLabel.text = "RADAR: swarm switching to the %s in %d s!" % [side_name, int(ceil(until))]
	else:
		%RadarLabel.text = "Swarm coming from the %s" % ("LEFT" if spawn_side < 0 else "RIGHT")


# ---------- Drawing ----------

func _draw() -> void:
	draw_rect(Rect2(Vector2.ZERO, Vector2(width, height) * cell_size), sky_color)
	var colors := {Cell.DIRT: dirt_color, Cell.HOUSE: house_color, Cell.BEDROCK: bedrock_color}
	for y in height:
		for x in width:
			var c := grid[y * width + x]
			if c != Cell.EMPTY:
				draw_rect(Rect2(x * cell_size, y * cell_size, cell_size, cell_size), colors[c])

	# The ship, parked outside (just for show).
	var ship_x := width * 0.86 * cell_size
	var gy := ground_row * cell_size
	draw_colored_polygon(PackedVector2Array([
		Vector2(ship_x - 60, gy), Vector2(ship_x + 60, gy),
		Vector2(ship_x + 40, gy - 36), Vector2(ship_x - 40, gy - 36)]), Color("8a94a6"))
	draw_string(ThemeDB.fallback_font, Vector2(ship_x - 34, gy - 12), "PEST CO.",
			HORIZONTAL_ALIGNMENT_LEFT, -1, 14, Color.BLACK)

	for b in insects:
		draw_rect(Rect2(b.pos + Vector2(-6, -8), Vector2(12, 8)), insect_color)
	_draw_president()

	# The radar arrow at the edge the swarm comes from (or is switching to).
	var arrow_side := next_side
	var ax := 24.0 if arrow_side < 0 else width * cell_size - 24.0
	var ay := ground_row * cell_size - 60.0
	var pulse := 0.5 + 0.5 * sin(time * 8.0)
	draw_colored_polygon(PackedVector2Array([
		Vector2(ax, ay), Vector2(ax - arrow_side * 18, ay - 14), Vector2(ax - arrow_side * 18, ay + 14)]),
		Color(1, 0.3, 0.3, 0.4 + 0.6 * pulse))

	# Show where the tool will hit.
	if not over:
		var m := get_global_mouse_position()
		var half := tool_size / 2
		var corner := Vector2(floori(m.x / cell_size) - half, floori(m.y / cell_size) - half) * cell_size
		var col := Color(1, 1, 1, 0.8) if tool == Tool.SHOVEL else dirt_color.lightened(0.3)
		draw_rect(Rect2(corner, Vector2.ONE * tool_size * cell_size), col, false, 2.0)


func _draw_president() -> void:
	var p: Vector2 = president.pos
	var c := president_color
	if "left leg" in parts_left:
		draw_line(p + Vector2(-3, -12), p + Vector2(-5, 0), c, 3.0)
	if "right leg" in parts_left:
		draw_line(p + Vector2(3, -12), p + Vector2(5, 0), c, 3.0)
	if "body" in parts_left:
		draw_rect(Rect2(p + Vector2(-6, -26), Vector2(12, 14)), Color("2a3f6e"))
	if "left arm" in parts_left:
		draw_line(p + Vector2(-6, -24), p + Vector2(-12, -14), c, 3.0)
	if "right arm" in parts_left:
		draw_line(p + Vector2(6, -24), p + Vector2(12, -14), c, 3.0)
	if "head" in parts_left:
		draw_circle(p + Vector2(0, -32), 6.0, c)
