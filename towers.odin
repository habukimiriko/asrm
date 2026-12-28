 package main

import rl "vendor:raylib"

PROJECTILE_SPEED :: f32(500)

Tower_Type :: enum { Basic }

// Closest is first, so it is the default when a tower type says nothing
Targeting :: enum { Closest, First, Strongest }

Tower_Stats :: struct {
	dmg: f32,
	fr: f32,
	color: rl.Color,
	range: f32,
	targeting: Targeting,
}

TOWER_STATS := [Tower_Type]Tower_Stats{
	.Basic  = {dmg = 20, fr = 0.5, color = rl.BLUE, range = 150}
}

// No position: tower i sits at level.slots[i]
Tower :: struct {
	type:      Tower_Type,
	active: bool,
	time_left: f32,
}

Projectile :: struct {
	slot:      int,
	type:      Tower_Type,
	pspd: f32,
	target_id: u32,
}

place_tower :: proc(w: ^World, slot: int, type: Tower_Type) {
	if slot < 0 || slot >= len(w.level.slots) || w.towers[slot].active do return
	w.towers[slot] = {active = true, type = type}
}

update_towers :: proc(w: ^World, dt: f32) {
	for &t, slot in w.towers {
		if !t.active do continue
		t.time_left = max(t.time_left - dt, 0)
		if t.time_left > 0 do continue

		id, found := find_target(w, w.level.slots[slot], TOWER_STATS[t.type])
		if !found do continue

		append(&w.projectiles, Projectile{slot = slot, type = t.type, target_id = id})
		t.time_left = TOWER_STATS[t.type].fr // seconds between shots
	}
}

// Every in-range enemy gets a score, and the highest wins
find_target :: proc(w: ^World, from: rl.Vector2, stats: Tower_Stats) -> (id: u32, found: bool) {
	best: f32
	for e in w.enemies {
		dist := rl.Vector2Distance(from, e.pos)
		if dist > stats.range do continue

		score: f32
		switch stats.targeting {
		case .Closest:   score = -dist
		case .Strongest: score = e.hp
		case .First:     // furthest along the path
			score = f32(e.next) * 10000 - rl.Vector2Distance(e.pos, w.level.path[e.next])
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

		stats := TOWER_STATS[p.type]
		target.hp -= stats.dmg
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
	}
}

draw_projectiles :: proc(w: ^World) {
	for p in w.projectiles {
		target := find_enemy(w, p.target_id)
		if target == nil do continue
		rl.DrawCircleV(projectile_pos(w, p, target.pos), 3, rl.WHITE)
	}
}
