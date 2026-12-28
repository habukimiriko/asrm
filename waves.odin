package main

WaveData :: struct {
	wmhp: f32,
	wmspd: f32,
	wclusterno: i32
}

// wave 1 is WAVEDATA[0]
WAVEDATA := []WaveData{
	{wmhp = 1, wmspd = 1, wclusterno = 3},
}
