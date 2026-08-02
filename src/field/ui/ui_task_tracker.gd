extends CanvasLayer

@onready var container = $PanelContainer/VBoxContainer
@onready var title_label = $PanelContainer/VBoxContainer/TitleLabel

# Pre-created theme elements to apply via code for a neat look
var task_label_style = StyleBoxEmpty.new()

func _ready() -> void:
	TaskManager.task_started.connect(_on_task_started)
	TaskManager.task_completed.connect(_on_task_updated)
	TaskManager.task_updated.connect(_on_task_updated)
	_refresh_ui()

func _on_task_started(_task_id: String) -> void:
	_refresh_ui()
	_play_new_quest_animation()

func _on_task_updated(_task_id: String = "") -> void:
	_refresh_ui()

func _play_new_quest_animation() -> void:
	var panel = $PanelContainer
	panel.pivot_offset = panel.size / 2
	var tween = create_tween()
	tween.tween_property(panel, "scale", Vector2(1.05, 1.05), 0.15).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	tween.tween_property(panel, "scale", Vector2(1.0, 1.0), 0.15).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	
	var lbl = Label.new()
	lbl.text = "New Quest Added!"
	lbl.add_theme_font_size_override("font_size", 48)
	lbl.add_theme_color_override("font_color", Color(1.0, 0.9, 0.3))
	lbl.add_theme_color_override("font_outline_color", Color.BLACK)
	lbl.add_theme_constant_override("outline_size", 4)
	
	add_child(lbl)
	lbl.set_anchors_preset(Control.PRESET_CENTER)
	lbl.position.y -= 100
	
	var ftween = create_tween()
	ftween.tween_property(lbl, "position:y", lbl.position.y - 150, 2.0).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	ftween.parallel().tween_property(lbl, "modulate:a", 0.0, 2.0).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	ftween.tween_callback(lbl.queue_free)

func _refresh_ui() -> void:
	# Clear children below the TitleLabel
	for child in container.get_children():
		if child != title_label:
			child.queue_free()
	
	var active_tasks = TaskManager.get_active_tasks()
	
	if active_tasks.size() == 0:
		var empty_lbl = Label.new()
		empty_lbl.text = "No active tasks"
		empty_lbl.add_theme_font_size_override("font_size", 32)
		empty_lbl.add_theme_color_override("font_color", Color(0.6, 0.6, 0.6))
		empty_lbl.add_theme_color_override("font_outline_color", Color(0.0, 0.0, 0.0, 1.0))
		empty_lbl.add_theme_constant_override("outline_size", 2)
		container.add_child(empty_lbl)
		return
	
	for task_id in active_tasks:
		var task_def = TaskManager.get_task_definition(task_id)
		var task_vbox = VBoxContainer.new()
		task_vbox.add_theme_constant_override("separation", 2)
		
		var title_lbl = Label.new()
		title_lbl.text = "• " + task_def.title
		title_lbl.add_theme_font_size_override("font_size", 32)
		title_lbl.add_theme_color_override("font_color", Color(0.9, 0.8, 0.3))
		title_lbl.add_theme_color_override("font_outline_color", Color(0.0, 0.0, 0.0, 1.0))
		title_lbl.add_theme_constant_override("outline_size", 2)
		task_vbox.add_child(title_lbl)
		
		var desc_lbl = Label.new()
		desc_lbl.text = "  " + task_def.description
		desc_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		desc_lbl.add_theme_font_size_override("font_size", 24)
		desc_lbl.add_theme_color_override("font_color", Color(1.0, 1.0, 1.0))
		desc_lbl.add_theme_color_override("font_outline_color", Color(0.0, 0.0, 0.0, 1.0))
		desc_lbl.add_theme_constant_override("outline_size", 2)
		task_vbox.add_child(desc_lbl)
		
		container.add_child(task_vbox)
