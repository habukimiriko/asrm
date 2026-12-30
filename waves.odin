package main
import "core:math/rand"
// A level is a list of waves and a wave is a list of clusters

HP_PER_WAVE :: f32(0.2) // +20% enemy hp per wave number
BUDGET_PER_WAVE::1 // Base Increase in Random Spawns

Cluster :: struct {
	type:  Enemy_Type,
	count: int,
	delay: f32, // seconds before the first one
	gap:   f32, // seconds between the rest
}

Wave :: struct {
	clusters:         []Cluster,
	budget: int,
	hp_mult, spd_mult: f32,
}

SpawnEntry :: struct {
	type: Enemy_Type,
	weight: f32,
	cost: int,
	min_wave: int,
	shareholder_value: f32, // Max % of shares, 0% is unlimited
}

WaveState :: struct {
	wave, cluster, spawned: int,
	timer:                  f32,
}

B01_W := []Wave{
	// W1
	{clusters = {
		{type = .Regular, count = 20, delay = 5, gap = 2},
	}},
	// W2
	{clusters = {
		{type = .Regular, count = 9, delay = 5, gap = 2},
		{type = .Miniboss, count = 1, delay = 4},
		{type = .Regular, count = 9, delay = 1, gap = 2},
		{type = .Miniboss, count = 1, delay = 4},
	}},
	// W3
	{hp_mult = 1.2, clusters = {
		{type = .Regular, count = 20, delay = 5, gap = 2},
	}},
	// W4
	{hp_mult = 1.2, clusters = {
		{type = .Regular, count = 9, delay = 5, gap = 2},
		{type = .Miniboss, count = 1, delay = 4},
		{type = .Regular, count = 9, delay = 1, gap = 2},
		{type = .Miniboss, count = 1, delay = 4},
	}},
	// W5
	{hp_mult = 1.2, clusters = {
		{type = .Regular, count = 9, delay = 5, gap = 2},
		{type = .Miniboss, count = 1, delay = 4},
		{type = .Regular, count = 9, delay = 1, gap = 2},
		{type = .Miniboss, count = 1, delay = 4},
		{type = .Boss, count = 1, delay = 4}
	}},
	// W6
	{hp_mult = 1.5, clusters = {
		{type = .Regular, count = 20, delay = 5, gap = 2},
	}},
	// W7
	{hp_mult = 1.5, clusters = {
		{type = .Regular, count = 9, delay = 5, gap = 2},
		{type = .Miniboss, count = 1, delay = 4},
		{type = .Regular, count = 9, delay = 1, gap = 2},
		{type = .Miniboss, count = 1, delay = 4},
	}},
	// W8
	{hp_mult = 1.8, clusters = {
		{type = .Regular, count = 20, delay = 5, gap = 2},
	}},
	// W9
	{hp_mult = 1.8, clusters = {
		{type = .Regular, count = 9, delay = 5, gap = 2},
		{type = .Miniboss, count = 1, delay = 4},
		{type = .Regular, count = 9, delay = 1, gap = 2},
		{type = .Miniboss, count = 1, delay = 4},
	}},
	// W10
	{hp_mult = 2, clusters = {
		{type = .Regular, count = 9, delay = 5, gap = 2},
		{type = .Miniboss, count = 1, delay = 4},
		{type = .Regular, count = 9, delay = 1, gap = 2},
		{type = .Miniboss, count = 1, delay = 4},
		{type = .Boss, count = 1, delay = 4}
	}},
}

B02_W := []Wave{
	// W1
	{clusters = {
		{type = .Regular, count = 20, delay = 5, gap = 1},
	}},
	// W2
	{clusters = {
		{type = .Regular, count = 9, delay = 5, gap = 1},
		{type = .Miniboss, count = 1, delay = 4},
		{type = .Regular, count = 9, delay = 1, gap = 1},
		{type = .Miniboss, count = 1, delay = 4},
	}},
	// W3
	{hp_mult = 1.2, clusters = {
		{type = .Regular, count = 20, delay = 5, gap = 1},
	}},
	// W4
	{hp_mult = 1.2, clusters = {
		{type = .Regular, count = 9, delay = 5, gap = 1},
		{type = .Miniboss, count = 1, delay = 4},
		{type = .Regular, count = 9, delay = 1, gap = 1},
		{type = .Miniboss, count = 1, delay = 4},
	}},
	// W5
	{hp_mult = 1.2, clusters = {
		{type = .Regular, count = 9, delay = 5, gap = 1},
		{type = .Miniboss, count = 1, delay = 4},
		{type = .Regular, count = 9, delay = 1, gap = 1},
		{type = .Miniboss, count = 1, delay = 4},
		{type = .Boss, count = 1, delay = 4}
	}},
	// W6
	{hp_mult = 1.5, clusters = {
		{type = .Regular, count = 20, delay = 5, gap = 1},
	}},
	// W7
	{hp_mult = 1.5, clusters = {
		{type = .Regular, count = 9, delay = 5, gap = 1},
		{type = .Miniboss, count = 1, delay = 4},
		{type = .Regular, count = 9, delay = 1, gap = 1},
		{type = .Miniboss, count = 1, delay = 4},
	}},
	// W8
	{hp_mult = 1.8, clusters = {
		{type = .Regular, count = 20, delay = 5, gap = 1},
	}},
	// W9
	{hp_mult = 1.8, clusters = {
		{type = .Regular, count = 9, delay = 5, gap = 1},
		{type = .Miniboss, count = 1, delay = 4},
		{type = .Regular, count = 9, delay = 1, gap = 1},
		{type = .Miniboss, count = 1, delay = 4},
	}},
	// W10
	{hp_mult = 2, clusters = {
		{type = .Regular, count = 9, delay = 5, gap = 1},
		{type = .Miniboss, count = 1, delay = 4},
		{type = .Regular, count = 9, delay = 1, gap = 1},
		{type = .Miniboss, count = 1, delay = 4},
		{type = .Boss, count = 1, delay = 4}
	}},
	// W11
	{hp_mult = 3, clusters = {
		{type = .Regular, count = 9, delay = 5, gap = 1},
		{type = .Miniboss, count = 1, delay = 1},
		{type = .Regular, count = 9, delay = 5, gap = 1},
		{type = .Miniboss, count = 1, delay = 4},}
	}},
	// W12
	{hp_mult = 3, clusters = {
		{type = .Regular, count = 9, delay = 5, gap = 1},
		{type = .Miniboss, count = 2, delay = 1, gap = 1},
		{type = .Regular, count = 9, delay = 5, gap = 1},
		{type = .Miniboss, count = 2, delay = 1, gap = 1},
	}},
	// W13
	{hp_mult = 4, clusters = {
		{type = .Regular, count = 9, delay = 5, gap = 1},
		{type = .Miniboss, count = 2, delay = 1, gap = 1},
		{type = .Regular, count = 9, delay = 5, gap = 1},
		{type = .Miniboss, count = 2, delay = 1, gap = 1},
	}},
	// W14
	{hp_mult = 4, clusters = {
		{type = .Regular, count = 4, delay = 5, gap = 1},
		{type = .Speed, count = 1, delay = 1},
		{type = .Tank, count = 1, delay = 1},
		{type = .Regular, count = 3, delay = 0, gap = 1},
		{type = .Miniboss, count = 2, delay = 4, gap = 2},
		{type = .Regular, count = 4, delay = 5, gap = 1},
		{type = .Speed, count = 1, delay = 1},
		{type = .Tank, count = 1, delay = 1},
		{type = .Regular, count = 3, delay = 0, gap = 1},
		{type = .Miniboss, count = 2, delay = 4, gap = 2},
	}},
	// W15
	{hp_mult = 4, clusters = {
		{type = .Regular, count = 3, delay = 5, gap = 1},
		{type = .Speed, count = 3, delay = 1, gap = 1},
		{type = .Tank, count = 3, delay = 1, gap = 1},
		{type = .Miniboss, count = 3, delay = 4, gap = 1},
		{type = .Regular, count = 3, delay = 5, gap = 1},
		{type = .Speed, count = 3, delay = 1, gap = 1},
		{type = .Tank, count = 3, delay = 1, gap = 1},
		{type = .Miniboss, count = 2, delay = 4, gap = 1},
		{type = .Boss, count = 2, delay = 4, gap = 3},
	}},
	// W16
	{hp_mult = 5, clusters = {
		{type = .Regular, count = 9, delay = 5, gap = 1},
		{type = .Miniboss, count = 2, delay = 1, gap = 1},
		{type = .Regular, count = 9, delay = 5, gap = 1},
		{type = .Miniboss, count = 2, delay = 1, gap = 1},
	}},
	// W17
	{hp_mult = 5, clusters = {
		{type = .Regular, count = 2, delay = 5, gap = 1},
		{type = .Speed, count = 2, delay = 1, gap = 1},
		{type = .Tank, count = 2, delay = 1, gap = 1},
		{type = .Regular, count = 3, delay = 0, gap = 1},
		{type = .Miniboss, count = 3, delay = 4, gap = 1},
		{type = .Regular, count = 2, delay = 5, gap = 1},
		{type = .Speed, count = 2, delay = 1, gap = 1},
		{type = .Tank, count = 2, delay = 1, gap = 1},
		{type = .Regular, count = 3, delay = 0, gap = 1},
		{type = .Miniboss, count = 3, delay = 4, gap = 1},
	}},
	// W18
	{hp_mult = 5, clusters = {
		{type = .Speed, count = 9, delay = 1, gap = 1},
		{type = .Miniboss, count = 3, delay = 1, gap = 1},
		{type = .Speed, count = 9, delay = 4, gap = 1},
		{type = .Miniboss, count = 3, delay = 1, gap = 1},
	}},
	// W19
	{hp_mult = 5, clusters = {
		{type = .Tank, count = 9, delay = 1, gap = 1},
		{type = .Miniboss, count = 3, delay = 1, gap = 1},
		{type = .Tank, count = 9, delay = 4, gap = 1},
		{type = .Miniboss, count = 3, delay = 1, gap = 1},
	}},
	// W20
	{hp_mult = 6, clusters = {
		{type = .Tank, count = 3, delay = 1, gap = 1},
		{type = .Speed, count = 3, delay = 1, gap = 1},
		{type = .Regular, count = 3, delay = 0, gap = 1},
		{type = .Miniboss, count = 4, delay = 4, gap = 3},
		{type = .Tank, count = 3, delay = 1, gap = 1},
		{type = .Speed, count = 3, delay = 1, gap = 1},
		{type = .Regular, count = 3, delay = 0, gap = 1},
		{type = .Miniboss, count = 5, delay = 4, gap = 2},
		{type = .Boss, count = 2, delay = 4, gap = 5},
	}},
}

DUMMY_POOL :=[]SpawnEntry{
	{type = .Regular, weight = 999, cost = 999}
}

ENDLESS_POOL :=[]SpawnEntry{
	{type = .Regular, weight = 15, cost = 1},
	{type = .Speed, weight = 5, cost = 3},
	{type = .Tank, weight = 5, cost = 3},
	{type = .Immune, weight = 15, cost = 4},
	{type = .Miniboss, weight = 5, cost = 6}
}

build_wave :: proc(w: ^World, number: int) {
	budget := BUDGET_PER_WAVE * (number - 1) // past the list
    if number <= len(w.level.wave) {
        wave := w.level.wave[number - 1]
        append(&w.generated, ..wave.clusters)
        budget = wave.budget
    }

    total_budget := budget
    spent: [Enemy_Type]int
    for {
        // How many of this entry can still be bought this wave
        room :: proc(e: SpawnEntry, number, budget, total, spent: int) -> int {
            if number < e.min_wave do return 0
            cap := e.shareholder_value == 0 ? total : int(e.shareholder_value * f32(total))
            return min(budget, cap - spent) / e.cost
        }

        weights: f32
        for e in w.level.pool {
            if room(e, number, budget, total_budget, spent[e.type]) > 0 do weights += e.weight
        }
        if weights <= 0 do return

        roll := rand.float32() * weights
        pick: SpawnEntry
        for e in w.level.pool {
            if room(e, number, budget, total_budget, spent[e.type]) <= 0 do continue
            pick = e
            roll -= e.weight
            if roll < 0 do break
        }

        count := min(3 + rand.int_max(4), room(pick, number, budget, total_budget, spent[pick.type]))
        budget -= count * pick.cost
        spent[pick.type] += count * pick.cost
        append(&w.generated, Cluster{type = pick.type, count = count, delay = 3, gap = 0.8})
    }
}

last_wave :: proc(w: ^World) -> int {
	return len(w.level.wave)
}

wave_number :: proc(w: ^World) -> int {
	return min(w.wave.wave + 1, len(w.level.wave))
}

level_cleared :: proc(w: ^World) -> bool {
	return w.wave.wave >= len(w.level.wave)
}

update_waves :: proc(w: ^World, dt: f32) {
	if level_cleared(w) do return
	s := &w.wave
	if s.cluster == 0 && len (w.generated) == 0 do build_wave(w,wave_number(w))
	if s.cluster >= len(w.generated) { // Kill Detection
		if len(w.enemies) == 0 {
			s^ = {wave = s.wave + 1}
			clear(&w.generated)
		}
		return
	}

	c := w.generated[s.cluster]
	s.timer += dt
	if s.timer < (s.spawned == 0 ? c.delay : c.gap) do return

	wave: Wave // Empty past array length
	if s.wave < len(w.level.wave) do wave = w.level.wave[s.wave]
	hp := (1 + HP_PER_WAVE * f32(wave_number(w) - 1)) * (wave.hp_mult == 0 ? 1 : wave.hp_mult)
	spawn_enemy(w, c.type, hp, wave.spd_mult == 0 ? 1 : wave.spd_mult)

	s.timer = 0
	s.spawned += 1
	if s.spawned >= c.count {
		s.cluster += 1
		s.spawned = 0
	}
}
