package main
import "core:fmt"
import rl "vendor:raylib"

Enemy_Type :: enum { Regular, Miniboss, Boss, Speed, Tank, Immune}

Enemy_Stats :: struct {
	mhp:  f32,
	mspd:  f32,
	pres: f32,
	qres: f32,
	color:  rl.Color,
}

ENEMY_STATS := [Enemy_Type]Enemy_Stats{
	.Regular  = {mhp = 100, mspd = 30,  pres = 0, qres = 0, color = rl.WHITE},
	.Miniboss = {mhp = 1000, mspd = 20,  pres = 0.2, qres = 0.2, color = rl.RED},
	.Boss = {mhp = 2500, mspd = 15,  pres = 0.3, qres = 0.3, color = rl.DARKPURPLE},
	.Speed  = {mhp = 100, mspd = 30,  pres = 0, qres = 0, color = rl.Color{200,200,255,255}},
	.Tank = {mhp = 1000, mspd = 20,  pres = 0.2, qres = 0.2, color = rl.Color{200,255,200,255}},
	.Immune = {mhp = 2500, mspd = 15,  pres = 0.3, qres = 0.3, color = rl.Color{255,200,200,255}}

}

Enemy :: struct {
	id:            u32,
	hp: 		   f32,
	spd: 		   f32,
	type:          Enemy_Type,
	pos, prev_pos: rl.Vector2,
	next:          int, // next waypoint
}

spawn_enemy :: proc(w: ^World, type: Enemy_Type, wavemulthp, wavemultspd: f32) {
	w.next_enemy_id += 1
	start := w.level.path[0]
	append(&w.enemies, Enemy{
		id = w.next_enemy_id,
		hp = ENEMY_STATS[type].mhp * wavemulthp,
		spd = ENEMY_STATS[type].mspd * wavemultspd,
		type = type,
		pos = start,
		prev_pos = start,
		next = 1,
	})
}

update_enemies :: proc(w: ^World, p: ^Player, money: ^Wallet, dt: f32) {
	#reverse for &e, i in w.enemies {
		e.prev_pos = e.pos
		to := w.level.path[e.next] - e.pos
		dist := rl.Vector2Length(to)
		step := e.spd* dt
		if dist > step {
			e.pos += to / dist * step
		} else {
			e.pos = w.level.path[e.next]
			e.next += 1
		}

		if e.hp <= 0.5 do earn(money, p, .PP, 1)
		if e.hp <= 0.5 {
			if e.type == .Miniboss do earn(money, p, .PP, 4)
			if e.type == .Boss do earn(money, p, .TP, 1)
		}
		if e.hp <= 0.5 || e.next >= len(w.level.path) {
			unordered_remove(&w.enemies, i)
		}
	}
}

draw_enemies :: proc(w: ^World, alpha: f32) {
	for e in w.enemies {
		label := fmt.ctprintf("%.1f", e.hp)
		text_width := rl.MeasureText(label, 20)
		stats := ENEMY_STATS[e.type]
		pos := e.prev_pos + (e.pos - e.prev_pos) * alpha
		textx := i32(pos.x) - text_width / 2
		rl.DrawCircleV(pos, 5, stats.color)
		rl.DrawText(label, textx, i32(pos.y)-20, 20, rl.WHITE)
	}
}
