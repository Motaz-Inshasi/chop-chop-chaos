extends Node
## The Store's real-money items (D.STORE) through Google Play, with the official GodotGooglePlayBilling plugin
## (addons/GodotGooglePlayBilling). It only runs in a Play build (the "Android AAB" preset uses the gradle build the
## plugin needs); anywhere else the Store says it's closed. Purchases are trusted on the phone (shortcut: no server
## checks the receipt).

signal changed   # bought, restored or a message for the Store screen: it redraws

var client = null   # BillingClient once the plugin is there
var prices = {}     # product id -> the price Play shows in the player's currency
var note = ""       # the last thing to tell the player ("" = nothing)
var _waiting = {}   # purchase token -> product id, a Design Card being consumed (it's granted once Play confirms)

func available() -> bool:
	return client != null

func _ready() -> void:
	if not Engine.has_singleton("GodotGooglePlayBilling"): return
	client = BillingClient.new(); add_child(client)
	client.connected.connect(_on_connected)
	client.connect_error.connect(func(_c, msg): _say("Google Play isn't reachable: " + msg))
	client.query_product_details_response.connect(_on_details)
	client.query_purchases_response.connect(_on_purchases)
	client.on_purchase_updated.connect(_on_purchases)
	client.consume_purchase_response.connect(_on_consumed)
	client.start_connection()

func _on_connected() -> void:
	client.query_product_details(PackedStringArray(D.STORE.keys()), BillingClient.ProductType.INAPP)
	client.query_purchases(BillingClient.ProductType.INAPP)   # restore: a Phoenix Heart bought before, a card not yet consumed

func _on_details(r: Dictionary) -> void:
	if r.response_code != BillingClient.BillingResponseCode.OK: return
	for d in r.product_details:
		var offers: Array = d.get("one_time_purchase_offer_details_list", [])
		if offers.size() and offers[0].has("formatted_price"): prices[d.product_id] = offers[0].formatted_price
	changed.emit()

## The Store's BUY button.
func buy(id: String) -> void:
	if client == null: _say("The Store opens in the Google Play version of the game."); return
	if not client.is_ready():
		client.start_connection(); _say("Connecting to Google Play... try again in a moment."); return
	var r: Dictionary = client.purchase(id)
	if r.get("response_code", -1) != BillingClient.BillingResponseCode.OK: _say("Couldn't open the purchase (%s)." % r.get("debug_message", "?"))

func _on_purchases(r: Dictionary) -> void:
	if r.response_code == BillingClient.BillingResponseCode.USER_CANCELED: return
	if r.response_code != BillingClient.BillingResponseCode.OK: _say("Purchase failed (%s)." % r.debug_message); return
	for pu in r.purchases:
		if pu.purchase_state == BillingClient.PurchaseState.PENDING: _say("Payment pending: it arrives when Google Play confirms it."); continue
		if pu.purchase_state != BillingClient.PurchaseState.PURCHASED: continue
		for id in pu.product_ids:
			if not D.STORE.has(id): continue
			if D.STORE[id].get("once", false):
				grant(id)
				if not pu.is_acknowledged: client.acknowledge_purchase(pu.purchase_token)   # unacknowledged, Play refunds it in 3 days
			elif not _waiting.has(pu.purchase_token):
				_waiting[pu.purchase_token] = id; client.consume_purchase(pu.purchase_token)   # consumed, it can be bought again

func _on_consumed(r: Dictionary) -> void:
	var id = _waiting.get(r.token, "")
	_waiting.erase(r.token)
	if r.response_code == BillingClient.BillingResponseCode.OK and id != "": grant(id)

## Gives the item (also what the tests call).
func grant(id: String) -> void:
	var it: Dictionary = D.STORE[id]
	if it.get("once", false):
		if Meta.bought.get(id, false): return   # Play restores kept items at every start
		Meta.bought[id] = true
	var g: Dictionary = it.give
	Meta.stars += int(g.get("stars", 0)); Meta.design_cards += int(g.get("cards", 0)); Meta.skin_tickets += int(g.get("tickets", 0))
	if g.get("phoenix", false): Meta.phoenix_heart = true
	_say(it.name + ": it's yours!")
	Meta.save()
	Snd.sfx("legendary")

func _say(msg: String) -> void:
	note = msg; changed.emit()
