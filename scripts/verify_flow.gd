extends SceneTree

var failures: Array[String] = []


func _initialize() -> void:
	call_deferred("run_checks")


func run_checks() -> void:
	DirAccess.remove_absolute(ProjectSettings.globalize_path("user://force_motion_progress.cfg"))
	var game = load("res://main.tscn").instantiate()
	root.add_child(game)
	await process_frame
	_check(game.current_stage == 0, "starts at level 1")
	_check(game.modal_layer.visible and not game.quiz_done, "quiz gate is closed at level start")
	var animation_player = game.player_node.find_child("AnimationPlayer", true, false)
	if animation_player:
		var animation_names: Array = animation_player.get_animation_list()
		print("Prince GLB animations: ", animation_names)
		_check(animation_names.has("Idle_Breathe") and animation_names.has("Push_Reach"), "Blender GLB contains idle and push keyframe animations")
	else:
		_check(false, "Blender GLB contains an AnimationPlayer")
	var start_cell: Vector2i = game.player_cell
	game._try_move(Vector2i.DOWN)
	_check(game.player_cell == start_cell, "cannot move before all 3 cards are answered")
	for stage in range(3):
		if game.current_stage != stage:
			game.current_stage = stage
			game._start_stage()
		await _answer_three_cards(game)
		_check(game.quiz_done and not game.modal_layer.visible, "three correct answers unlock level %d" % (stage + 1))
		var box_count: int = game.box_positions.size()
		# Walking into a wall leaves the player and boxes in place.
		game.player_cell = Vector2i(3, 5)
		game._try_move(Vector2i.DOWN)
		_check(game.player_cell == Vector2i(3, 5), "wall blocks movement in level %d" % (stage + 1))
		var box_for_pull: Vector2i = game.box_positions[0]
		var escape_direction := _find_walk_away_direction(game, box_for_pull)
		var old_boxes: Array[Vector2i] = game.box_positions.duplicate()
		game.player_cell = box_for_pull + escape_direction
		game._try_move(escape_direction)
		if game.active_tween and game.active_tween.is_running():
			await game.active_tween.finished
		_check(game.box_positions == old_boxes, "cannot pull a box in level %d" % (stage + 1))
		if stage == 0:
			game.box_positions.clear()
			game.box_positions.append(Vector2i(3, 4))
			game.box_positions.append(Vector2i(3, 3))
			game.box_positions.append(Vector2i(4, 2))
			game.player_cell = Vector2i(3, 5)
			game._try_move(Vector2i.UP)
			_check(game.player_cell == Vector2i(3, 5), "cannot push a chain of boxes")
			game._build_stage_board()
			game.quiz_done = true
			var goal_crate: Node3D = game.crate_nodes[Vector2i(3, 4)]
			game.crate_nodes.erase(Vector2i(3, 4))
			game.crate_nodes[Vector2i(3, 3)] = goal_crate
			game.box_positions[2] = Vector2i(3, 3)
			game.player_cell = Vector2i(3, 2)
			game._try_move(Vector2i.DOWN)
			if game.active_tween and game.active_tween.is_running():
				await game.active_tween.finished
			_check(game.box_positions.has(Vector2i(3, 4)), "a box may be pushed off a goal when the next cell is free")
			game._build_stage_board()
			game.quiz_done = true
		# A search through the same four-direction, push-only rules supplies a solvable plan.
		var path: Array[Vector2i] = _find_solution(game)
		_check(not path.is_empty(), "level %d puzzle has a solution" % (stage + 1))
		for direction in path:
			game._try_move(direction)
			if game.active_tween and game.active_tween.is_running():
				await game.active_tween.finished
			await process_frame
		for i in range(16):
			if game.solved[stage]:
				break
			await process_frame
		_check(game.solved[stage], "all boxes reach goals in level %d" % (stage + 1))
		_check(game.scores[stage] > 0, "level %d records a score" % (stage + 1))
		_check(game.box_positions.size() == box_count, "pushes never merge or remove boxes in level %d" % (stage + 1))
		if stage < 2:
			game._modal_continue()
			await process_frame
			_check(game.current_stage == stage + 1 and game.modal_layer.visible, "next level starts with its own quiz")
		else:
			game._modal_continue()
			await process_frame
			_check(game.ending_shown and game.modal_prompt.text.contains("總分"), "final summary shows progress and total score")
	if failures.is_empty():
		print("PASS: 3 stages, quiz gate, wall blocking, solver paths, scores, and ending summary")
		quit(0)
	else:
		for failure in failures:
			push_error(failure)
		quit(1)


func _answer_three_cards(game) -> void:
	for q in range(3):
		var answer_index: int = game.STAGES[game.current_stage]["cards"][q]["answer"]
		game._answer(answer_index)
		await process_frame
		game._modal_continue()
		await process_frame


func _find_solution(game) -> Array[Vector2i]:
	var directions: Array[Vector2i] = [Vector2i.UP, Vector2i.DOWN, Vector2i.LEFT, Vector2i.RIGHT]
	var queue: Array[Dictionary] = [{"player": game.player_cell, "boxes": game.box_positions.duplicate(), "path": []}]
	var visited: Dictionary = {}
	visited[_state_key(game.player_cell, game.box_positions)] = true
	var head := 0
	while head < queue.size():
		var state: Dictionary = queue[head]
		head += 1
		if _all_goals_filled(state["boxes"], game.goals):
			var result: Array[Vector2i] = []
			for step in state["path"]:
				result.append(step)
			return result
		for direction in directions:
			var next_player: Vector2i = state["player"] + direction
			if game.walls.has(next_player):
				continue
			var next_boxes: Array = state["boxes"].duplicate()
			var box_index: int = next_boxes.find(next_player)
			if box_index >= 0:
				var beyond: Vector2i = next_player + direction
				if game.walls.has(beyond) or next_boxes.has(beyond):
					continue
				next_boxes[box_index] = beyond
			var key := _state_key(next_player, next_boxes)
			if visited.has(key):
				continue
			visited[key] = true
			var next_path: Array = state["path"].duplicate()
			next_path.append(direction)
			queue.append({"player": next_player, "boxes": next_boxes, "path": next_path})
	return []


func _state_key(player: Vector2i, boxes: Array) -> String:
	var cells: Array[String] = []
	for cell in boxes:
		cells.append("%d,%d" % [cell.x, cell.y])
	cells.sort()
	return "%d,%d|%s" % [player.x, player.y, ";".join(cells)]


func _find_walk_away_direction(game, box: Vector2i) -> Vector2i:
	for direction in [Vector2i.UP, Vector2i.DOWN, Vector2i.LEFT, Vector2i.RIGHT]:
		var player_cell: Vector2i = box + direction
		var destination: Vector2i = player_cell + direction
		if not game.walls.has(player_cell) and not game.walls.has(destination) and not game.box_positions.has(player_cell) and not game.box_positions.has(destination):
			return direction
	return Vector2i.ZERO


func _all_goals_filled(boxes: Array, goals: Array) -> bool:
	for goal in goals:
		if not boxes.has(goal):
			return false
	return true


func _check(condition: bool, message: String) -> void:
	if not condition:
		failures.append(message)
