extends Node

## Platform-Agnostic Coin Top-Up / Exchange Service for Lie & Die.
## Defines PHP (₱) coin packs, routes live purchases to Android Google Play Billing
## or a pluggable PC store adapter when available, and enforces idempotent transaction
## crediting saved in user://save_data.cfg so a transaction is never granted twice.
## Paid coins are strictly for Liar's Emporium cosmetics/gear and NEVER affect ranking PTS.

signal packs_loaded(packs: Array[Dictionary])
signal purchase_pending(pack_id: String, message: String)
signal purchase_completed(pack_id: String, coins_granted: int, tx_id: String)
signal purchase_failed(pack_id: String, reason: String)

const SAVE_PATH := "user://save_data.cfg"

const COIN_PACKS: Array[Dictionary] = [
	{
		"id": "pack_pouch",
		"sku": "com.daveskiii.lieanddie.coins_600",
		"name": "Starter Coin Pouch",
		"price_php": 49,
		"display_price": "₱49",
		"coins": 600,
		"tier": "STARTER",
		"desc": "600 Workshop Coins for starter skins, hats, and safety helmets.",
		"color": Color(0.95, 0.80, 0.24),
	},
	{
		"id": "pack_crate",
		"sku": "com.daveskiii.lieanddie.coins_2000",
		"name": "Workshop Coin Crate",
		"price_php": 149,
		"display_price": "₱149",
		"coins": 2000,
		"tier": "RARE",
		"desc": "2,000 Workshop Coins (+11% bonus) for Rare & Epic gear.",
		"color": Color(0.24, 0.90, 1.0),
	},
	{
		"id": "pack_vault",
		"sku": "com.daveskiii.lieanddie.coins_4500",
		"name": "Architect's Brass Vault",
		"price_php": 299,
		"display_price": "₱299",
		"coins": 4500,
		"tier": "EPIC",
		"desc": "4,500 Workshop Coins (+25% bonus) — Most Popular pack!",
		"color": Color(0.80, 0.36, 1.0),
	},
	{
		"id": "pack_hoard",
		"sku": "com.daveskiii.lieanddie.coins_10000",
		"name": "Sovereign Coin Hoard",
		"price_php": 599,
		"display_price": "₱599",
		"coins": 10000,
		"tier": "FLEX",
		"desc": "10,000 Workshop Coins (+38% best value) for ultimate flex cosmetics.",
		"color": Color(1.0, 0.82, 0.18),
	},
]

var _processed_tx_ids: Array[String] = []
var _google_play: Object = null
var _custom_store_handler: Callable = Callable()
var _in_flight_pack_id: String = ""


func _ready() -> void:
	_load_processed_transactions()
	_detect_store_backend()


func _detect_store_backend() -> void:
	if Engine.has_singleton("GodotGooglePlayBilling"):
		_google_play = Engine.get_singleton("GodotGooglePlayBilling")
		if _google_play != null:
			if _google_play.has_signal("purchases_updated"):
				_google_play.connect("purchases_updated", _on_gplay_purchases_updated)
			if _google_play.has_signal("purchase_error"):
				_google_play.connect("purchase_error", _on_gplay_purchase_error)
			if _google_play.has_method("startConnection"):
				_google_play.call("startConnection")


## Optional hook for PC/Steam/itch/custom store adapters to plug into the same UI flow.
func register_store_handler(handler: Callable) -> void:
	_custom_store_handler = handler


func is_store_available() -> bool:
	return _google_play != null or _custom_store_handler.is_valid()


func get_store_backend_name() -> String:
	if _google_play != null:
		return "Google Play Billing (PHP ₱)"
	if _custom_store_handler.is_valid():
		return "Store Billing (PHP ₱)"
	return "Offline / Dev Build (Store Unavailable)"


func query_packs() -> Array[Dictionary]:
	var result: Array[Dictionary] = []
	for p in COIN_PACKS:
		result.append(p.duplicate(true))
	packs_loaded.emit(result)
	return result


func get_pack_by_id(pack_id: String) -> Dictionary:
	for p in COIN_PACKS:
		if str(p["id"]) == pack_id or str(p["sku"]) == pack_id:
			return p
	return {}


func purchase_pack(pack_id: String) -> void:
	var pack := get_pack_by_id(pack_id)
	if pack.is_empty():
		purchase_failed.emit(pack_id, "Unknown coin pack.")
		return
	if not _in_flight_pack_id.is_empty():
		purchase_failed.emit(pack_id, "Another purchase is already pending.")
		return

	_in_flight_pack_id = str(pack["id"])
	purchase_pending.emit(_in_flight_pack_id, "Connecting to %s for %s (%s)..." % [
		get_store_backend_name(), str(pack["name"]), str(pack["display_price"])
	])

	if _google_play != null and _google_play.has_method("purchase"):
		_google_play.call("purchase", str(pack["sku"]))
		return

	if _custom_store_handler.is_valid():
		_custom_store_handler.call(pack)
		return

	# Clean offline/dev fallback: never silently fake money; report clear store status!
	_in_flight_pack_id = ""
	GameManager.play_sfx("trap_warn", 0.06, 0.8)
	purchase_failed.emit(
		str(pack["id"]),
		"Store billing unavailable in this offline/dev build. Connect Google Play Billing or a PC store adapter to process %s." % str(pack["display_price"])
	)


## Idempotent coin grant: guarantees a single transaction ID can NEVER be credited twice!
func grant_verified_purchase(pack_id: String, tx_id: String) -> bool:
	var pack := get_pack_by_id(pack_id)
	if pack.is_empty() or tx_id.is_empty():
		_in_flight_pack_id = ""
		purchase_failed.emit(pack_id, "Invalid purchase receipt.")
		return false

	if _processed_tx_ids.has(tx_id):
		_in_flight_pack_id = ""
		purchase_failed.emit(str(pack["id"]), "Transaction already credited.")
		return false

	var amount: int = int(pack["coins"])
	_processed_tx_ids.append(tx_id)
	_save_processed_transactions()
	GameManager.add_coins(amount)
	GameManager.play_sfx("secret", 0.04, 1.0)
	_in_flight_pack_id = ""
	purchase_completed.emit(str(pack["id"]), amount, tx_id)
	return true


func _on_gplay_purchases_updated(purchases: Array) -> void:
	for p_item in purchases:
		if not (p_item is Dictionary):
			continue
		var state := int(p_item.get("purchase_state", 0))
		var sku := str(p_item.get("sku", ""))
		var token := str(p_item.get("purchase_token", ""))
		if state == 1 and not token.is_empty(): # PURCHASED
			if grant_verified_purchase(sku, token):
				if _google_play != null and _google_play.has_method("consumePurchase"):
					_google_play.call("consumePurchase", token)
		elif state == 2: # PENDING
			purchase_pending.emit(sku, "Payment pending confirmation from Google Play...")


func _on_gplay_purchase_error(code: int, message: String) -> void:
	var pid := _in_flight_pack_id
	_in_flight_pack_id = ""
	var reason := "Purchase cancelled." if code == 1 else ("Billing error (%d): %s" % [code, message])
	purchase_failed.emit(pid, reason)


func _save_processed_transactions() -> void:
	var cfg := ConfigFile.new()
	cfg.load(SAVE_PATH) # Preserve all existing save sections!
	cfg.set_value("billing", "processed_tx_ids", _processed_tx_ids)
	cfg.save(SAVE_PATH)


func _load_processed_transactions() -> void:
	_processed_tx_ids.clear()
	var cfg := ConfigFile.new()
	if cfg.load(SAVE_PATH) != OK:
		return
	var raw = cfg.get_value("billing", "processed_tx_ids", [])
	if raw is Array:
		for tx in raw:
			var s := str(tx)
			if not s.is_empty() and not _processed_tx_ids.has(s):
				_processed_tx_ids.append(s)
