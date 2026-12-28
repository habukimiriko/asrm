package main

import rl "vendor:raylib"

TICK :: f32(1.0 / 60.0)
SPAWN_INTERVAL :: f32(1.5)

main :: proc() {
	rl.SetConfigFlags({.VSYNC_HINT})
	rl.InitWindow(800, 450, "ASRM")
	defer rl.CloseWindow()

	world := World{level = &BASIC_LEVEL_1}
	accumulator, spawn_timer: f32

	for !rl.WindowShouldClose() {
		// Click a circle to place a tower
		if rl.IsMouseButtonPressed(.LEFT) {
			for slot, i in world.level.slots {
				if rl.Vector2Distance(rl.GetMousePosition(), slot) <= 16 do place_tower(&world, i, .Basic)
			}
		}

		accumulator += min(rl.GetFrameTime(), 0.25)
		for accumulator >= TICK {
			// Temporary spawner until waves work
			spawn_timer -= TICK
			if spawn_timer <= 0 {
				spawn_enemy(&world, .Regular)
				spawn_timer += SPAWN_INTERVAL
			}
			update_enemies(&world, TICK)
			update_towers(&world, TICK)
			update_projectiles(&world, TICK)
			accumulator -= TICK
		}

		rl.BeginDrawing()
		rl.ClearBackground(rl.BLACK)
		for i in 1 ..< len(world.level.path) {
			rl.DrawLineEx(world.level.path[i - 1], world.level.path[i], 4, rl.DARKGRAY)
		}
		draw_towers(&world)
		draw_enemies(&world, accumulator / TICK)
		draw_projectiles(&world)
		rl.EndDrawing()
	}
}
