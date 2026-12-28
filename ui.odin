package main

import "core:fmt"
import rl "vendor:raylib"

// Everything is laid out on this canvas, then scaled to the window
WIDTH :: 800
HEIGHT :: 450
PANEL_W :: 300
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

small_button :: proc(rect: rl.Rectangle, label: cstring, color := rl.DARKGRAY) -> bool {
	hover := rl.CheckCollisionPointRec(rl.GetMousePosition(), rect)
	rl.DrawRectangleRec(rect, color)
	if hover do rl.DrawRectangleLinesEx(rect, 1, rl.RAYWHITE)
	rl.DrawText(label, i32(rect.x) + 6, i32(rect.y) + 9, 10, rl.RAYWHITE)
	return hover && rl.IsMouseButtonPressed(.LEFT)
}

draw_panel :: proc(ui: ^UI, w: ^World, p: ^Player, money: ^Wallet) {
	ui.slide = clamp(ui.slide + (ui.open ? 6 : -6) * rl.GetFrameTime(), 0, 1)
	x := panel_left(ui)
	rl.DrawRectangleRec({x, 0, PANEL_W, HEIGHT}, {25, 25, 35, 240})
	if button({x, 0, TAB_W, 40}, ui.open ? ">" : "<") do ui.open = !ui.open
	if ui.slide == 0 do return

	left := x + TAB_W + 8
	rl.DrawText(fmt.ctprintf("RS %.0f   PP %.0f", money[.RS], money[.PP]), i32(left), 10, 20, rl.RAYWHITE)

	slot, ok := ui.selected.?
	if !ok {
		// Nothing selected: master upgrades
		y: f32 = 40
		for u in Upgrade {
			label := fmt.ctprintf("Master %v %d: %.0f RS", u, p.levels[u], upgrade_cost(p, u))
			if small_button({left, y, 255, 28}, label) do buy_upgrade(money, p, u)
			y += 32
		}
		return
	}

	t := &w.towers[slot]
	if !t.active {
		// Blank spot: every basic tower is listed automatically
		y: f32 = 40
		for stats, type in TOWER_STATS {
			if stats.family != type do continue
			if small_button({left, y, 255, 28}, fmt.ctprintf("Build %v: %.0f RS", type, stats.cost)) {
				place_tower(w, money, slot, type)
			}
			y += 32
		}
		return
	}

	if small_button({left, 40, 255, 28}, fmt.ctprintf("%v level %d -> up: %.0f RS", t.type, t.level, level_cost(t^))) {
		level_up(money, t)
	}
	family := TOWER_STATS[t.type].family
	if t.type == family {
		y: f32 = 72
		for stats, type in TOWER_STATS {
			if stats.family != family || type == family do continue
			label := fmt.ctprintf("Transmute %v: %.0f RS (lv %d)", type, stats.cost, i32(TRANSMUTE_LEVEL))
			if small_button({left, y, 255, 28}, label) do transmute_tower(money, t, type)
			y += 32
		}
	}
	draw_tree(p, money, family, {left, 160})
}

node_rect :: proc(n: Node, origin: rl.Vector2) -> rl.Rectangle {
	return {origin.x + f32(NODES[n].col) * 135, origin.y + f32(NODES[n].row) * 60, 120, 28}
}

draw_tree :: proc(p: ^Player, money: ^Wallet, family: Tower_Type, origin: rl.Vector2) {
	rl.DrawText(fmt.ctprintf("%v family tree (PP)", family), i32(origin.x), i32(origin.y) - 20, 10, rl.GRAY)
	// Lines go first so the boxes sit on top
	for info, n in NODES {
		parent, has_parent := info.requires.?
		if info.family != family || !has_parent do continue
		a, b := node_rect(parent, origin), node_rect(n, origin)
		rl.DrawLineEx({a.x + 60, a.y + 28}, {b.x + 60, b.y}, 2, rl.GRAY)
	}

	owned := p.pp[family]
	for info, n in NODES {
		if info.family != family do continue
		color := rl.Color{45, 45, 45, 255} // locked
		label := fmt.ctprintf("%s: %.0f", info.name, info.cost)
		if n in owned {
			color, label = rl.DARKGREEN, info.name
		} else if excluded(owned, n) {
			color, label = rl.MAROON, info.name
		} else if can_take(owned, n) {
			color = rl.DARKBLUE
		}
		if small_button(node_rect(n, origin), label, color) do buy_node(money, p, n)
	}
}
