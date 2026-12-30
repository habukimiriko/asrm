package main

import "core:math"


level_cost :: proc(t: Tower) -> f64 {
	return 20 * math.pow(f64(1.4), f64(t.level - 1))
}

spend :: proc(money: ^Wallet, c: Currency, cost: f64) -> bool {
	if money[c] < cost do return false
	money[c] -= cost
	return true
}

level_up :: proc(money: ^Wallet, t: ^Tower) {
	if spend(money, .RS, level_cost(t^)) do t.level += 1
}

transmute_tower :: proc(money: ^Wallet, t: ^Tower, to: Tower_Type) {
	stats := TOWER_STATS[to]
	if to == t.type || stats.from != t.type do return
	if t.level < stats.tplevel do return
	if money[.TP] < stats.tpcost do return
	if spend(money, .TP, stats.tpcost) do t.type = to
}

Node :: enum {
	BA_DMG1, BA_DMG2, BA_DMG3, BA_DMG4, BA_CR1, BA_CR2, BA_CR3, BA_DS, BA_FR1, BA_TS, BA_FR2, BA_QS, BA_FR3, BA_FR4,
	SN_DMG1
}

Node_Info :: struct {
	tower:     Tower_Type,
	name:      cstring,
	cost:      f64,         // In PP
	after:     Maybe(Node),
	dir:       Dir,
	dmg, rate: f32,         // 0.5 means x1.5
	m: i32,            // shots per burst
	group: int,        // same non-zero group: buying one locks the rest
	crit: f32, // 0 < cc < 1
}

NODES := [Node]Node_Info{
	.BA_DMG1    = {tower = .Basic, name = "Damage I", cost = 10, dir = .Left, dmg = 0.5},
	.BA_DMG2    = {tower = .Basic, name = "Damage II", after = .BA_DMG1 , cost = 25, dir = .Left, dmg = 0.5},
	.BA_DMG3    = {tower = .Basic, name = "Damage III", after = .BA_DMG2 , cost = 50, dir = .Left, dmg = 0.5},
	.BA_DMG4    = {tower = .Basic, name = "Damage IV", after = .BA_DMG3 , cost = 75, dir = .Left, dmg = 0.5},
	.BA_CR1     = {tower = .Basic, name = "Crit Rate I", after = .BA_DMG1 , cost = 10, dir = .Up, crit = 0.025},
	.BA_CR2     = {tower = .Basic, name = "Crit Rate II", after = .BA_CR1 , cost = 25, dir = .Up, crit = 0.025},
	.BA_CR3     = {tower = .Basic, name = "Crit Rate III", after = .BA_CR2 , cost = 50, dir = .Up, crit = 0.025},
	.BA_DS      = {tower = .Basic, name = "Double Shot" , cost = 25, dir = .Right, m = 2},
	.BA_TS      = {tower = .Basic, name = "Triple Shot", after = .BA_DS , cost = 75, dir = .Right, m = 3},
	.BA_QS      = {tower = .Basic, name = "Quadriple Shot", after = .BA_TS , cost = 125, dir = .Right, m = 4},
	.BA_FR1     = {tower = .Basic, name = "Fire Rate I" , cost = 20, dir = .Down, rate = 0.25},
	.BA_FR2     = {tower = .Basic, name = "Fire Rate II", after = .BA_FR1 , cost = 40, dir = .Down, rate = 0.25},
	.BA_FR3     = {tower = .Basic, name = "Fire Rate III", after = .BA_FR2 , cost = 80, dir = .Down, rate = 0.25},
	.BA_FR4     = {tower = .Basic, name = "Fire Rate IV", after = .BA_FR3 , cost = 160, dir = .Down, rate = 0.25},
	.SN_DMG1    = {tower = .Sniper, name = "Damage I", cost = 10, dir = .Left, dmg = 0.5},
}

excluded :: proc(owned: bit_set[Node], n: Node) -> bool {
	if NODES[n].group == 0 do return false
	for other in owned {
		if other != n && NODES[other].tower == NODES[n].tower && NODES[other].group == NODES[n].group do return true
	}
	return false
}

// Can this node be bought right now?
is_choice :: proc(p: ^Player, type: Tower_Type, n: Node) -> bool {
	info := NODES[n]
	owned := p.pp[type]
	if info.tower != type || n in owned || excluded(owned, n) do return false
	parent, has_parent := info.after.?
	return !has_parent || parent in owned
}

buy_node :: proc(money: ^Wallet, p: ^Player, n: Node) {
	type := NODES[n].tower
	if !is_choice(p, type, n) do return
	if spend(money, .PP, NODES[n].cost) do p.pp[type] += {n}
}

// ---- Every buff is its own multiplier ----

tower_stats :: proc(t: Tower, p: ^Player) -> Tower_Stats {
	s := TOWER_STATS[t.type]
	s.dmg *= 1 + 0.25 * f32(t.level - 1) // tower level
	s.cc += BASE_CC

	// Everything bought for this type stacks
	for n in p.pp[t.type] {
		s.dmg *= 1 + NODES[n].dmg
		s.fr /= 1 + NODES[n].rate
		s.ms = max(s.ms, NODES[n].m)
		s.cc += NODES[n].crit
		special_buff(t, n, &s)
	}
	return s
}

// For effects that need conditions rather than a plain number
special_buff :: proc(t: Tower, n: Node, s: ^Tower_Stats) {
	#partial switch n {
//	case .Basic_Veteran:   s.dmg *= 1 + 0.05 * f32(t.level)
//	case .Rapid_Overdrive: s.fr /= 1.3
	}
}
