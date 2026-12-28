package main

import rl "vendor:raylib"

Map :: struct {
	mapid: string,
	path:  []rl.Vector2,
	slots: []rl.Vector2, // tower locations, no more than MAX_SLOTS
}

BASIC_LEVEL_1 := Map{
	mapid = "b01",
	path  = {{0, 100}, {300, 100}, {300, 350}, {800, 350}},
	slots = {{200, 180}, {400, 270}, {600, 270}, {450, 100}, {150, 350}},
}

World :: struct {
	level:         ^Map,
	towers:        [128]Tower,
	enemies:       [dynamic]Enemy,
	projectiles:   [dynamic]Projectile,
	next_enemy_id: u32,
}
