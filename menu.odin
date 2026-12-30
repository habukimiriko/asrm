package main

import rl "vendor:raylib"

// Add new maps here and they show up in the menu
LEVELS := [?]^Map{&BASIC_LEVEL_1, &BASIC_LEVEL_2, &TEST_LEVEL}

// Draws a button and reports whether it was clicked this frame
button :: proc(rect: rl.Rectangle, label: cstring) -> bool {
	hover := rl.CheckCollisionPointRec(rl.GetMousePosition(), rect)
	rl.DrawRectangleRec(rect, hover ? rl.GRAY : rl.DARKGRAY)
	rl.DrawText(label, i32(rect.x) + 12, i32(rect.y) + 10, 20, rl.RAYWHITE)
	return hover && rl.IsMouseButtonPressed(.LEFT)
}

// A menu entry. Disabled ones are dimmed and can't be clicked
menu_button :: proc(row: int, label: cstring, enabled := true) -> bool {
	rect := rl.Rectangle{300, 130 + f32(row) * 50, 200, 40}
	if enabled do return button(rect, label)
	rl.DrawRectangleRec(rect, {35, 35, 35, 255})
	rl.DrawText(label, i32(rect.x) + 12, i32(rect.y) + 10, 20, rl.GRAY)
	return false
}

// The home screen. Returns true if the player chose to quit
draw_home :: proc(screen: ^Screen) -> (quit: bool) {
	rl.DrawText("ASRM", 300, 50, 60, rl.RAYWHITE)
	if menu_button(0, "Level Select") do screen^ = .Level_Select
	menu_button(1, "Achievements", false)
	menu_button(2, "Collection", false)
	menu_button(3, "Settings", false)
	return menu_button(4, "Quit Game")
}

// Returns the level that was clicked, or nil
draw_level_select :: proc(screen: ^Screen) -> (chosen: ^Map) {
	rl.DrawText("Level Select", 300, 60, 30, rl.RAYWHITE)
	for level, i in LEVELS {
		if menu_button(i, rl.TextFormat("Level %d", i32(i) + 1)) do chosen = level
	}
	if button({20, 390, 100, 40}, "Back") || rl.IsKeyPressed(.ESCAPE) do screen^ = .Menu
	return
}

// A fresh run: frees the old arrays and empties everything
start_level :: proc(w: ^World, money: ^Wallet, p: ^Player, level: ^Map) {
	delete(w.enemies)
	delete(w.projectiles)
	delete(w.generated)
	money ^ = {}
	money[.RS] = 100
	p.pp = {}
	w^ = {level = level}
	if w.level.mapid == "test" {
	money[.RS] = 1000000
	money[.PP] = 1000000
	money[.TP] = 1000000
	money[.FP] = 1000000
	}
}
