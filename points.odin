package main

import "core:math"

Screen :: enum { Menu, Level_Select, Playing, Paused }

Currency :: enum { RS, AP, PP, TP, FP }

// Everything that survives between runs
Player :: struct {
	achievements: int,
	unlocks: int,
	pp_at:           [Tower_Type]Maybe(Node), // tree, indexed by family
}

// Indexed by currency, owned by main
Wallet :: [Currency]f64

earn :: proc(money: ^Wallet, p: ^Player, c: Currency, amount: f64) {
	money[c] += amount
}
