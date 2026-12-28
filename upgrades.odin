package main

Node :: enum { Damage_1, Damage_2, Rate_1 }

Node_Info :: struct {
	tower:    Tower_Type,
	name:     cstring,
	cost:     f64,         // in RS
	requires: Maybe(Node), // parent in the tree
	dmg, rate: f32, // bonuses: 0.5 means +50%
}

// One row per upgrade. The panel builds its buttons from this.
NODES := [Node]Node_Info{
	.Damage_1 = {tower = .Basic, name = "Damage I", cost = 10, dmg = 0.5},
	.Damage_2 = {tower = .Basic, name = "Damage II", cost = 30, requires = .Damage_1, dmg = 1},
	.Rate_1   = {tower = .Basic, name = "Fire rate", cost = 20, rate = 0.5},
}

tower_stats :: proc(t: Tower) -> Tower_Stats {
	s := TOWER_STATS[t.type]
	dmg, rate: f32 = 1, 1
	for n in t.owned {
		dmg += NODES[n].dmg
		rate += NODES[n].rate
	}
	s.dmg *= dmg
	s.fr /= rate
	return s
}

unlocked :: proc(t: Tower, n: Node) -> bool {
	parent, has_parent := NODES[n].requires.?
	return !has_parent || parent in t.owned
}

buy_node :: proc(money: ^Wallet, t: ^Tower, n: Node) {
	cost := NODES[n].cost
	if n in t.owned || !unlocked(t^, n) || money[.RS] < cost do return
	money[.RS] -= cost
	t.owned += {n}
}
