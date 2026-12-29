package main
import rl "vendor:raylib"

TICK :: f32(1.0 / 60.0)
RS_PER_SECOND :: 1.0

main :: proc() {
	rl.SetConfigFlags({.VSYNC_HINT, .WINDOW_RESIZABLE})
	rl.InitWindow(1280, 720, "ASRM")
	defer rl.CloseWindow()
	rl.SetExitKey(.KEY_NULL) // so Esc doesn't quit the game

	screen := Screen.Menu
	world: World
	player: Player // kept between levels
	money: Wallet
	ui: UI
	accumulator: f32
	quit: bool

	for !rl.WindowShouldClose() && !quit {
		free_all(context.temp_allocator) // text made for the last frame
		camera := canvas()
		switch screen {
		case .Menu, .Level_Select:
		case .Paused:
			if rl.IsKeyPressed(.ESCAPE) do screen = .Playing
			if rl.IsKeyPressed(.M) do screen = .Menu
		case .Playing:
			if rl.IsKeyPressed(.ESCAPE) do screen = .Paused

			// Click a circle to select it, anywhere else to deselect
			if rl.IsMouseButtonPressed(.LEFT) && rl.GetMousePosition().x < panel_left(&ui) {
				ui.selected = nil
				for slot, i in world.level.slots {
					if rl.Vector2Distance(rl.GetMousePosition(), slot) <= 16 do ui.selected, ui.open = i, true
				}
			}

			accumulator += min(rl.GetFrameTime(), 0.25)
			for accumulator >= TICK {
				update_waves(&world,TICK)
				earn(&money, &player, .RS, RS_PER_SECOND * f64(TICK))
				update_enemies(&world, &player, &money, TICK)
				update_towers(&world, &player, TICK)
				update_projectiles(&world, TICK)
				accumulator -= TICK
			}
		}

		rl.BeginDrawing()
		rl.ClearBackground(rl.BLACK)
		rl.BeginMode2D(camera)
		switch screen {
		case .Menu:
			quit = draw_home(&screen)
		case .Level_Select:
			if level := draw_level_select(&screen); level != nil {
				start_level(&world, &money, &player, level)
				ui = {}
				accumulator = 0
				screen = .Playing
			}
		case .Playing, .Paused:
			for i in 1 ..< len(world.level.path) {
				rl.DrawLineEx(world.level.path[i - 1], world.level.path[i], 4, rl.DARKGRAY)
			}
			draw_towers(&world)
			draw_enemies(&world, accumulator / TICK)
			draw_projectiles(&world)
			if money[.TP] > 0 do rl.DrawText(rl.TextFormat("RS: %.0f  PP: %.0f TP: %.0f", money[.RS], money[.PP], money[.TP]), 10, HEIGHT - 25, 20, rl.RAYWHITE)
			else do rl.DrawText(rl.TextFormat("RS: %.0f  PP: %.0f", money[.RS], money[.PP]), 10, HEIGHT - 25, 20, rl.RAYWHITE)
			label: cstring = level_cleared(&world) ? "Level Cleared!" : rl.TextFormat("Wave %i/%i", i32(wave_number(&world)), i32(len(world.level.wave)))
			rl.DrawText(label, 10, 25, 20, rl.RAYWHITE)
			draw_panel(&ui, &world, &player, &money)
			if screen == .Paused do rl.DrawText("Paused. Esc: resume, M: menu", 10, 10, 20, rl.RAYWHITE)
		}
		rl.EndMode2D()
		rl.EndDrawing()
	}
}
