extends Node
## Rewarded ads through AdMob (addons/admob, Poing Studios). Always the player's choice, never forced: get back up once a
## run, double a run's stars, a free gift a day. Only in a Play build (the "Google Play" preset's gradle build carries the
## plugin); anywhere else can_show() is false and no ad button shows. Where the law asks (Europe, the UK, some US states),
## Google's consent form (UMP) comes first, and ads start only once it allows them.

## The real rewarded unit (AdMob app "Chop Chop Chaos"; its app id is in Project Settings > AdMob > General > Android).
## Debug builds use Google's test unit instead, so testing never shows (or clicks) a real ad: AdMob bans accounts for that.
const UNIT = "ca-app-pub-6642724243200777/3209421459"
const TEST_UNIT = "ca-app-pub-3940256099942544/5224354917"

signal changed   # an ad loaded or was used: ad buttons redraw

var on = false      # the ads SDK is started (consent allows ads)
var fake = null     # tests: Callable(done: Callable) standing in for a real ad; done(true) = watched to the end
var _ad = null      # a RewardedAd loaded, waiting to be shown
var _loading = false
var _retry = 5.0    # seconds before trying to load again after a failure; doubles up to 2 minutes
var _consent = null # ConsentInformation

func _ready() -> void:
	if not Engine.has_singleton("PoingGodotAdMob"): return
	_consent = UserMessagingPlatform.consent_information
	_consent.update(ConsentRequestParameters.new(), _on_consent_info, func(_e): _start())   # failed: last time's answer still counts

func _on_consent_info() -> void:
	if _consent.get_is_consent_form_available() and _consent.get_consent_status() == ConsentInformation.ConsentStatus.REQUIRED:
		UserMessagingPlatform.load_consent_form(func(form): form.show(func(_e): _start()), func(_e): _start())
	else:
		_start()

func _start() -> void:
	if on: return
	var s = _consent.get_consent_status()
	if s != ConsentInformation.ConsentStatus.OBTAINED and s != ConsentInformation.ConsentStatus.NOT_REQUIRED: return   # no answer yet: no ads this time
	on = true
	var l = OnInitializationCompleteListener.new()
	l.on_initialization_complete = func(_st): _load.call_deferred()
	MobileAds.initialize(l)

func _load() -> void:
	if not on or _loading or _ad != null: return
	_loading = true
	var cb = RewardedAdLoadCallback.new()
	cb.on_ad_loaded = func(ad):
		_loading = false; _ad = ad; _retry = 5.0
		changed.emit.call_deferred()
	cb.on_ad_failed_to_load = func(_e):
		_loading = false
		get_tree().create_timer(_retry).timeout.connect(_load)
		_retry = minf(_retry * 2.0, 120.0)
	RewardedAdLoader.new().load(TEST_UNIT if OS.is_debug_build() else UNIT, AdRequest.new(), cb)

## An ad is loaded and can be shown now.
func can_show() -> bool:
	return fake != null or _ad != null

## Shows the ad; done(watched: bool) is called once it closes (or couldn't show). False: no ad was ready.
func play(done: Callable) -> bool:
	if fake != null:
		fake.call(done); return true
	if _ad == null: return false
	var ad = _ad
	_ad = null; changed.emit()
	var st = {"got": false, "end": false}
	var finish = func():
		if st.end: return
		st.end = true
		ad.destroy()
		done.call_deferred(st.got)
		_load.call_deferred()   # the next one, ready for next time
	ad.full_screen_content_callback.on_ad_dismissed_full_screen_content = finish
	ad.full_screen_content_callback.on_ad_failed_to_show_full_screen_content = func(_e): finish.call()
	var rl = OnUserEarnedRewardListener.new()
	rl.on_user_earned_reward = func(_item): st.got = true
	ad.show(rl)
	return true

## Settings needs a "Privacy choices" button (the law asks for a way to change the answer later).
func privacy_needed() -> bool:
	return _consent != null and _consent.get_privacy_options_requirement_status() == ConsentInformation.PrivacyOptionsRequirementStatus.REQUIRED

func privacy_form() -> void:
	if _consent != null: UserMessagingPlatform.show_privacy_options_form(func(_e): _start())
