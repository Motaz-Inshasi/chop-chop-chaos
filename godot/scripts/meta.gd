extends Node
## Saved between runs: stars, unlocked chefs, kitchen upgrades, records (user://meta.json).

var stars = 40
var unlocked = {"gusto": true}
var up = {}
var total_kills = 0
var best = {"floor": 0, "wins": 0, "fastest": 0.0}
var vibration = true

const PATH = "user://meta.json"

func _ready() -> void:
	if FileAccess.file_exists(PATH):
		var f = FileAccess.open(PATH, FileAccess.READ)
		var d = JSON.parse_string(f.get_as_text())
		if d is Dictionary:
			stars = int(d.get("stars", stars)); unlocked = d.get("unlocked", unlocked); up = d.get("up", up)
			total_kills = int(d.get("total_kills", 0)); best = d.get("best", best); vibration = d.get("vibration", true)
	unlocked["gusto"] = true
	Haptic.on = vibration

func save() -> void:
	var f = FileAccess.open(PATH, FileAccess.WRITE)
	f.store_string(JSON.stringify({"stars": stars, "unlocked": unlocked, "up": up, "total_kills": total_kills, "best": best, "vibration": vibration}))

func is_unlocked(id: String) -> bool:
	return unlocked.get(id, false)

func lv(id: String) -> int:
	return int(up.get(id, 0))

func set_vibration(on: bool) -> void:
	vibration = on; Haptic.on = on; save()

## Chefs earned during or after a run (returns the ids newly unlocked).
func check_unlocks(stats: Dictionary, win: bool, counted_kills := false) -> Array:
	var goals = {"boss1": stats.bosses >= 1, "boss2": stats.bosses >= 2, "boss3": stats.bosses >= 3,
		"kills": total_kills + (0 if counted_kills else stats.kills) >= 250, "win": win}
	var newly = []
	for id in D.UNLOCKS:
		if not unlocked.get(id, false) and goals[D.UNLOCKS[id].goal]:
			unlocked[id] = true; newly.append(id)
	if newly.size(): save()
	return newly

## End-of-run reward: stars for tips, bosses, veggies and winning.
func settle(stats: Dictionary, win: bool) -> Dictionary:
	var parts = [["Tips earned", int(stats.get("tips_earned", 0) / 4)], ["Bosses", stats.bosses * 8], ["Veggies", int(stats.kills / 10)], ["Victory", 40 if win else 0]]
	var earned = 0
	for p in parts: earned += p[1]
	stars += earned
	var newly = check_unlocks(stats, win)
	total_kills += stats.kills
	best.floor = max(best.floor, stats.get("floor", 1))
	if win:
		best.wins += 1
		best.fastest = stats.time if best.fastest == 0 else min(best.fastest, stats.time)
	save()
	return {"earned": earned, "parts": parts, "newly": newly}

func buy_upgrade(id: String) -> bool:
	for u in D.UPGRADES:
		if u.id != id: continue
		var l = lv(id)
		if l >= u.costs.size() or stars < u.costs[l]: return false
		stars -= u.costs[l]; up[id] = l + 1; save()
		return true
	return false

func unlock_with_stars(id: String) -> bool:
	var u = D.UNLOCKS.get(id)
	if u == null or stars < u.cost: return false
	stars -= u.cost; unlocked[id] = true; save()
	return true
