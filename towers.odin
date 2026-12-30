package main
import rl "vendor:raylib"
import "core:math/rand"

PROJECTILE_SPEED :: f32(500)
BASE_CC :: f32(0.05)
CRIT_DAMAGE :: f32(0.5) // WIP for Achievement Scaling
BURST_GAP :: f32(0.03) // seconds between shots in a multishot

// Add new basic towers and their transmutations here
Tower_Type :: enum { Basic, Rapid, Sniper, Gatling }

// Where a choice sits around the centre of a tree
Dir :: enum { Up, Right, Down, Left }

// Closest is first, so it is the default when a tower type says nothing
Targeting :: enum { Closest, First, Boss, Excluded }

Tower_Stats :: struct {
	from: Tower_Type, // transmutes from this; a basic tower names itself
	dir: Dir,         // side of its parent it appears on
	cost: f64, // Resource Cost
	dmg: f32,
	fr: f32,
	color: rl.Color,
	targeting: Targeting,
	tpcost: f64, // Transmute Cost
	tplevel: int, // Transmute Level
	ms: i32,
	cc: f32,
}

TOWER_STATS := [Tower_Type]Tower_Stats{
	.Basic = {from = .Basic, cost = 50, dmg = 20, fr = 0.5, ms = 1, color = rl.BLUE},
	.Rapid = {from = .Basic, dir = .Left, cost = 100, dmg = 12, fr = 0.2, ms = 1, color = rl.SKYBLUE, tpcost = 1, tplevel = 5},
	.Sniper = {from = .Basic, dir = .Right, cost = 100, dmg = 80, fr = 1.5, ms = 1, color = rl.DARKBLUE, tpcost = 1, tplevel = 5, targeting = .Boss},
	.Gatling = {from = .Rapid, dir = .Up, cost = 100, dmg = 10, fr = 0.1, ms = 1, color = rl.GOLD, tpcost = 1, tplevel = 10},
}

// No position: tower i sits at level.slots[i]
Tower :: struct {
	type:      Tower_Type,
	active: bool,
	time_left: f32,
	level:     int,
	burst_left: i32,
	burst_wait: f32,
}

Projectile :: struct {
	slot:      int,
	type:      Tower_Type,
	pspd:      f32,
	target_id: u32,
	crit:      bool,
	dmg:       f32, // fixed when fired
}

place_tower :: proc(w: ^World, money: ^Wallet, slot: int, type: Tower_Type) {
	if slot < 0 || slot >= len(w.level.slots) || w.towers[slot].active do return
	if !spend(money, .RS, TOWER_STATS[type].cost) do return
	w.towers[slot] = {active = true, type = type, level = 1}
}

update_towers :: proc(w: ^World, p: ^Player, dt: f32) {
	for &t, slot in w.towers {
		if !t.active do continue
		t.time_left = max(t.time_left - dt, 0)

		if t.burst_left > 0 {
			// Mid-burst: wait for the gap, not the cooldown
			t.burst_wait -= dt
			if t.burst_wait > 0 do continue
		} else if t.time_left > 0 {
			continue
		}

		stats := tower_stats(t, p)
		id, found := find_target(w, w.level.slots[slot], stats)
		if !found {
			t.burst_left = 0
			continue
		}
		crit := rand.float32() < stats.cc
		dmg := crit ? stats.dmg * (1 + CRIT_DAMAGE) : stats.dmg
		append(&w.projectiles, Projectile{slot = slot, type = t.type, target_id = id, dmg = dmg, crit = crit})

		if t.burst_left > 0 {
			t.burst_left -= 1
		} else {
			t.burst_left = max(stats.ms - 1, 0)
			t.time_left = stats.fr
		}
		t.burst_wait = BURST_GAP
	}
}

find_target :: proc(w: ^World, from: rl.Vector2, stats: Tower_Stats) -> (id: u32, found: bool) {
	best: f32
	for e in w.enemies {
		dist := rl.Vector2Distance(from, e.pos)
		score: f32
		switch stats.targeting {
		case .Closest:   score = -dist
		case .Boss: score = e.hp
		case .First:     // furthest along the path
			score = f32(e.next) * 10000 - rl.Vector2Distance(e.pos, w.level.path[e.next])
		case .Excluded: continue
	}
		if !found || score > best {
			best, id, found = score, e.id, true
		}
	}
	return
}

find_enemy :: proc(w: ^World, id: u32) -> ^Enemy {
	for &e in w.enemies {
		if e.id == id do return &e
	}
	return nil
}

projectile_pos :: proc(w: ^World, p: Projectile, target: rl.Vector2) -> rl.Vector2 {
	start := w.level.slots[p.slot]
	return start + rl.Vector2Normalize(target - start) * p.pspd,
}

update_projectiles :: proc(w: ^World, dt: f32) {
	#reverse for &p, i in w.projectiles {
		target := find_enemy(w, p.target_id)
		if target == nil {
			unordered_remove(&w.projectiles, i)
			continue
		}

		p.pspd += PROJECTILE_SPEED * dt
		if p.pspd < rl.Vector2Distance(w.level.slots[p.slot], target.pos) do continue

		target.hp -= p.dmg
		unordered_remove(&w.projectiles, i)
	}
}

draw_towers :: proc(w: ^World) {
	for slot, i in w.level.slots {
		t := w.towers[i]
		if !t.active {
			rl.DrawCircleLinesV(slot, 16, rl.GRAY)
			continue
		}
		stats := TOWER_STATS[t.type]
		rl.DrawRectangleV(slot - {12, 12}, {24, 24}, stats.color)
		rl.DrawText(rl.TextFormat("%d", i32(t.level)), i32(slot.x) - 3, i32(slot.y) - 5, 10, rl.WHITE)
	}
}

draw_projectiles :: proc(w: ^World) {
	for p in w.projectiles {
		target := find_enemy(w, p.target_id)
		if target == nil do continue
		rl.DrawCircleV(projectile_pos(w, p, target.pos), p.crit ? 3 : 3, p.crit ? rl.ORANGE : rl.WHITE)
	}
}
