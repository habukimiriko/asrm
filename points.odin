package main

import "core:math"

Screen :: enum { Menu, Playing, Paused }

Currency :: enum { RS, AP, PP, TP, FP }

// Everything that survives between runs
Player :: struct {
	achievements: int,
	unlocks: int,
	pp:           [Tower_Type]bit_set[Node], // tree, indexed by family
}

// Indexed by currency, owned by main
Wallet :: [Currency]f64

earn :: proc(money: ^Wallet, p: ^Player, c: Currency, amount: f64) {
	money[c] += amount
}
