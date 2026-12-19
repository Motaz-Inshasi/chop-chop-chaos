extends Node
## The Store's real-money items (D.STORE) through Google Play, with the official GodotGooglePlayBilling plugin
## (addons/GodotGooglePlayBilling). It only runs in a Play build (the "Android AAB" preset uses the gradle build the
## plugin needs); anywhere else the Store says it's closed. Purchases are trusted on the phone (shortcut: no server
## checks the receipt).

signal changed   # bought, restored or a message for the Store screen: it redraws

var client = null   # BillingClient once the plugin is there
var prices = {}     # product id -> the price Play shows in the player's currency
var note = ""       # the last thing to tell the player ("" = nothing)
var _waiting = {}   # purchase tokens being consumed (asked once, not again while Play answers)
var _retry_in = 5.0   # seconds before reconnecting after Play drops us; doubles each time up to a minute
var _retrying = false

func available() -> bool:
	return client != null

func _ready() -> void:
	if not Engine.has_singleton("GodotGooglePlayBilling"): return
	client = BillingClient.new(); add_child(client)
	# deferred: Play answers while its purchase sheet is still over the game, and the Store/Pass screens are rebuilt
	# from these; done on the game's next frame instead, once it is back in front
	var D_ = CONNECT_DEFERRED
	client.connected.connect(_on_connected, D_)
	client.connect_error.connect(func(_c, msg): _say("Google Play isn't reachable: " + msg), D_)
	client.query_product_details_response.connect(_on_details, D_)
	client.query_purchases_response.connect(_on_purchases, D_)
	client.on_purchase_updated.connect(_on_purchases, D_)
	client.consume_purchase_response.connect(_on_consumed, D_)
	client.disconnected.connect(_reconnect_later, D_)
	client.start_connection()

## Back in the game: a payment that went through while it was in the background (a pending one, say) is picked up
## now, not at the next start.
func _notification(what: int) -> void:
	if what != NOTIFICATION_APPLICATION_RESUMED or client == null: return
	if client.is_ready(): client.query_purchases(BillingClient.ProductType.INAPP)
	elif client.get_connection_state() != BillingClient.ConnectionState.CONNECTING: client.start_connection()

## Play dropped the connection: try again after a pause (5 s, then 10, 20... at most a minute), never in a tight loop.
func _reconnect_later() -> void:
	if _retrying or client == null: return
	_retrying = true
	get_tree().create_timer(_retry_in).timeout.connect(func():
		_retrying = false
		if not client.is_ready() and client.get_connection_state() != BillingClient.ConnectionState.CONNECTING: client.start_connection())
	_retry_in = minf(_retry_in * 2.0, 60.0)

func _on_connected() -> void:
	_retry_in = 5.0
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

## Each paid purchase is granted once, by its token: the token is saved in meta.json together with what it gave
## (one save), and only then is it consumed (a currency) or acknowledged (a kept item). So a crash between the two
## loses nothing (Play gives the purchase back unconsumed at the next query) and gives nothing twice (the token is known).
func _on_purchases(r: Dictionary) -> void:
	if r.response_code == BillingClient.BillingResponseCode.USER_CANCELED: return
	if r.response_code != BillingClient.BillingResponseCode.OK: _say("Purchase failed (%s)." % r.debug_message); return
	for pu in r.purchases:
		if pu.purchase_state == BillingClient.PurchaseState.PENDING: _say("Payment pending: it arrives when Google Play confirms it."); continue
		if pu.purchase_state != BillingClient.PurchaseState.PURCHASED: continue
		var ids: Array = Array(pu.product_ids).filter(func(id): return D.STORE.has(id))
		if ids.is_empty(): continue
		var tok: String = pu.purchase_token
		if not Meta.tokens.has(tok):
			Meta.tokens.append(tok)
			for id in ids: grant(id)
			Meta.save()   # the token on disk with what it gave, before Play hears it was used
		if ids.any(func(id): return D.STORE[id].get("once", false)):
			if not pu.is_acknowledged: client.acknowledge_purchase(tok)   # unacknowledged, Play refunds it in 3 days
		elif not _waiting.has(tok):
			_waiting[tok] = true; client.consume_purchase(tok)   # consumed, it can be bought again

func _on_consumed(r: Dictionary) -> void:
	_waiting.erase(r.get("token", ""))   # failed: the next query hands it back, and it's consumed then (not granted again)

## Gives the item (also what the tests call).
func grant(id: String) -> void:
	var it: Dictionary = D.STORE[id]
	if it.get("once", false):
		if Meta.bought.get(id, false): return   # Play restores kept items at every start
		Meta.bought[id] = true
	var g: Dictionary = it.give
	var x2 = g.has("stars") and not it.get("once", false) and not Meta.doubled.get(id, false)   # a star pack's first buy gives double
	if x2: Meta.doubled[id] = true
	Meta.stars += int(g.get("stars", 0)) * (2 if x2 else 1); Meta.design_cards += int(g.get("cards", 0)); Meta.skin_tickets += int(g.get("tickets", 0))
	if g.get("phoenix", false): Meta.phoenix_heart = true
	if g.has("card_days"): Meta.card_add(int(g.card_days))
	if g.get("pass", false): Meta.pass_buy()
	_say(it.name + ": it's yours!")
	Meta.save()
	Snd.sfx("legendary")

func _say(msg: String) -> void:
	note = msg; changed.emit()
