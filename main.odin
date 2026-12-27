package main

import rl "vendor:raylib"

TICK :: f32(1.0 / 60.0)

update :: proc(e: ^Enemy, dt: f32) {
	e.prev_pos = e.pos
	e.pos.x += e.spd * dt
	if e.pos.x > 800 {
		e.pos.x = 0
		e.prev_pos = e.pos
	}
}

draw :: proc(e: Enemy, alpha: f32) {
	p := e.prev_pos + (e.pos - e.prev_pos) * alpha
	rl.BeginDrawing()
	defer rl.EndDrawing()
	rl.ClearBackground(rl.BLACK)
	rl.DrawCircleV(p, 12, rl.RED)
}

main :: proc() {
	rl.SetConfigFlags({.VSYNC_HINT})
	rl.InitWindow(800, 450, "ASRM")
	defer rl.CloseWindow()

	enemy := Enemy{pos = {0, 225}, prev_pos = {0, 225}, spd = 120}
	accumulator: f32

	for !rl.WindowShouldClose() {
		accumulator += min(rl.GetFrameTime(), 0.25)

		for accumulator >= TICK {
			update(&enemy, TICK)
			accumulator -= TICK
		}

		draw(enemy, accumulator / TICK)
	}
}
