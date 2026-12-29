package main

import "core:math"

// ---- RS: per tower, reset with the level ----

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

// A transmutation replaces the type, so a tower can only ever have one
transmute_tower :: proc(money: ^Wallet, t: ^Tower, to: Tower_Type) {
	stats := TOWER_STATS[to]
	if to == t.type || stats.from != t.type do return
	if t.level < stats.tplevel do return
	if money[.TP] < stats.tpcost do return
	if spend(money, .TP, stats.tpcost) do t.type = to
}

// ---- PP: one tree per tower type, one path through it ----
// Up to four nodes can follow each node, one per Dir

Node :: enum {
	Basic_Power, Basic_Haste, Basic_Veteran, Basic_Cannon,
	Rapid_Spin, Rapid_Overdrive,
	Sniper_Caliber,
}

Node_Info :: struct {
	tower:     Tower_Type,
	name:      cstring,     // keep it short, the boxes are small
	cost:      f64,         // in PP
	after:     Maybe(Node), // leave out for the first ring
	dir:       Dir,
	dmg, rate: f32,         // 0.5 means x1.5
}

NODES := [Node]Node_Info{
	.Basic_Power     = {tower = .Basic, name = "Power", cost = 5, dir = .Left, dmg = 0.5},
	.Basic_Haste     = {tower = .Basic, name = "Haste", cost = 5, dir = .Right, rate = 0.5},
	.Basic_Veteran   = {tower = .Basic, name = "Veteran", cost = 15, after = .Basic_Power, dir = .Up},
	.Basic_Cannon    = {tower = .Basic, name = "Cannon", cost = 15, after = .Basic_Power, dir = .Down, dmg = 1},
	.Rapid_Spin      = {tower = .Rapid, name = "Spin up", cost = 8, dir = .Up, rate = 0.3},
	.Rapid_Overdrive = {tower = .Rapid, name = "Overdrive", cost = 20, after = .Rapid_Spin, dir = .Up},
	.Sniper_Caliber  = {tower = .Sniper, name = "Caliber", cost = 8, dir = .Up, dmg = 0.5},
}

// Can this node be picked right now?
is_choice :: proc(p: ^Player, type: Tower_Type, n: Node) -> bool {
	return NODES[n].tower == type && NODES[n].after == p.pp_at[type]
}

// The bought node becomes the new centre, so there's no going back
buy_node :: proc(money: ^Wallet, p: ^Player, n: Node) {
	type := NODES[n].tower
	if !is_choice(p, type, n) do return
	if spend(money, .PP, NODES[n].cost) do p.pp_at[type] = n
}

// ---- Every buff is its own multiplier ----

tower_stats :: proc(t: Tower, p: ^Player) -> Tower_Stats {
	s := TOWER_STATS[t.type]
	s.dmg *= 1 + 0.25 * f32(t.level - 1) // tower level

	// Walk back along the path that was bought for this type
	for at := p.pp_at[t.type]; at != nil; {
		n := at.?
		s.dmg *= 1 + NODES[n].dmg
		s.fr /= 1 + NODES[n].rate
		special_buff(t, n, &s)
		at = NODES[n].after
	}
	return s
}

// For effects that need conditions rather than a plain number
special_buff :: proc(t: Tower, n: Node, s: ^Tower_Stats) {
	#partial switch n {
	case .Basic_Veteran:   s.dmg *= 1 + 0.05 * f32(t.level)
	case .Rapid_Overdrive: s.fr /= 1.3
	}
}
