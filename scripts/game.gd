extends Node3D

const SAVE_PATH := "user://force_motion_progress.cfg"
const PRINCE_PATH := "res://assets/models/prince_force.glb"
const TILE_SIZE := 1.0
const GRID_W := 7
const GRID_H := 7

const STAGES := [
	{
		"title": "力的種類",
		"subtitle": "看見推、拉與不用接觸也能作用的力",
		"boxes": [Vector2i(2, 2), Vector2i(4, 2), Vector2i(3, 4)],
		"goals": [Vector2i(2, 1), Vector2i(4, 1), Vector2i(3, 3)],
		"player": Vector2i(3, 5),
		"cards": [
			{"prompt": "小木車停著。想讓它往前移動，小王子可以怎麼做？", "options": ["向前推木車", "站在旁邊看它", "把手放開"], "answer": 0, "hint": "想想看：手碰到木車並給它一個方向的作用。", "explain": "推力會讓木車開始往前運動。"},
			{"prompt": "小王子把抽屜朝自己方向拉開，這是什麼力？", "options": ["推力", "拉力", "磁力"], "answer": 1, "hint": "抽屜朝施力的人移動，是被往自己方向帶動。", "explain": "把物體往自己方向帶動，這種作用稱為拉力。"},
			{"prompt": "磁鐵隔著薄紙吸起迴紋針，主要是哪一種力在作用？", "options": ["摩擦力", "推力", "磁力"], "answer": 2, "hint": "這種力可以隔著一小段距離吸引特定金屬。", "explain": "磁力能吸引迴紋針，不需要磁鐵直接碰到它。"}
		]
	},
	{
		"title": "力的測量",
		"subtitle": "用力計讀出力的大小，單位是牛頓（N）",
		"boxes": [Vector2i(1, 3), Vector2i(5, 3), Vector2i(3, 4)],
		"goals": [Vector2i(1, 1), Vector2i(5, 1), Vector2i(3, 3)],
		"player": Vector2i(3, 5),
		"cards": [
			{"prompt": "想知道拉橡皮擦時用了多大的力，應使用哪一種工具？", "options": ["直尺", "彈簧測力計（力計）", "溫度計"], "answer": 1, "hint": "這種工具有彈簧和標示牛頓的刻度。", "explain": "力計可以測量力的大小，讀值常用牛頓（N）。"},
			{"prompt": "力計的指針停在 2 N 刻度，讀值是多少？", "options": ["2 牛頓", "2 公分", "20 秒"], "answer": 0, "hint": "讀刻度上的數字，並使用力的單位。", "explain": "指針在 2 N，表示力的大小約為 2 牛頓。"},
			{"prompt": "同一個物體被更用力地拉，力計讀值通常會怎麼變？", "options": ["變大", "變小", "一定不變"], "answer": 0, "hint": "彈簧被拉得更長時，指針會往較大的刻度移動。", "explain": "拉力增加時，力計的讀值通常也會增加。"}
		]
	},
	{
		"title": "力的應用",
		"subtitle": "力能改變物體的快慢、方向或形狀",
		"boxes": [Vector2i(2, 4), Vector2i(4, 4), Vector2i(3, 2)],
		"goals": [Vector2i(2, 2), Vector2i(4, 2), Vector2i(3, 1)],
		"player": Vector2i(3, 5),
		"cards": [
			{"prompt": "小王子推鞦韆，鞦韆逐漸盪得更快。力改變了什麼？", "options": ["物體的溫度", "物體運動的快慢", "物體的顏色"], "answer": 1, "hint": "觀察鞦韆來回的速度有沒有改變。", "explain": "推力可以改變物體運動的快慢。"},
			{"prompt": "滾動的球碰到牆後往旁邊彈開，力改變了什麼？", "options": ["運動方向", "球的重量", "牆的顏色"], "answer": 0, "hint": "球碰牆前後，前進的方向不同了。", "explain": "碰撞時的力可以改變物體運動的方向。"},
			{"prompt": "用手把黏土壓扁，最明顯的改變是什麼？", "options": ["黏土的形狀", "黏土的聲音", "黏土的位置一定不變"], "answer": 0, "hint": "看看黏土受到手的力後，外觀有什麼變化。", "explain": "力除了改變運動，也可能使物體形狀改變。"}
		]
	}
]

var current_stage := 0
var current_question := 0
var quiz_attempts := 0
var quiz_hint_used := false
var quiz_score := 0
var scores := [0, 0, 0]
var solved := [false, false, false]
var first_try_correct := [0, 0, 0]
var wrong_answers := [0, 0, 0]
var hint_counts := [0, 0, 0]
var move_counts := [0, 0, 0]
var reset_counts := [0, 0, 0]

var player_cell := Vector2i.ZERO
var box_positions: Array[Vector2i] = []
var goals: Array[Vector2i] = []
var walls: Dictionary = {}
var history: Array[Dictionary] = []
var crate_nodes: Dictionary = {}
var player_node: Node3D
var stage_root: Node3D
var camera: Camera3D
var active_tween: Tween
var is_animating := false
var quiz_done := false
var game_finished := false
var stage_result_shown := false
var ending_shown := false

var ui_layer: CanvasLayer
var hud_root: Control
var stage_label: Label
var score_label: Label
var moves_label: Label
var modal_layer: Control
var modal_panel: PanelContainer
var modal_content: VBoxContainer
var modal_title: Label
var modal_subtitle: Label
var modal_prompt: Label
var feedback_label: Label
var options_box: VBoxContainer
var modal_action: Button
var hint_button: Button
var undo_button: Button
var reset_button: Button
var touch_buttons: Array[Button] = []
var game_font: FontFile

const SKY := Color("#9fc3cf")
const WOOD := Color("#a86b42")
const NAVY := Color("#3d5063")
const CREAM := Color("#f2e4c7")
const TEAL := Color("#79a99e")
const GOLD := Color("#f0bb50")
const INK := Color("#253746")


func _ready() -> void:
	game_font = load("res://assets/fonts/NotoSansTC-VF.ttf") as FontFile
	_load_progress()
	_build_world()
	_build_interface()
	current_stage = _first_unfinished_stage()
	if current_stage >= STAGES.size():
		_show_ending()
	else:
		_start_stage()


func _unhandled_input(event: InputEvent) -> void:
	if modal_layer != null and modal_layer.visible:
		return
	if event is InputEventKey and event.pressed and not event.echo:
		var direction := Vector2i.ZERO
		match event.keycode:
			KEY_UP, KEY_W: direction = Vector2i.UP
			KEY_DOWN, KEY_S: direction = Vector2i.DOWN
			KEY_LEFT, KEY_A: direction = Vector2i.LEFT
			KEY_RIGHT, KEY_D: direction = Vector2i.RIGHT
			KEY_Z: _undo_move()
			KEY_R: _restart_puzzle()
		if direction != Vector2i.ZERO:
			_try_move(direction)


func _build_world() -> void:
	var environment_node := WorldEnvironment.new()
	var environment := Environment.new()
	environment.background_mode = Environment.BG_COLOR
	environment.background_color = SKY
	environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	environment.ambient_light_color = Color("#d7e6dc")
	environment.ambient_light_energy = 0.8
	environment_node.environment = environment
	add_child(environment_node)
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-48.0, -24.0, 0.0)
	sun.light_color = Color("#fff1cf")
	sun.light_energy = 1.15
	add_child(sun)
	var fill := OmniLight3D.new()
	fill.position = Vector3(-4.0, 5.0, 3.0)
	fill.light_color = Color("#c8e4e9")
	fill.light_energy = 1.7
	fill.omni_range = 13.0
	add_child(fill)
	camera = Camera3D.new()
	camera.projection = Camera3D.PROJECTION_ORTHOGONAL
	camera.size = 9.4
	camera.position = Vector3(0.0, 9.6, 10.2)
	camera.current = true
	add_child(camera)
	camera.look_at(Vector3(0.0, 0.0, 0.0), Vector3.UP)
	stage_root = Node3D.new()
	stage_root.name = "BoardAndProps"
	add_child(stage_root)


func _start_stage() -> void:
	if current_stage < 0 or current_stage >= STAGES.size():
		_show_ending()
		return
	quiz_done = false
	game_finished = false
	stage_result_shown = false
	ending_shown = false
	quiz_score = 0
	current_question = 0
	quiz_attempts = 0
	quiz_hint_used = false
	_build_stage_board()
	_refresh_hud()
	_show_question()


func _build_stage_board() -> void:
	for child in stage_root.get_children():
		stage_root.remove_child(child)
		child.queue_free()
	crate_nodes.clear()
	history.clear()
	walls.clear()
	var data: Dictionary = STAGES[current_stage]
	player_cell = data["player"]
	box_positions.clear()
	goals.clear()
	for cell in data["boxes"]:
		box_positions.append(cell)
	for cell in data["goals"]:
		goals.append(cell)
	var ground_mat := _material(Color("#d7c9a9"), 0.9)
	var tile_a := _material(CREAM, 0.84)
	var tile_b := _material(Color("#e4d6b9"), 0.86)
	var wall_mat := _material(Color("#687f8b"), 0.76)
	for y in range(GRID_H):
		for x in range(GRID_W):
			var cell := Vector2i(x, y)
			var pos := _cell_world(cell)
			var is_wall := x == 0 or y == 0 or x == GRID_W - 1 or y == GRID_H - 1
			if current_stage == 1 and cell == Vector2i(3, 2):
				is_wall = true
			if current_stage == 2 and cell == Vector2i(3, 4):
				is_wall = false
			if is_wall:
				walls[cell] = true
				_add_cube("Blue stone wall", pos + Vector3(0, 0.43, 0), Vector3(0.96, 0.86, 0.96), wall_mat, 0.1)
			else:
				var pick: StandardMaterial3D = tile_a if (x + y) % 2 == 0 else tile_b
				_add_cube("Cream board tile", pos + Vector3(0, -0.1, 0), Vector3(0.94, 0.2, 0.94), pick, 0.04)
				_add_goal_marker(cell)
	# A raised wooden frame and a simple toy cart decorate this level's edge.
	var base := _add_cube("Diorama wooden plinth", Vector3(0, -0.43, 0), Vector3(8.1, 0.3, 8.1), _material(WOOD, 0.82), 0.18)
	base.position.y = -0.43
	for i in range(box_positions.size()):
		var box := _make_crate("Wooden crate %d" % (i + 1))
		crate_nodes[box_positions[i]] = box
		box.position = _cell_world(box_positions[i]) + Vector3(0, 0.48, 0)
	var player_anchor := Node3D.new()
	player_anchor.name = "LittlePrince"
	stage_root.add_child(player_anchor)
	player_node = player_anchor
	var prince_scene := load(PRINCE_PATH) as PackedScene
	if prince_scene:
		var prince := prince_scene.instantiate() as Node3D
		prince.name = "ToyBoxPrince"
		prince.scale = Vector3.ONE * 0.38
		player_anchor.add_child(prince)
		var animation_player := prince.find_child("AnimationPlayer", true, false) as AnimationPlayer
		if animation_player and animation_player.has_animation("Idle_Breathe"):
			animation_player.play("Idle_Breathe")
	else:
		_add_fallback_prince(player_anchor)
	player_anchor.position = _cell_world(player_cell) + Vector3(0, 0.05, 0)
	_add_force_meter_prop()
	_add_level_arch()


func _add_level_arch() -> void:
	var frame_mat := _material(Color("#557889"), 0.64, 0.08)
	_add_cube("Exit arch left post", Vector3(-3.1, 0.7, -3.15), Vector3(0.18, 1.35, 0.18), frame_mat, 0.08)
	_add_cube("Exit arch right post", Vector3(-1.75, 0.7, -3.15), Vector3(0.18, 1.35, 0.18), frame_mat, 0.08)
	_add_cube("Exit arch lintel", Vector3(-2.42, 1.34, -3.15), Vector3(1.48, 0.18, 0.18), _material(GOLD, 0.36, 0.25), 0.08)


func _add_force_meter_prop() -> void:
	var x := 3.18
	var z := -2.5
	_add_cube("Force meter wooden stand", Vector3(x, 0.38, z), Vector3(0.58, 0.12, 0.38), _material(WOOD), 0.05)
	var scale_mesh := CylinderMesh.new()
	scale_mesh.top_radius = 0.13
	scale_mesh.bottom_radius = 0.19
	scale_mesh.height = 0.85
	var stem := MeshInstance3D.new()
	stem.name = "Spring force meter"
	stem.mesh = scale_mesh
	stem.position = Vector3(x, 0.83, z)
	stem.material_override = _material(Color("#eadfc6"), 0.45, 0.12)
	stage_root.add_child(stem)
	for tick in range(3):
		_add_cube("Force meter tick", Vector3(x + 0.12, 0.59 + tick * 0.18, z - 0.01), Vector3(0.11, 0.025, 0.035), _material(GOLD), 0.005)


func _add_goal_marker(cell: Vector2i) -> void:
	var outer := _add_cylinder("Gold goal ring", _cell_world(cell) + Vector3(0, 0.035, 0), 0.33, 0.035, _material(Color("#dfa940"), 0.4, 0.12))
	outer.name = "Goal marker"
	var center := _add_cylinder("Goal center", _cell_world(cell) + Vector3(0, 0.057, 0), 0.22, 0.02, _material(Color("#e4d6b9"), 0.85))
	center.name = "Goal marker inset"


func _make_crate(label_text: String) -> Node3D:
	var root := Node3D.new()
	root.name = label_text
	stage_root.add_child(root)
	var crate := MeshInstance3D.new()
	crate.name = "Crate Body"
	var body := BoxMesh.new()
	body.size = Vector3(0.74, 0.74, 0.74)
	crate.mesh = body
	crate.material_override = _material(Color("#ac7146"), 0.78)
	root.add_child(crate)
	for side in [-1, 1]:
		var slat := MeshInstance3D.new()
		slat.name = "Gold wood inlay"
		var bar := BoxMesh.new()
		bar.size = Vector3(0.58, 0.055, 0.035)
		slat.mesh = bar
		slat.material_override = _material(Color("#e8c177"), 0.48)
		slat.position = Vector3(0, side * 0.18, -0.375)
		root.add_child(slat)
	return root


func _add_fallback_prince(anchor: Node3D) -> void:
	var body := MeshInstance3D.new()
	var body_mesh := SphereMesh.new()
	body_mesh.radius = 0.44
	body_mesh.height = 0.86
	body.mesh = body_mesh
	body.position.y = 0.62
	body.material_override = _material(Color("#f3d076"))
	anchor.add_child(body)
	var cape := MeshInstance3D.new()
	var cape_mesh := PrismMesh.new()
	cape_mesh.size = Vector3(0.85, 1.15, 0.18)
	cape.mesh = cape_mesh
	cape.position = Vector3(0, 0.6, 0.35)
	cape.material_override = _material(Color("#385b84"))
	anchor.add_child(cape)
	var head := MeshInstance3D.new()
	var head_mesh := SphereMesh.new()
	head_mesh.radius = 0.34
	head_mesh.height = 0.68
	head.mesh = head_mesh
	head.position = Vector3(0, 1.27, -0.04)
	head.material_override = _material(Color("#edbd8f"))
	anchor.add_child(head)
	var crown := MeshInstance3D.new()
	var crown_mesh := CylinderMesh.new()
	crown_mesh.top_radius = 0.08
	crown_mesh.bottom_radius = 0.3
	crown_mesh.height = 0.35
	crown.mesh = crown_mesh
	crown.position = Vector3(0, 1.63, -0.04)
	crown.material_override = _material(GOLD)
	anchor.add_child(crown)


func _build_interface() -> void:
	ui_layer = CanvasLayer.new()
	ui_layer.layer = 10
	add_child(ui_layer)
	hud_root = Control.new()
	hud_root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	hud_root.mouse_filter = Control.MOUSE_FILTER_PASS
	ui_layer.add_child(hud_root)
	var header := PanelContainer.new()
	header.position = Vector2(24, 18)
	header.custom_minimum_size = Vector2(520, 100)
	header.add_theme_stylebox_override("panel", _panel_style(NAVY, 0.92))
	hud_root.add_child(header)
	var heading_box := VBoxContainer.new()
	header.add_child(heading_box)
	var game_title := _label("小王子與力學倉庫番", 25, Color("#fff3d9"))
	game_title.add_theme_font_size_override("font_size", 25)
	heading_box.add_child(game_title)
	stage_label = _label("", 17, Color("#deedf0"))
	heading_box.add_child(stage_label)
	var score_panel := PanelContainer.new()
	score_panel.anchor_left = 1.0
	score_panel.anchor_right = 1.0
	score_panel.offset_left = -290
	score_panel.offset_right = -24
	score_panel.offset_top = 18
	score_panel.offset_bottom = 118
	score_panel.add_theme_stylebox_override("panel", _panel_style(Color("#fff3d9"), 0.95))
	hud_root.add_child(score_panel)
	var score_box := VBoxContainer.new()
	score_panel.add_child(score_box)
	score_label = _label("本關得分  0", 22, INK)
	score_box.add_child(score_label)
	moves_label = _label("推箱步數  0", 17, Color("#506473"))
	score_box.add_child(moves_label)
	var controls := PanelContainer.new()
	controls.anchor_left = 0.5
	controls.anchor_right = 0.5
	controls.anchor_top = 1.0
	controls.anchor_bottom = 1.0
	controls.offset_left = -270
	controls.offset_right = 270
	controls.offset_top = -98
	controls.offset_bottom = -18
	controls.add_theme_stylebox_override("panel", _panel_style(Color("#3d5063"), 0.94))
	hud_root.add_child(controls)
	var control_row := HBoxContainer.new()
	control_row.alignment = BoxContainer.ALIGNMENT_CENTER
	control_row.add_theme_constant_override("separation", 8)
	controls.add_child(control_row)
	var up := _button("↑", Vector2(54, 48)); up.pressed.connect(func(): _try_move(Vector2i.UP)); touch_buttons.append(up)
	var left := _button("←", Vector2(54, 48)); left.pressed.connect(func(): _try_move(Vector2i.LEFT)); touch_buttons.append(left)
	var down := _button("↓", Vector2(54, 48)); down.pressed.connect(func(): _try_move(Vector2i.DOWN)); touch_buttons.append(down)
	var right := _button("→", Vector2(54, 48)); right.pressed.connect(func(): _try_move(Vector2i.RIGHT)); touch_buttons.append(right)
	control_row.add_child(up); control_row.add_child(left); control_row.add_child(down); control_row.add_child(right)
	var sep := VSeparator.new(); control_row.add_child(sep)
	undo_button = _button("復原", Vector2(80, 48)); undo_button.pressed.connect(_undo_move); control_row.add_child(undo_button)
	reset_button = _button("重來", Vector2(80, 48)); reset_button.pressed.connect(_restart_puzzle); control_row.add_child(reset_button)
	var key_help := _label("方向鍵 / WASD", 14, Color("#fff3d9"))
	key_help.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	control_row.add_child(key_help)

	modal_layer = Control.new()
	modal_layer.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	modal_layer.visible = false
	ui_layer.add_child(modal_layer)
	var dim := ColorRect.new()
	dim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	dim.color = Color(0.07, 0.14, 0.2, 0.66)
	modal_layer.add_child(dim)
	var center := CenterContainer.new()
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	modal_layer.add_child(center)
	modal_panel = PanelContainer.new()
	modal_panel.custom_minimum_size = Vector2(760, 480)
	modal_panel.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	modal_panel.add_theme_stylebox_override("panel", _panel_style(Color("#fff3d9"), 1.0))
	center.add_child(modal_panel)
	var margin := MarginContainer.new()
	margin.add_theme_constant_override("margin_left", 28)
	margin.add_theme_constant_override("margin_right", 28)
	margin.add_theme_constant_override("margin_top", 22)
	margin.add_theme_constant_override("margin_bottom", 22)
	modal_panel.add_child(margin)
	modal_content = VBoxContainer.new()
	modal_content.add_theme_constant_override("separation", 13)
	margin.add_child(modal_content)
	modal_title = _label("", 27, NAVY)
	modal_content.add_child(modal_title)
	modal_subtitle = _label("", 17, Color("#557889"))
	modal_content.add_child(modal_subtitle)
	modal_prompt = _label("", 22, INK)
	modal_prompt.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	modal_prompt.custom_minimum_size.y = 64
	modal_content.add_child(modal_prompt)
	options_box = VBoxContainer.new()
	options_box.add_theme_constant_override("separation", 8)
	modal_content.add_child(options_box)
	feedback_label = _label("", 17, Color("#406f68"))
	feedback_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	feedback_label.custom_minimum_size.y = 32
	modal_content.add_child(feedback_label)
	var footer := HBoxContainer.new()
	modal_content.add_child(footer)
	hint_button = _button("給我提示", Vector2(128, 48))
	hint_button.pressed.connect(_show_hint)
	footer.add_child(hint_button)
	var spacer := Control.new(); spacer.size_flags_horizontal = Control.SIZE_EXPAND_FILL; footer.add_child(spacer)
	modal_action = _button("", Vector2(190, 48))
	modal_action.pressed.connect(_modal_continue)
	modal_action.visible = false
	footer.add_child(modal_action)
	_apply_font_recursive(hud_root)
	_resize_modal()
	get_viewport().size_changed.connect(_resize_modal)


func _resize_modal() -> void:
	if modal_panel == null:
		return
	var view_size := get_viewport().get_visible_rect().size
	modal_panel.custom_minimum_size = Vector2(minf(760.0, view_size.x - 32.0), minf(480.0, view_size.y - 36.0))
	if camera:
		camera.size = 9.4 if view_size.x >= 1050.0 else 10.2


func _show_question() -> void:
	quiz_done = false
	modal_layer.visible = true
	modal_title.text = "實驗任務卡  %d / 3" % (current_question + 1)
	modal_subtitle.text = "第 %d 關｜%s" % [current_stage + 1, STAGES[current_stage]["title"]]
	modal_prompt.text = STAGES[current_stage]["cards"][current_question]["prompt"]
	feedback_label.text = "選一個答案，答錯也可以再試。"
	feedback_label.add_theme_color_override("font_color", Color("#557889"))
	options_box.show()
	for child in options_box.get_children():
		child.queue_free()
	var card: Dictionary = STAGES[current_stage]["cards"][current_question]
	for i in range(card["options"].size()):
		var answer_button := _button("%s   %s" % [char(65 + i), card["options"][i]], Vector2(0, 52))
		answer_button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		answer_button.pressed.connect(_answer.bind(i))
		options_box.add_child(answer_button)
	hint_button.visible = true
	hint_button.disabled = quiz_hint_used
	modal_action.visible = false
	_apply_font_recursive(modal_content)


func _answer(choice: int) -> void:
	if quiz_done:
		return
	var card: Dictionary = STAGES[current_stage]["cards"][current_question]
	if choice == int(card["answer"]):
		var award := maxi(45, 100 - quiz_attempts * 15 - (10 if quiz_hint_used else 0))
		quiz_score += award
		if quiz_attempts == 0:
			first_try_correct[current_stage] += 1
		feedback_label.add_theme_color_override("font_color", Color("#347465"))
		feedback_label.text = "答對了！ %s（本題 +%d 分）" % [card["explain"], award]
		for child in options_box.get_children():
			child.disabled = true
		modal_action.text = "下一張任務卡" if current_question < 2 else "進入倉庫關"
		modal_action.visible = true
		hint_button.visible = false
		if current_question == 2:
			quiz_done = true
	else:
		quiz_attempts += 1
		wrong_answers[current_stage] += 1
		feedback_label.add_theme_color_override("font_color", Color("#a04e40"))
		feedback_label.text = "再想一想：%s" % card["explain"]
		for child in options_box.get_children():
			child.disabled = true
		modal_action.text = "再試一次"
		modal_action.visible = true
		hint_button.visible = false
	

func _show_hint() -> void:
	if quiz_hint_used:
		return
	quiz_hint_used = true
	hint_counts[current_stage] += 1
	var card: Dictionary = STAGES[current_stage]["cards"][current_question]
	feedback_label.text = "提示：%s" % card["hint"]
	feedback_label.add_theme_color_override("font_color", Color("#9a7134"))
	hint_button.disabled = true


func _modal_continue() -> void:
	if ending_shown:
		_clear_saved_progress()
		_reset_progress_arrays()
		current_stage = 0
		_start_stage()
		return
	if stage_result_shown:
		stage_result_shown = false
		if current_stage == STAGES.size() - 1:
			_show_ending()
		else:
			current_stage += 1
			_start_stage()
		return
	if not quiz_done:
		if feedback_label.text.begins_with("答對了"):
			current_question += 1
			quiz_attempts = 0
			quiz_hint_used = false
			_show_question()
		else:
			quiz_hint_used = false
			_show_question()
		return
	modal_layer.visible = false
	_refresh_hud()


func _try_move(direction: Vector2i) -> void:
	if not quiz_done or game_finished or is_animating or modal_layer.visible:
		return
	var next_cell := player_cell + direction
	if walls.has(next_cell):
		return
	var box_index := box_positions.find(next_cell)
	var box_from := next_cell
	var box_to := next_cell + direction
	var pushed: Node3D = null
	if box_index >= 0:
		if walls.has(box_to) or box_positions.has(box_to):
			return
	# Save the complete state so undo never turns a push into a pull exploit.
	history.append({"player": player_cell, "boxes": box_positions.duplicate(), "moves": move_counts[current_stage]})
	player_cell = next_cell
	if box_index >= 0:
		box_positions[box_index] = box_to
		pushed = crate_nodes.get(box_from)
		crate_nodes.erase(box_from)
		crate_nodes[box_to] = pushed
		_play_push_animation()
	_animate_step(pushed, _cell_world(box_to) + Vector3(0, 0.48, 0), _cell_world(player_cell) + Vector3(0, 0.05, 0), direction)
	move_counts[current_stage] += 1
	_refresh_hud()
	if _is_solved():
		get_tree().create_timer(0.18).timeout.connect(_complete_stage)


func _animate_step(crate: Node3D, crate_destination: Vector3, player_destination: Vector3, direction: Vector2i) -> void:
	is_animating = true
	active_tween = create_tween()
	active_tween.set_parallel(true)
	if crate:
		active_tween.tween_property(crate, "position", crate_destination, 0.13).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	active_tween.tween_property(player_node, "position", player_destination, 0.16).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	player_node.rotation.y = atan2(float(direction.x), float(direction.y))
	active_tween.finished.connect(func(): is_animating = false)


func _play_push_animation() -> void:
	if player_node == null:
		return
	var animation_player := player_node.find_child("AnimationPlayer", true, false) as AnimationPlayer
	if animation_player == null or not animation_player.has_animation("Push_Reach"):
		return
	animation_player.play("Push_Reach")
	await animation_player.animation_finished
	if is_instance_valid(animation_player) and animation_player.has_animation("Idle_Breathe"):
		animation_player.play("Idle_Breathe")


func _undo_move() -> void:
	if history.is_empty() or not quiz_done or modal_layer.visible or game_finished:
		return
	var saved: Dictionary = history.pop_back()
	player_cell = saved["player"]
	box_positions.clear()
	for cell in saved["boxes"]:
		box_positions.append(cell)
	move_counts[current_stage] = saved["moves"]
	var crate_list: Array[Node3D] = []
	for node in crate_nodes.values():
		crate_list.append(node)
	var restored: Dictionary = {}
	for i in range(box_positions.size()):
		var crate: Node3D = crate_list[i]
		crate.position = _cell_world(box_positions[i]) + Vector3(0, 0.48, 0)
		restored[box_positions[i]] = crate
	crate_nodes = restored
	player_node.position = _cell_world(player_cell) + Vector3(0, 0.05, 0)
	_refresh_hud()


func _restart_puzzle() -> void:
	if not quiz_done or modal_layer.visible or game_finished:
		return
	reset_counts[current_stage] += 1
	_build_stage_board()
	quiz_done = true
	_refresh_hud()


func _is_solved() -> bool:
	for goal in goals:
		if not box_positions.has(goal):
			return false
	return true


func _complete_stage() -> void:
	if solved[current_stage]:
		return
	solved[current_stage] = true
	var puzzle_points := maxi(100, 300 - move_counts[current_stage] * 5 - reset_counts[current_stage] * 10)
	scores[current_stage] = quiz_score + puzzle_points
	_save_progress()
	_refresh_hud()
	modal_layer.visible = true
	options_box.hide()
	hint_button.hide()
	modal_title.text = "關卡完成！取得金色徽章"
	modal_subtitle.text = "第 %d 關｜%s" % [current_stage + 1, STAGES[current_stage]["title"]]
	modal_prompt.text = "本關得分：%d 分\n完成三張任務卡，並把三個木箱推到目標上。" % scores[current_stage]
	feedback_label.text = "%s" % STAGES[current_stage]["subtitle"]
	modal_action.text = "查看學習成果" if current_stage == STAGES.size() - 1 else "前往下一關"
	modal_action.visible = true
	game_finished = current_stage == STAGES.size() - 1
	stage_result_shown = true


func _show_ending() -> void:
	game_finished = true
	ending_shown = true
	modal_layer.visible = true
	options_box.hide()
	hint_button.hide()
	modal_title.text = "力學探險完成！"
	modal_subtitle.text = "你的學習進步成果"
	var first_try_total: int = int(first_try_correct.reduce(func(a: int, b: int) -> int: return a + b, 0))
	var wrong_total: int = int(wrong_answers.reduce(func(a: int, b: int) -> int: return a + b, 0))
	var move_total: int = int(move_counts.reduce(func(a: int, b: int) -> int: return a + b, 0))
	var score_total: int = int(scores.reduce(func(a: int, b: int) -> int: return a + b, 0))
	modal_prompt.text = "力的種類　%d 分　✓\n力的測量　%d 分　✓\n力的應用　%d 分　✓\n\n任務卡完成：9 / 9　｜　首次答對：%d / 9\n修正錯答：%d 題　｜　推箱步數：%d\n總分：%d 分" % [scores[0], scores[1], scores[2], first_try_total, wrong_total, move_total, score_total]
	feedback_label.text = "你完成了從辨認力、測量力到運用力的三段練習。每題分數只反映本次遊戲作答，不是正式能力測驗。"
	modal_action.text = "再玩一次"
	modal_action.visible = true
	_save_progress()


func _first_unfinished_stage() -> int:
	for i in range(solved.size()):
		if not solved[i]:
			return i
	return STAGES.size()


func _puzzle_points(stage_index: int) -> int:
	return maxi(100, 300 - move_counts[stage_index] * 5 - reset_counts[stage_index] * 10)


func _refresh_hud() -> void:
	if stage_label == null:
		return
	if current_stage >= STAGES.size():
		stage_label.text = "三關已完成"
		score_label.text = "總分  %d" % scores.reduce(func(a: int, b: int) -> int: return a + b, 0)
		moves_label.text = "力學探險  3 / 3"
		return
	stage_label.text = "第 %d 關｜%s　　%s" % [current_stage + 1, STAGES[current_stage]["title"], STAGES[current_stage]["subtitle"]]
	score_label.text = "本關得分  %d" % (quiz_score + _puzzle_points(current_stage))
	moves_label.text = "推箱步數  %d　　任務卡  %d / 3" % [move_counts[current_stage], current_question + (1 if quiz_done else 0)]
	undo_button.disabled = history.is_empty()
	reset_button.disabled = not quiz_done
	for button in touch_buttons:
		button.disabled = not quiz_done


func _load_progress() -> void:
	var cfg := ConfigFile.new()
	if cfg.load(SAVE_PATH) != OK:
		return
	for i in range(3):
		scores[i] = cfg.get_value("progress", "scores", scores)[i]
		solved[i] = cfg.get_value("progress", "solved", solved)[i]
		first_try_correct[i] = cfg.get_value("progress", "first_try", first_try_correct)[i]
		wrong_answers[i] = cfg.get_value("progress", "wrong", wrong_answers)[i]
		hint_counts[i] = cfg.get_value("progress", "hints", hint_counts)[i]
		move_counts[i] = cfg.get_value("progress", "moves", move_counts)[i]
		reset_counts[i] = cfg.get_value("progress", "resets", reset_counts)[i]


func _save_progress() -> void:
	var cfg := ConfigFile.new()
	cfg.set_value("progress", "scores", scores)
	cfg.set_value("progress", "solved", solved)
	cfg.set_value("progress", "first_try", first_try_correct)
	cfg.set_value("progress", "wrong", wrong_answers)
	cfg.set_value("progress", "hints", hint_counts)
	cfg.set_value("progress", "moves", move_counts)
	cfg.set_value("progress", "resets", reset_counts)
	cfg.save(SAVE_PATH)


func _clear_saved_progress() -> void:
	var cfg := ConfigFile.new()
	cfg.save(SAVE_PATH)
	DirAccess.remove_absolute(ProjectSettings.globalize_path(SAVE_PATH))


func _reset_progress_arrays() -> void:
	scores = [0, 0, 0]
	solved = [false, false, false]
	first_try_correct = [0, 0, 0]
	wrong_answers = [0, 0, 0]
	hint_counts = [0, 0, 0]
	move_counts = [0, 0, 0]
	reset_counts = [0, 0, 0]


func _cell_world(cell: Vector2i) -> Vector3:
	return Vector3((float(cell.x) - 3.0) * TILE_SIZE, 0.0, (float(cell.y) - 3.0) * TILE_SIZE)


func _material(color: Color, roughness := 0.78, metallic := 0.0) -> StandardMaterial3D:
	var material := StandardMaterial3D.new()
	material.albedo_color = color
	material.roughness = roughness
	material.metallic = metallic
	return material


func _add_cube(label_text: String, position: Vector3, size: Vector3, material: Material, bevel := 0.04) -> MeshInstance3D:
	var mesh_node := MeshInstance3D.new()
	mesh_node.name = label_text
	var box_mesh := BoxMesh.new()
	box_mesh.size = size
	mesh_node.mesh = box_mesh
	mesh_node.position = position
	mesh_node.material_override = material
	stage_root.add_child(mesh_node)
	return mesh_node


func _add_cylinder(label_text: String, position: Vector3, radius: float, height: float, material: Material) -> MeshInstance3D:
	var mesh_node := MeshInstance3D.new()
	mesh_node.name = label_text
	var cylinder := CylinderMesh.new()
	cylinder.top_radius = radius
	cylinder.bottom_radius = radius
	cylinder.height = height
	mesh_node.mesh = cylinder
	mesh_node.position = position
	mesh_node.material_override = material
	stage_root.add_child(mesh_node)
	return mesh_node


func _label(text_value: String, size: int, color: Color) -> Label:
	var label := Label.new()
	label.text = text_value
	label.add_theme_font_size_override("font_size", size)
	label.add_theme_color_override("font_color", color)
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	return label


func _button(text_value: String, min_size: Vector2) -> Button:
	var button := Button.new()
	button.text = text_value
	button.custom_minimum_size = min_size
	button.add_theme_font_size_override("font_size", 18)
	button.add_theme_color_override("font_color", INK)
	button.add_theme_color_override("font_hover_color", Color("#152c3b"))
	button.add_theme_stylebox_override("normal", _panel_style(CREAM, 1.0))
	button.add_theme_stylebox_override("hover", _panel_style(Color("#fff3d9"), 1.0))
	button.add_theme_stylebox_override("pressed", _panel_style(Color("#e9c876"), 1.0))
	button.add_theme_stylebox_override("disabled", _panel_style(Color("#bcc6c5"), 0.78))
	return button


func _panel_style(color: Color, alpha: float) -> StyleBoxFlat:
	var style := StyleBoxFlat.new()
	style.bg_color = Color(color.r, color.g, color.b, alpha)
	style.corner_radius_top_left = 16
	style.corner_radius_top_right = 16
	style.corner_radius_bottom_left = 16
	style.corner_radius_bottom_right = 16
	style.content_margin_left = 16.0
	style.content_margin_right = 16.0
	style.content_margin_top = 12.0
	style.content_margin_bottom = 12.0
	style.shadow_color = Color(0.1, 0.18, 0.22, 0.2)
	style.shadow_size = 6
	return style


func _apply_font_recursive(node: Node) -> void:
	if node is Control and game_font:
		node.add_theme_font_override("font", game_font)
	for child in node.get_children():
		_apply_font_recursive(child)
