extends Node

signal changed(score, combo, multiplier, meter, rank_index)
signal rank_changed(letter)

const RANKS := ["D", "C", "B", "A", "S"]
const THRESHOLDS := [0.0, 20.0, 40.0, 65.0, 85.0]
const HIT_POINTS := 100
const METER_PER_HIT := 8.0
const VARIETY_BONUS := 6.0
const DAMAGE_PENALTY := 40.0
const COMBO_TIMEOUT := 2.5
const DECAY_DELAY := 2.0
const DECAY_RATE := 12.0
const KILL_POINTS := 300
const KILL_METER := 20.0
const KILL_GRACE := 3.0

var score := 0
var combo := 0
var multiplier := 1.0
var meter := 0.0
var rank_index := 0
var idle_time := 0.0
var last_attack_id := ""
var grace := 0.0

func register_hit(attack_id: String):
	idle_time = 0.0
	combo += 1
	multiplier = 1.0 + floor(combo / 3.0) * 0.5
	var gain := METER_PER_HIT
	if last_attack_id != "" and attack_id != last_attack_id:
		gain += VARIETY_BONUS
	last_attack_id = attack_id
	meter = minf(meter + gain, 100.0)
	score += int(HIT_POINTS * multiplier)
	_update_rank()
	changed.emit(score, combo, multiplier, meter, rank_index)

func register_damage_taken():
	combo = 0
	multiplier = 1.0
	last_attack_id = ""
	meter = maxf(meter - DAMAGE_PENALTY, 0.0)
	_update_rank()
	changed.emit(score, combo, multiplier, meter, rank_index)

func _process(delta):
	if grace > 0.0:
		grace -= delta
		idle_time = 0.0
	else:
		idle_time += delta
	if combo > 0 and idle_time > COMBO_TIMEOUT:
		combo = 0
		multiplier = 1.0
		changed.emit(score, combo, multiplier, meter, rank_index)
	if meter > 0.0 and idle_time > DECAY_DELAY:
		meter = maxf(meter - DECAY_RATE * delta, 0.0)
		_update_rank()
		changed.emit(score, combo, multiplier, meter, rank_index)

func _update_rank():
	var new_index := 0
	for i in THRESHOLDS.size():
		if meter >= THRESHOLDS[i]:
			new_index = i
	if new_index != rank_index:
		rank_index = new_index
		rank_changed.emit(RANKS[rank_index])

func reset():
	score = 0
	combo = 0
	multiplier = 1.0
	meter = 0.0
	rank_index = 0
	idle_time = 0.0
	last_attack_id = ""
	changed.emit(score, combo, multiplier, meter, rank_index)
	grace = 0.0

func register_kill():
	idle_time = 0.0
	grace = KILL_GRACE
	meter = minf(meter + KILL_METER, 100.0)
	score += int(KILL_POINTS * multiplier)
	_update_rank()
	changed.emit(score, combo, multiplier, meter, rank_index)
