 package main

import rl "vendor:raylib"

PROJECTILE_SPEED :: f32(500)

Tower_Type :: enum { Basic }

// Closest is first, so it is the default when a tower type says nothing
Targeting :: enum { Closest, First, Boss, Excluded }

Tower_Stats :: struct {
	dmg: f32,
	fr: f32,
	color: rl.Color,
	targeting: Targeting,
}

TOWER_STATS := [Tower_Type]Tower_Stats{
	.Basic  = {dmg = 20, fr = 0.5, color = rl.BLUE}
}

// No position: tower i sits at level.slots[i]
Tower :: struct {
	type:      Tower_Type,
	active: bool,
	time_left: f32,
	owned:     bit_set[Node],
}

Projectile :: struct {
	slot:      int,
	type:      Tower_Type,
	pspd: f32,
	target_id: u32,
	dmg:       f32, // fixed when fired
}

place_tower :: proc(w: ^World, slot: int, type: Tower_Type) {
	if slot < 0 || slot >= len(w.level.slots) || w.towers[slot].active do return
	w.towers[slot] = {active = true, type = type}
}

update_towers :: proc(w: ^World, p: ^Player, dt: f32) {
	for &t, slot in w.towers {
		if !t.active do continue
		t.time_left = max(t.time_left - dt, 0)
		if t.time_left > 0 do continue

		stats := tower_stats(t)
		id, found := find_target(w, w.level.slots[slot], stats)
		if !found do continue

		append(&w.projectiles, Projectile{slot = slot, type = t.type, target_id = id, dmg = stats.dmg * f32(multiplier(p, .Damage))})
		t.time_left = stats.fr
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
	}
}

draw_projectiles :: proc(w: ^World) {
	for p in w.projectiles {
		target := find_enemy(w, p.target_id)
		if target == nil do continue
		rl.DrawCircleV(projectile_pos(w, p, target.pos), 3, rl.WHITE)
	}
}
