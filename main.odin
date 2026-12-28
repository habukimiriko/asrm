package main

import rl "vendor:raylib"

TICK :: f32(1.0 / 60.0)
SPAWN_INTERVAL :: f32(1.5)

main :: proc() {
	rl.SetConfigFlags({.VSYNC_HINT})
	rl.InitWindow(800, 450, "ASRM")
	defer rl.CloseWindow()
	rl.SetExitKey(.KEY_NULL) // so Esc doesn't quit the game

	screen := Screen.Menu
	world: World
	accumulator, spawn_timer: f32

	for !rl.WindowShouldClose() {
		switch screen {
		case .Menu:
		case .Paused:
			if rl.IsKeyPressed(.ESCAPE) do screen = .Playing
			if rl.IsKeyPressed(.M) do screen = .Menu
		case .Playing:
			if rl.IsKeyPressed(.ESCAPE) do screen = .Paused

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
		}

		rl.BeginDrawing()
		rl.ClearBackground(rl.BLACK)
		if screen == .Menu {
			if level := draw_menu(); level != nil {
				start_level(&world, level)
				accumulator, spawn_timer = 0, 0
				screen = .Playing
			}
		} else {
			for i in 1 ..< len(world.level.path) {
				rl.DrawLineEx(world.level.path[i - 1], world.level.path[i], 4, rl.DARKGRAY)
			}
			draw_towers(&world)
			draw_enemies(&world, accumulator / TICK)
			draw_projectiles(&world)
			if screen == .Paused do rl.DrawText("Paused. Esc: resume, M: menu", 10, 10, 20, rl.RAYWHITE)
		}
		rl.EndDrawing()
	}
}
