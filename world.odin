package main

import rl "vendor:raylib"

Map :: struct {
	mapid: string,
	wave: []Wave,
	path:  []rl.Vector2,
	slots: []rl.Vector2,
	pool: []SpawnEntry
}

BASIC_LEVEL_1 := Map{
	mapid = "b01",
	wave = B01_W,
	path  = {{0, 100}, {300, 100}, {300, 350}, {800, 350}},
	slots = {{200, 180}, {400, 270}, {600, 270}, {450, 100}, {150, 350}},
	pool = DUMMY_POOL
}

TEST_LEVEL := Map{
	mapid = "test",
	wave = B01_W,
	path  = {{0, 100}, {300, 100}, {300, 350}, {800, 350}},
	slots = {{200, 180}, {400, 270}, {600, 270}, {450, 100}, {150, 350}},
	pool = DUMMY_POOL
}

World :: struct {
	level:         ^Map,
	wave:          WaveState,
	towers:        [128]Tower,
	enemies:       [dynamic]Enemy,
	projectiles:   [dynamic]Projectile,
	next_enemy_id: u32,
	generated: 	   [dynamic]Cluster,
}
