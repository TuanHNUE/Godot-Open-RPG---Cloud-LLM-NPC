extends Node

signal task_started(task_id: String)
signal task_completed(task_id: String)
signal task_updated()

# Define tasks with their title and description.
var _task_definitions = {
	"monk_token": {
		"title": "Mighty Monk",
		"description": "Speak to the Monk and learn about the power of friendship."
	},
	"wizard_token": {
		"title": "Wise Wizard",
		"description": "Find the Wizard and get a token."
	},
	"thief_token": {
		"title": "Sneaky Thief",
		"description": "Speak to the Thief to get a token."
	},
	"smith_token": {
		"title": "Sturdy Smith",
		"description": "Visit the Smith and learn the secrets of the forge."
	},
	# NOTE: warrior_token has no matching NPC gamepiece in the scene (orphaned).
	"warrior_token": {
		"title": "Brave Warrior",
		"description": "Talk to the Warrior to get a token."
	},
	"gather_tokens": {
		"title": "Token Collector",
		"description": "Gather all 4 tokens from the town inhabitants."
	}
}

# State maps
var _active_tasks = {}    # task_id -> boolean
var _completed_tasks = {} # task_id -> boolean

# Các sub-task cần hoàn thành để tự đồng đóng nhiệm vụ tổng hợp
const _TOKEN_SUBTASKS: Array[String] = ["monk_token", "wizard_token", "thief_token", "smith_token"]

func _ready() -> void:
	pass

func get_task_definition(task_id: String) -> Dictionary:
	if _task_definitions.has(task_id):
		return _task_definitions[task_id]
	return {"title": task_id, "description": "Unknown task"}

func add_dynamic_task(task_id: String, title: String, description: String) -> void:
	_task_definitions[task_id] = {
		"title": title,
		"description": description
	}
	start_task(task_id)

func get_active_tasks() -> Array:
	var result = []
	for id in _active_tasks.keys():
		if _active_tasks[id]:
			result.append(id)
	return result

func start_task(task_id: String) -> void:
	if _completed_tasks.has(task_id) and _completed_tasks[task_id]:
		return # Already completed
	
	if not _active_tasks.has(task_id) or not _active_tasks[task_id]:
		_active_tasks[task_id] = true
		task_started.emit(task_id)
		task_updated.emit()

func complete_task(task_id: String) -> void:
	if _completed_tasks.has(task_id) and _completed_tasks[task_id]:
		return # Already completed

	_active_tasks[task_id] = false
	_completed_tasks[task_id] = true
	task_completed.emit(task_id)
	task_updated.emit()
	# Kiểm tra nếu tất cả sub-task token đã xong thì tự đóng nhiệm vụ tổng
	_check_gather_tokens()


func _check_gather_tokens() -> void:
	# Không chạy nếu gather_tokens đã hoàn thành rồi
	if _completed_tasks.get("gather_tokens", false):
		return
	for sub_id in _TOKEN_SUBTASKS:
		if not _completed_tasks.get(sub_id, false):
			return # Còn sub-task chưa xong
	# Tất cả sub-task đã hoàn thành
	complete_task("gather_tokens")


func is_task_completed(task_id: String) -> bool:
	return _completed_tasks.has(task_id) and _completed_tasks[task_id]
