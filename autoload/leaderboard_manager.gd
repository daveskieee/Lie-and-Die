extends Node

signal leaderboard_updated(entries: Array, status_msg: String)

const DEFAULT_RIVALS: Array[Dictionary] = [
	{"name": "ArchitectZero", "score": 96500, "stages": 100, "deaths": 12, "tier": "GRANDMASTER"},
	{"name": "NoTrustSpeedrun", "score": 78400, "stages": 82, "deaths": 45, "tier": "MASTER"},
	{"name": "SawDodger99", "score": 61200, "stages": 64, "deaths": 88, "tier": "MASTER"},
	{"name": "JumpCancelPro", "score": 44800, "stages": 48, "deaths": 110, "tier": "DIAMOND"},
	{"name": "TrixMaster", "score": 32100, "stages": 35, "deaths": 140, "tier": "PLATINUM"},
	{"name": "RageSurvivor", "score": 21500, "stages": 24, "deaths": 175, "tier": "PLATINUM"},
	{"name": "CoinGoblin", "score": 14200, "stages": 16, "deaths": 92, "tier": "GOLD"},
	{"name": "BridgeWalker", "score": 8900, "stages": 10, "deaths": 64, "tier": "GOLD"},
	{"name": "FlagTruster", "score": 4500, "stages": 5, "deaths": 82, "tier": "SILVER"},
	{"name": "FirstTryMaybe", "score": 1800, "stages": 2, "deaths": 35, "tier": "BRONZE"},
]

var cached_entries: Array[Dictionary] = []
var sync_status: String = "Local Ranking (Set Cloud URL to sync globally)"
var _http_put: HTTPRequest
var _http_get: HTTPRequest


func _ready() -> void:
	_http_put = HTTPRequest.new()
	_http_put.name = "HttpPut"
	add_child(_http_put)
	_http_put.request_completed.connect(_on_put_completed)

	_http_get = HTTPRequest.new()
	_http_get.name = "HttpGet"
	add_child(_http_get)
	_http_get.request_completed.connect(_on_get_completed)

	GameManager.level_completed.connect(_on_level_completed)
	_rebuild_local_board()


func _on_level_completed(_lvl: int, _d: int, _b: int, _end: bool) -> void:
	sync_and_fetch()


func _get_local_entry() -> Dictionary:
	var sc := GameManager.calculate_rank_score()
	var stages := GameManager.get_stages_cleared_count()
	var avg_t := GameManager.get_average_best_time()
	return {
		"name": GameManager.player_name.strip_edges() if not GameManager.player_name.strip_edges().is_empty() else "Courier",
		"age": GameManager.player_age,
		"score": sc,
		"stages": stages,
		"stages_completed": stages,
		"deaths": GameManager.total_deaths,
		"best_time": GameManager.format_time(avg_t) if avg_t >= 0.0 else "--:--.--",
		"tier": GameManager.get_rank_tier(sc),
		"is_self": true
	}


func _sanitize_id(raw_name: String) -> String:
	var out := ""
	for i in range(raw_name.length()):
		var ch := raw_name[i]
		if (ch >= "a" and ch <= "z") or (ch >= "A" and ch <= "Z") or (ch >= "0" and ch <= "9") or ch == "_":
			out += ch
	return out.to_lower() if not out.is_empty() else "courier"


func _rebuild_local_board(remote_list: Array = []) -> void:
	var merged: Array[Dictionary] = []
	var self_entry := _get_local_entry()
	var self_key := _sanitize_id(str(self_entry["name"]))

	if remote_list.is_empty():
		for r in DEFAULT_RIVALS:
			var copy := r.duplicate(true)
			copy["is_self"] = false
			merged.append(copy)
		merged.append(self_entry)
	else:
		var found_self := false
		for item in remote_list:
			if item is Dictionary:
				var e: Dictionary = (item as Dictionary).duplicate(true)
				var is_me := _sanitize_id(str(e.get("name", ""))) == self_key
				e["is_self"] = is_me
				if is_me:
					found_self = true
				merged.append(e)
		if not found_self:
			merged.append(self_entry)

	merged.sort_custom(func(a, b): return int(a.get("score", 0)) > int(b.get("score", 0)))
	cached_entries = merged
	leaderboard_updated.emit(cached_entries, sync_status)


func sync_and_fetch() -> void:
	var base_url := GameManager.leaderboard_url.strip_edges()
	if base_url.is_empty():
		sync_status = "Local Mode — Paste a Firebase/REST JSON URL to sync globally"
		_rebuild_local_board()
		return

	sync_status = "Syncing with global leaderboard..."
	leaderboard_updated.emit(cached_entries, sync_status)

	var entry := _get_local_entry()
	entry.erase("is_self")
	var payload := JSON.stringify(entry)
	var player_key := _sanitize_id(str(entry["name"]))

	var put_url := base_url
	if put_url.ends_with(".json"):
		put_url = put_url.substr(0, put_url.length() - 5) + "/" + player_key + ".json"
	else:
		put_url = put_url.rstrip("/") + "/" + player_key + ".json"

	var headers := PackedStringArray(["Content-Type: application/json"])
	var err := _http_put.request(put_url, headers, HTTPClient.METHOD_PUT, payload)
	if err != OK:
		sync_status = "Sync failed (offline) — showing local rankings"
		_rebuild_local_board()


func _on_put_completed(_result: int, response_code: int, _headers: PackedStringArray, _body: PackedByteArray) -> void:
	if response_code < 200 or response_code >= 300:
		sync_status = "Cloud sync error (%d) — showing local rankings" % response_code
		_rebuild_local_board()
		return
	var get_url := GameManager.leaderboard_url.strip_edges()
	if not get_url.ends_with(".json"):
		get_url = get_url.rstrip("/") + ".json"
	var err := _http_get.request(get_url)
	if err != OK:
		sync_status = "Fetch failed — showing local rankings"
		_rebuild_local_board()


func _on_get_completed(_result: int, response_code: int, _headers: PackedStringArray, body: PackedByteArray) -> void:
	if response_code < 200 or response_code >= 300:
		sync_status = "Cloud fetch error (%d) — showing local rankings" % response_code
		_rebuild_local_board()
		return
	var parsed = JSON.parse_string(body.get_string_from_utf8())
	var list: Array = []
	if parsed is Dictionary:
		for k in parsed.keys():
			if parsed[k] is Dictionary:
				list.append(parsed[k])
	elif parsed is Array:
		list = parsed
	sync_status = "Synced Live Global Rankings (%d players)" % list.size()
	_rebuild_local_board(list)
