# NvidiaService.gd
# Gọi NVIDIA NIM API và trả về câu thoại NPC động
extends Node

# API key được đọc từ res://secrets.cfg (file này bị gitignore — KHÔNG commit lên Git).
# Để tạo file: copy secrets.cfg.example thành secrets.cfg rồi điền key của bạn vào.
const API_URL := "https://integrate.api.nvidia.com/v1/chat/completions"
const MODEL   := "meta/llama-3.1-8b-instruct"
const MAX_RETRIES := 2
const RETRY_DELAY_SEC := 1.0

var _api_key: String = ""

signal response_received(message: String)
signal request_failed(error: String)

func _ready() -> void:
	_get_api_key()


func _get_api_key() -> String:
	if not _api_key.is_empty():
		return _api_key

	# Danh sách đường dẫn cần thử — ưu tiên đường dẫn thực trên đĩa
	var paths_to_try: Array[String] = [
		ProjectSettings.globalize_path("res://secrets.cfg"),              # editor: thư mục project
		OS.get_executable_path().get_base_dir().path_join("secrets.cfg"), # export: cạnh .exe
		"res://secrets.cfg",                                               # fallback res://
	]

	for path in paths_to_try:
		var key := _read_api_key_from_file(path)
		if not key.is_empty():
			_api_key = key
			push_warning("[NvidiaService] Loaded API key from: " + path)
			return _api_key

	push_error("[NvidiaService] secrets.cfg not found or api_key missing! Tried paths: " + str(paths_to_try))
	return ""


## Đọc file INI thủ công bằng FileAccess để tránh bị Godot VFS chặn
func _read_api_key_from_file(path: String) -> String:
	if path.is_empty():
		return ""

	var file := FileAccess.open(path, FileAccess.READ)
	if file == null:
		return ""

	var in_nvidia_section := false
	while not file.eof_reached():
		var raw_line := file.get_line()
		var line := raw_line.strip_edges()

		# Bỏ qua comment và dòng trống
		if line.is_empty() or line.begins_with("#") or line.begins_with(";"):
			continue

		# Phát hiện section [nvidia]
		if line.begins_with("["):
			in_nvidia_section = (line.to_lower() == "[nvidia]")
			continue

		# Đọc api_key trong section [nvidia]
		if in_nvidia_section and line.begins_with("api_key"):
			var eq_pos := line.find("=")
			if eq_pos != -1:
				var key := line.substr(eq_pos + 1).strip_edges().trim_prefix("\"").trim_suffix("\"")
				if not key.is_empty() and not key.begins_with("nvapi-YOUR"):
					file.close()
					return key

	file.close()
	return ""


func ask(system_prompt: String, history: Array, player_message: String, retry_count: int = 0) -> void:
	var api_key := _get_api_key()
	if api_key.is_empty():
		request_failed.emit("Thiếu API key trong res://secrets.cfg! Thêm [nvidia] api_key=nvapi-... vào file secrets.cfg")
		return

	# Làm sạch prompt tránh ký tự điều khiển lạ
	var clean_system = system_prompt.replace("\t", " ")

	var messages := []

	# System prompt
	messages.append({"role": "system", "content": clean_system})

	# Lịch sử hội thoại trước đó (tối đa 6 lượt để không quá nặng)
	var recent = history.slice(max(0, history.size() - 6))
	for entry in recent:
		messages.append(entry)

	# Câu hỏi mới nhất của player
	messages.append({"role": "user", "content": player_message})

	var body := JSON.stringify({
		"model": MODEL,
		"messages": messages,
		"max_tokens": 100,
		"temperature": 0.8
	})

	var headers := [
		"Content-Type: application/json",
		"Authorization: Bearer " + api_key
	]

	var http := HTTPRequest.new()
	add_child(http)
	http.request_completed.connect(_on_done.bind(http, system_prompt, history, player_message, retry_count))
	http.request(API_URL, headers, HTTPClient.METHOD_POST, body)


func _on_done(result: int, code: int, _headers: PackedStringArray, body: PackedByteArray, http: HTTPRequest, system_prompt: String, history: Array, player_message: String, retry_count: int) -> void:
	http.queue_free()

	if result != HTTPRequest.RESULT_SUCCESS or code != 200:
		var err_text := body.get_string_from_utf8()
		push_error("[NvidiaService] Request failed! Result=%d, HTTP Code=%d, Response=%s" % [result, code, err_text])

		# Thử lại nếu gặp lỗi phía server (5xx), rate-limit (429) hoặc lỗi mạng tạm thời
		if (code >= 500 or code == 429 or result != HTTPRequest.RESULT_SUCCESS) and retry_count < MAX_RETRIES:
			push_warning("[NvidiaService] Transient error (HTTP %d). Retrying... (%d/%d)" % [code, retry_count + 1, MAX_RETRIES])
			await get_tree().create_timer(RETRY_DELAY_SEC).timeout
			ask(system_prompt, history, player_message, retry_count + 1)
			return

		request_failed.emit("Lỗi kết nối: HTTP %d" % code)
		return

	var json := JSON.new()
	if json.parse(body.get_string_from_utf8()) != OK:
		request_failed.emit("Lỗi đọc phản hồi")
		return

	if not json.data is Dictionary or not json.data.has("choices") or json.data["choices"].size() == 0:
		request_failed.emit("Phản hồi API không đúng định dạng")
		return

	var text: String = json.data["choices"][0]["message"]["content"]
	response_received.emit(text.strip_edges())
