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
	if t.level < TRANSMUTE_LEVEL do return
	if spend(money, .RS, TOWER_STATS[to].cost) do t.type = to
}

// ---- PP: per family, permanent ----

Node :: enum { Core, Power, Haste, Veteran, Overdrive }

Node_Info :: struct {
	family:    Tower_Type,
	name:      cstring,
	cost:      f64,         // in PP
	requires:  Maybe(Node), // parent in the tree
	group:     int,         // same non-zero group: pick only one
	col, row:  int,         // where it's drawn (2 columns)
	dmg, rate: f32,         // 0.5 means x1.5
}

NODES := [Node]Node_Info{
	.Core      = {family = .Basic, name = "Core +20% dmg", cost = 5, col = 0, row = 0, dmg = 0.2},
	.Power     = {family = .Basic, name = "Power x1.5 dmg", cost = 10, requires = .Core, group = 1, col = 0, row = 1, dmg = 0.5},
	.Haste     = {family = .Basic, name = "Haste x1.5 rate", cost = 10, requires = .Core, group = 1, col = 1, row = 1, rate = 0.5},
	.Veteran   = {family = .Basic, name = "Veteran", cost = 25, requires = .Power, col = 0, row = 2},
	.Overdrive = {family = .Basic, name = "Overdrive", cost = 25, requires = .Haste, col = 1, row = 2},
}

excluded :: proc(owned: bit_set[Node], n: Node) -> bool {
	if NODES[n].group == 0 do return false
	for other in owned {
		if other != n && NODES[other].family == NODES[n].family && NODES[other].group == NODES[n].group do return true
	}
	return false
}

can_take :: proc(owned: bit_set[Node], n: Node) -> bool {
	parent, has_parent := NODES[n].requires.?
	return n not_in owned && !excluded(owned, n) && (!has_parent || parent in owned)
}

buy_node :: proc(money: ^Wallet, p: ^Player, n: Node) {
	family := NODES[n].family
	if !can_take(p.pp[family], n) do return
	if spend(money, .PP, NODES[n].cost) do p.pp[family] += {n}
}

// ---- Every buff is its own multiplier ----

tower_stats :: proc(t: Tower, p: ^Player) -> Tower_Stats {
	s := TOWER_STATS[t.type]
	owned := p.pp[s.family]

	s.dmg *= 1 + 0.25 * f32(t.level - 1)      // tower level
	s.dmg *= f32(multiplier(p, .Damage))      // master damage
	for n in owned {                          // tree
		s.dmg *= 1 + NODES[n].dmg
		s.fr /= 1 + NODES[n].rate
	}
	family_buff(t, owned, &s)                 // special rules
	return s
}

// For effects that need conditions rather than a plain number
family_buff :: proc(t: Tower, owned: bit_set[Node], s: ^Tower_Stats) {
	#partial switch s.family {
	case .Basic:
		if .Veteran in owned do s.dmg *= 1 + 0.05 * f32(t.level)
		if .Overdrive in owned && t.type == .Rapid do s.fr /= 1.3
	}
}
