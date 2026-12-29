package main

import "core:fmt"
import rl "vendor:raylib"

// Everything is laid out on this canvas, then scaled to the window
WIDTH :: 800
HEIGHT :: 450
PANEL_W :: 300
TAB_W :: 24

Tab :: enum { PP, Transmute }

UI :: struct {
	open:     bool,
	slide:    f32,        // 0 = hidden, 1 = fully out
	selected: Maybe(int), // tower slot
	tab:      Tab,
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
	rl.DrawText(fmt.ctprintf("RS %.0f  PP %.0f  TP %.0f", money[.RS], money[.PP], money[.TP]), i32(left), 10, 20, rl.RAYWHITE)

	slot, sel := ui.selected.?
	if !sel do return

	t := &w.towers[slot]
	if !t.active {
		// Blank spot: every basic tower is listed automatically
		y: f32 = 40
		for stats, type in TOWER_STATS {
			if stats.from != type do continue
			if small_button({left, y, 255, 28}, fmt.ctprintf("Build %v: %.0f RS", type, stats.cost)) {
				place_tower(w, money, slot, type)
			}
			y += 32
		}
		return
	}

	if small_button({left, 40, 255, 28}, fmt.ctprintf("%v Level %d -> %d: %.0f RS", t.type, t.level, t.level+1, level_cost(t^))) {
		level_up(money, t)
	}
	if small_button({left, 74, 125, 28}, "PP tree", ui.tab == .PP ? rl.DARKBLUE : rl.DARKGRAY) do ui.tab = .PP
	if small_button({left + 130, 74, 125, 28}, "Transmute", ui.tab == .Transmute ? rl.DARKBLUE : rl.DARKGRAY) do ui.tab = .Transmute

	center := rl.Vector2{x + TAB_W + 136, 275}
	switch ui.tab {
	case .PP:        draw_pp_tree(p, money, t.type, center)
	case .Transmute: draw_transmute_tree(money, t, center)
	}
}

// ---- The cross-shaped tree, shared by PP and transmutation ----

BOX :: rl.Vector2{72, 44}
DIR_VEC := [Dir]rl.Vector2{.Up = {0, -1}, .Right = {1, 0}, .Down = {0, 1}, .Left = {-1, 0}}

tree_box :: proc(center: rl.Vector2, title, detail: cstring, color: rl.Color) -> bool {
	rect := rl.Rectangle{center.x - BOX.x / 2, center.y - BOX.y / 2, BOX.x, BOX.y}
	hover := rl.CheckCollisionPointRec(rl.GetMousePosition(), rect)
	rl.DrawRectangleRec(rect, color)
	if hover do rl.DrawRectangleLinesEx(rect, 1, rl.RAYWHITE)
	rl.DrawText(title, i32(center.x) - rl.MeasureText(title, 10) / 2, i32(center.y) - 14, 10, rl.RAYWHITE)
	rl.DrawText(detail, i32(center.x) - rl.MeasureText(detail, 10) / 2, i32(center.y) + 4, 10, rl.LIGHTGRAY)
	return hover && rl.IsMouseButtonPressed(.LEFT)
}

// A box on one side of the centre, with an arrow pointing to it
tree_choice :: proc(center: rl.Vector2, dir: Dir, title, detail: cstring, ready: bool) -> bool {
	d := DIR_VEC[dir]
	sideways := dir == .Left || dir == .Right
	half: f32 = sideways ? BOX.x / 2 : BOX.y / 2
	pos := center + d * (sideways ? 100 : 95)

	from, tip := center + d * half, pos - d * half
	wing := rl.Vector2{d.y, -d.x} * 5
	rl.DrawLineEx(from, tip - d * 7, 2, rl.GRAY)
	rl.DrawTriangle(tip, tip - d * 8 + wing, tip - d * 8 - wing, rl.GRAY)

	return tree_box(pos, title, detail, ready ? rl.DARKGREEN : rl.DARKGRAY)
}

draw_pp_tree :: proc(p: ^Player, money: ^Wallet, type: Tower_Type, center: rl.Vector2) {
	name := fmt.ctprintf("%v", type)
	if at, ok := p.pp_at[type].?; ok do name = NODES[at].name
	tree_box(center, name, fmt.ctprintf("all %v", type), rl.DARKBLUE)

	for info, n in NODES {
		if !is_choice(p, type, n) do continue
		if tree_choice(center, info.dir, info.name, fmt.ctprintf("%.0f PP", info.cost), money[.PP] >= info.cost) {
			buy_node(money, p, n)
			return // the centre has changed, so redraw next frame
		}
	}
}

draw_transmute_tree :: proc(money: ^Wallet, t: ^Tower, center: rl.Vector2) {
	current := t.type
	tree_box(center, fmt.ctprintf("%v", current), fmt.ctprintf("level %d", t.level), rl.DARKBLUE)

	for stats, type in TOWER_STATS {
		if stats.from != current || type == current do continue
		detail := fmt.ctprintf("%.0f TP, lv %d", stats.tpcost, stats.tplevel)
		ready := money[.TP] >= stats.tpcost && t.level >= stats.tplevel
		if tree_choice(center, stats.dir, fmt.ctprintf("%v", type), detail, ready) {
			transmute_tower(money, t, type)
			return
		}
	}
}
