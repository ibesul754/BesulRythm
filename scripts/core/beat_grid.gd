class_name BeatGrid
extends RefCounted
## Map chart beats to the compensated clock. Anchor seconds are source-file time.
var bpm: float
var origin: float
var anchors: Array

func _init(tempo: float, points: Array = []) -> void:
	bpm = tempo
	anchors = points
	origin = 0.0 if points.is_empty() else points[0].second

func seconds(beat: float) -> float:
	if anchors.size()<2:
		return beat*60.0/bpm
	var i: int = 1
	while i<anchors.size()-1 and anchors[i].beat<beat:
		i += 1
	var a: Dictionary = anchors[i-1]
	var b: Dictionary = anchors[i]
	return remap(beat,a.beat,b.beat,a.second,b.second)-origin

func beats(time: float) -> float:
	if anchors.size()<2:
		return time*bpm/60.0
	var i: int = 1
	while i<anchors.size()-1 and anchors[i].second<time+origin:
		i += 1
	var a: Dictionary = anchors[i-1]
	var b: Dictionary = anchors[i]
	return remap(time+origin,a.second,b.second,a.beat,b.beat)
