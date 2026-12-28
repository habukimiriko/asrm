package main

import "core:math"

Screen :: enum { Menu, Playing, Paused }

Currency :: enum { RS, AP, PP, TP, FP }

Upgrade :: enum { Damage, Gain }

Upgrade_Info :: struct {
	currency:  Currency, // what you pay with
	base_cost: f64,
	growth:    f64, // cost multiplier per level
	per_level: f64, // 0.1 means +10%
}

UPGRADES := [Upgrade]Upgrade_Info{
	.Damage = {currency = .RS, base_cost = 10, growth = 1.15, per_level = 0.10},
	.Gain   = {currency = .RS, base_cost = 25, growth = 1.30, per_level = 0.05},
}

// Everything that survives between runs
Player :: struct {
	levels:       [Upgrade]int,
	achievements: int,
	unlocks: int,
	pp:           [Tower_Type]bit_set[Node], // tree, indexed by family
}

upgrade_cost :: proc(p: ^Player, u: Upgrade) -> f64 {
	info := UPGRADES[u]
	return info.base_cost * math.pow(info.growth, f64(p.levels[u]))
}

// Worked out from the level every time, never stored
multiplier :: proc(p: ^Player, u: Upgrade) -> f64 {
	return 1 + UPGRADES[u].per_level * f64(p.levels[u])
}

// Indexed by currency, owned by main
Wallet :: [Currency]f64

earn :: proc(money: ^Wallet, p: ^Player, c: Currency, amount: f64) {
	money[c] += amount * multiplier(p, .Gain)
}

buy_upgrade :: proc(money: ^Wallet, p: ^Player, u: Upgrade) {
	cost := upgrade_cost(p, u)
	c := UPGRADES[u].currency
	if money[c] < cost do return
	money[c] -= cost
	p.levels[u] += 1
}
