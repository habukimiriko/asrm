package main

import "core:fmt"
import rl "vendor:raylib"

// Everything is laid out on this canvas, then scaled to the window
WIDTH :: 800
HEIGHT :: 450
PANEL_W :: 240
TAB_W :: 24

UI :: struct {
	open:     bool,
	slide:    f32,        // 0 = hidden, 1 = fully out
	selected: Maybe(int), // tower slot
}

canvas :: proc() -> rl.Camera2D {
	w, h := f32(rl.GetScreenWidth()), f32(rl.GetScreenHeight())
	zoom := min(w / WIDTH, h / HEIGHT)
	offset := rl.Vector2{(w - WIDTH * zoom) / 2, (h - HEIGHT * zoom) / 2}
	// Makes GetMousePosition return canvas coordinates
	rl.SetMouseOffset(i32(-offset.x), i32(-offset.y))
	rl.SetMouseScale(1 / zoom, 1 / zoom)
	return {offset = offset, zoom = zoom}
}

panel_left :: proc(ui: ^UI) -> f32 {
	return WIDTH - TAB_W - ui.slide * (PANEL_W - TAB_W)
}

draw_panel :: proc(ui: ^UI, w: ^World, p: ^Player, money: ^Wallet) {
	ui.slide = clamp(ui.slide + (ui.open ? 6 : -6) * rl.GetFrameTime(), 0, 1)
	x := panel_left(ui)
	rl.DrawRectangleRec({x, 0, PANEL_W, HEIGHT}, {25, 25, 35, 240})
	if button({x, 0, TAB_W, 40}, ui.open ? ">" : "<") do ui.open = !ui.open
	if ui.slide == 0 do return

	left := x + TAB_W + 8
	y: f32 = 10
	for c in Currency {
		rl.DrawText(fmt.ctprintf("%v: %.0f", c, money[c]), i32(left), i32(y), 20, rl.RAYWHITE)
		y += 22
	}
	y += 8

	if slot, ok := ui.selected.?; ok {
		t := &w.towers[slot]
		for info, n in NODES {
			if info.tower != t.type do continue
			label := info.name
			if n in t.owned {
				label = fmt.ctprintf("%s: owned", info.name)
			} else if !unlocked(t^, n) {
				label = fmt.ctprintf("%s: locked", info.name)
			} else {
				label = fmt.ctprintf("%s: %.0f", info.name, info.cost)
			}
			if button({left, y, 200, 36}, label) do buy_node(money, t, n)
			y += 40
		}
	}

	y += 8
	for u in Upgrade {
		if button({left, y, 200, 36}, fmt.ctprintf("All %v: %.0f", u, upgrade_cost(p, u))) do buy_upgrade(money, p, u)
		y += 40
	}
}
