package main

// A level is a list of waves and a wave is a list of clusters

HP_PER_WAVE :: f32(0.15) // +15% enemy hp per wave number

Cluster :: struct {
	type:  Enemy_Type,
	count: int,
	delay: f32, // seconds before the first one
	gap:   f32, // seconds between the rest
}

Wave :: struct {
	clusters:         []Cluster,
	hp_mult, spd_mult: f32, // leave out for normal (1x)
}

// Progress through the level. All zeroes means the very start.
WaveState :: struct {
	wave, cluster, spawned: int,
	timer:                  f32,
}

B01_W := []Wave{
	// W1
	{clusters = {
		{type = .Regular, count = 5, delay = 5, gap = 1.5},
	}},
	// W2
	{clusters = {
		{type = .Regular, count = 6, delay = 5, gap = 1.2},
		{type = .Regular, count = 4, delay = 4, gap = 0.5},
	}},
	// W3
	{hp_mult = 1.2, clusters = {
		{type = .Regular,  count = 8, delay = 5, gap = 1},
		{type = .Miniboss, count = 1, delay = 3},
	}},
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
	wave := w.level.wave[s.wave]

	// Everything has spawned: the next wave starts once the field is empty
	if s.cluster >= len(wave.clusters) {
		if len(w.enemies) == 0 do s^ = {wave = s.wave + 1}
		return
	}

	c := wave.clusters[s.cluster]
	s.timer += dt
	if s.timer < (s.spawned == 0 ? c.delay : c.gap) do return

	hp := (1 + HP_PER_WAVE * f32(wave_number(w) - 1)) * (wave.hp_mult == 0 ? 1 : wave.hp_mult)
	spawn_enemy(w, c.type, hp, wave.spd_mult == 0 ? 1 : wave.spd_mult)

	s.timer = 0
	s.spawned += 1
	if s.spawned >= c.count {
		s.cluster += 1
		s.spawned = 0
	}
}
