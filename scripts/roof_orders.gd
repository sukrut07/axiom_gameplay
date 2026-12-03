class_name RoofOrders
extends RefCounted

const WEIGHTS := preload("res://scripts/roof_weights.gd").VALUES

static func choose(hp: Array, power: Array, cover_history: Array) -> Array:
	var best := -INF
	var chosen := [0,0]
	for latch in 2:
		for bolt in 2:
			if hp[latch]<=0 or hp[bolt]<=0: continue
			var damage := [0,0]
			damage[latch]+=power[0]
			damage[bolt]+=power[1]
			var score := 0.0
			for ally in 2:
				var dealt := mini(hp[ally],damage[ally])
				var knockout := int(damage[ally]>=hp[ally])
				score += dealt*(WEIGHTS[ally]+WEIGHTS[4+ally]*cover_history[ally])
				score += knockout*(WEIGHTS[2+ally]+WEIGHTS[6+ally]*cover_history[ally])
				score += int(damage[ally]>0)*WEIGHTS[9+ally]
			if damage[0]>0 and damage[1]>0: score+=WEIGHTS[8]
			if score>best:
				best=score
				chosen=[latch,bolt]
	return chosen
