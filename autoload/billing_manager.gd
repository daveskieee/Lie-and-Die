extends Node

## Google Play Billing Manager (Autoload: BillingManager) for Lie & Die.
## Safely wraps Engine.get_singleton("GodotGooglePlayBilling") on Android and falls back
## gracefully on Windows / Editor builds without crashing.
## Enforces idempotent consumable grants: persists purchase_token in user://save_data.cfg
## and credits coins BEFORE calling consume_purchase(purchase_token).

signal products_updated(products: Array[Dictionary])
signal purchase_status_changed(status_text: String, status_kind: String) # info, pending, success, error
signal purchase_succeeded(product_id: String, coins_granted: int, purchase_token: String)
signal purchase_failed(product_id: String, reason: String)

const SAVE_PATH := "user://save_data.cfg"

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


func _ready() -> void:
	_load_processed_tokens()
	_init_google_play_billing()


func _init_google_play_billing() -> void:
	if not Engine.has_singleton("GodotGooglePlayBilling"):
		_is_connected = false
		return

	_billing = Engine.get_singleton("GodotGooglePlayBilling")
	if _billing == null:
		return

	# Connect all standard GodotGooglePlayBilling plugin signals safely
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


func get_store_status_label() -> String:
	if is_store_connected():
		return "Google Play Connected"
	if _billing != null:
		return "Connecting to Google Play..."
	return "Store Unavailable (Desktop / Offline Build)"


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

	if not is_store_connected():
		GameManager.play_sfx("trap_warn", 0.06, 0.8)
		purchase_status_changed.emit("Store Unavailable", "error")
		purchase_failed.emit(product_id, "Store Unavailable — Google Play Billing is only active on Android store builds.")
		return

	_active_product_id = product_id
	purchase_status_changed.emit("Processing...", "pending")
	if _billing.has_method("purchase"):
		_billing.call("purchase", product_id)


func _on_connected() -> void:
	_is_connected = true
	var product_ids := PackedStringArray()
	for item in PRODUCT_CATALOG:
		product_ids.append(str(item["product_id"]))

	if _billing.has_method("queryProductDetails"):
		_billing.call("queryProductDetails", product_ids, "inapp")
	elif _billing.has_method("querySkuDetails"):
		_billing.call("querySkuDetails", product_ids, "inapp")

	# Recover any interrupted / unconsumed purchases on startup!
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
		# 1. Persist token FIRST & credit coins before consuming so crashes can never lose or duplicate coins!
		_processed_tokens.append(purchase_token)
		_save_processed_tokens()
		var grant_coins: int = int(item["coins"])
		GameManager.add_coins(grant_coins)
		GameManager.play_sfx("secret", 0.04, 1.0)
		_active_product_id = ""
		purchase_status_changed.emit("Coins Added! (+%d)" % grant_coins, "success")
		purchase_succeeded.emit(product_id, grant_coins, purchase_token)

	# 2. Consume with Google Play so the consumable pack can be purchased again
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
