extends Node

## Cross-Platform Billing Manager (Autoload: BillingManager) for Lie & Die.
## - Android (Play Store): Uses GodotGooglePlayBilling singleton (inapp consumables).
## - Windows / PC: Uses PC Web Checkout links (e.g. PayMongo GCash/Maya/Cards, Stripe,
##   or PayPal in PHP ₱) via OS.shell_open() + HTTP/Receipt verification.
## - Dev / Editor / Unconfigured Builds: Supports Sandbox Test Mode so you can test the
##   full Processing -> Coins Added -> Idempotent Token Save flow on PC and Android.

signal products_updated(products: Array[Dictionary])
signal purchase_status_changed(status_text: String, status_kind: String) # info, pending, success, error
signal purchase_succeeded(product_id: String, coins_granted: int, purchase_token: String)
signal purchase_failed(product_id: String, reason: String)

const SAVE_PATH := "user://save_data.cfg"

## Configure your live PC Web Checkout links (PayMongo / Stripe Payment Links / PayPal / itch.io)
## and optional server receipt verification endpoint here when going live on PC!
var pc_checkout_urls: Dictionary = {
	"coins_500": "",
	"coins_1500": "",
	"coins_5000": "",
}
var receipt_verify_url: String = "" # e.g. "https://your-api.example.com/verify-receipt"

## Sandbox Test Mode: enabled by default in Editor / Debug builds when no live store is active.
var sandbox_mode: bool = true

const PRODUCT_CATALOG: Array[Dictionary] = [
	{
		"product_id": "coins_500",
		"name": "Starter Coin Pouch",
		"coins": 500,
		"fallback_price": "₱49",
		"tier": "STARTER",
		"desc": "500 Workshop Coins for starter skins, hats, and safety helmets.",
		"color": Color(0.95, 0.80, 0.24),
	},
	{
		"product_id": "coins_1500",
		"name": "Workshop Coin Crate",
		"coins": 1500,
		"fallback_price": "₱149",
		"tier": "RARE",
		"desc": "1,500 Workshop Coins (+bonus value) for Rare & Epic cosmetics.",
		"color": Color(0.24, 0.90, 1.0),
	},
	{
		"product_id": "coins_5000",
		"name": "Grandmaster Brass Vault",
		"coins": 5000,
		"fallback_price": "₱399",
		"tier": "FLEX",
		"desc": "5,000 Workshop Coins — Best Value pack for ultimate flex gear!",
		"color": Color(1.0, 0.82, 0.18),
	},
]

var _billing: Object = null
var _is_connected: bool = false
var _live_prices: Dictionary = {} # product_id -> localized price string (e.g. "₱49.00")
var _processed_tokens: Array[String] = []
var _active_product_id: String = ""
var _http: HTTPRequest = null


func _ready() -> void:
	_load_processed_tokens()
	_http = HTTPRequest.new()
	_http.name = "ReceiptVerifyHTTP"
	add_child(_http)
	_http.request_completed.connect(_on_receipt_http_completed)
	_init_google_play_billing()
	# Disable sandbox automatically only when live Google Play or live PC checkout is configured
	if _billing != null or has_live_pc_checkout():
		sandbox_mode = false


func _init_google_play_billing() -> void:
	if not Engine.has_singleton("GodotGooglePlayBilling"):
		_is_connected = false
		return

	_billing = Engine.get_singleton("GodotGooglePlayBilling")
	if _billing == null:
		return

	_safe_connect(_billing, "connected", _on_connected)
	_safe_connect(_billing, "disconnected", _on_disconnected)
	_safe_connect(_billing, "connect_error", _on_connect_error)
	_safe_connect(_billing, "product_details_query_completed", _on_product_details_query_completed)
	_safe_connect(_billing, "sku_details_query_completed", _on_product_details_query_completed)
	_safe_connect(_billing, "purchases_updated", _on_purchases_updated)
	_safe_connect(_billing, "purchase_error", _on_purchase_error)
	_safe_connect(_billing, "query_purchases_response", _on_query_purchases_response)
	_safe_connect(_billing, "purchase_consumed", _on_purchase_consumed)
	_safe_connect(_billing, "purchase_consumption_error", _on_purchase_consumption_error)

	if _billing.has_method("startConnection"):
		_billing.call("startConnection")


func _safe_connect(obj: Object, sig: String, cb: Callable) -> void:
	if obj.has_signal(sig) and not obj.is_connected(sig, cb):
		obj.connect(sig, cb)


func is_store_connected() -> bool:
	return _billing != null and _is_connected


func has_live_pc_checkout() -> bool:
	for k in pc_checkout_urls.keys():
		if not str(pc_checkout_urls[k]).is_empty():
			return true
	return false


func get_store_status_label() -> String:
	if is_store_connected():
		return "Google Play Billing Connected (PHP ₱)"
	if has_live_pc_checkout():
		return "PC Web Checkout Ready (GCash / Maya / Card — PHP ₱)"
	if sandbox_mode:
		return "PC / Dev Sandbox Mode Active (Test Purchases Free)"
	return "Store Unavailable"


func get_products() -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	for item in PRODUCT_CATALOG:
		var d := item.duplicate(true)
		var pid := str(d["product_id"])
		d["display_price"] = str(_live_prices.get(pid, d["fallback_price"]))
		out.append(d)
	return out


func get_product_by_id(product_id: String) -> Dictionary:
	for item in PRODUCT_CATALOG:
		if str(item["product_id"]) == product_id:
			return item
	return {}


func purchase_product(product_id: String) -> void:
	var item := get_product_by_id(product_id)
	if item.is_empty():
		purchase_status_changed.emit("Store Unavailable", "error")
		purchase_failed.emit(product_id, "Unknown product ID.")
		return

	# 1. Android Google Play Billing path
	if is_store_connected():
		_active_product_id = product_id
		purchase_status_changed.emit("Processing...", "pending")
		if _billing.has_method("purchase"):
			_billing.call("purchase", product_id)
		return

	# 2. PC Web Checkout path (PayMongo / Stripe / PayPal checkout link in browser)
	var checkout_url := str(pc_checkout_urls.get(product_id, ""))
	if not checkout_url.is_empty():
		_active_product_id = product_id
		OS.shell_open(checkout_url)
		purchase_status_changed.emit("Checkout opened in browser! Paste your Receipt Code below after paying.", "pending")
		return

	# 3. PC / Dev Sandbox Test Mode (simulates full checkout + idempotent token grant!)
	if sandbox_mode:
		_active_product_id = product_id
		purchase_status_changed.emit("Processing (Sandbox)...", "pending")
		var tx_token := "sandbox_%s_%d" % [product_id, Time.get_ticks_usec()]
		get_tree().create_timer(0.55).timeout.connect(func():
			_grant_and_consume(product_id, tx_token)
		)
		return

	GameManager.play_sfx("trap_warn", 0.06, 0.8)
	purchase_status_changed.emit("Store Unavailable", "error")
	purchase_failed.emit(product_id, "Store Unavailable")


## PC Web Checkout Receipt Redemption (works with your backend verify URL or sandbox test codes!)
func redeem_receipt_code(raw_code: String) -> void:
	var code := raw_code.strip_edges()
	if code.is_empty():
		purchase_status_changed.emit("Enter a receipt or order code first.", "error")
		return
	if _processed_tokens.has(code):
		GameManager.play_sfx("trap_warn", 0.06, 0.8)
		purchase_status_changed.emit("Receipt already redeemed!", "error")
		return

	# Live backend receipt verification (e.g. PayMongo / Stripe webhook -> Firebase / API)
	if not receipt_verify_url.is_empty() and _http != null:
		purchase_status_changed.emit("Verifying receipt...", "pending")
		var payload := JSON.stringify({"receipt_code": code, "player": GameManager.player_name})
		var err := _http.request(receipt_verify_url, ["Content-Type: application/json"], HTTPClient.METHOD_POST, payload)
		if err != OK:
			purchase_status_changed.emit("Network error verifying receipt.", "error")
		return

	# Sandbox test receipt format: "TEST-500", "TEST-1500", "TEST-5000"
	if sandbox_mode:
		var upper := code.to_upper()
		if upper.begins_with("TEST-5000"):
			_grant_and_consume("coins_5000", upper)
			return
		elif upper.begins_with("TEST-1500"):
			_grant_and_consume("coins_1500", upper)
			return
		elif upper.begins_with("TEST-500"):
			_grant_and_consume("coins_500", upper)
			return

	GameManager.play_sfx("trap_warn", 0.06, 0.8)
	purchase_status_changed.emit("Invalid receipt code (in Sandbox try TEST-500, TEST-1500, or TEST-5000).", "error")


func _on_receipt_http_completed(_result: int, response_code: int, _headers: PackedStringArray, body: PackedByteArray) -> void:
	if response_code != 200:
		purchase_status_changed.emit("Receipt verification failed (HTTP %d)." % response_code, "error")
		return
	var parsed = JSON.parse_string(body.get_string_from_utf8())
	if parsed is Dictionary and bool(parsed.get("valid", false)):
		var pid := str(parsed.get("product_id", ""))
		var token := str(parsed.get("receipt_code", ""))
		_grant_and_consume(pid, token)
	else:
		purchase_status_changed.emit("Receipt not valid or already used.", "error")


func _on_connected() -> void:
	_is_connected = true
	sandbox_mode = false
	var product_ids := PackedStringArray()
	for item in PRODUCT_CATALOG:
		product_ids.append(str(item["product_id"]))

	if _billing.has_method("queryProductDetails"):
		_billing.call("queryProductDetails", product_ids, "inapp")
	elif _billing.has_method("querySkuDetails"):
		_billing.call("querySkuDetails", product_ids, "inapp")

	if _billing.has_method("queryPurchases"):
		_billing.call("queryPurchases", "inapp")
	purchase_status_changed.emit("Google Play Ready", "info")


func _on_disconnected() -> void:
	_is_connected = false


func _on_connect_error(_code: int, message: String) -> void:
	_is_connected = false
	purchase_status_changed.emit("Store Unavailable", "error")
	purchase_failed.emit(_active_product_id, "Google Play connection error: %s" % message)


func _on_product_details_query_completed(details: Array) -> void:
	for entry in details:
		if not (entry is Dictionary):
			continue
		var pid := str(entry.get("product_id", entry.get("sku", "")))
		var formatted := str(entry.get("formatted_price", entry.get("price", "")))
		if not pid.is_empty() and not formatted.is_empty():
			_live_prices[pid] = formatted
	products_updated.emit(get_products())


func _on_query_purchases_response(query_result: Dictionary) -> void:
	if int(query_result.get("status", -1)) != OK:
		return
	var purchases = query_result.get("purchases", [])
	if purchases is Array:
		_process_purchases_list(purchases)


func _on_purchases_updated(purchases: Array) -> void:
	_process_purchases_list(purchases)


func _process_purchases_list(purchases: Array) -> void:
	for p in purchases:
		if not (p is Dictionary):
			continue
		var state := int(p.get("purchase_state", 0))
		var token := str(p.get("purchase_token", ""))
		var pid := str(p.get("product_id", p.get("sku", "")))
		if pid.is_empty():
			var products_arr = p.get("products", p.get("skus", []))
			if products_arr is Array and not products_arr.is_empty():
				pid = str(products_arr[0])

		if state == 1 and not token.is_empty(): # PURCHASED
			_grant_and_consume(pid, token)
		elif state == 2: # PENDING
			purchase_status_changed.emit("Processing...", "pending")


## Idempotent grant: checks + saves purchase_token and credits coins BEFORE calling consume_purchase!
func _grant_and_consume(product_id: String, purchase_token: String) -> void:
	var item := get_product_by_id(product_id)
	if item.is_empty() or purchase_token.is_empty():
		return

	if not _processed_tokens.has(purchase_token):
		_processed_tokens.append(purchase_token)
		_save_processed_tokens()
		var grant_coins: int = int(item["coins"])
		GameManager.add_coins(grant_coins)
		GameManager.play_sfx("secret", 0.04, 1.0)
		_active_product_id = ""
		purchase_status_changed.emit("Coins Added! (+%d)" % grant_coins, "success")
		purchase_succeeded.emit(product_id, grant_coins, purchase_token)

	if _billing != null:
		if _billing.has_method("consumePurchase"):
			_billing.call("consumePurchase", purchase_token)
		elif _billing.has_method("consume_purchase"):
			_billing.call("consume_purchase", purchase_token)


func _on_purchase_consumed(_purchase_token: String) -> void:
	pass


func _on_purchase_consumption_error(_code: int, _message: String, _purchase_token: String) -> void:
	pass


func _on_purchase_error(code: int, message: String) -> void:
	var pid := _active_product_id
	_active_product_id = ""
	if code == 1: # USER_CANCELED
		purchase_status_changed.emit("Purchase Cancelled", "error")
		purchase_failed.emit(pid, "Purchase Cancelled")
	else:
		purchase_status_changed.emit("Store Unavailable", "error")
		purchase_failed.emit(pid, "Billing error (%d): %s" % [code, message])


func _save_processed_tokens() -> void:
	var cfg := ConfigFile.new()
	cfg.load(SAVE_PATH) # Preserve all existing save sections!
	cfg.set_value("google_play_billing", "processed_tokens", _processed_tokens)
	cfg.save(SAVE_PATH)


func _load_processed_tokens() -> void:
	_processed_tokens.clear()
	var cfg := ConfigFile.new()
	if cfg.load(SAVE_PATH) != OK:
		return
	var raw = cfg.get_value("google_play_billing", "processed_tokens", [])
	if raw is Array:
		for tok in raw:
			var s := str(tok)
			if not s.is_empty() and not _processed_tokens.has(s):
				_processed_tokens.append(s)
