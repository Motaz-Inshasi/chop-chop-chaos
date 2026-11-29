extends Node2D
## Additive light under and around things that should glow: shots, coins, treasure, the boss, muzzle flashes.
## Colours above 1.0 feed the bloom (HDR 2D + WorldEnvironment glow).

var game

func _ready() -> void:
	var m = CanvasItemMaterial.new()
	m.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
	material = m

func _draw() -> void:
	var g = game
	if g.room == null: return
	var t: float = g.t
	for b in g.pbul:
		var col = Color(D.WEAPONS[b.key].col) if D.WEAPONS.has(b.key) else Color("#fff1b0")
		Art.draw_glow(self, b.pos, 18, Color(col.r, col.g, col.b, 0.55) * 1.6)
	for b in g.ebul:
		Art.draw_glow(self, b.pos, 22, Color(1.0, 0.25, 0.5, 0.6) * 1.5)
	for k in g.room.pickups:
		var p: Vector2 = k.pos + Vector2(0, -8 - k.z)
		if k.type == "coin": Art.draw_glow(self, p, 14, Color(1.0, 0.8, 0.2, 0.5))
		elif k.type == "heart": Art.draw_glow(self, p, 20, Color(1.0, 0.3, 0.4, 0.6))
		elif k.type == "weapon":
			var rc: Color = D.RARITY[D.WEAPONS[k.id].tier].col
			Art.draw_glow(self, p + Vector2(0, -12), 34, Color(rc.r, rc.g, rc.b, 0.7) * 1.3)
	if g.room.chest and not g.room.chest.open and g.room.chest.tier != "room":
		var c = g.room.chest
		Art.draw_glow(self, Vector2(c.x, c.y - 16), 60, Color(1.0, 0.8, 0.3, 0.35 + 0.1 * sin(t * 4)))
	for e in g.enemies:
		if e.elite: Art.draw_glow(self, e.pos + Vector2(0, -e.r), e.r * 3.2, Color(1.0, 0.75, 0.25, 0.4))
	for p in g.players:
		if p.muzzle_t > 0 and not p.dead:
			Art.draw_glow(self, p.pos + Vector2(0, -18) + Vector2.from_angle(p.aim) * 34, 30, Color(1.4, 1.1, 0.5, 0.9))
	var b = g.boss
	if b and not b.dead:
		var col = Color("#ff3020") if b.phase2 else Color(b.color)
		Art.draw_glow(self, b.pos - Vector2(0, b.r + b.z), b.r * 2.5 * (1 + sin(t * 4) * 0.06), Color(col.r, col.g, col.b, 0.45))
	for p in g.parts:
		if p.type == "flare":
			var k: float = p.life / p.max
			Art.draw_glow(self, p.pos, p.size * (1.4 - k * 0.4), Color(p.col.r, p.col.g, p.col.b, k) * 1.6)
		elif p.type == "ember":
			Art.draw_glow(self, p.pos - Vector2(0, p.z), p.size * 2.5, Color(p.col.r, p.col.g, p.col.b, p.life / p.max) * 1.8)
