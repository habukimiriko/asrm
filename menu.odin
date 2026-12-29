package main

import rl "vendor:raylib"

// Add new maps here and they show up in the menu
LEVELS := [?]^Map{&BASIC_LEVEL_1}

// Draws a button and reports whether it was clicked this frame
button :: proc(rect: rl.Rectangle, label: cstring) -> bool {
	hover := rl.CheckCollisionPointRec(rl.GetMousePosition(), rect)
	rl.DrawRectangleRec(rect, hover ? rl.GRAY : rl.DARKGRAY)
	rl.DrawText(label, i32(rect.x) + 12, i32(rect.y) + 10, 20, rl.RAYWHITE)
	return hover && rl.IsMouseButtonPressed(.LEFT)
}

// Returns the level that was clicked, or nil
draw_menu :: proc() -> (chosen: ^Map) {
	rl.DrawText("ASRM", 300, 60, 60, rl.RAYWHITE)
	for level, i in LEVELS {
		rect := rl.Rectangle{300, 160 + f32(i) * 50, 200, 40}
		if button(rect, rl.TextFormat("Level %d", i32(i) + 1)) do chosen = level
	}
	return
}

// A fresh run: frees the old arrays and empties everything
start_level :: proc(w: ^World, money: ^Wallet, p: ^Player, level: ^Map) {
	delete(w.enemies)
	delete(w.projectiles)
	delete(w.generated)
	money ^ = {}
	money[.RS] = 100
	p.pp_at = {}
	w^ = {level = level}
}
