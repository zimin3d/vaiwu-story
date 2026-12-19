extends Node

signal catalog_loaded(ok: bool, characters: Array, error_msg: String)
signal character_downloaded(ok: bool, slug: String, error_msg: String)

const MAX_IMAGE_BYTES := 4 * 1024 * 1024 # 4 MB safety cap per downloaded asset
const MAX_FRAMES_PER_ANIM := 16

var _http: HTTPRequest
var _queue: Array = []
var _current_base: String = ""
var _current_meta: Dictionary = {}
var _busy := false


func _ready() -> void:
	_http = HTTPRequest.new()
	_http.timeout = 12.0
	_http.body_size_limit = MAX_IMAGE_BYTES
	add_child(_http)


static func is_valid_slug(slug: String) -> bool:
	var s := slug.strip_edges()
	if s.is_empty() or s.length() > 32:
		return false
	var rx := RegEx.new()
	rx.compile("^[a-z0-9_-]+$")
	return rx.search(s) != null


static func is_valid_base_url(url: String) -> bool:
	var u := url.strip_edges()
	return u.begins_with("http://") or u.begins_with("https://")


static func abs_url(base_url: String, path: String) -> String:
	var p := path.strip_edges()
	if p.begins_with("http://") or p.begins_with("https://"):
		return p
	if not is_valid_base_url(base_url):
		return ""
	var b := base_url.strip_edges().trim_suffix("/")
	var rel := p if p.begins_with("/") else ("/" + p)
	return b + rel


static func sanitize_text(val: String, max_len: int = 48) -> String:
	var clean := val.strip_edges().replace("\n", " ").replace("\r", " ")
	if clean.length() > max_len:
		clean = clean.substr(0, max_len)
	return clean


static func is_valid_image_buffer(buf: PackedByteArray) -> bool:
	if buf.is_empty() or buf.size() > MAX_IMAGE_BYTES:
		return false
	var img := Image.new()
	if img.load_png_from_buffer(buf) == OK:
		return img.get_width() > 0 and img.get_height() > 0
	if img.load_webp_from_buffer(buf) == OK:
		return img.get_width() > 0 and img.get_height() > 0
	return false


func fetch_catalog(base_url: String) -> void:
	if _busy:
		return
	if not is_valid_base_url(base_url):
		catalog_loaded.emit(false, [], "Неверный URL: поддерживаются только http:// и https://")
		return
	_busy = true
	var url := abs_url(base_url, "/api/characters")
	var cb := func(result: int, code: int, _headers: PackedStringArray, body: PackedByteArray):
		_busy = false
		if result != HTTPRequest.RESULT_SUCCESS or code < 200 or code >= 300:
			catalog_loaded.emit(false, [], "Ошибка подключения (HTTP %d, code %d)" % [code, result])
			return
		var parsed = JSON.parse_string(body.get_string_from_utf8())
		if typeof(parsed) != TYPE_DICTIONARY or not (parsed as Dictionary).has("characters"):
			catalog_loaded.emit(false, [], "Неверный формат JSON (ожидается {\"characters\": [...]})")
			return
		var raw_list = (parsed as Dictionary)["characters"]
		if typeof(raw_list) != TYPE_ARRAY:
			catalog_loaded.emit(false, [], "Поле characters должно быть массивом")
			return
		var safe_list: Array = []
		for item in raw_list:
			if typeof(item) == TYPE_DICTIONARY:
				var d: Dictionary = item
				var s := String(d.get("slug", "")).strip_edges().to_lower()
				if is_valid_slug(s):
					safe_list.append(d)
		catalog_loaded.emit(true, safe_list, "")
	_http.request_completed.connect(cb, CONNECT_ONE_SHOT)
	var err := _http.request(url)
	if err != OK:
		_busy = false
		catalog_loaded.emit(false, [], "Не удалось отправить запрос (err %d)" % err)


func download_character(base_url: String, meta: Dictionary) -> void:
	if _busy:
		return
	if not is_valid_base_url(base_url):
		character_downloaded.emit(false, "", "Неверный URL сервера")
		return
	var slug: String = String(meta.get("slug", "")).strip_edges().to_lower()
	if not is_valid_slug(slug):
		character_downloaded.emit(false, "", "Недопустимый slug (разрешены a-z, 0-9, -, _)")
		return

	var dir_path := "user://dlc_characters/%s" % slug
	DirAccess.make_dir_recursive_absolute(dir_path)

	_current_base = base_url
	_current_meta = meta.duplicate(true)
	_current_meta["slug"] = slug
	_current_meta["name"] = sanitize_text(String(meta.get("name", slug.capitalize())), 32)
	_current_meta["role"] = sanitize_text(String(meta.get("role", "DLC • Героиня")), 40)
	_current_meta["weapon"] = sanitize_text(String(meta.get("weapon", "Особое оружие")), 40)
	_current_meta["ult"] = sanitize_text(String(meta.get("ult", "СУПЕРУДАР!")), 48)
	_queue.clear()

	var p_url: String = String(meta.get("portrait_url", ""))
	if not p_url.is_empty():
		var full_p := abs_url(base_url, p_url)
		if not full_p.is_empty():
			_queue.append({"url": full_p, "dst": "%s/portrait.png" % dir_path})

	var idles = meta.get("idle_urls", [])
	if typeof(idles) == TYPE_ARRAY:
		for i in mini((idles as Array).size(), MAX_FRAMES_PER_ANIM):
			var full_i := abs_url(base_url, String((idles as Array)[i]))
			if not full_i.is_empty():
				_queue.append({"url": full_i, "dst": "%s/idle_%02d.png" % [dir_path, i]})

	var atks = meta.get("attack_urls", [])
	if typeof(atks) == TYPE_ARRAY:
		for i in mini((atks as Array).size(), MAX_FRAMES_PER_ANIM):
			var full_a := abs_url(base_url, String((atks as Array)[i]))
			if not full_a.is_empty():
				_queue.append({"url": full_a, "dst": "%s/attack_%02d.png" % [dir_path, i]})

	_busy = true
	_download_next(slug, dir_path)


func _download_next(slug: String, dir_path: String) -> void:
	if _queue.is_empty():
		var mf := FileAccess.open("%s/manifest.json" % dir_path, FileAccess.WRITE)
		if mf != null:
			mf.store_string(JSON.stringify(_current_meta, "\t"))
			mf.close()
		var gs := get_node_or_null("/root/GameState")
		if gs != null:
			gs.register_dlc_character(_current_meta, dir_path)
			gs.unlock_hero(slug)
			gs.save_to_slot(0)
		_busy = false
		character_downloaded.emit(true, slug, "")
		return

	var job: Dictionary = _queue.pop_front()
	var dst: String = String(job["dst"])
	var url: String = String(job["url"])
	var cb := func(result: int, code: int, _headers: PackedStringArray, body: PackedByteArray):
		if result == HTTPRequest.RESULT_SUCCESS and code >= 200 and code < 300 and is_valid_image_buffer(body):
			var f := FileAccess.open(dst, FileAccess.WRITE)
			if f != null:
				f.store_buffer(body)
				f.close()
		_download_next(slug, dir_path)
	_http.request_completed.connect(cb, CONNECT_ONE_SHOT)
	var err := _http.request(url)
	if err != OK:
		_download_next(slug, dir_path)
