extends Node2D
## Additive light, kept for short bursts only (muzzle flashes, explosions, embers) plus a faint
## rarity hint under dropped weapons. Shots, coins, hearts, chests, elites and the boss used to glow
## too; with everything glowing nothing stood out, so those were cut.

var game

func _ready() -> void:
	var m = CanvasItemMaterial.new()
	m.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
	material = m

func _draw() -> void:
	var g = game
	if g.room == null: return
	for k in g.room.pickups:
		if k.type == "weapon":
			var rc: Color = D.RARITY[D.WEAPONS[k.id].tier].col
			Art.draw_glow(self, k.pos + Vector2(0, -20 - k.z), 26, Color(rc.r, rc.g, rc.b, 0.3))
	for p in g.players:
		if p.muzzle_t > 0 and not p.dead:
			Art.draw_glow(self, p.pos + Vector2(0, -18) + Vector2.from_angle(p.aim) * 34, 20, Color(1.0, 0.85, 0.5, 0.5))
	for p in g.parts:
		if p.type == "flare":
			var k: float = p.life / p.max
			Art.draw_glow(self, p.pos, p.size * (1.4 - k * 0.4), Color(p.col.r, p.col.g, p.col.b, k * 0.45))
		elif p.type == "ember":
			Art.draw_glow(self, p.pos - Vector2(0, p.z), p.size * 2.0, Color(p.col.r, p.col.g, p.col.b, p.life / p.max * 0.6))
